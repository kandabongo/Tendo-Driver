import 'dart:async';
import 'dart:io';
import 'dart:isolate';
import 'dart:ui';

import 'package:awesome_notifications/awesome_notifications.dart';
import 'package:bg_launcher/bg_launcher.dart';
import 'package:flutter/material.dart';
import 'package:flutter_overlay_window/flutter_overlay_window.dart';
import 'package:fuodz/constants/app_colors.dart';
import 'package:fuodz/services/notification.service.dart';
import 'package:fuodz/services/shared_offer_alert.dart';
import 'package:localize_and_translate/localize_and_translate.dart';
import 'package:fuodz/constants/app_taxi_settings.dart';
import 'package:fuodz/models/shared_trip_offer.dart';
import 'package:fuodz/requests/shared_trip.request.dart';
import 'package:fuodz/services/app.service.dart';
import 'package:fuodz/views/pages/taxi/shared_trip.page.dart';
import 'package:fuodz/views/pages/taxi/widgets/shared_ride_offer_alert.dart';

/// SHARED RIDES (driver) — surfaces incoming offers.
///
/// The backend is the single source of truth: a push is only a nudge to
/// re-fetch `GET /taxi/shared/offers`. This presents at most one sheet at a
/// time, deduped by offer id, so duplicate or delayed pushes never stack. It
/// also refreshes on app resume so a missed push is recovered. Entirely
/// feature-flag gated.
class SharedOfferService with WidgetsBindingObserver {
  static final SharedOfferService _instance = SharedOfferService._();
  factory SharedOfferService() => _instance;
  SharedOfferService._();

  final SharedTripRequest _request = SharedTripRequest();
  bool _showing = false;
  bool _observing = false;
  final Set<int> _handledOfferIds = {};

  /// Register the resume listener, the background-push bridge and the
  /// online fallback poll (all idempotent). Call once at startup.
  void start() {
    if (_observing) return;
    WidgetsBinding.instance.addObserver(this);
    _observing = true;
    _listenForBackgroundPushes();
    _pollTimer ??= Timer.periodic(_pollEvery, (_) {
      // Fallback for a delayed/dropped push (battery savers): only while the
      // driver is online, and never while an offer is already on screen.
      if (AppService().driverIsOnline) refresh();
    });
  }

  static const Duration _pollEvery = Duration(seconds: 15);
  static const int _ringNotificationId = 4711;
  Timer? _pollTimer;
  Timer? _ringTimer;
  bool _refreshing = false;
  final ReceivePort _bridgePort = ReceivePort();
  bool _bridgeListening = false;

  /// The FCM background handler runs in its own isolate; it forwards a
  /// shared-offer push to this port so the live app can react (ring / come
  /// to the front) exactly as it does for private ride requests.
  void _listenForBackgroundPushes() {
    if (_bridgeListening) return;
    IsolateNameServer.removePortNameMapping(kSharedOfferPortName);
    IsolateNameServer.registerPortWithName(
      _bridgePort.sendPort,
      kSharedOfferPortName,
    );
    _bridgePort.listen((msg) {
      if (msg == kPooledPassengerPushType) {
        _onPooledPush();
      } else {
        refresh();
      }
    });
    _bridgeListening = true;
  }

  /// Called from the FCM background isolate. Returns true if the main isolate
  /// was alive and has been nudged.
  static bool forwardFromBackground(Map? data) {
    final String type;
    if (isSharedOfferPush(data)) {
      type = kSharedOfferPushType;
    } else if (isPooledPassengerPush(data)) {
      type = kPooledPassengerPushType;
    } else {
      return false;
    }
    final port = IsolateNameServer.lookupPortByName(kSharedOfferPortName);
    if (port == null) return false;
    port.send(type);
    return true;
  }

  // ---- pooled passenger joining an ACTIVE trip ---------------------------
  // The Shared Trip page shows these inline (Accept / Decline). It listens to
  // [pooledNudges] to reload immediately, and reports what is pending via
  // [pooledOffersChanged] so the alert rings until the driver decides.
  final StreamController<void> _pooledNudges = StreamController.broadcast();
  Stream<void> get pooledNudges => _pooledNudges.stream;
  Set<int> _rungPooled = {};
  bool _pooledRinging = false;
  Timer? _pooledRingCap;

  Future<void> _onPooledPush() async {
    if (!AppTaxiSettings.sharedRidesEnabled) return;
    _pooledNudges.add(null); // trip page reloads -> reports pending -> rings
    if (!_appInForeground && Platform.isAndroid) {
      var overlay = false;
      try {
        overlay = await FlutterOverlayWindow.isActive();
      } catch (_) {}
      if (overlay) BgLauncher.bringAppToForeground();
    }
    // Ring now even if the page reload is slow; the page stops it when the
    // passenger is accepted, declined or the offer lapses.
    _startPooledRing();
  }

  /// Called by the Shared Trip page after every load with the ids of pooled
  /// passengers awaiting this driver's decision.
  void pooledOffersChanged(Set<int> pendingIds) {
    final d = decidePooledRing(
      alreadyRung: _rungPooled,
      pendingNow: pendingIds,
      ringing: _pooledRinging,
    );
    _rungPooled = d.rung;
    if (d.start) _startPooledRing();
    if (d.stop) _stopPooledRing();
  }

  void _startPooledRing() {
    if (_showing) return; // an offer sheet already owns the alert sound
    if (!_pooledRinging) AppService().playNotificationSound();
    _pooledRinging = true;
    _pooledRingCap?.cancel();
    // Safety cap: never ring forever if the page is gone.
    _pooledRingCap = Timer(const Duration(seconds: 60), _stopPooledRing);
  }

  void _stopPooledRing() {
    _pooledRingCap?.cancel();
    _pooledRingCap = null;
    if (!_pooledRinging) return;
    _pooledRinging = false;
    AppService().stopNotificationSound();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      refresh(); // recover any missed push
    }
  }

  /// A push arrived — if it's a shared-trip offer, re-fetch the authoritative list.
  void onPush(Map? data) {
    if (data == null) return;
    if (isSharedOfferPush(data)) {
      refresh();
    } else if (isPooledPassengerPush(data)) {
      _onPooledPush();
    }
  }

  /// Fetch the server's current offers and show the first live, unhandled one.
  Future<void> refresh() async {
    if (!AppTaxiSettings.sharedRidesEnabled) return; // feature-flag gated
    if (_showing || _refreshing) return;
    _refreshing = true;

    List<SharedTripOffer> offers;
    try {
      offers = await _request.offers();
    } catch (_) {
      _refreshing = false;
      return; // transient; resume / next push / next poll will retry
    }
    _refreshing = false;
    if (_showing) return;

    SharedTripOffer? next;
    for (final o in offers) {
      if (!o.isExpired() && !_handledOfferIds.contains(o.offerId)) {
        next = o;
        break;
      }
    }
    if (next == null) {
      _stopRinging(); // offer gone (taken/expired) before the driver saw it
      return;
    }
    await _alert(next);
  }

  bool get _appInForeground =>
      WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;

  /// Surface the offer the same way private rides do.
  Future<void> _alert(SharedTripOffer offer) async {
    var canBringToFront = false;
    if (!_appInForeground && Platform.isAndroid) {
      try {
        canBringToFront = await FlutterOverlayWindow.isActive();
      } catch (_) {}
    }
    switch (decideSharedOfferAlert(
      appInForeground: _appInForeground,
      canBringToFront: canBringToFront,
    )) {
      case SharedOfferAlertMode.showSheet:
        await _present(offer);
        break;
      case SharedOfferAlertMode.bringToFrontThenSheet:
        BgLauncher.bringAppToForeground();
        await _present(offer);
        break;
      case SharedOfferAlertMode.ringAndNotify:
        _ringUntilSeen(offer);
        break;
    }
  }

  /// App can't come to the front: loop the alert and post a high-priority
  /// notification until the driver opens the app (resume -> sheet) or the
  /// offer expires. The offer is NOT marked handled, so it still shows.
  void _ringUntilSeen(SharedTripOffer offer) {
    if (_ringTimer != null) return; // already ringing for a live offer
    AppService().playNotificationSound();
    try {
      AwesomeNotifications().createNotification(
        content: NotificationContent(
          id: _ringNotificationId,
          channelKey:
              NotificationService.newOrderNotificationChannel().channelKey!,
          title: "New Shared Trip".tr(),
          body: "Tap to view the shared trip offer".tr(),
          backgroundColor: AppColor.primaryColorDark,
          category: NotificationCategory.Call,
          wakeUpScreen: true,
          fullScreenIntent: true,
          autoDismissible: true,
        ),
      );
    } catch (_) {}
    final secs = offer.remainingSeconds();
    _ringTimer = Timer(Duration(seconds: secs > 0 ? secs : 1), _stopRinging);
  }

  void _stopRinging() {
    if (_ringTimer == null) return;
    _ringTimer?.cancel();
    _ringTimer = null;
    AppService().stopNotificationSound();
    try {
      AwesomeNotifications().dismiss(_ringNotificationId);
    } catch (_) {}
  }

  Future<void> _present(SharedTripOffer offer) async {
    if (_showing || _handledOfferIds.contains(offer.offerId)) return;
    final context = AppService().navigatorKey.currentContext;
    if (context == null) return;

    _showing = true;
    // The sheet takes over the alert sound from here (it loops it itself).
    _ringTimer?.cancel();
    _ringTimer = null;
    try {
      AwesomeNotifications().dismiss(_ringNotificationId);
    } catch (_) {}
    _handledOfferIds.add(offer.offerId); // dedupe duplicate/delayed pushes
    int? acceptedTripId;
    final result = await showModalBottomSheet(
      isDismissible: false,
      enableDrag: false,
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => SharedRideOfferAlert(
        offer,
        onAccepted: (tripId) => acceptedTripId = tripId,
      ),
    );
    _showing = false;

    // The accept callback is authoritative: if the sheet was removed in place
    // (another route was above it) no pop result arrives, but the backend has
    // already assigned the trip, so the Shared Trip page must still open.
    final tripId = result is int ? result : acceptedTripId;
    if (tripId != null) {
      final ctx = AppService().navigatorKey.currentContext;
      if (ctx != null) {
        Navigator.of(ctx).push(
          MaterialPageRoute(builder: (_) => const SharedTripPage()),
        );
      }
    } else {
      // declined / expired -> allow a fresh re-offer of a NEW offer to surface
      refresh();
    }
  }
}

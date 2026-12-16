/// SHARED RIDES (driver) — how an incoming shared offer is surfaced.
///
/// Private rides ring because, while the driver is online, the app process is
/// kept alive by the background service: a new order brings the app to the
/// front (when the "display over other apps" overlay is active) and the alert
/// sheet loops the alert sound. Shared offers arrive as an FCM push instead,
/// and a push received while the app is backgrounded is delivered to a
/// separate background isolate, so the app itself never reacted — the driver
/// only got one silent system notification.
///
/// This file holds the pure decision logic (unit-tested) and the name of the
/// port used to forward a background push to the main isolate.
library;

/// Port name the main isolate registers so the FCM background isolate can
/// nudge it when a `shared_trip_offer` push arrives.
const String kSharedOfferPortName = 'tendo_shared_offer_port';

/// FCM data `type` for a shared offer push (set by NotifyDriverOfOfferJob).
const String kSharedOfferPushType = 'shared_trip_offer';

/// FCM data `type` for a passenger pooled onto the driver's ACTIVE trip
/// (set by NotifyDriverOfPooledPassengerJob).
const String kPooledPassengerPushType = 'shared_passenger_offer';

bool isSharedOfferPush(Map? data) =>
    data != null && "${data['type']}" == kSharedOfferPushType;

bool isPooledPassengerPush(Map? data) =>
    data != null && "${data['type']}" == kPooledPassengerPushType;

/// Pooled-passenger ringing: given the ids already rung for and the ids
/// pending right now, decide whether to start or stop the alert.
/// Rings once per NEW pending passenger; stops as soon as none is pending.
class PooledRingDecision {
  final bool start;
  final bool stop;
  final Set<int> rung;
  const PooledRingDecision(this.start, this.stop, this.rung);
}

PooledRingDecision decidePooledRing({
  required Set<int> alreadyRung,
  required Set<int> pendingNow,
  required bool ringing,
}) {
  final fresh = pendingNow.difference(alreadyRung);
  // Forget ids that are no longer pending so a re-offer can ring again.
  final rung = {...alreadyRung.intersection(pendingNow), ...fresh};
  if (fresh.isNotEmpty) return PooledRingDecision(true, false, rung);
  if (pendingNow.isEmpty && ringing) return PooledRingDecision(false, true, rung);
  return PooledRingDecision(false, false, rung);
}

enum SharedOfferAlertMode {
  /// App is on screen: show the offer sheet (it loops the alert sound).
  showSheet,

  /// App is in the background but may draw over other apps: bring the app to
  /// the front, then show the sheet — same as private rides.
  bringToFrontThenSheet,

  /// App is in the background and cannot come to the front: ring (looping)
  /// and post a high-priority notification; the sheet shows on open/resume.
  ringAndNotify,
}

SharedOfferAlertMode decideSharedOfferAlert({
  required bool appInForeground,
  required bool canBringToFront,
}) {
  if (appInForeground) return SharedOfferAlertMode.showSheet;
  if (canBringToFront) return SharedOfferAlertMode.bringToFrontThenSheet;
  return SharedOfferAlertMode.ringAndNotify;
}

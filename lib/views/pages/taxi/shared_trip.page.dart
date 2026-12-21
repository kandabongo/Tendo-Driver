import 'package:flutter/material.dart';
import 'package:fuodz/constants/app_colors.dart';
import 'package:fuodz/views/pages/taxi/widgets/shared_ui_style.dart';
import 'package:fuodz/models/shared_trip.dart';
import 'package:fuodz/utils/shared_fare_collect.dart';
import 'package:fuodz/view_models/taxi/shared_trip.vm.dart';
import 'package:fuodz/widgets/busy_indicator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:localize_and_translate/localize_and_translate.dart';
import 'package:stacked/stacked.dart';

/// SHARED RIDES (driver) — dedicated navigation screen for one trip with many
/// passengers. A live map (driver position + every pickup/drop-off), a
/// provisional nearest-next stop order with one-tap turn-by-turn navigation, and
/// per-passenger cards to progress each journey independently.
///
/// The stop ordering is a driver aid only; every lifecycle transition
/// (start/complete) is sent to the backend, which remains authoritative.
class SharedTripPage extends StatelessWidget {
  const SharedTripPage({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return ViewModelBuilder<SharedTripViewModel>.reactive(
      viewModelBuilder: () => SharedTripViewModel(context),
      onViewModelReady: (model) {
        model.initNavigation();
        model.loadTrip();
      },
      builder: (context, model, child) {
        return Scaffold(
          appBar: AppBar(
            backgroundColor: AppColor.primaryColor,
            foregroundColor: Colors.white,
            iconTheme: const IconThemeData(color: Colors.white),
            title: Text(
              // ROUTE-BASED: show the fixed route name when this is a route trip.
              (model.trip?.isRouteBased ?? false)
                  ? (model.trip?.routeName ?? "Shared Route".tr())
                  : "Shared Trip".tr(),
            ),
            actions: [
              if (model.hasTrip)
                TextButton.icon(
                  onPressed: model.cancelling ? null : () => model.cancelTrip(),
                  icon: const Icon(Icons.close_rounded,
                      color: Colors.white, size: 18),
                  label: Text("Cancel".tr(),
                      style: const TextStyle(
                          color: Colors.white, fontWeight: FontWeight.w700)),
                ),
            ],
          ),
          body: RefreshIndicator(
            onRefresh: () => model.loadTrip(),
            child: _body(context, model),
          ),
        );
      },
    );
  }

  Widget _body(BuildContext context, SharedTripViewModel model) {
    if ((model.isBusy || model.isResolvingTrip) && !model.hasTrip) {
      return _connecting(context);
    }
    if (model.lastError != null && !model.hasTrip) {
      return _error(context, model);
    }
    if (!model.hasTrip || model.passengers.isEmpty) {
      return _empty(context, model);
    }

    final trip = model.trip!;
    return ListView(
      padding: EdgeInsets.zero,
      children: [
        _map(context, model),
        if (model.nextStop != null) _nextStopBanner(context, model),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text("Trip #${trip.id}".tr(),
                  style: const TextStyle(fontWeight: FontWeight.bold)),
              Text(
                "${trip.seatsTaken}/${trip.maxSeats} ${'seats'.tr()}",
                style: const TextStyle(color: Colors.grey),
              ),
            ],
          ),
        ),
        ...model.passengers
            .map((p) => _passengerCard(context, model, p))
            .toList(),
        const SizedBox(height: 16),
      ],
    );
  }

  // ---- live map ---------------------------------------------------------
  Widget _map(BuildContext context, SharedTripViewModel model) {
    final target = model.driverLatLng ??
        (model.nextStop?.latLng ?? const LatLng(-15.3875, 28.3228));
    return SizedBox(
      height: 260,
      child: GoogleMap(
        initialCameraPosition: CameraPosition(target: target, zoom: 13),
        myLocationEnabled: true,
        myLocationButtonEnabled: true,
        markers: model.mapMarkers,
        onMapCreated: model.setMapController,
        zoomControlsEnabled: false,
      ),
    );
  }

  Widget _nextStopBanner(BuildContext context, SharedTripViewModel model) {
    final s = model.nextStop!;
    final colour = s.isPickup ? Colors.orange : Colors.blue;
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 12, 12, 0),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colour.withOpacity(0.10),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colour.withOpacity(0.4)),
      ),
      child: Row(
        children: [
          Icon(s.isPickup ? Icons.my_location : Icons.flag_rounded,
              color: colour),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  s.isPickup
                      ? "${'Next: pick up'.tr()} ${s.label}"
                      : "${'Next: drop off'.tr()} ${s.label}",
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                if (model.orderedStops.length > 1)
                  Text(
                    "${model.orderedStops.length} ${'stops remaining'.tr()}",
                    style: const TextStyle(fontSize: 12, color: Colors.grey),
                  ),
              ],
            ),
          ),
          ElevatedButton.icon(
            onPressed: model.navigateToNextStop,
            icon: const Icon(Icons.navigation_rounded, size: 18),
            label: Text("Navigate".tr()),
          ),
        ],
      ),
    );
  }

  // ---- passenger cards --------------------------------------------------
  Widget _passengerCard(
      BuildContext context, SharedTripViewModel model, SharedTripPassenger p) {
    final busy = model.isPassengerBusy(p.id);
    final order = model.orderedStops.indexWhere((s) => s.passengerId == p.id);
    return Card(
      color: SharedUi.surface(context),
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                if (order >= 0) ...[
                  CircleAvatar(
                    radius: 11,
                    child: Text("${order + 1}",
                        style: const TextStyle(fontSize: 11)),
                  ),
                  const SizedBox(width: 8),
                ] else
                  const Icon(Icons.person_pin_circle_rounded, size: 20),
                Expanded(
                  child: Text(
                    p.passengerName ?? "Passenger".tr(),
                    style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: SharedUi.text(context)),
                  ),
                ),
                _statusChip(p),
                // Cancel ONE accepted/en-route/onboard passenger (not a pending
                // offer — that uses Decline — and not an already dropped one).
                if (!p.isDropped && !p.isPendingPooledOffer)
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                    tooltip: "Cancel passenger".tr(),
                    icon: Icon(Icons.person_off_outlined,
                        size: 18, color: Colors.red.shade400),
                    onPressed: busy ? null : () => model.cancelOnePassenger(p),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            _point(context, model, p, pickup: true),
            _point(context, model, p, pickup: false),
            if (!p.isDropped) ...[
              const SizedBox(height: 8),
              _fareBox(context, model, p),
            ],
            const SizedBox(height: 10),
            _actions(context, model, p, busy),
          ],
        ),
      ),
    );
  }

  Widget _actions(BuildContext context, SharedTripViewModel model,
      SharedTripPassenger p, bool busy) {
    final spinner = const SizedBox(width: 16, height: 16, child: BusyIndicator());

    // Pooled passenger awaiting the driver's decision → Accept / Decline.
    if (p.isPendingPooledOffer) {
      return Row(
        children: [
          Expanded(
            child: ElevatedButton.icon(
              onPressed: busy ? null : () => model.declinePassenger(p),
              style: SharedUi.filled(SharedUi.danger),
              icon: const Icon(Icons.close_rounded, size: 18),
              label: Text("Decline".tr()),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: ElevatedButton.icon(
              style: SharedUi.filled(SharedUi.accept),
              onPressed: busy ? null : () => model.acceptPassenger(p),
              icon: busy
                  ? spinner
                  : const Icon(Icons.check_rounded, size: 18),
              label: Text(
                p.offerSecondsRemaining != null
                    ? "${'Accept'.tr()} (${p.offerSecondsRemaining}s)"
                    : "Accept".tr(),
              ),
            ),
          ),
        ],
      );
    }

    // Dropped off — journey done.
    if (p.isDropped) {
      return Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.check_circle, color: Colors.green, size: 18),
          const SizedBox(width: 6),
          Text("Dropped off".tr(), style: const TextStyle(color: Colors.green)),
        ],
      );
    }

    // Onboard — in transit → Complete.
    if (p.isOnboard) {
      return ElevatedButton.icon(
        style: SharedUi.filled(SharedUi.accept),
        onPressed: busy ? null : () => model.completePassenger(p),
        icon: busy ? spinner : const Icon(Icons.flag_rounded, size: 18),
        label: Text("Complete journey".tr()),
      );
    }

    // En route → Arrived (client step) → Start (onboard).
    if (p.isEnRoute) {
      if (!model.isArrived(p.id)) {
        return ElevatedButton.icon(
          style: SharedUi.filled(SharedUi.action),
          onPressed: busy ? null : () => model.markArrived(p),
          icon: const Icon(Icons.pin_drop_rounded, size: 18),
          label: Text("Arrived at pickup".tr()),
        );
      }
      return ElevatedButton.icon(
        style: SharedUi.filled(SharedUi.accept),
        onPressed: busy ? null : () => model.startPassenger(p),
        icon: busy ? spinner : const Icon(Icons.play_arrow_rounded, size: 18),
        label: Text("Start journey (passenger onboard)".tr()),
      );
    }

    // Accepted / offered — not yet moving → En route.
    return ElevatedButton.icon(
      style: SharedUi.filled(SharedUi.action),
      onPressed: busy ? null : () => model.enRoutePassenger(p),
      icon: busy ? spinner : const Icon(Icons.navigation_rounded, size: 18),
      label: Text("En route to pickup".tr()),
    );
  }

  /// How much this passenger pays and whether the driver collects it in cash.
  Widget _fareBox(
      BuildContext context, SharedTripViewModel model, SharedTripPassenger p) {
    final fare = model.fareFor(p);
    final amount = model.money(fare.amount);
    final method = fare.methodName;
    late final Color colour;
    late final IconData icon;
    late final String headline;
    String? detail;
    switch (fare.kind) {
      case CollectKind.cash:
        colour = SharedUi.accept;
        icon = Icons.payments_rounded;
        headline = "${'Collect'.tr()} $amount ${'cash'.tr()}";
        break;
      case CollectKind.paid:
        colour = SharedUi.action;
        icon = Icons.verified_rounded;
        headline = "${'Paid'.tr()} $amount";
        detail = "${method ?? 'Online'.tr()} — ${'do not collect cash'.tr()}";
        break;
      case CollectKind.pendingOnline:
        colour = Colors.orange.shade800;
        icon = Icons.hourglass_top_rounded;
        headline = "${'Fare'.tr()} $amount";
        detail = "${method ?? 'Online'.tr()} — ${'payment not confirmed yet'.tr()}";
        break;
      case CollectKind.unknown:
        colour = SharedUi.disabledBg;
        icon = Icons.receipt_long_rounded;
        headline = "${'Fare'.tr()} $amount";
        detail = model.orderLoaded(p)
            ? "Payment method unknown — confirm with the passenger".tr()
            : "Loading payment method…".tr();
        break;
      case CollectKind.companyPaid:
        colour = Colors.green.shade800;
        icon = Icons.business_center_rounded;
        headline = "Corporate — Company Paid".tr();
        detail = "Do not collect cash.".tr();
        break;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: colour,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          Icon(icon, color: Colors.white, size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(headline,
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.w800)),
                if (detail != null)
                  Text(detail,
                      style: const TextStyle(color: Colors.white, fontSize: 12)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// A pickup/drop-off line with a per-stop navigate action.
  Widget _point(BuildContext context, SharedTripViewModel model,
      SharedTripPassenger p,
      {required bool pickup}) {
    final lat = pickup ? p.pickupLatitude : p.dropoffLatitude;
    final lng = pickup ? p.pickupLongitude : p.dropoffLongitude;
    final icon = pickup ? Icons.my_location : Icons.location_on;
    final label = pickup ? "Pickup".tr() : "Drop-off".tr();
    final hasCoords = lat != null && lng != null;
    // ROUTE-BASED: prefer the passenger's designated stop name over raw coords.
    final stopName = pickup ? p.pickupStopName : p.dropoffStopName;
    final display = (stopName != null && stopName.isNotEmpty)
        ? stopName
        : (!hasCoords ? "-" : "${lat.toStringAsFixed(5)}, ${lng.toStringAsFixed(5)}");
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Icon(icon, size: 16, color: SharedUi.mutedText(context)),
          const SizedBox(width: 6),
          Text("$label: ", style: TextStyle(color: SharedUi.mutedText(context))),
          Expanded(
            child: Text(
              display,
              style: TextStyle(fontSize: 13, color: SharedUi.text(context)),
            ),
          ),
          if (hasCoords && !p.isDropped)
            IconButton(
              visualDensity: VisualDensity.compact,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
              icon: Icon(Icons.navigation_outlined,
                  size: 20, color: SharedUi.text(context)),
              onPressed: () => model.navigateTo(SharedStop(
                passengerId: p.id,
                type: pickup ? "pickup" : "dropoff",
                label: p.passengerName ?? "Passenger",
                lat: lat,
                lng: lng,
              )),
            ),
        ],
      ),
    );
  }

  Widget _statusChip(SharedTripPassenger p) {
    Color c;
    if (p.isPendingPooledOffer) {
      c = Colors.deepPurple;
    } else {
      switch (p.status) {
        case "onboard":
          c = Colors.blue;
          break;
        case "dropped":
          c = Colors.green;
          break;
        case "en_route":
        case "accepted":
          c = Colors.orange;
          break;
        default:
          c = Colors.grey;
      }
    }
    final label = _statusLabel(p);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: c.withOpacity(0.15),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(label.tr(),
          style: TextStyle(fontSize: 11, color: c, fontWeight: FontWeight.w600)),
    );
  }

  String _statusLabel(SharedTripPassenger p) {
    if (p.isPendingPooledOffer) return "New request";
    switch (p.status) {
      case "onboard":
        return "In transit";
      case "dropped":
        return "Dropped off";
      case "en_route":
        return "En route";
      case "accepted":
      case "offered":
        return "Awaiting pickup";
      default:
        return p.status;
    }
  }

  Widget _connecting(BuildContext context) {
    return ListView(
      children: [
        const SizedBox(height: 120),
        const Center(child: BusyIndicator()),
        const SizedBox(height: 16),
        Center(child: Text("Opening your shared trip…".tr())),
      ],
    );
  }

  Widget _empty(BuildContext context, SharedTripViewModel model) {
    return ListView(
      children: [
        const SizedBox(height: 120),
        const Icon(Icons.groups_rounded, size: 64, color: Colors.grey),
        const SizedBox(height: 12),
        Center(child: Text("No active shared trip".tr())),
        const SizedBox(height: 12),
        Center(
          child: TextButton.icon(
            onPressed: () => model.loadTrip(),
            icon: const Icon(Icons.refresh),
            label: Text("Refresh".tr()),
          ),
        ),
      ],
    );
  }

  Widget _error(BuildContext context, SharedTripViewModel model) {
    return ListView(
      children: [
        const SizedBox(height: 120),
        const Icon(Icons.wifi_off_rounded, size: 56, color: Colors.redAccent),
        const SizedBox(height: 12),
        Center(child: Text(model.lastError ?? "Something went wrong".tr())),
        const SizedBox(height: 12),
        Center(
          child: ElevatedButton.icon(
            onPressed: () => model.retry(),
            icon: const Icon(Icons.refresh),
            label: Text("Retry".tr()),
          ),
        ),
      ],
    );
  }
}

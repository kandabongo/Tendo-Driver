import 'package:flutter/material.dart';
import 'package:fuodz/models/driver_route.dart';
import 'package:fuodz/utils/ui_spacer.dart';
import 'package:fuodz/view_models/taxi/driver_routes.vm.dart';
import 'package:fuodz/widgets/base.page.dart';
import 'package:fuodz/widgets/buttons/custom_button.dart';
import 'package:localize_and_translate/localize_and_translate.dart';
import 'package:stacked/stacked.dart';
import 'package:velocity_x/velocity_x.dart';

/// ROUTE-BASED SHARED RIDES (driver) — the routes admin has assigned to this
/// driver, with stops, operating hours and assignment status. View-only: there
/// is no action to accept or activate an assignment (admin-controlled).
class MyRoutesPage extends StatelessWidget {
  const MyRoutesPage({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return ViewModelBuilder<DriverRoutesViewModel>.reactive(
      viewModelBuilder: () => DriverRoutesViewModel(context),
      onViewModelReady: (vm) => vm.initialise(),
      builder: (context, vm, child) {
        return BasePage(
          title: "My Routes".tr(),
          showAppBar: true,
          showLeadingAction: true,
          isLoading: vm.isBusy,
          body: RefreshIndicator(
            onRefresh: vm.loadRoutes,
            child: _body(vm),
          ),
        );
      },
    );
  }

  Widget _body(DriverRoutesViewModel vm) {
    if (vm.isUnavailable) {
      return _message(Icons.info_outline, "Shared Routes aren't available yet".tr(),
          "Route assignments will appear here once enabled.".tr());
    }
    if (vm.lastError != null && vm.routes.isEmpty) {
      return _message(Icons.wifi_off_rounded, "Couldn't load your routes".tr(), vm.lastError,
          onRetry: vm.retry);
    }
    if (vm.isEmpty) {
      return _message(Icons.alt_route_rounded, "No routes assigned to you yet".tr(),
          "An admin assigns you to routes you can serve.".tr());
    }
    return ListView.separated(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      itemCount: vm.routes.length,
      separatorBuilder: (_, __) => UiSpacer.verticalSpace(space: 12),
      itemBuilder: (_, i) => _routeCard(vm.routes[i]),
    );
  }

  Widget _routeCard(DriverRoute route) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.grey.withOpacity(0.06),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: route.name.text.semiBold.lg.make()),
              _statusChip(route),
            ],
          ),
          if ((route.originLabel ?? "").isNotEmpty || (route.destinationLabel ?? "").isNotEmpty) ...[
            UiSpacer.verticalSpace(space: 6),
            Row(children: [
              const Icon(Icons.trip_origin, size: 14),
              UiSpacer.horizontalSpace(space: 6),
              Expanded(
                child: ("${route.originLabel ?? ''}  →  ${route.destinationLabel ?? ''}")
                    .text
                    .gray700
                    .sm
                    .make(),
              ),
            ]),
          ],
          UiSpacer.verticalSpace(space: 10),
          // Stops (in corridor order)
          "Stops".tr().text.semiBold.sm.make(),
          UiSpacer.verticalSpace(space: 4),
          ...route.orderedStops.map((s) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Row(children: [
                  "${s.sequence + 1}".text.xs.gray500.make(),
                  UiSpacer.horizontalSpace(space: 8),
                  Expanded(child: s.name.text.sm.make()),
                  if (!s.isPickup) "no pickup".tr().text.xs.gray500.make().pOnly(right: 6),
                  if (!s.isDropoff) "no drop-off".tr().text.xs.gray500.make(),
                ]),
              )),
          UiSpacer.verticalSpace(space: 8),
          _operatingHours(route),
          UiSpacer.verticalSpace(space: 8),
          Row(children: [
            const Icon(Icons.verified_user, size: 14),
            UiSpacer.horizontalSpace(space: 6),
            (route.assignment.isActive ? "Assigned (active)".tr() : "Assignment inactive".tr())
                .text
                .sm
                .color(route.assignment.isActive ? Colors.green : Colors.grey)
                .make(),
          ]),
        ],
      ),
    );
  }

  Widget _operatingHours(DriverRoute route) {
    final oh = route.operatingHours;
    final has = oh is Map && oh.isNotEmpty;
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Icon(Icons.schedule, size: 14),
      UiSpacer.horizontalSpace(space: 6),
      Expanded(
        child: (has ? _formatHours(oh) : "Open 24/7".tr()).text.sm.gray700.make(),
      ),
    ]);
  }

  String _formatHours(Map oh) {
    return oh.entries.map((e) {
      final v = e.value is List
          ? (e.value as List)
              .map((w) => w is List && w.length >= 2 ? "${w[0]}–${w[1]}" : "$w")
              .join(", ")
          : "${e.value}";
      return "${e.key}: $v";
    }).join("   ");
  }

  Widget _statusChip(DriverRoute route) {
    final color = route.bookable
        ? Colors.green
        : (route.isComingSoon ? Colors.orange : Colors.grey);
    final label = route.bookable
        ? "Active".tr()
        : (route.isComingSoon ? "Coming soon".tr() : "Unavailable".tr());
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: color.withOpacity(0.15), borderRadius: BorderRadius.circular(20)),
      child: label.text.color(color).sm.make(),
    );
  }

  Widget _message(IconData icon, String title, String? subtitle, {VoidCallback? onRetry}) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        UiSpacer.verticalSpace(space: 80),
        Icon(icon, size: 56, color: Colors.grey),
        UiSpacer.verticalSpace(space: 12),
        title.text.center.lg.semiBold.makeCentered(),
        if (subtitle != null) ...[
          UiSpacer.verticalSpace(space: 6),
          subtitle.text.center.gray600.makeCentered().px16(),
        ],
        if (onRetry != null) ...[
          UiSpacer.verticalSpace(space: 16),
          CustomButton(title: "Retry".tr(), onPressed: onRetry).wh(140, 40).centered(),
        ],
      ],
    ).px16();
  }
}

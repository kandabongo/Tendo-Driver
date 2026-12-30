import 'package:fuodz/extensions/dynamic.dart';
import 'package:flutter/material.dart';
import 'package:fuodz/models/sendit_route.dart';
import 'package:localize_and_translate/localize_and_translate.dart';
import 'package:url_launcher/url_launcher_string.dart';
import 'package:velocity_x/velocity_x.dart';

/// SendIt multi-order: the courier's stops in the order the server worked out
/// (shortest route, every parcel picked up before it is delivered, customers
/// already on the route protected). Tapping a stop opens that parcel's own
/// order screen, where pickup, delivery and proof of delivery are done as before.
class SendItRouteCard extends StatelessWidget {
  const SendItRouteCard({required this.route, required this.onStopPressed, Key? key}) : super(key: key);

  final SendItRoute route;
  final void Function(SendItRouteStop stop) onStopPressed;

  @override
  Widget build(BuildContext context) {
    return VStack([
      HStack([
        Icon(Icons.alt_route, color: Colors.green.shade800),
        8.widthBox,
        "Your parcel route".tr().text.bold.lg.make().expand(),
        "%s/%s parcels".tr().fill([route.activeParcels, route.maxActive]).text.sm.medium.make(),
      ]),
      4.heightBox,
      "%s km · about %s min · follow the stops in order"
          .tr()
          .fill([route.totalKm.toStringAsFixed(1), route.totalMinutes])
          .text
          .sm
          .gray600
          .make(),
      8.heightBox,
      ...route.stops.map((s) => _stopTile(context, s)),
    ]).p12().box.color(Colors.white).border(color: Colors.green.shade200).roundedSM.make();
  }

  Widget _stopTile(BuildContext context, SendItRouteStop s) {
    final color = s.isPickup ? Colors.orange.shade700 : Colors.green.shade700;
    return HStack([
      "${s.position}".text.white.bold.make().p8().box.color(color).roundedFull.make(),
      10.widthBox,
      VStack([
        HStack([
          (s.isPickup ? "PICK UP" : "DELIVER").tr().text.xs.bold.color(color).make(),
          6.widthBox,
          "#${s.orderCode ?? s.orderId}".text.xs.gray600.make().expand(),
          "~%s min".tr().fill([s.etaMinutes]).text.xs.gray600.make(),
        ]),
        if ((s.customerName ?? "").isNotEmpty) "${s.customerName}".text.sm.medium.make(),
        "${s.address ?? ''}".text.sm.maxLines(2).ellipsis.make(),
      ]).expand(),
      IconButton(
        tooltip: "Navigate".tr(),
        icon: Icon(Icons.navigation_outlined, color: color),
        onPressed: () => launchUrlString(
          "https://www.google.com/maps/dir/?api=1&destination=${s.lat},${s.lng}&travelmode=driving",
          mode: LaunchMode.externalApplication,
        ),
      ),
    ]).py8().onInkTap(() => onStopPressed(s));
  }
}

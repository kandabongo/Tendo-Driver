import 'package:fuodz/extensions/dynamic.dart';
import 'package:flutter/material.dart';
import 'package:fuodz/models/new_order.dart';
import 'package:localize_and_translate/localize_and_translate.dart';
import 'package:velocity_x/velocity_x.dart';

/// SendIt multi-order: shown on a new-order offer when the parcel would be
/// added to the courier's current route (they are already carrying parcels).
class SendItAddToRouteBanner extends StatelessWidget {
  const SendItAddToRouteBanner({required this.order, Key? key}) : super(key: key);

  final NewOrder order;

  @override
  Widget build(BuildContext context) {
    final km = order.extraKm;
    final detail = [
      "You have %s parcel(s) on your route".tr().fill([order.activeParcels]),
      if (km != null) "+%s km".tr().fill([km.toStringAsFixed(1)]),
    ].join(" · ");
    return VStack([
      HStack([
        Icon(Icons.alt_route, color: Colors.green.shade800, size: 20),
        8.widthBox,
        "Add to your route".tr().text.bold.color(Colors.green.shade900).make().expand(),
      ]),
      4.heightBox,
      detail.text.sm.color(Colors.green.shade900).make(),
    ])
        .p12()
        .box
        .color(Colors.green.shade50)
        .border(color: Colors.green.shade300)
        .roundedSM
        .make()
        .pOnly(bottom: 10);
  }
}

import 'package:flutter/material.dart';
import 'package:fuodz/models/courier_status.dart';
import 'package:fuodz/requests/courier_vehicle.request.dart';
import 'package:fuodz/widgets/base.page.dart';
import 'package:localize_and_translate/localize_and_translate.dart';
import 'package:velocity_x/velocity_x.dart';

/// Shows the rider whether their courier application is pending, approved, rejected, suspended or revoked,
/// with the administrator's reason where one was recorded.
class CourierStatusPage extends StatefulWidget {
  const CourierStatusPage({Key? key}) : super(key: key);

  @override
  State<CourierStatusPage> createState() => _CourierStatusPageState();
}

class _CourierStatusPageState extends State<CourierStatusPage> {
  late Future<CourierStatus> _future;

  @override
  void initState() {
    super.initState();
    _future = CourierVehicleRequest().getStatus();
  }

  Future<void> _reload() async {
    setState(() => _future = CourierVehicleRequest().getStatus());
    await _future.catchError((_) => CourierStatus(hasVehicle: false, status: "", accountStatus: "", approvedToOperate: false));
  }

  static const Map<String, Color> _colors = {
    "approved": Color(0xFF16A34A),
    "pending": Color(0xFFFFC107),
    "rejected": Color(0xFFDC2626),
    "suspended": Color(0xFFF97316),
    "revoked": Color(0xFFDC2626),
  };

  static const Map<String, IconData> _icons = {
    "approved": Icons.verified,
    "pending": Icons.hourglass_top,
    "rejected": Icons.cancel,
    "suspended": Icons.pause_circle,
    "revoked": Icons.block,
  };

  String _title(String status) {
    switch (status) {
      case "approved":
        return "Approved".tr();
      case "pending":
        return "Pending review".tr();
      case "rejected":
        return "Rejected".tr();
      case "suspended":
        return "Suspended".tr();
      case "revoked":
        return "Approval revoked".tr();
      default:
        return status;
    }
  }

  String _explain(CourierStatus s) {
    switch (s.status) {
      case "approved":
        return "You are approved. Go online to receive SendIt parcel jobs your vehicle may carry.".tr();
      case "pending":
        return "Your application is being checked. You will be notified when it is decided.".tr();
      case "rejected":
        return "Your application was not approved. Contact Tendo support if you think this is a mistake.".tr();
      case "suspended":
        return "You will not receive or be able to accept new parcel jobs while suspended. Contact Tendo support.".tr();
      case "revoked":
        return "Your courier approval has been withdrawn. You will not receive or be able to accept parcel jobs. Contact Tendo support.".tr();
      default:
        return "";
    }
  }

  Widget _row(String label, String? value) {
    if (value == null || value.isEmpty) return const SizedBox.shrink();
    return HStack([
      SizedBox(width: 130, child: label.tr().text.gray600.make()),
      value.text.semiBold.make().expand(),
    ]).py4();
  }

  String _date(DateTime d) =>
      "${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year} ${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}";

  @override
  Widget build(BuildContext context) {
    return BasePage(
      showAppBar: true,
      showLeadingAction: true,
      title: "Courier Approval Status".tr(),
      body: RefreshIndicator(
        onRefresh: _reload,
        child: FutureBuilder<CourierStatus>(
          future: _future,
          builder: (context, snap) {
            if (snap.connectionState != ConnectionState.done) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snap.hasError) {
              return ListView(children: [
                VStack([
                  "Could not load your status".tr().text.semiBold.lg.make(),
                  "${snap.error}".text.gray600.make().py8(),
                  "Pull down to try again.".tr().text.sm.make(),
                ]).p20(),
              ]);
            }
            final s = snap.data!;
            if (!s.hasVehicle) {
              return ListView(children: [
                VStack([
                  "No courier vehicle registered".tr().text.semiBold.lg.make(),
                  "Your account was created without a courier vehicle category. Contact Tendo support to add a Motorbike, Bicycle or Car/van."
                      .tr()
                      .text
                      .gray600
                      .make()
                      .py8(),
                ]).p20(),
              ]);
            }
            final color = _colors[s.status] ?? Colors.grey;
            return ListView(
              padding: const EdgeInsets.all(20),
              children: [
                VStack([
                  HStack([
                    Icon(_icons[s.status] ?? Icons.info, color: color, size: 36),
                    12.widthBox,
                    VStack([
                      _title(s.status).text.xl2.bold.color(color).make(),
                      if (s.categoryLabel != null) "${s.categoryLabel}".tr().text.gray700.make(),
                    ]).expand(),
                  ]),
                  12.heightBox,
                  _explain(s).text.make(),
                  if (s.reason != null && s.status != "approved") ...[
                    16.heightBox,
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: color.withOpacity(0.08),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: color.withOpacity(0.4)),
                      ),
                      child: VStack([
                        "Reason from Tendo".tr().text.sm.semiBold.make(),
                        4.heightBox,
                        s.reason!.text.make(),
                      ]),
                    ),
                  ],
                  if (s.reviewedAt != null) ...[
                    12.heightBox,
                    "${s.status == 'approved' ? 'Approved on'.tr() : 'Updated on'.tr()} ${_date(s.reviewedAt!)}".text.sm.gray600.make(),
                  ],
                ]).p16().card.make(),
                20.heightBox,
                VStack([
                  "Vehicle".tr().text.semiBold.lg.make().pOnly(bottom: 8),
                  _row("Category", s.categoryLabel),
                  _row("Number plate", s.regNo),
                  _row("Make", s.make),
                  _row("Model", s.model),
                  _row("Color", s.color),
                  _row("Description", s.description),
                ]).p16().card.make(),
                20.heightBox,
                "Tendo support: info@rubicube.org · +260 767 421 599".text.sm.gray600.center.make(),
              ],
            );
          },
        ),
      ),
    );
  }
}

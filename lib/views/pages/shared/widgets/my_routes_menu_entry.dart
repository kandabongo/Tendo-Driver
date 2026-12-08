import 'package:flutter/material.dart';
import 'package:fuodz/extensions/context.dart';
import 'package:fuodz/requests/shared_trip.request.dart';
import 'package:fuodz/views/pages/shared/my_routes.page.dart';
import 'package:fuodz/widgets/menu_item.dart';
import 'package:localize_and_translate/localize_and_translate.dart';

/// ROUTE-BASED SHARED RIDES (driver) — a self-gating "My Routes" menu entry. It
/// asks the backend whether routes are enabled and renders NOTHING when they are
/// off (the default), so the existing driver menu is unchanged unless the feature
/// is switched on server-side.
class MyRoutesMenuEntry extends StatefulWidget {
  const MyRoutesMenuEntry({Key? key}) : super(key: key);

  @override
  State<MyRoutesMenuEntry> createState() => _MyRoutesMenuEntryState();
}

class _MyRoutesMenuEntryState extends State<MyRoutesMenuEntry> {
  bool _enabled = false;
  bool _checked = false;

  @override
  void initState() {
    super.initState();
    _check();
  }

  Future<void> _check() async {
    bool enabled = false;
    try {
      enabled = await SharedTripRequest().routesEnabled();
    } catch (_) {
      enabled = false;
    }
    if (mounted) {
      setState(() {
        _enabled = enabled;
        _checked = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_checked || !_enabled) {
      return const SizedBox.shrink();
    }
    return MenuItem(
      title: "My Routes".tr(),
      onPressed: () => context.push((_) => const MyRoutesPage()),
      topDivider: true,
    );
  }
}

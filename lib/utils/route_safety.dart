import 'package:flutter/widgets.dart';

/// Closes ONLY the route that owns [context] (a sheet, dialog or page), never
/// whatever happens to be on top of the navigator.
///
/// `Navigator.pop()` always pops the TOP route. When an offer sheet finished
/// after another route had been pushed above it (e.g. the Shared Trip page, or
/// a second offer sheet), a plain pop removed that other route instead — the
/// pilot symptom "driver accepts a Shared Ride but lands back on the online
/// home screen". If the owning route is on top it is popped normally (so the
/// [result] is delivered); otherwise it is removed in place, still completing
/// with [result]. SharedRideOfferAlert.onAccepted is an extra safeguard.
///
/// Returns true when the owning route was closed, false when it was already
/// gone (or the context is no longer mounted) — in which case nothing is popped.
bool closeOwnRoute(BuildContext context, [Object? result]) {
  if (!context.mounted) return false;
  final route = ModalRoute.of(context);
  if (route == null || !route.isActive) return false;
  final navigator = route.navigator ?? Navigator.maybeOf(context);
  if (navigator == null) return false;
  if (route.isCurrent) {
    navigator.pop(result);
  } else {
    // removeRoute completes the route's future with [result], so awaiting
    // callers (showModalBottomSheet) still resume.
    navigator.removeRoute(route, result);
  }
  return true;
}

import 'package:flutter/material.dart';
import 'package:fuodz/models/driver_route.dart';
import 'package:fuodz/requests/shared_trip.request.dart';
import 'package:fuodz/view_models/base.view_model.dart';

/// ROUTE-BASED SHARED RIDES (driver) — "My Routes" controller. Loads the routes
/// an admin has assigned to this driver (view-only). The backend is
/// authoritative for assignment, availability and status; this never creates or
/// activates an assignment. When routes are disabled server-side the list is
/// simply empty and the screen shows a "not available" state.
class DriverRoutesViewModel extends MyBaseViewModel {
  DriverRoutesViewModel(BuildContext context) {
    this.viewContext = context;
  }

  final SharedTripRequest request = SharedTripRequest();

  bool routesEnabled = true;
  List<DriverRoute> routes = [];
  String? lastError;

  void initialise() {
    loadRoutes();
  }

  Future<void> loadRoutes() async {
    lastError = null;
    setBusy(true);
    try {
      routesEnabled = await request.routesEnabled();
      routes = routesEnabled ? await request.assignedRoutes() : <DriverRoute>[];
    } catch (error) {
      lastError = "$error";
      setError(error);
    }
    setBusy(false);
    notifyListeners();
  }

  bool get isUnavailable => !routesEnabled;
  bool get isEmpty => routesEnabled && routes.isEmpty;

  void retry() => loadRoutes();
}

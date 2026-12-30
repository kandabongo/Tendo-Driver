import 'dart:async';

import 'package:flutter/material.dart';
import 'package:fuodz/constants/app_routes.dart';
import 'package:fuodz/models/order.dart';
import 'package:fuodz/requests/order.request.dart';
import 'package:fuodz/models/sendit_route.dart';
import 'package:fuodz/requests/sendit_route.request.dart';
import 'package:fuodz/services/location.service.dart';
import 'package:fuodz/services/app.service.dart';
import 'package:fuodz/view_models/base.view_model.dart';
import 'package:pull_to_refresh_flutter3/pull_to_refresh_flutter3.dart';
import 'package:url_launcher/url_launcher_string.dart';

class AssignedOrdersViewModel extends MyBaseViewModel {
  //
  OrderRequest orderRequest = OrderRequest();
  List<Order> orders = [];
  RefreshController refreshController = RefreshController();
  StreamSubscription? refreshOrderStream;
  StreamSubscription? addOrderToListStream;
  // SendIt multi-order: optimised route across the courier's active parcels.
  SendItRouteRequest senditRouteRequest = SendItRouteRequest();
  SendItRoute? senditRoute;
  Timer? senditRouteTimer;

  void initialise() async {
    //
    refreshOrderStream = AppService().refreshAssignedOrders.listen((refresh) {
      if (refresh) {
        fetchOrders();
      }
    });
    //add order to list of already shown assigned orders
    addOrderToListStream = AppService().addToAssignedOrders.listen((order) {
      orders.insert(0, order);
    });

    //
    await fetchOrders();
    // Recalculate as the courier moves (every 30 s while this tab is alive).
    senditRouteTimer = Timer.periodic(const Duration(seconds: 30), (_) => fetchSendItRoute());
  }

  /// Never blocks the orders list: on any error the route card is simply hidden.
  Future<void> fetchSendItRoute() async {
    try {
      final pos = LocationService().currentLocationData;
      senditRoute = await senditRouteRequest.getRoute(lat: pos?.latitude, lng: pos?.longitude);
    } catch (error) {
      senditRoute = null;
    }
    notifyListeners();
  }

  /// Open the parcel behind a route stop on its normal order screen.
  openStop(SendItRouteStop stop) async {
    final order = orders.where((o) => o.id == stop.orderId).firstOrNull;
    if (order != null) {
      return openOrderDetails(order);
    }
    try {
      setBusyForObject(stop, true);
      final fresh = await orderRequest.getOrderDetails(id: stop.orderId);
      setBusyForObject(stop, false);
      await openOrderDetails(fresh);
    } catch (error) {
      setBusyForObject(stop, false);
      setError(error);
    }
  }

  dispose() {
    super.dispose();

    refreshOrderStream?.cancel();
    addOrderToListStream?.cancel();
    senditRouteTimer?.cancel();
  }

  //
  fetchOrders() async {
    orders.clear();
    refreshController.refreshCompleted();
    setBusy(true);
    try {
      orders = await orderRequest.getOrders(page: null, type: "assigned");
      clearErrors();
      fetchSendItRoute();
    } catch (error) {
      print("Order Error ==> $error");
      setError(error);
    }

    setBusy(false);
  }

  //
  openPaymentPage(Order order) async {
    launchUrlString(order.paymentLink);
  }

  //
  openOrderDetails(Order order) async {
    final result = await Navigator.of(
      AppService().navigatorKey.currentContext!,
    ).pushNamed(AppRoutes.orderDetailsRoute, arguments: order);

    //
    if (result != null && (result is Order || result is bool)) {
      fetchOrders();
    }
  }
}

import 'package:flutter/material.dart';
import 'package:localize_and_translate/localize_and_translate.dart';
import 'package:fuodz/models/wallet.dart';
import 'package:fuodz/models/wallet_transaction.dart';
import 'package:fuodz/requests/wallet.request.dart';
import 'package:fuodz/view_models/base.view_model.dart';
import 'package:fuodz/widgets/bottomsheets/wallet_amount_entry.bottomsheet.dart';
import 'package:fuodz/widgets/bottomsheets/zynlepay_topup.bottomsheet.dart';
import 'package:pull_to_refresh_flutter3/pull_to_refresh_flutter3.dart';
import 'package:fuodz/extensions/context.dart';

class WalletViewModel extends MyBaseViewModel {
  //
  WalletViewModel(BuildContext context) {
    this.viewContext = context;
  }

  //
  WalletRequest walletRequest = WalletRequest();
  RefreshController refreshController = RefreshController();
  TextEditingController transferAmountTEC = TextEditingController();
  Wallet? wallet;
  List<WalletTransaction> walletTransactions = [];
  int queryPage = 1;

  //
  initialise() async {
    await getWalletBalance();
    await getWalletTransactions();
  }

  //
  getWalletBalance() async {
    setBusy(true);
    try {
      wallet = await walletRequest.walletBalance();
      clearErrors();
    } catch (error) {
      setError(error);
    }
    setBusy(false);
  }

  getWalletTransactions({bool initialLoading = true}) async {
    //
    if (initialLoading) {
      setBusyForObject(walletTransactions, true);
      refreshController.refreshCompleted();
      queryPage = 1;
    } else {
      queryPage = queryPage + 1;
    }

    try {
      //
      final mWalletTransactions = await walletRequest.walletTransactions(
        page: queryPage,
      );
      //
      if (initialLoading) {
        walletTransactions = mWalletTransactions;
      } else {
        walletTransactions.addAll(mWalletTransactions);
        refreshController.loadComplete();
      }
      clearErrors();
    } catch (error) {
      print("Wallet transactions error ==> $error");
      setErrorForObject(walletTransactions, error);
    }
    setBusyForObject(walletTransactions, false);
  }

  //
  showAmountEntry() {
    showModalBottomSheet(
      context: viewContext,
      isScrollControlled: true,
      builder: (context) {
        return WalletAmountEntryBottomSheet(
          onSubmit: (String amount) {
            viewContext.pop();
            initiateWalletTopUp(amount);
          },
        );
      },
    );
  }

  //
  initiateWalletTopUp(String amount) async {
    setBusy(true);

    try {
      final link = await walletRequest.walletTopup(amount);
      openWebpageLink(link);
      clearErrors();
    } catch (error) {
      setError(error);
    }
    setBusy(false);
  }

  //=== ZynlePay mobile-money top-up ===========================================

  // true while we are polling the authoritative backend status after initiation.
  bool zynlepayProcessing = false;
  String zynlepayStatusMessage = "";

  showZynlePayTopUp() {
    showModalBottomSheet(
      context: viewContext,
      isScrollControlled: true,
      builder: (context) {
        return ZynlePayTopUpBottomSheet(
          onSubmit: (String amount, String phone) {
            viewContext.pop();
            initiateZynlePayTopUp(amount, phone);
          },
        );
      },
    );
  }

  initiateZynlePayTopUp(String amount, String phone) async {
    setBusy(true);
    String? reference;
    try {
      final res = await walletRequest.zynlepayInitiate(
        amount: amount,
        senderId: phone,
      );
      reference = res["reference_no"]?.toString();
      clearErrors();
      setBusy(false);
      // Prompt the user to approve on their phone (USSD PIN).
      toastSuccessful(
        (res["message"]?.toString().isNotEmpty ?? false)
            ? res["message"].toString()
            : "Check your phone and enter your mobile money PIN to approve.".tr(),
      );
    } catch (error) {
      setBusy(false);
      setError(error);
      toastError("$error");
      return;
    }

    if (reference == null || reference.isEmpty) {
      toastError("Could not start the top-up. Please try again.".tr());
      return;
    }

    await _pollZynlePayStatus(reference);
  }

  // Polls the authoritative backend status. The displayed balance is refreshed
  // ONLY after the backend confirms a successful credit.
  Future<void> _pollZynlePayStatus(String reference) async {
    zynlepayProcessing = true;
    zynlepayStatusMessage =
        "Waiting for payment confirmation…".tr();
    notifyListeners();

    const int maxTries = 24; // ~2 minutes at 5s
    const Duration gap = Duration(seconds: 5);

    for (int i = 0; i < maxTries; i++) {
      await Future.delayed(gap);
      try {
        final st = await walletRequest.zynlepayStatus(reference);
        final status = (st["status"] ?? "").toString();

        if (status == "successful") {
          zynlepayProcessing = false;
          zynlepayStatusMessage = "";
          notifyListeners();
          // Backend-confirmed credit: now it is safe to refresh the balance.
          await getWalletBalance();
          await getWalletTransactions();
          toastSuccessful("Wallet topped up successfully.".tr());
          return;
        }

        if (status == "failed") {
          zynlepayProcessing = false;
          zynlepayStatusMessage = "";
          notifyListeners();
          toastError("The mobile money payment failed. No funds were taken.".tr());
          return;
        }
        // pending / review (unresolved / failed_unconfirmed): keep waiting.
      } catch (_) {
        // Transient error — keep polling.
      }
    }

    // Timed out while still unconfirmed. Never refresh the balance here.
    zynlepayProcessing = false;
    zynlepayStatusMessage = "";
    notifyListeners();
    toastSuccessful(
      "Your top-up is still processing. Your balance will update automatically once the payment is confirmed."
          .tr(),
    );
    // Refresh the ledger (shows the pending entry) but NOT the balance.
    await getWalletTransactions();
  }
}

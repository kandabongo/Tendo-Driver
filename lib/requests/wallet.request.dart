import 'package:fuodz/constants/api.dart';
import 'package:fuodz/models/api_response.dart';
import 'package:fuodz/models/wallet.dart';
import 'package:fuodz/models/wallet_transaction.dart';
import 'package:fuodz/services/http.service.dart';

class WalletRequest extends HttpService {
  //
  Future<Wallet> walletBalance() async {
    final apiResult = await get(Api.walletBalance);
    final apiResponse = ApiResponse.fromResponse(apiResult);
    if (apiResponse.allGood) {
      return Wallet.fromJson(apiResponse.body);
    }

    throw "${apiResponse.message}";
  }

  Future<String> walletTopup(String amount) async {
    final apiResult = await post(Api.walletTopUp, {"amount": amount});
    final apiResponse = ApiResponse.fromResponse(apiResult);
    if (apiResponse.allGood) {
      return apiResponse.body["link"];
    }

    throw "${apiResponse.message}";
  }

  // Initiate a ZynlePay mobile-money top-up. Returns the backend payload
  // ({reference_no, status, response_code, message}). Never trusts client amounts.
  Future<Map<String, dynamic>> zynlepayInitiate({
    required String amount,
    required String senderId,
  }) async {
    final apiResult = await post(Api.zynlepayInitiate, {
      "amount": amount,
      "sender_id": senderId,
    });
    final apiResponse = ApiResponse.fromResponse(apiResult);
    if (apiResponse.allGood) {
      return Map<String, dynamic>.from(apiResponse.body);
    }
    throw "${apiResponse.message}";
  }

  // Poll the authoritative backend status for a ZynlePay reference.
  // Returns {status, review_reason, amount, settled_at}.
  Future<Map<String, dynamic>> zynlepayStatus(String reference) async {
    final apiResult = await get("${Api.zynlepayStatus}/$reference");
    final apiResponse = ApiResponse.fromResponse(apiResult);
    if (apiResponse.allGood) {
      return Map<String, dynamic>.from(apiResponse.body);
    }
    throw "${apiResponse.message}";
  }

  Future<List<WalletTransaction>> walletTransactions({int page = 1}) async {
    final apiResult = await get(
      Api.walletTransactions,
      queryParameters: {"page": page},
    );

    final apiResponse = ApiResponse.fromResponse(apiResult);
    if (apiResponse.allGood) {
      return (apiResponse.body["data"] as List)
          .map((e) => WalletTransaction.fromJson(e))
          .toList();
    }

    throw "${apiResponse.message}";
  }

  Future<ApiResponse> transferBalanceRequest({
    required String amount,
    required int userId,
  }) async {
    final apiResult = await post(Api.transferWalletBalance, {
      "user_id": userId,
      "amount": amount,
    });
    return ApiResponse.fromResponse(apiResult);
  }

  Future<ApiResponse> payRemittanceBalance(double amount) async {
    final apiResult = await post(Api.driverRemittancePay, {"amount": amount});
    final apiResponse = ApiResponse.fromResponse(apiResult);
    if (apiResponse.allGood) {
      return apiResponse;
    }

    throw "${apiResponse.message}";
  }
}

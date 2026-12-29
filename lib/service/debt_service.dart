import "dart:io";

import "package:dio/dio.dart";
import "package:dongtam/data/models/common/uploaded_image_result.dart";
import "package:dongtam/data/models/customer/customer_credit_request_model.dart";
import "package:dongtam/data/models/customer/customer_surplus_model.dart";
import "package:dongtam/data/models/warehouse/debt_deduction_request_model.dart";
import "package:dongtam/data/models/warehouse/payment/customer_debt_summary_model.dart";
import "package:dongtam/data/models/warehouse/payment/payment_allocation_model.dart";
import "package:dongtam/utils/handleError/dio_client.dart";
import "package:dongtam/utils/helper/helper_model.dart";
import "package:dongtam/utils/helper/helper_service.dart";
import "package:dongtam/utils/logger/app_logger.dart";
import "package:dongtam/utils/storage/secure_storage_service.dart";
import "package:intl/intl.dart";

class DebtService {
  final Dio dioService = DioClient().dio;

  //===============================CLOSING DEBT====================================
  Future<CustomerDebtSummaryModel> getCustomerDebtSummary({
    required int page,
    required int pageSize,
    required DateTime targetDate,
    String? customerId,
    String? userId,
    String? search,
  }) async {
    final raw = await HelperService().fetchPaginatedData<CustomerDebtItemModel>(
      endpoint: "debts/closing-debt",
      queryParameters: {
        "page": page,
        "pageSize": pageSize,
        "targetDate": DateFormat("yyyy-MM-dd").format(targetDate),
        if (customerId != null) "customerId": customerId,
        if (userId != null) "userId": userId,
        if (search != null) "search": search,
      },
      fromJson: (json) => CustomerDebtItemModel.fromJson(json),
      dataKey: "debts",
    );

    final grandTotal =
        raw["grandTotal"] is Map
            ? CustomerDebtItemModel.fromJson(Map<String, dynamic>.from(raw["grandTotal"] as Map))
            : null;
    final parsedCurrentPage = toInt(raw["currentPage"]);
    final parsedTotalPages = toInt(raw["totalPages"]);

    return CustomerDebtSummaryModel(
      data: raw["debts"] as List<CustomerDebtItemModel>,
      grandTotal: grandTotal,
      totalCustomers: toInt(raw["totalCustomers"]),
      currentPage: parsedCurrentPage > 0 ? parsedCurrentPage : 1,
      totalPages: parsedTotalPages > 0 ? parsedTotalPages : 1,
    );
  }

  Future<bool> handleClosingDebt({
    required DateTime targetDate,
    required bool isAuto,
    String? customerId,
  }) async {
    return await HelperService().addItem(
      endpoint: "debts/closing-debt",
      body: {
        "customerId": customerId,
        "targetDate": DateFormat("yyyy-MM-dd").format(targetDate),
        "isAuto": isAuto,
      },
    );
  }

  // Export debt customer
  Future<File?> exportDebtCustomer({required DateTime targetDate}) async {
    try {
      final token = await SecureStorageService().getToken();

      final response = await dioService.post(
        "/api/debts/closing-debt/export",
        queryParameters: {"targetDate": DateFormat("yyyy-MM-dd").format(targetDate)},
        options: Options(
          headers: {"Authorization": "Bearer $token", "Content-Type": "application/json"},
          responseType: ResponseType.bytes,
        ),
      );

      if (response.statusCode == 200) {
        return await HelperService().saveExcelFile(
          bytes: response.data as List<int>,
          fileNamePrefix: "debt_customer_",
          dateTime: targetDate,
        );
      } else {
        AppLogger.w("Export failed with statusCode: ${response.statusCode}");
        return null;
      }
    } catch (e, s) {
      AppLogger.e("Failed to export debt customer", error: e, stackTrace: s);
      return null;
    }
  }

  //=================================PAYMENT=======================================

  Future<bool> paymentDebtByCustomerId({
    required String customerId,
    double? amount,
    required List<String> outboundSlipCodes,
    String paymentMethod = "MANUAL",
  }) async {
    return await HelperService().addItem(
      endpoint: "debts/payment",
      body: {
        "customerId": customerId,
        if (amount != null) "amount": amount,
        "outboundSlipCodes": outboundSlipCodes,
        "paymentMethod": paymentMethod,
      },
    );
  }

  Future<bool> importAmountPayment(String filePath) async {
    return await HelperService().importFile(endpoint: "debts/payment/import", filePath: filePath);
  }

  Future<bool> writeOffDebt({required String outboundSlipCode}) async {
    return await HelperService().updateItem(
      endpoint: "debts/payment",
      queryParameters: {"outboundSlipCode": outboundSlipCode},
    );
  }

  // =================================DEBT DEDUCTION & DEPOSIT=======================================
  Future<Map<String, dynamic>> getDebtDeductionRequests({
    required int page,
    required int pageSize,
    required List<String> status,
    String? requestType,
    String? field,
    String? keyword,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    return HelperService().fetchPaginatedData<DebtDeductionRequestModel>(
      endpoint: "debts/deduction-requests",
      queryParameters: {
        "page": page,
        "pageSize": pageSize,
        "status": status,
        if (requestType != null && requestType.isNotEmpty) "requestType": requestType,
        if (field != null && field.isNotEmpty) "field": field,
        if (keyword != null && keyword.trim().isNotEmpty) "keyword": keyword.trim(),
        if (startDate != null) "startDate": DateFormat("yyyy-MM-dd").format(startDate),
        if (endDate != null) "endDate": DateFormat("yyyy-MM-dd").format(endDate),
      },
      fromJson: (json) => DebtDeductionRequestModel.fromJson(json),
      dataKey: "debtDeductions",
    );
  }

  Future<bool> createDebtDeduction({
    required String customerId,
    required double amountRequested,
    required String paymentMethod,
    String requestType = "DEBT_DEDUCTION",
    String? orderGroupCode,
    String? note,
  }) async {
    return await HelperService().addItem(
      endpoint: "debts/deduction-requests",
      body: {
        "customerId": customerId,
        "amountRequested": amountRequested,
        "paymentMethod": paymentMethod,
        "requestType": requestType,
        if (orderGroupCode != null && orderGroupCode.isNotEmpty) "orderGroupCode": orderGroupCode,
        if (note != null && note.isNotEmpty) "note": note,
      },
    );
  }

  Future<bool> updateDebtDeduction({
    required int requestId,
    required double amountRequested,
    required String paymentMethod,
    String? note,
  }) async {
    return await HelperService().updateItem(
      endpoint: "debts/deduction-requests",
      queryParameters: {"requestId": requestId},
      body: {
        "amountRequested": amountRequested,
        "paymentMethod": paymentMethod,
        if (note != null) "note": note,
      },
    );
  }

  Future<bool> deleteDebtDeduction({required int requestId}) async {
    return await HelperService().deleteItem(
      endpoint: "debts/deduction-requests",
      queryParameters: {"requestId": requestId},
    );
  }

  Future<bool> cancelOrderDepositRequest({required int requestId, String? reason}) async {
    return await HelperService().updateItem(
      endpoint: "debts/deduction-requests/cancel",
      queryParameters: {"requestId": requestId},
      body: {if (reason != null && reason.isNotEmpty) "reason": reason},
    );
  }

  Future<bool> requestOrVerifyUrgentOtp({required int requestId, int? otp}) async {
    return await HelperService().addItem(
      endpoint: "debts/deduction-requests/otp",
      queryParameters: {"requestId": requestId, if (otp != null) "otp": otp},
    );
  }

  Future<bool> updateDebtDeductionStatus({
    required int requestId,
    required String status,
    String? rejectReason,
  }) async {
    return await HelperService().updateItem(
      endpoint: "debts/deduction-requests/status",
      queryParameters: {"requestId": requestId},
      body: {"status": status, if (rejectReason != null) "rejectReason": rejectReason},
    );
  }

  // =================================SURPLUS=======================================
  Future<List<CustomerSurplusModel>> getCustomerSurpluses({
    String? customerId,
    String? status,
    String? sourceType,
  }) async {
    return HelperService().fetchingData<CustomerSurplusModel>(
      endpoint: "debts/surpluses",
      queryParameters: {
        if (customerId != null && customerId.trim().isNotEmpty) "customerId": customerId.trim(),
        if (status != null && status.isNotEmpty) "status": status,
        if (sourceType != null && sourceType.isNotEmpty) "sourceType": sourceType,
      },
      fromJson: (json) => CustomerSurplusModel.fromJson(json),
    );
  }

  Future<CustomerAvailableSurplusSummary?> getAvailableSurplusForDeposit({
    required String customerId,
    int? excludeRequestId,
  }) async {
    return HelperService().fetchSingleData<CustomerAvailableSurplusSummary>(
      endpoint: "debts/surpluses/deposit-available",
      queryParameters: {
        "customerId": customerId.trim(),
        if (excludeRequestId != null) "excludeRequestId": excludeRequestId,
      },
      parser: (json) => CustomerAvailableSurplusSummary.fromJson(json as Map<String, dynamic>),
    );
  }

  // =================================CUSTOMER CREDIT REQUESTS=======================================
  Future<Map<String, dynamic>> getCustomerCreditRequests({
    required int page,
    required int pageSize,
    List<String>? status,
    String? customerId,
    String? userId,
  }) async {
    return HelperService().fetchPaginatedData<CustomerCreditRequestModel>(
      endpoint: "debts/credit-requests",
      queryParameters: {
        "page": page,
        "pageSize": pageSize,
        if (status != null && status.isNotEmpty) "status": status,
        if (customerId != null && customerId.isNotEmpty) "customerId": customerId,
        if (userId != null && userId.isNotEmpty) "userId": userId,
      },
      fromJson: (json) => CustomerCreditRequestModel.fromJson(json),
      dataKey: "creditRequests",
    );
  }

  Future<bool> createCreditRequest({
    required String customerId,
    required double debtLimit,
    required String paymentType,
    List<int>? closingDays,
    required int paymentTermDays,
    required String reason,
    List<UploadedImageResult>? images,
  }) async {
    return await HelperService().addItem(
      endpoint: "debts/credit-requests",
      body: {
        "customerId": customerId,
        "debtLimit": debtLimit,
        "paymentType": paymentType,
        "closingDays": closingDays ?? [],
        "paymentTermDays": paymentTermDays,
        "reason": reason,
        if (images != null && images.isNotEmpty)
          "images": images.map((e) => e.toJson()).toList(),
      },
    );
  }

  Future<bool> updateCreditRequest({
    required int requestId,
    double? debtLimit,
    String? paymentType,
    List<int>? closingDays,
    int? paymentTermDays,
    String? reason,
    List<UploadedImageResult>? images,
    List<int>? deleteImageIds,
  }) async {
    return await HelperService().updateItem(
      endpoint: "debts/credit-requests",
      queryParameters: {"requestId": requestId},
      body: {
        if (debtLimit != null) "debtLimit": debtLimit,
        if (paymentType != null) "paymentType": paymentType,
        if (closingDays != null) "closingDays": closingDays,
        if (paymentTermDays != null) "paymentTermDays": paymentTermDays,
        if (reason != null) "reason": reason,
        if (images != null && images.isNotEmpty)
          "images": images.map((e) => e.toJson()).toList(),
        if (deleteImageIds != null && deleteImageIds.isNotEmpty) "deleteImageIds": deleteImageIds,
      },
    );
  }

  Future<bool> deleteCreditRequest({required int requestId}) async {
    return await HelperService().deleteItem(
      endpoint: "debts/credit-requests",
      queryParameters: {"requestId": requestId},
    );
  }

  Future<bool> updateCreditRequestStatus({
    required int requestId,
    required String status,
    String? rejectReason,
  }) async {
    return await HelperService().updateItem(
      endpoint: "debts/credit-requests/status",
      queryParameters: {"requestId": requestId},
      body: {"status": status, if (rejectReason != null) "rejectReason": rejectReason},
    );
  }

  // Export debt customer
  Future<File?> exportExcelReportDebt({
    required DateTime fromDate,
    required DateTime toDate,
  }) async {
    try {
      final token = await SecureStorageService().getToken();

      final response = await dioService.post(
        "/api/debts/deduction-requests/export",
        queryParameters: {
          "fromDate": DateFormat("yyyy-MM-dd").format(fromDate),
          "toDate": DateFormat("yyyy-MM-dd").format(toDate),
        },
        options: Options(
          headers: {"Authorization": "Bearer $token", "Content-Type": "application/json"},
          responseType: ResponseType.bytes,
        ),
      );

      if (response.statusCode == 200) {
        return await HelperService().saveExcelFile(
          bytes: response.data as List<int>,
          fileNamePrefix: "debt_deduction_report",
        );
      } else {
        AppLogger.w("Export failed with statusCode: ${response.statusCode}");
        return null;
      }
    } catch (e, s) {
      AppLogger.e("Failed to export debt customer", error: e, stackTrace: s);
      return null;
    }
  }

  // Lấy chi tiết lịch sử cấn trừ của 1 PXK
  Future<List<PaymentAllocationModel>> getPaymentAllocationHistory({
    required int outboundId,
  }) async {
    return await HelperService().fetchingData<PaymentAllocationModel>(
      endpoint: "debts/allocations/outbound",
      queryParameters: {"outboundId": outboundId},
      fromJson: (json) => PaymentAllocationModel.fromJson(json),
    );
  }

  // Hoàn toàn bộ thanh toán của 1 PXK về tiền dư khách hàng (Admin / Kế toán trưởng)
  Future<bool> reverseOutboundPayments({
    required int outboundId,
    required String reason,
  }) async {
    return await HelperService().addItem(
      endpoint: "debts/allocations/reverse",
      body: {"outboundId": outboundId, "reason": reason.trim()},
    );
  }

  // Xuất Excel lịch sử cấn trừ công nợ
  Future<File?> exportExcelPaymentAllocations({
    required DateTime fromDate,
    required DateTime toDate,
  }) async {
    try {
      final token = await SecureStorageService().getToken();

      final response = await dioService.post(
        "/api/debts/allocations/export",
        data: {
          "fromDate": DateFormat("yyyy-MM-dd").format(fromDate),
          "toDate": DateFormat("yyyy-MM-dd").format(toDate),
        },
        options: Options(
          headers: {"Authorization": "Bearer $token", "Content-Type": "application/json"},
          responseType: ResponseType.bytes,
        ),
      );

      if (response.statusCode == 200) {
        return await HelperService().saveExcelFile(
          bytes: response.data as List<int>,
          fileNamePrefix: "history_payment_allocation",
        );
      }
      return null;
    } catch (e, s) {
      AppLogger.e("Lỗi xuất excel lịch sử cấn trừ công nợ", error: e, stackTrace: s);
      return null;
    }
  }
}

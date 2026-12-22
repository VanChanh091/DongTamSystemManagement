import "package:dongtam/data/models/customer/customer_model.dart";
import "package:dongtam/utils/helper/helper_model.dart";

class CustomerSurplusRequestInfo {
  final int requestId;
  final String requestType;
  final double amountRequested;
  final String requestedBy;
  final String? approvedBy;

  CustomerSurplusRequestInfo({
    required this.requestId,
    required this.requestType,
    required this.amountRequested,
    required this.requestedBy,
    this.approvedBy,
  });

  factory CustomerSurplusRequestInfo.fromJson(Map<String, dynamic> json) {
    return CustomerSurplusRequestInfo(
      requestId: toInt(json["requestId"]),
      requestType: json["requestType"] ?? "",
      amountRequested: toDouble(json["amountRequested"]),
      requestedBy: json["requestedBy"] ?? "",
      approvedBy: json["approvedBy"],
    );
  }
}

class CustomerSurplusModel {
  final int surplusId;
  final String customerId;
  final String sourceType;
  final int? requestId;
  final String? orderGroupCode;
  final String paymentMethod;
  final double initialAmount;
  final double usedAmount;
  final double remainingAmount;
  final String status;
  final String? note;
  final DateTime? createdAt;
  final CustomerModel? customer;
  final CustomerSurplusRequestInfo? request;

  CustomerSurplusModel({
    required this.surplusId,
    required this.customerId,
    required this.sourceType,
    this.requestId,
    this.orderGroupCode,
    required this.paymentMethod,
    required this.initialAmount,
    required this.usedAmount,
    required this.remainingAmount,
    required this.status,
    this.note,
    this.createdAt,
    this.customer,
    this.request,
  });

  factory CustomerSurplusModel.fromJson(Map<String, dynamic> json) {
    return CustomerSurplusModel(
      surplusId: toInt(json["surplusId"]),
      customerId: json["customerId"] ?? "",
      sourceType: json["sourceType"] ?? "",
      requestId: json["requestId"] != null ? toInt(json["requestId"]) : null,
      orderGroupCode: json["orderGroupCode"],
      paymentMethod: json["paymentMethod"] ?? "MANUAL",
      initialAmount: toDouble(json["initialAmount"]),
      usedAmount: toDouble(json["usedAmount"]),
      remainingAmount: toDouble(json["remainingAmount"]),
      status: json["status"] ?? "available",
      note: json["note"],
      createdAt: json["createdAt"] != null ? DateTime.tryParse(json["createdAt"].toString()) : null,
      customer: json["Customer"] != null ? CustomerModel.fromJson(json["Customer"]) : null,
      request:
          json["request"] != null
              ? CustomerSurplusRequestInfo.fromJson(json["request"] as Map<String, dynamic>)
              : null,
    );
  }
}

class CustomerAvailableSurplusSummary {
  final String customerId;
  final double totalSurplusBalance;
  final double lockedDepositBalance;
  final double freeSurplusBalance;
  final double pendingSurplusDeposit;
  final double usableSurplusForDeposit;

  CustomerAvailableSurplusSummary({
    required this.customerId,
    required this.totalSurplusBalance,
    required this.lockedDepositBalance,
    required this.freeSurplusBalance,
    required this.pendingSurplusDeposit,
    required this.usableSurplusForDeposit,
  });

  factory CustomerAvailableSurplusSummary.fromJson(Map<String, dynamic> json) {
    return CustomerAvailableSurplusSummary(
      customerId: json["customerId"]?.toString() ?? "",
      totalSurplusBalance: toDouble(json["totalSurplusBalance"]),
      lockedDepositBalance: toDouble(json["lockedDepositBalance"]),
      freeSurplusBalance: toDouble(json["freeSurplusBalance"]),
      pendingSurplusDeposit: toDouble(json["pendingSurplusDeposit"]),
      usableSurplusForDeposit: toDouble(json["usableSurplusForDeposit"]),
    );
  }
}

import "package:dongtam/data/models/customer/customer_model.dart";
import "package:dongtam/data/models/user/user_user_model.dart";
import "package:dongtam/utils/helper/helper_model.dart";

class DebtDeductionRequestModel {
  final int requestId;
  final String requestType;
  final double amountRequested;
  final String paymentMethod;
  final String requestedBy;
  final String? approvedBy;
  final String? rejectReason;
  final String? note;
  final bool isUrgent;
  final String status;
  final DateTime? createdAt;
  final double currentDebt;
  final double surplusBalance;
  final String? orderGroupCode;
  final double? groupTotalPriceVAT;
  final int? itemCount;
  final double? minDepositRate;

  //FK
  final String customerId;
  final CustomerModel? Customer;

  final int userId;
  final UserUserModel? User;

  DebtDeductionRequestModel({
    required this.requestId,
    this.requestType = "DEBT_DEDUCTION",
    required this.amountRequested,
    required this.paymentMethod,
    required this.requestedBy,
    this.approvedBy,
    this.rejectReason,
    this.note,
    required this.isUrgent,
    required this.status,
    this.createdAt,
    this.currentDebt = 0,
    this.surplusBalance = 0,
    this.orderGroupCode,
    this.groupTotalPriceVAT,
    this.itemCount,
    this.minDepositRate,

    //FK
    required this.customerId,
    required this.Customer,
    required this.userId,
    required this.User,
  });

  factory DebtDeductionRequestModel.fromJson(Map<String, dynamic> json) {
    return DebtDeductionRequestModel(
      requestId: toInt(json["requestId"]),
      requestType: json["requestType"] ?? "DEBT_DEDUCTION",
      amountRequested: toDouble(json["amountRequested"]),
      paymentMethod: json["paymentMethod"] ?? "",
      requestedBy: json["requestedBy"] ?? "",
      approvedBy: json["approvedBy"] ?? "",
      rejectReason: json["rejectReason"] ?? "",
      note: json["note"],
      isUrgent: json["isUrgent"] ?? false,
      status: json["status"] ?? "",
      createdAt: json["createdAt"] != null ? DateTime.tryParse(json["createdAt"].toString()) : null,
      currentDebt: toDouble(json["currentDebt"]),
      surplusBalance: toDouble(json["surplusBalance"]),
      orderGroupCode: json["orderGroupCode"] ?? json["orderId"],
      groupTotalPriceVAT:
          json["groupTotalPriceVAT"] != null ? toDouble(json["groupTotalPriceVAT"]) : null,
      itemCount: json["itemCount"] != null ? toInt(json["itemCount"]) : null,
      minDepositRate: json["minDepositRate"] != null ? toDouble(json["minDepositRate"]) : null,

      //FK
      customerId: json["customerId"] ?? "",
      Customer: json["Customer"] != null ? CustomerModel.fromJson(json["Customer"]) : null,
      userId: toInt(json["userId"]),
      User: json["User"] != null ? UserUserModel.fromJson(json["User"]) : null,
    );
  }
}

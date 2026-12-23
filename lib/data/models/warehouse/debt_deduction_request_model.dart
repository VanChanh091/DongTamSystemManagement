import "package:dongtam/data/models/customer/customer_model.dart";
import "package:dongtam/data/models/user/user_user_model.dart";
import "package:dongtam/utils/helper/helper_model.dart";

class DebtDeductionRequestModel {
  static const String statusPending = "pending";
  static const String statusApproved = "approved";
  static const String statusRejected = "rejected";
  static const String statusCancelled = "cancelled";

  static const List<String> statusValues = [
    statusPending,
    statusApproved,
    statusRejected,
    statusCancelled,
  ];

  static const String typeDebtDeduction = "DEBT_DEDUCTION";
  static const String typeOrderDeposit = "ORDER_DEPOSIT";

  static const String methodCash = "cash";
  static const String methodBankTransfer = "bank_transfer";
  static const String methodSurplus = "surplus";

  static String statusLabel(String status) {
    switch (status) {
      case statusPending:
        return "Chờ duyệt";
      case statusApproved:
        return "Đã duyệt";
      case statusRejected:
        return "Bị từ chối";
      case statusCancelled:
        return "Đã hủy";
      default:
        return status;
    }
  }

  static String requestTypeLabel(String requestType) {
    switch (requestType) {
      case typeOrderDeposit:
        return "Cọc đơn hàng";
      case typeDebtDeduction:
        return "Cấn trừ nợ";
      default:
        return requestType;
    }
  }

  static String paymentMethodLabel(String method) {
    switch (method) {
      case methodCash:
        return "Tiền mặt";
      case methodBankTransfer:
        return "Chuyển khoản";
      case methodSurplus:
        return "Trừ từ tiền dư";
      default:
        return method;
    }
  }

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

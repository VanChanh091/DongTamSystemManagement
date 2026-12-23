import "package:dongtam/data/models/customer/customer_model.dart";
import "package:dongtam/utils/helper/helper_model.dart";

class CustomerPaymentModel {
  static const String paymentDaily = "daily";
  static const String paymentWeekly = "weekly";
  static const String paymentMonthly = "monthly";
  static const String paymentCustomDays = "custom_days";

  static const List<String> paymentTypeValues = [
    paymentDaily,
    paymentWeekly,
    paymentMonthly,
    paymentCustomDays,
  ];

  static String paymentTypeLabel(String type) {
    switch (type) {
      case paymentDaily:
        return "Theo ngày";
      case paymentWeekly:
        return "Theo tuần";
      case paymentMonthly:
        return "Theo tháng";
      case paymentCustomDays:
        return "Tùy chỉnh";
      default:
        return type;
    }
  }

  final int cusPaymentId;
  final double? debtCurrent;
  final double pendingOutboundDebt;
  final double? debtLimit;
  final String? paymentType;
  final List<int>? closingDays;
  final int paymentTermDays;
  final bool hasCredit;
  final double surplusBalance;
  final bool isAllowedToSell;
  final String? reason;

  //FK
  final String customerId;
  final CustomerModel? customer;

  CustomerPaymentModel({
    required this.cusPaymentId,
    this.debtCurrent,
    this.pendingOutboundDebt = 0,
    this.debtLimit,
    this.paymentType,
    this.closingDays,
    required this.paymentTermDays,
    this.hasCredit = false,
    this.surplusBalance = 0,
    this.isAllowedToSell = true,
    this.reason,

    //FK
    required this.customerId,
    this.customer,
  });

  factory CustomerPaymentModel.fromJson(Map<String, dynamic> json) {
    return CustomerPaymentModel(
      cusPaymentId: json["cusPaymentId"] ?? 0,
      debtCurrent: toDouble(json["debtCurrent"]),
      pendingOutboundDebt: toDouble(json["pendingOutboundDebt"]),
      debtLimit: toDouble(json["debtLimit"]),
      paymentType: json["paymentType"] ?? "",
      closingDays: json["closingDays"] != null ? List<int>.from(json["closingDays"]) : null,
      paymentTermDays: json["paymentTermDays"] ?? 0,
      hasCredit: json["hasCredit"] ?? false,
      surplusBalance: toDouble(json["surplusBalance"]),
      isAllowedToSell: json["isAllowedToSell"] ?? true,
      reason: json["reason"],
      customerId: json["customerId"] ?? "",
      customer: json["Customer"] != null ? CustomerModel.fromJson(json["Customer"]) : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      "paymentType": paymentType,
      "debtLimit": debtLimit,
      "closingDays": closingDays,
      "paymentTermDays": paymentTermDays,
      "hasCredit": hasCredit,
      "isAllowedToSell": isAllowedToSell,
      "reason": reason,
    };
  }
}

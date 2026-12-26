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

  static const Map<String, String> paymentTypeMap = {
    paymentDaily: "Theo ngày",
    paymentWeekly: "Theo tuần",
    paymentMonthly: "Theo tháng",
    paymentCustomDays: "Tùy chỉnh",
  };

  static List<String> get paymentTypeLabels => paymentTypeMap.values.toList();

  static String paymentTypeLabel(String type) {
    return paymentTypeMap[type] ?? type;
  }

  static String paymentTypeCodeFromLabel(String label) {
    return paymentTypeMap.entries
        .firstWhere(
          (e) => e.value == label,
          orElse: () => const MapEntry(paymentDaily, "Theo ngày"),
        )
        .key;
  }

  static const Map<int, String> closingDayWeekMap = {
    1: "Thứ 2",
    2: "Thứ 3",
    3: "Thứ 4",
    4: "Thứ 5",
    5: "Thứ 6",
    6: "Thứ 7",
    0: "Chủ nhật",
  };

  static const Map<int, String> closingDayWeekShortMap = {
    0: "CN",
    1: "T2",
    2: "T3",
    3: "T4",
    4: "T5",
    5: "T6",
    6: "T7",
  };

  static List<String> get closingDayWeekLabels => closingDayWeekMap.values.toList();

  static String closingDayWeekLabel(int day, {bool short = false}) {
    final map = short ? closingDayWeekShortMap : closingDayWeekMap;
    return map[day] ?? (short ? "$day" : "Thứ $day");
  }

  static int closingDayWeekCodeFromLabel(String label) {
    return closingDayWeekMap.entries
        .firstWhere(
          (e) => e.value == label,
          orElse: () => const MapEntry(1, "Thứ 2"),
        )
        .key;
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

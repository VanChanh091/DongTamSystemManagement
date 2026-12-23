import "package:dongtam/data/models/customer/customer_model.dart";
import "package:dongtam/data/models/user/user_user_model.dart";
import "package:dongtam/utils/helper/helper_model.dart";

class CustomerCreditImageModel {
  final int imageId;
  final String imageUrl;
  final String publicId;

  CustomerCreditImageModel({
    required this.imageId,
    required this.imageUrl,
    required this.publicId,
  });

  factory CustomerCreditImageModel.fromJson(Map<String, dynamic> json) {
    return CustomerCreditImageModel(
      imageId: toInt(json["imageId"]),
      imageUrl: json["imageUrl"]?.toString() ?? "",
      publicId: json["publicId"]?.toString() ?? "",
    );
  }
}

class CustomerCreditRequestModel {
  static const String statusPending = "pending";
  static const String statusPendingAdmin = "pending_admin";
  static const String statusApproved = "approved";
  static const String statusRejected = "rejected";

  static const List<String> statusValues = [
    statusPending,
    statusPendingAdmin,
    statusApproved,
    statusRejected,
  ];

  static String statusLabel(String status) {
    switch (status) {
      case statusPending:
        return "Chờ duyệt";
      case statusPendingAdmin:
        return "Chờ Admin duyệt";
      case statusApproved:
        return "Đã duyệt";
      case statusRejected:
        return "Bị từ chối";
      default:
        return status;
    }
  }

  final int requestId;
  final String customerId;
  final int userId;
  final String requestedBy;

  final double oldDebtLimit;
  final String oldPaymentType;
  final List<int> oldClosingDays;
  final int oldPaymentTermDays;
  final bool oldHasCredit;

  final double proposedDebtLimit;
  final String proposedPaymentType;
  final List<int> proposedClosingDays;
  final int proposedPaymentTermDays;

  final String reason;
  final String status;
  final String? managerBy;
  final int? approverId;
  final String? approvedBy;
  final String? rejectReason;
  final DateTime? approvedAt;
  final DateTime? createdAt;

  final CustomerModel? customer;
  final UserUserModel? user;
  final List<CustomerCreditImageModel> images;

  CustomerCreditRequestModel({
    required this.requestId,
    required this.customerId,
    required this.userId,
    required this.requestedBy,
    this.oldDebtLimit = 0,
    this.oldPaymentType = "daily",
    this.oldClosingDays = const [],
    this.oldPaymentTermDays = 0,
    this.oldHasCredit = false,
    required this.proposedDebtLimit,
    required this.proposedPaymentType,
    this.proposedClosingDays = const [],
    required this.proposedPaymentTermDays,
    required this.reason,
    required this.status,
    this.managerBy,
    this.approverId,
    this.approvedBy,
    this.rejectReason,
    this.approvedAt,
    this.createdAt,
    this.customer,
    this.user,
    this.images = const [],
  });

  factory CustomerCreditRequestModel.fromJson(Map<String, dynamic> json) {
    return CustomerCreditRequestModel(
      requestId: toInt(json["requestId"]),
      customerId: json["customerId"] ?? "",
      userId: toInt(json["userId"]),
      requestedBy: json["requestedBy"] ?? "",
      oldDebtLimit: toDouble(json["oldDebtLimit"]),
      oldPaymentType: json["oldPaymentType"] ?? "daily",
      oldClosingDays:
          json["oldClosingDays"] != null
              ? List<int>.from((json["oldClosingDays"] as List).map((e) => toInt(e)))
              : [],
      oldPaymentTermDays: toInt(json["oldPaymentTermDays"]),
      oldHasCredit: json["oldHasCredit"] ?? false,
      proposedDebtLimit: toDouble(json["proposedDebtLimit"]),
      proposedPaymentType: json["proposedPaymentType"] ?? "daily",
      proposedClosingDays:
          json["proposedClosingDays"] != null
              ? List<int>.from((json["proposedClosingDays"] as List).map((e) => toInt(e)))
              : [],
      proposedPaymentTermDays: toInt(json["proposedPaymentTermDays"]),
      reason: json["reason"] ?? "",
      status: json["status"] ?? "pending",
      managerBy: json["managerBy"],
      approverId: json["approverId"] != null ? toInt(json["approverId"]) : null,
      approvedBy: json["approvedBy"],
      rejectReason: json["rejectReason"],
      approvedAt:
          json["approvedAt"] != null ? DateTime.tryParse(json["approvedAt"].toString()) : null,
      createdAt:
          json["createdAt"] != null ? DateTime.tryParse(json["createdAt"].toString()) : null,
      customer: json["Customer"] != null ? CustomerModel.fromJson(json["Customer"]) : null,
      user: json["User"] != null ? UserUserModel.fromJson(json["User"]) : null,
      images:
          json["images"] is List
              ? (json["images"] as List)
                  .whereType<Map<String, dynamic>>()
                  .map(CustomerCreditImageModel.fromJson)
                  .toList()
              : const [],
    );
  }
}

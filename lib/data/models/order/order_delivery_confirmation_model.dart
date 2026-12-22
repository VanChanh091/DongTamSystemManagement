class OrderDeliveryConfirmationModel {
  final int confirmationId;
  final String orderId;
  final DateTime? requestedShippingDate;
  final int minRequiredDays;
  final String status; // "pending" | "confirmed" | "rejected"
  final String? handledBy;
  final DateTime? handledAt;
  final String? rejectReason;

  OrderDeliveryConfirmationModel({
    required this.confirmationId,
    required this.orderId,
    this.requestedShippingDate,
    required this.minRequiredDays,
    required this.status,
    this.handledBy,
    this.handledAt,
    this.rejectReason,
  });

  bool get isPending => status == "pending";
  bool get isConfirmed => status == "confirmed";
  bool get isRejected => status == "rejected";

  factory OrderDeliveryConfirmationModel.fromJson(Map<String, dynamic> json) {
    return OrderDeliveryConfirmationModel(
      confirmationId: int.tryParse(json["confirmationId"]?.toString() ?? "0") ?? 0,
      orderId: json["orderId"]?.toString() ?? "",
      requestedShippingDate:
          json["requestedShippingDate"] != null &&
                  json["requestedShippingDate"].toString().isNotEmpty
              ? DateTime.tryParse(json["requestedShippingDate"].toString())?.toLocal()
              : null,
      minRequiredDays: int.tryParse(json["minRequiredDays"]?.toString() ?? "0") ?? 0,
      status: json["status"]?.toString() ?? "pending",
      handledBy: json["handledBy"]?.toString(),
      handledAt:
          json["handledAt"] != null && json["handledAt"].toString().isNotEmpty
              ? DateTime.tryParse(json["handledAt"].toString())?.toLocal()
              : null,
      rejectReason: json["rejectReason"]?.toString(),
    );
  }
}

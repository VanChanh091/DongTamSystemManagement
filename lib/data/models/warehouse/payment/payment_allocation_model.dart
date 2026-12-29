import "package:dongtam/utils/helper/helper_model.dart";
import "package:dongtam/data/models/warehouse/outbound/outbound_history_model.dart";

class PaymentAllocationModel {
  final int allocationId;
  final double amountAllocation;
  final String paymentMethod;
  final DateTime? createdAt;
  final String? note;

  //association
  final int outboundId;
  final int? surplusId;
  final OutboundHistoryModel? outbound;

  bool get isReversal => paymentMethod == "reversal" || amountAllocation < 0;

  PaymentAllocationModel({
    required this.allocationId,
    required this.amountAllocation,
    required this.paymentMethod,
    this.createdAt,
    this.note,

    //association
    required this.outboundId,
    this.surplusId,
    this.outbound,
  });

  factory PaymentAllocationModel.fromJson(Map<String, dynamic> json) {
    return PaymentAllocationModel(
      allocationId: json["allocationId"] ?? 0,
      amountAllocation: toDouble(json["amountAllocation"]),
      paymentMethod: json["paymentMethod"] ?? "",
      createdAt:
          json["createdAt"] != null
              ? DateTime.tryParse(json["createdAt"].toString())?.toLocal()
              : null,
      note: json["note"]?.toString(),

      //association
      outboundId: json["outboundId"] ?? 0,
      surplusId: json["surplusId"] != null ? toInt(json["surplusId"]) : null,
      outbound: json["outbound"] != null ? OutboundHistoryModel.fromJson(json["outbound"]) : null,
    );
  }
}

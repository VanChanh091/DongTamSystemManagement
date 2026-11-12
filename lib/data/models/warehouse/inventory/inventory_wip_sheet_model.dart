import "package:dongtam/data/models/order/order_model.dart";
import "package:dongtam/data/models/planning/planning_paper_model.dart";
import "package:dongtam/utils/helper/helper_model.dart";

class InventoryWipSheetModel {
  final int wipSheetId;
  final int qtyProduced;
  final int qtyRemaining;
  final double unitPrice;
  final double totalPrice;
  final DateTime? inboundedAt;
  final String status;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  // FK
  final int planningId;
  final String orderId;

  // Associations
  final PlanningPaperModel? planningPaper;
  final OrderModel? order;

  InventoryWipSheetModel({
    required this.wipSheetId,
    required this.qtyProduced,
    required this.qtyRemaining,
    required this.unitPrice,
    required this.totalPrice,
    this.inboundedAt,
    required this.status,
    this.createdAt,
    this.updatedAt,
    required this.planningId,
    required this.orderId,
    this.planningPaper,
    this.order,
  });

  String get statusLabel {
    switch (status) {
      case "in_wip":
        return "Đang Chờ";
      case "completed":
        return "Hoàn Thành";
      case "canceled":
        return "Đã Hủy";
      default:
        return status;
    }
  }

  String get structure {
    if (planningPaper != null) {
      return planningPaper!.formatterStructureOrder;
    }
    return order?.formatterStructureOrder ?? "";
  }

  factory InventoryWipSheetModel.fromJson(Map<String, dynamic> json) {
    return InventoryWipSheetModel(
      wipSheetId: json["wipSheetId"] ?? 0,
      qtyProduced: json["qtyProduced"] ?? 0,
      qtyRemaining: json["qtyRemaining"] ?? 0,
      unitPrice: toDouble(json["unitPrice"]),
      totalPrice: toDouble(json["totalPrice"]),
      inboundedAt: json["inboundedAt"] != null ? DateTime.tryParse(json["inboundedAt"].toString()) : null,
      status: json["status"] ?? "in_wip",
      createdAt: json["createdAt"] != null ? DateTime.tryParse(json["createdAt"].toString()) : null,
      updatedAt: json["updatedAt"] != null ? DateTime.tryParse(json["updatedAt"].toString()) : null,
      planningId: json["planningId"] ?? 0,
      orderId: json["orderId"] ?? "",
      planningPaper: json["PlanningPaper"] != null
          ? PlanningPaperModel.fromJson(json["PlanningPaper"])
          : null,
      order: json["Order"] != null ? OrderModel.fromJson(json["Order"]) : null,
    );
  }
}

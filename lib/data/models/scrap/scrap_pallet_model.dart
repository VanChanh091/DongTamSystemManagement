import "package:dongtam/data/models/scrap/scrap_report_model.dart";
import "package:dongtam/utils/helper/helper_model.dart";

class ScrapPalletReportModel {
  final int palletScrapId;
  final String dayCompleted; // YYYY-MM-DD
  final double qtyPalletScrap;
  final String status;
  final String reportedBy;
  final DateTime? reportedAt;
  final String? allocatedBy;
  final DateTime? allocatedAt;
  final String? rejectReason;
  final String? note;

  const ScrapPalletReportModel({
    required this.palletScrapId,
    required this.dayCompleted,
    required this.qtyPalletScrap,
    required this.status,
    required this.reportedBy,
    this.reportedAt,
    this.allocatedBy,
    this.allocatedAt,
    this.rejectReason,
    this.note,
  });

  /// Chỉ cho sửa/xóa khi phiếu đang chờ kiểm hoặc bị từ chối (đồng bộ BE)
  bool get canEditOrDelete =>
      status == ScrapReportModel.statusPending || status == ScrapReportModel.statusRejected;

  /// Chỉ cho phép QC xác nhận phân bổ khi phiếu đang chờ kiểm tra
  bool get canAllocate => status == ScrapReportModel.statusPending;

  bool get isPending => status == ScrapReportModel.statusPending;
  bool get isAllocated => status == ScrapReportModel.statusAllocated;

  DateTime? get dayCompletedDate => DateTime.tryParse(dayCompleted);

  factory ScrapPalletReportModel.fromJson(Map<String, dynamic> json) {
    return ScrapPalletReportModel(
      palletScrapId: toInt(json["palletScrapId"]),
      dayCompleted: json["dayCompleted"]?.toString() ?? "",
      qtyPalletScrap: toDouble(json["qtyPalletScrap"]),
      status: json["status"]?.toString() ?? ScrapReportModel.statusPending,
      reportedBy: json["reportedBy"]?.toString() ?? "",
      reportedAt: _parseDate(json["reportedAt"]),
      allocatedBy: _parseNullableString(json["allocatedBy"]),
      allocatedAt: _parseDate(json["allocatedAt"]),
      rejectReason: _parseNullableString(json["rejectReason"]),
      note: _parseNullableString(json["note"]),
    );
  }
}

DateTime? _parseDate(dynamic value) {
  if (value == null) return null;
  final str = value.toString().trim();
  if (str.isEmpty) return null;
  return DateTime.tryParse(str);
}

String? _parseNullableString(dynamic value) {
  if (value == null) return null;
  final str = value.toString().trim();
  return str.isEmpty ? null : str;
}

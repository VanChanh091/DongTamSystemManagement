import "package:dongtam/data/models/scrap/scrap_report_model.dart";
import "package:dongtam/utils/helper/helper_model.dart";

class ScrapPalletAllocationModel {
  final int allocationId;
  final int palletScrapId;
  final String dayCompleted;
  final String machine;
  final double paperUsedKg;
  final double allocationRatio;
  final double allocatedScrapKg;

  const ScrapPalletAllocationModel({
    required this.allocationId,
    required this.palletScrapId,
    required this.dayCompleted,
    required this.machine,
    required this.paperUsedKg,
    required this.allocationRatio,
    required this.allocatedScrapKg,
  });

  double get paperUsedTon => paperUsedKg / 1000;

  factory ScrapPalletAllocationModel.fromJson(Map<String, dynamic> json) {
    return ScrapPalletAllocationModel(
      allocationId: toInt(json["allocationId"]),
      palletScrapId: toInt(json["palletScrapId"]),
      dayCompleted: json["dayCompleted"]?.toString() ?? "",
      machine: json["machine"]?.toString() ?? "",
      paperUsedKg: toDouble(json["paperUsedKg"]),
      allocationRatio: toDouble(json["allocationRatio"]),
      allocatedScrapKg: toDouble(json["allocatedScrapKg"]),
    );
  }
}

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
  final List<ScrapPalletAllocationModel> allocations;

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
    this.allocations = const [],
  });

  /// Chỉ cho sửa/xóa khi phiếu đang chờ kiểm hoặc bị từ chối (đồng bộ BE)
  bool get canEditOrDelete =>
      status == ScrapReportModel.statusPending || status == ScrapReportModel.statusRejected;

  /// Cho phép phân bổ trực tiếp phiếu đang chờ kiểm tra hoặc phân bổ lại phiếu đã phân bổ
  bool get canAllocate =>
      status == ScrapReportModel.statusPending || status == ScrapReportModel.statusAllocated;

  bool get isPending => status == ScrapReportModel.statusPending;
  bool get isAllocated => status == ScrapReportModel.statusAllocated;

  DateTime? get dayCompletedDate => DateTime.tryParse(dayCompleted);

  factory ScrapPalletReportModel.fromJson(Map<String, dynamic> json) {
    final rawAllocations = json["allocations"] as List<dynamic>? ?? const [];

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
      allocations:
          rawAllocations
              .whereType<Map<String, dynamic>>()
              .map(ScrapPalletAllocationModel.fromJson)
              .toList(),
    );
  }
}

class ScrapPalletPreviewModel {
  final int palletScrapId;
  final String dayCompleted;
  final double qtyPalletScrap;
  final String status;
  final List<ScrapPalletAllocationModel> allocations;
  final double totalPaperUsedKg;
  final double totalAllocationRatio;
  final double totalAllocatedScrapKg;

  const ScrapPalletPreviewModel({
    required this.palletScrapId,
    required this.dayCompleted,
    required this.qtyPalletScrap,
    required this.status,
    required this.allocations,
    required this.totalPaperUsedKg,
    required this.totalAllocationRatio,
    required this.totalAllocatedScrapKg,
  });

  double get totalPaperUsedTon => totalPaperUsedKg / 1000;

  factory ScrapPalletPreviewModel.fromJson(Map<String, dynamic> json) {
    final rawAllocations = json["allocations"] as List<dynamic>? ?? const [];
    final palletScrapId = toInt(json["palletScrapId"]);
    final dayCompleted = json["dayCompleted"]?.toString() ?? "";

    return ScrapPalletPreviewModel(
      palletScrapId: palletScrapId,
      dayCompleted: dayCompleted,
      qtyPalletScrap: toDouble(json["qtyPalletScrap"]),
      status: json["status"]?.toString() ?? ScrapReportModel.statusPending,
      allocations:
          rawAllocations.whereType<Map<String, dynamic>>().map((item) {
            return ScrapPalletAllocationModel.fromJson({
              "allocationId": item["allocationId"] ?? 0,
              "palletScrapId": item["palletScrapId"] ?? palletScrapId,
              "dayCompleted": item["dayCompleted"] ?? dayCompleted,
              ...item,
            });
          }).toList(),
      totalPaperUsedKg: toDouble(json["totalPaperUsedKg"]),
      totalAllocationRatio: toDouble(json["totalAllocationRatio"]),
      totalAllocatedScrapKg: toDouble(json["totalAllocatedScrapKg"]),
    );
  }

  /// Tạo model hiển thị từ danh sách phân bổ đã lưu trên phiếu đã phân bổ
  factory ScrapPalletPreviewModel.fromAllocatedReport(ScrapPalletReportModel report) {
    final totalPaperKg = report.allocations.fold<double>(0, (sum, a) => sum + a.paperUsedKg);
    final totalRatio = report.allocations.fold<double>(0, (sum, a) => sum + a.allocationRatio);
    final totalAllocated = report.allocations.fold<double>(
      0,
      (sum, a) => sum + a.allocatedScrapKg,
    );

    return ScrapPalletPreviewModel(
      palletScrapId: report.palletScrapId,
      dayCompleted: report.dayCompleted,
      qtyPalletScrap: report.qtyPalletScrap,
      status: report.status,
      allocations: report.allocations,
      totalPaperUsedKg: totalPaperKg,
      totalAllocationRatio: totalRatio,
      totalAllocatedScrapKg: totalAllocated,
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

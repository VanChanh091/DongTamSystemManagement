// ignore_for_file: deprecated_member_use

import "dart:io";
import "package:dio/dio.dart";
import "package:dongtam/data/models/qualityControl/qcInspection/qc_error_summary_model.dart";
import "package:dongtam/data/models/report/report_box_model.dart";
import "package:dongtam/data/models/report/report_paper_model.dart";
import "package:dongtam/utils/handleError/dio_client.dart";
import "package:dongtam/utils/helper/helper_service.dart";
import "package:dongtam/utils/logger/app_logger.dart";
import "package:dongtam/utils/storage/secure_storage_service.dart";
import "package:diacritic/diacritic.dart";
import "package:intl/intl.dart";

class ReportService {
  final Dio dioService = DioClient().dio;

  //============================PAPER & BOX================================
  // get all and search
  Future<Map<String, dynamic>> getReportPapers({
    required String machine,
    required int page,
    required int pageSize,
    String? field,
    String? keyword,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    return HelperService().fetchPaginatedData<ReportPaperModel>(
      endpoint: "report/paper",
      queryParameters: {
        "page": page,
        "pageSize": pageSize,
        "machine": machine,
        if (field != null) "field": field,
        if (keyword != null) "keyword": keyword,
        if (startDate != null) "startDate": startDate.toIso8601String(),
        if (endDate != null) "endDate": endDate.toIso8601String(),
      },
      fromJson: (json) => ReportPaperModel.fromJson(json),
      dataKey: "reportPapers",
    );
  }

  // get all and search
  Future<Map<String, dynamic>> getReportBoxes({
    required String machine,
    required int page,
    required int pageSize,
    String? field,
    String? keyword,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    return HelperService().fetchPaginatedData<ReportBoxModel>(
      endpoint: "report/box",
      queryParameters: {
        "machine": machine,
        "page": page,
        "pageSize": pageSize,
        if (field != null) "field": field,
        if (keyword != null) "keyword": keyword,
        if (startDate != null) "startDate": startDate.toIso8601String(),
        if (endDate != null) "endDate": endDate.toIso8601String(),
      },
      fromJson: (json) => ReportBoxModel.fromJson(json),
      dataKey: "reportBoxes",
    );
  }

  //============================INSPECTION=================================
  Future<Map<String, dynamic>> getReportQcInspection<T>({
    required String isPaper,
    required int page,
    required int pageSize,
    required String machine,
    required T Function(Map<String, dynamic>) fromJson,
    String? field,
    String? keyword,
  }) async {
    return HelperService().fetchPaginatedData<T>(
      endpoint: "report/inspection",
      queryParameters: {
        "isPaper": isPaper,
        "page": page,
        "pageSize": pageSize,
        "machine": machine,
        if (field != null) "field": field,
        if (keyword != null) "keyword": keyword,
      },
      fromJson: fromJson,
      dataKey: isPaper == "paper" ? "inspectionPapers" : "inspectionBoxes",
    );
  }

  Future<List<QcErrorSummaryModel>> getReportQcInspectionSummary({
    required String isPaper,
    required String machine,
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    final queryParameters = {
      "isPaper": isPaper,
      "machine": machine,
      "startDate": DateFormat("yyyy-MM-dd").format(startDate),
      "endDate": DateFormat("yyyy-MM-dd").format(endDate),
    };

    return HelperService().fetchingData(
      endpoint: "report/inspection/summary",
      queryParameters: queryParameters,
      fromJson: (json) => QcErrorSummaryModel.fromJson(json),
    );
  }

  //============================EXPORT EXCEL=================================
  // Export Paper
  Future<File?> exportExcelReportPaper({DateTime? fromDate, DateTime? toDate, String? machine}) {
    return _exportExcelBase(
      endpoint: "/api/report/export-paper",
      idKey: "reportPaperId",
      filePrefix: "report_paper",
      machine: machine,
      fromDate: fromDate,
      toDate: toDate,
    );
  }

  // Export Box
  Future<File?> exportExcelReportBox({DateTime? fromDate, DateTime? toDate, String? machine}) {
    return _exportExcelBase(
      endpoint: "/api/report/export-box",
      idKey: "reportBoxId",
      filePrefix: "report_box",
      machine: machine,
      fromDate: fromDate,
      toDate: toDate,
    );
  }

  // Export Inspection Paper
  Future<File?> exportExcelInspectionPaper({
    required DateTime fromDate,
    required DateTime toDate,
    String? machine,
  }) {
    return _exportExcelBase(
      endpoint: "/api/report/inspection/export-paper",
      idKey: "inspecPaperId",
      filePrefix: "inspection_paper",
      machine: machine,
      fromDate: fromDate,
      toDate: toDate,
      formatDateOnly: true,
    );
  }

  // Export Inspection Box
  Future<File?> exportExcelInspectionBox({
    required DateTime fromDate,
    required DateTime toDate,
    String? machine,
  }) {
    return _exportExcelBase(
      endpoint: "/api/report/inspection/export-box",
      idKey: "inspecBoxId",
      filePrefix: "inspection_box",
      machine: machine,
      fromDate: fromDate,
      toDate: toDate,
      formatDateOnly: true,
    );
  }

  //helper func
  Future<File?> _exportExcelBase({
    required String endpoint,
    required String idKey,
    required String filePrefix,
    String? machine,
    DateTime? fromDate,
    DateTime? toDate,
    bool formatDateOnly = false,
  }) async {
    try {
      final token = await SecureStorageService().getToken();
      final Map<String, dynamic> body = {};

      if (machine != null && machine.trim().isNotEmpty) {
        body["machine"] = machine;
      }

      // Xử lý điều kiện lọc
      if (fromDate != null && toDate != null) {
        body["fromDate"] =
            formatDateOnly
                ? DateFormat("yyyy-MM-dd").format(fromDate)
                : fromDate.toIso8601String();
        body["toDate"] =
            formatDateOnly
                ? DateFormat("yyyy-MM-dd").format(toDate)
                : toDate.toIso8601String();
      }

      final response = await dioService.post(
        endpoint,
        data: body,
        options: Options(
          headers: {"Authorization": "Bearer $token", "Content-Type": "application/json"},
          responseType: ResponseType.bytes,
        ),
      );

      if (response.statusCode == 200) {
        final safeMachine = makeSafeFileName(input: machine ?? "all_machines");

        return await HelperService().saveExcelFile(
          bytes: response.data as List<int>,
          fileNamePrefix: "${filePrefix}_${safeMachine.toLowerCase()}",
        );
      } else {
        AppLogger.w("Export failed ($endpoint) with statusCode: ${response.statusCode}");
        return null;
      }
    } catch (e, s) {
      AppLogger.e("Failed to export Excel from $endpoint", error: e, stackTrace: s);
      return null;
    }
  }

  static String makeSafeFileName({required String input}) {
    // bỏ dấu tiếng Việt
    var result = removeDiacritics(input);

    // thay khoảng trắng bằng "_"
    result = result.replaceAll(RegExp(r"\s+"), "_");

    // loại bỏ ký tự đặc biệt ngoài a-zA-Z0-9_
    result = result.replaceAll(RegExp(r"[^a-zA-Z0-9_]"), "");

    return result;
  }
}

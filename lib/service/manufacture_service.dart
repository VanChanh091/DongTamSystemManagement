import "package:dio/dio.dart";
import "package:dongtam/data/models/planning/planning_box_model.dart";
import "package:dongtam/data/models/planning/planning_paper_model.dart";
import "package:dongtam/data/models/report/production_paper_report_payload.dart";
import "package:dongtam/utils/handleError/dio_client.dart";
import "package:dongtam/utils/helper/helper_service.dart";
import "package:dongtam/utils/logger/app_logger.dart";
import "package:dongtam/utils/storage/secure_storage_service.dart";

class ManufactureService {
  final Dio dioService = DioClient().dio;

  //===============================MANUFACTURE PAPER====================================
  //get planning paper
  Future<List<PlanningPaperModel>> getPlanningPaper({
    required String machine,
    String? filterType,
    DateTime? dayCompleted,
    String? shiftProduction,
  }) async {
    return HelperService().fetchingData<PlanningPaperModel>(
      endpoint: "manufacture/paper",
      queryParameters: {
        "machine": machine,
        "filterType": filterType,
        if (shiftProduction != null) "shiftProduction": shiftProduction,
        if (dayCompleted != null) "dayCompleted": dayCompleted.toIso8601String(),
      },
      fromJson: (json) => PlanningPaperModel.fromJson(json),
    );
  }

  //create report for planning
  Future<bool> createOrUpdateReportPaper({
    required int planningId,
    required int qtyProduced,
    required DateTime dayCompleted,
    required String reportedBy,
    required ProductionPaperReportPayload reportData,
    required String action,
    bool isUpdate = false,
  }) async {
    final token = await SecureStorageService().getToken();

    final now = DateTime.now();
    final fullDateTime = DateTime(
      dayCompleted.year,
      dayCompleted.month,
      dayCompleted.day,
      now.hour,
      now.minute,
      now.second,
    );

    final method = isUpdate ? dioService.put : dioService.post;

    final Map<String, dynamic> data = {
      "qtyProduced": qtyProduced,
      "dayCompleted": fullDateTime.toIso8601String(),
      "reportedBy": reportedBy,
      ...reportData.toJson(),
    };

    try {
      await method(
        "/api/manufacture/paper",
        queryParameters: {"planningId": planningId, "action": isUpdate ? action : null},
        data: data,
        options: Options(
          headers: {"Authorization": "Bearer $token", "Content-Type": "application/json"},
        ),
      );

      return true;
    } on DioException catch (e) {
      HelperService().handleDioException(e, "Lỗi khi thêm dữ liệu");
      return false;
    } catch (e, s) {
      AppLogger.e(
        "Failed to ${isUpdate ? "update" : "create"} report paper",
        error: e,
        stackTrace: s,
      );
      throw Exception("Failed to ${isUpdate ? "update" : "create"} report paper: $e");
    }
  }

  Future<bool> handlePutManufacturePaper({
    required List<int> planningId,
    required String action,
  }) async {
    return HelperService().updateItem(
      endpoint: "manufacture/paper",
      queryParameters: {"planningId": planningId, "action": action},
    );
  }

  //===============================MANUFACTURE BOX====================================
  //get planning paper
  Future<List<PlanningBoxModel>> getPlanningBox({required String machine}) async {
    return HelperService().fetchingData<PlanningBoxModel>(
      endpoint: "manufacture/box",
      queryParameters: {"machine": machine},
      fromJson: (json) => PlanningBoxModel.fromJson(json),
    );
  }

  //create report for planning
  Future<Map<String, dynamic>> createOrUpdateReportBox({
    required int planningBoxId,
    required String machine,
    required DateTime dayCompleted,
    required int qtyProduced,
    required double rpWasteLoss,
    required String shiftManagement,
    required String reportedBy,
    required String action,
    bool isPlanningReport = false,
    bool isUpdate = false,
  }) async {
    final token = await SecureStorageService().getToken();
    final method = isUpdate ? dioService.put : dioService.post;

    final now = DateTime.now();
    final fullDateTime = DateTime(
      dayCompleted.year,
      dayCompleted.month,
      dayCompleted.day,
      now.hour,
      now.minute,
      now.second,
    );

    try {
      final response = await method(
        "/api/manufacture/box",
        queryParameters: {
          "planningBoxId": planningBoxId,
          "machine": machine,
          "action": isUpdate ? action : null,
        },
        data: {
          "dayCompleted": fullDateTime.toIso8601String(),
          "qtyProduced": qtyProduced,
          "rpWasteLoss": rpWasteLoss,
          "shiftManagement": shiftManagement,
          "reportedBy": reportedBy,
          "isPlanningReport": isPlanningReport,
        },
        options: Options(
          headers: {"Authorization": "Bearer $token", "Content-Type": "application/json"},
        ),
      );

      final bool isLastStage = response.data["data"]["isLastStage"] ?? false;

      return {"success": true, "isLastStage": isLastStage};
    } on DioException catch (e) {
      HelperService().handleDioException(e, "Lỗi khi thêm dữ liệu");
      return {"success": false, "isLastStage": false};
    } catch (e, s) {
      AppLogger.e(
        "Failed to ${isUpdate ? "update" : "create"} report box",
        error: e,
        stackTrace: s,
      );
      return {"success": false, "isLastStage": false};
    }
  }

  Future<bool> handlePutManufactureBox({
    required List<int> planningBoxId,
    required String machine,
    required String action,
  }) async {
    return HelperService().updateItem(
      endpoint: "manufacture/box",
      queryParameters: {"planningBoxId": planningBoxId, "machine": machine, "action": action},
    );
  }
}

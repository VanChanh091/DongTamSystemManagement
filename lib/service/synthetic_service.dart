import "dart:io";

import "package:dio/dio.dart";
import "package:dongtam/data/models/order/order_model.dart";
import "package:dongtam/data/models/synthetic/production/production_entity_comparison_model.dart";
import "package:dongtam/data/models/synthetic/production/production_multi_year_comparison_model.dart";
import "package:dongtam/data/models/synthetic/production/production_stage1_report_model.dart";
import "package:dongtam/data/models/planning/planning_box_model.dart";
import "package:dongtam/data/models/planning/planning_paper_model.dart";
import "package:dongtam/data/models/planning/planning_stages.dart";
import "package:dongtam/utils/handleError/dio_client.dart";
import "package:dongtam/utils/helper/helper_service.dart";
import "package:dongtam/utils/logger/app_logger.dart";
import "package:dongtam/utils/storage/secure_storage_service.dart";

class SyntheticService {
  final Dio dioService = DioClient().dio;

  //==========================ORDERS==========================
  Future<Map<String, dynamic>> getAllSyntheticOrders({
    required int page,
    required int pageSize,
    required String status,
    required String allOrders,
    int? saleUserId,
    String? field,
    String? keyword,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    return HelperService().fetchPaginatedData<OrderModel>(
      endpoint: "synthetic/orders",
      queryParameters: {
        "status": status,
        "page": page,
        "pageSize": pageSize,
        "allOrders": allOrders,
        if (saleUserId != null) "saleUserId": saleUserId,
        if (field != null && keyword != null) "field": field,
        if (field != null && keyword != null) "keyword": keyword,
        if (startDate != null) "startDate": startDate.toIso8601String(),
        if (endDate != null) "endDate": endDate.toIso8601String(),
      },
      fromJson: (json) => OrderModel.fromJson(json),
      dataKey: "orders",
    );
  }

  Future<PlanningBoxModel?> getSyntheticBoxDetail({required String orderId}) async {
    return HelperService().fetchingSingleListData(
      endpoint: "synthetic/orders",
      queryParameters: {"orderId": orderId},
      fromJson: (json) => PlanningBoxModel.fromJson(json),
    );
  }

  Future<bool> completeOrders({required List<String> orderIds}) async {
    return HelperService().updateItem(endpoint: "synthetic/orders", body: {"orderIds": orderIds});
  }

  Future<File?> exportExcelOrders({DateTime? fromDate, DateTime? toDate}) async {
    try {
      final token = await SecureStorageService().getToken();

      final Map<String, dynamic> body = {};

      if (fromDate != null && toDate != null) {
        body["fromDate"] = fromDate.toIso8601String();
        body["toDate"] = toDate.toIso8601String();
      }

      final response = await dioService.post(
        "/api/synthetic/orders/export",
        data: body,
        options: Options(
          headers: {"Authorization": "Bearer $token", "Content-Type": "application/json"},
          responseType: ResponseType.bytes,
        ),
      );

      if (response.statusCode == 200) {
        return await HelperService().saveExcelFile(
          bytes: response.data as List<int>,
          fileNamePrefix: "orders",
        );
      } else {
        AppLogger.w("Export failed with statusCode: ${response.statusCode}");
        return null;
      }
    } catch (e, s) {
      AppLogger.e("failed to export orders", error: e, stackTrace: s);
      return null;
    }
  }

  //=========================PLANNING=========================
  //get data planning paper
  Future<Map<String, dynamic>> getAllSyntheticPlanning({
    required int page,
    required int pageSize,
    required String status,
  }) async {
    return HelperService().fetchPaginatedData<PlanningPaperModel>(
      endpoint: "synthetic/planning",
      queryParameters: {"page": page, "pageSize": pageSize, "status": status},
      fromJson: (json) => PlanningPaperModel.fromJson(json),
      dataKey: "dashboard",
    );
  }

  //get data details
  Future<List<PlanningStageModel>> getSyntheticPlanningDetail({required int planningId}) async {
    return HelperService().fetchingData(
      endpoint: "synthetic/planning",
      queryParameters: {"planningId": planningId},
      fromJson: (json) => PlanningStageModel.fromJson(json),
    );
  }

  //get synthetic planning by field
  Future<Map<String, dynamic>> getSyntheticPlanningByFields({
    required String field,
    required String keyword,
    int page = 1,
    int pageSize = 30,
  }) async {
    return HelperService().fetchPaginatedData<PlanningPaperModel>(
      endpoint: "synthetic/planning",
      queryParameters: {"field": field, "keyword": keyword, "page": page, "pageSize": pageSize},
      fromJson: (json) => PlanningPaperModel.fromJson(json),
      dataKey: "dashboard",
    );
  }

  //export db planning
  Future<File?> exportExcelSyntheticPlanning({
    String? username,
    String? machine,
    String? customerName,
    DateTime? dayStart,
    // bool all = false,
  }) async {
    try {
      final token = await SecureStorageService().getToken();

      // final Map<String, dynamic> body = {"all": all};
      final Map<String, dynamic> body = {};
      if (username != null) {
        body["username"] = username;
      } else if (machine != null) {
        body["machine"] = machine;
      } else if (customerName != null) {
        body["customerName"] = customerName;
      } else if (dayStart != null) {
        body["dayStart"] = dayStart.toIso8601String();
      }

      final response = await dioService.post(
        "/api/synthetic/planning/export",
        data: body,
        options: Options(
          headers: {"Authorization": "Bearer $token", "Content-Type": "application/json"},
          responseType: ResponseType.bytes,
        ),
      );

      if (response.statusCode == 200) {
        return await HelperService().saveExcelFile(
          bytes: response.data as List<int>,
          fileNamePrefix: "dbPlanning",
        );
      } else {
        AppLogger.w("Export failed with statusCode: ${response.statusCode}");
        return null;
      }
    } catch (e, s) {
      AppLogger.e("failed to export db planning", error: e, stackTrace: s);
      return null;
    }
  }

  //========================= REPORTS =========================
  Future<Map<String, dynamic>> getRevenueReport<T>({
    required String type, // "daily" | "monthly" | "yearly"
    required String dataKey,
    required T Function(Map<String, dynamic>) fromJson,
    int? page,
    int? pageSize,
    int? month,
    int? year,
    int? fromYear,
    int? toYear,
    String? targetUserId,
    String? keyword,
    bool? all,
  }) async {
    final Map<String, dynamic> queryParameters = {
      "type": type,
      "page": page,
      "pageSize": pageSize,
      if (month != null) "month": month,
      if (year != null) "year": year,
      if (fromYear != null) "fromYear": fromYear,
      if (toYear != null) "toYear": toYear,
      if (targetUserId != null) "targetUserId": targetUserId,
      if (keyword != null) "keyword": keyword,
      if (all != null) "all": all.toString(),
    };

    return HelperService().fetchPaginatedData<T>(
      endpoint: "synthetic/report-revenue",
      queryParameters: queryParameters,
      fromJson: fromJson,
      dataKey: dataKey,
    );
  }

  Future<Map<String, dynamic>> getErrorProductionReport<T>({
    required String type, // "paper" | "box"
    required String action,
    required String dataKey,
    required T Function(Map<String, dynamic>) fromJson,
    required int year,
    int? month,
    String? machine,
    int? employeeId,
    bool? all,
  }) async {
    final Map<String, dynamic> queryParameters = {
      "type": type,
      "action": action,
      "year": year,
      if (month != null) "month": month,
      if (machine != null) "machine": machine,
      if (employeeId != null) "employeeId": employeeId,
      if (all != null) "all": all.toString(),
    };

    return HelperService().fetchPaginatedData<T>(
      endpoint: "synthetic/report-err-production",
      queryParameters: queryParameters,
      fromJson: fromJson,
      dataKey: dataKey,
    );
  }

  //========================= PRODUCTION REPORT =========================
  Future<ProductionCombinedReportModel> getProductionReport({
    required String startDate,
    String? endDate,
  }) async {
    final result = await HelperService().fetchingSingleListData<ProductionCombinedReportModel>(
      endpoint: "synthetic/report-production",
      queryParameters: {
        "startDate": startDate,
        if (endDate != null) "endDate": endDate,
      },
      fromJson: (json) => ProductionCombinedReportModel.fromJson(json),
    );
    return result ?? ProductionCombinedReportModel(machines: [], workers: []);
  }

  Future<ProductionMultiYearComparisonModel?> getProductionMultiYearComparison({
    required List<int> years,
    String target = "machine",
    String? dimensionKey,
  }) async {
    return await HelperService().fetchingSingleListData<ProductionMultiYearComparisonModel>(
      endpoint: "synthetic/report-production/comparison",
      queryParameters: {
        "years": years.join(","),
        "target": target,
        if (dimensionKey != null && dimensionKey != "Tất cả") "dimensionKey": dimensionKey,
      },
      fromJson: (json) => ProductionMultiYearComparisonModel.fromJson(json),
    );
  }

  Future<ProductionEntityComparisonModel?> getProductionEntityComparison({
    required int year,
    String target = "machine",
  }) async {
    return await HelperService().fetchingSingleListData<ProductionEntityComparisonModel>(
      endpoint: "synthetic/report-production/entity-comparison",
      queryParameters: {
        "year": year,
        "target": target,
      },
      fromJson: (json) => ProductionEntityComparisonModel.fromJson(json),
    );
  }
}

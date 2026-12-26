import "dart:io";

import "package:dio/dio.dart";
import "package:dongtam/data/models/order/order_model.dart";
import "package:dongtam/data/models/planning/planning_box_model.dart";
import "package:dongtam/data/models/planning/planning_paper_model.dart";
import "package:dongtam/data/models/planning/requirements/paper_requirement_ghep_kho_summary.dart";
import "package:dongtam/data/models/planning/requirements/paper_requirement_layers.dart";
import "package:dongtam/data/models/planning/requirements/paper_requirement_model.dart";
import "package:dongtam/service/report_service.dart";
import "package:dongtam/utils/handleError/dio_client.dart";
import "package:dongtam/utils/helper/helper_model.dart";
import "package:dongtam/utils/helper/helper_service.dart";
import "package:dongtam/utils/logger/app_logger.dart";
import "package:dongtam/utils/storage/secure_storage_service.dart";
import "package:flutter/material.dart";
import "package:intl/intl.dart";

class PlanningService {
  final Dio dioService = DioClient().dio;

  //===============================PLANNING PAPER & BOX==============================

  //get planning by machine
  Future<List<T>> getPlanningByMachine<T>({
    required String machine,
    String? field,
    String? keyword,
    bool isBox = false,
    Function(double)? onTotalCalculated,
  }) async {
    try {
      final token = await SecureStorageService().getToken();

      final endpoint = isBox ? "planning-boxes" : "planning-papers";

      final response = await dioService.get(
        "/api/planning/$endpoint",
        queryParameters: {"machine": machine, "field": field, "keyword": keyword},
        options: Options(
          headers: {"Authorization": "Bearer $token", "Content-Type": "application/json"},
        ),
      );

      final List<dynamic> planningData = response.data["data"];
      final double totalPrice = double.tryParse(response.data["totalPrice"].toString()) ?? 0.0;

      if (onTotalCalculated != null) {
        onTotalCalculated(totalPrice);
      }

      return planningData.map<T>((json) {
        return isBox
            ? PlanningBoxModel.fromJson(json) as T
            : PlanningPaperModel.fromJson(json) as T;
      }).toList();
    } on DioException catch (e) {
      if (e.response?.statusCode == 403) {
        throw Exception("NO_PERMISSION");
      }
      HelperService().handleDioException(e, "Không thể tải kế hoạch sản xuất");
      rethrow;
    } catch (e, s) {
      AppLogger.e("Failed to get planning", error: e, stackTrace: s);
      throw Exception("Failed to get planning: $e");
    }
  }

  //update index planning
  Future<bool> updateIndexWTimeRunning({
    required String machine,
    required DateTime dayStart,
    required TimeOfDay timeStart,
    required int totalTimeWorking,
    required List<Map<String, dynamic>> updateIndex,
    bool? isNewDay,
    bool isBox = false, //flag FE
  }) async {
    final endpoint = isBox ? "planning-boxes" : "planning-papers";
    final data = {
      "machine": machine,
      "dayStart": DateFormat("yyyy-MM-dd").format(dayStart),
      "timeStart":
          "${timeStart.hour.toString().padLeft(2, "0")}:${timeStart.minute.toString().padLeft(2, "0")}",
      "totalTimeWorking": totalTimeWorking,
      "updateIndex": updateIndex,
      "isNewDay": isNewDay,
    };

    return await HelperService().addItem(endpoint: "planning/$endpoint", body: data);
  }

  //confirm complete
  Future<bool> confirmCompletePlanning({
    required List<int> ids,
    required String action,
    String? machine,
    bool forceComplete = false,
    bool isBox = false, //flag FE
  }) async {
    final data = {
      "action": action,
      if (isBox) "planningBoxIds": ids else "planningIds": ids,
      if (machine != null) "machine": machine,
      "forceComplete": forceComplete,
    };
    final endpoint = isBox ? "planning-boxes" : "planning-papers";

    return await HelperService().updateItem(endpoint: "planning/$endpoint", body: data);
  }

  //change machine paper
  Future<bool> changeMachinePlanning({
    required List<int> planningIds,
    required String newMachine,
    required String action,
  }) async {
    return HelperService().updateItem(
      endpoint: "planning/planning-papers",
      queryParameters: {},
      body: {"planningIds": planningIds, "newMachine": newMachine, "action": action},
    );
  }

  //pause or accept lack qty
  Future<bool> pauseOrAcceptLackQty({
    required List<int> ids,
    required String newStatus,
    required String action,
    String? machine,
    bool isBox = false, //flag FE
  }) async {
    final data = {
      if (isBox) "planningBoxIds": ids else "planningIds": ids,
      if (machine != null) "machine": machine,
      "newStatus": newStatus,
      "action": action,
    };

    final endpoint = isBox ? "planning-boxes" : "planning-papers";

    return await HelperService().updateItem(endpoint: "planning/$endpoint", body: data);
  }

  //pause or accept lack qty
  Future<bool> addNoteToPlanning({
    required int planningId,
    required String note,
    required String action,
  }) async {
    return HelperService().updateItem(
      endpoint: "planning/planning-papers",
      body: {"planningIds": planningId, "note": note, "action": action},
    );
  }

  //notify planning
  Future<bool> notifyUpdatePlanning({
    required String machine,
    required bool isPaper,
    bool isPlan = true,
  }) async {
    final keyName = isPaper ? "planningPaperUpdated" : "planningBoxUpdated";

    return await HelperService().addItem(
      endpoint: "planning/notify-planning",
      body: {"machine": machine, "keyName": keyName, "isPlan": isPlan},
    );
  }

  // Export Paper
  Future<File?> exportPlanningExcel({required String machine, required bool isAll}) async {
    try {
      final token = await SecureStorageService().getToken();

      final response = await dioService.post(
        "/api/planning/export",
        data: {"machine": machine, "isAll": isAll},
        options: Options(
          headers: {"Authorization": "Bearer $token", "Content-Type": "application/json"},
          responseType: ResponseType.bytes,
        ),
      );

      if (response.statusCode == 200) {
        final safeMachine = ReportService.makeSafeFileName(input: machine);

        return await HelperService().saveExcelFile(
          bytes: response.data as List<int>,
          fileNamePrefix: "KHSX_${isAll ? "all" : "partial"}_${safeMachine.toLowerCase()}",
        );
      } else {
        AppLogger.w("Export failed with statusCode: ${response.statusCode}");
        return null;
      }
    } catch (e, s) {
      AppLogger.e("Failed to export Excel from $machine", error: e, stackTrace: s);
      return null;
    }
  }

  //===============================PLANNING ORDER====================================

  //get status order
  Future<List<OrderModel>> getOrderAccept({
    required String type,
    String? field,
    String? keyword,
  }) async {
    return HelperService().fetchingData<OrderModel>(
      endpoint: "planning/planning-orders",
      queryParameters: {
        "type": type,
        if (field != null) "field": field,
        if (keyword != null) "keyword": keyword,
      },
      fromJson: (json) => OrderModel.fromJson(json),
    );
  }

  //planning for order
  Future<bool> planningOrder({
    required String orderId,
    required Map<String, dynamic> orderPlanning,
  }) async {
    return HelperService().addItem(
      endpoint: "planning/planning-orders",
      queryParameters: {"orderId": orderId},
      body: orderPlanning,
    );
  }

  Future<bool> backOrderToReject({required String orderId}) async {
    return HelperService().updateItem(
      endpoint: "planning/planning-orders",
      queryParameters: {"orderId": orderId},
    );
  }

  //===============================PLANNING STOP====================================

  Future<Map<String, dynamic>> getPlanningStop({int? page, int? pageSize}) async {
    return HelperService().fetchPaginatedData<PlanningPaperModel>(
      endpoint: "planning/planning-stops",
      queryParameters: {"page": page, "pageSize": pageSize},
      fromJson: (json) => PlanningPaperModel.fromJson(json),
      dataKey: "plannings",
      totalKey: "totalPlannings",
    );
  }

  //update index planning
  Future<bool> cancelOrContinuePlannning({
    required List<int> planningId,
    required String action,
  }) async {
    try {
      final token = await SecureStorageService().getToken();

      await dioService.put(
        "/api/planning/planning-stops",
        data: {"planningId": planningId, "action": action},
        options: Options(
          headers: {"Authorization": "Bearer $token", "Content-Type": "application/json"},
        ),
      );

      return true;
    } catch (e, s) {
      if (action == "cancel") {
        AppLogger.e("Failed to cancel planning", error: e, stackTrace: s);
      } else {
        AppLogger.e("Failed to continue planning", error: e, stackTrace: s);
      }

      throw Exception("Failed to update planning: $e");
    }
  }

  //=========================PAPER REQUIREMENTS=========================
  Future<PaperRequirementListResponse> getPaperRequirementsList({
    required String machine,
    String? field,
    String? keyword,
  }) async {
    final raw = await HelperService().fetchPaginatedData<PaperRequirementModel>(
      endpoint: "planning/paper-requirements",
      queryParameters: {
        "machine": machine,
        if (field != null) "field": field,
        if (keyword != null) "keyword": keyword,
      },
      fromJson: (json) => PaperRequirementModel.fromJson(json),
      dataKey: "requirements",
    );

    final rawSummary = raw["summaryByGhepKho"] as List? ?? [];
    final summaryList =
        rawSummary
            .map(
              (e) => PaperRequirementGhepKhoSummary.fromJson(Map<String, dynamic>.from(e as Map)),
            )
            .toList();
    final parsedCurrentPage = toInt(raw["currentPage"]);
    final parsedTotalPages = toInt(raw["totalPages"]);

    return PaperRequirementListResponse(
      requirements: raw["requirements"] as List<PaperRequirementModel>,
      summaryByGhepKho: summaryList,
      totalRequiredQty: toDouble(raw["totalRequiredQty"]),
      totalPrice: toDouble(raw["totalPrice"]),
      totalRecords: toInt(raw["totalRecords"]),
      currentPage: parsedCurrentPage > 0 ? parsedCurrentPage : 1,
      totalPages: parsedTotalPages > 0 ? parsedTotalPages : 1,
    );
  }

  Future<double?> calculateSummaryByGhepKho({
    required int ghepKho,
    required String machine,
    required DateTime dayStart,
  }) async {
    return HelperService().fetchSingleData<double>(
      endpoint: "planning/paper-requirements/summary",
      queryParameters: {
        "ghepKho": ghepKho,
        "machine": machine,
        "dayStart": DateFormat("yyyy-MM-dd").format(dayStart),
      },
      parser: (json) => double.tryParse(json.toString()) ?? 0.0,
    );
  }

  Future<List<PaperRequirementLayerModel>> getLayersByRequirementId({
    required int requirementId,
  }) async {
    return HelperService().fetchingData<PaperRequirementLayerModel>(
      endpoint: "planning/paper-requirements",
      queryParameters: {"requirementId": requirementId},
      fromJson: (json) => PaperRequirementLayerModel.fromJson(json),
    );
  }

  //=========================PLAN DELIVERY CONFIRM=========================
  Future<List<OrderModel>> getOrdersWaitingPlanConfirm() async {
    return HelperService().fetchingData<OrderModel>(
      endpoint: "planning/delivery-confirmations",
      fromJson: (json) => OrderModel.fromJson(json),
    );
  }

  Future<bool> handlePlanDeliveryConfirmation({
    required String orderId,
    required String action, // "confirm" | "reject"
    String? rejectReason,
  }) async {
    return HelperService().updateItem(
      endpoint: "planning/delivery-confirmations",
      queryParameters: {"orderId": orderId},
      body: {
        "action": action,
        if (rejectReason != null) "rejectReason": rejectReason,
      },
    );
  }
}

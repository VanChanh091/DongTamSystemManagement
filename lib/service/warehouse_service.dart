// ignore_for_file: deprecated_member_use

import "dart:io";
import "dart:typed_data";
import "package:dio/dio.dart";
import "package:dongtam/data/models/order/order_model.dart";
import "package:dongtam/data/models/planning/planning_box_model.dart";
import "package:dongtam/data/models/planning/planning_paper_model.dart";
import "package:dongtam/data/models/planning/planning_stages.dart";
import "package:dongtam/data/models/warehouse/inbound_history_model.dart";
import "package:dongtam/data/models/warehouse/inventory/inventory_model.dart";
import "package:dongtam/data/models/warehouse/inventory/inventory_wip_sheet_model.dart";
import "package:dongtam/data/models/warehouse/inventory/liquidation_inventory_model.dart";
import "package:dongtam/data/models/warehouse/outbound/outbound_detail_model.dart";
import "package:dongtam/data/models/warehouse/outbound/outbound_history_model.dart";
import "package:dongtam/data/models/warehouse/outbound/outbound_temp_item.dart";
import "package:dongtam/utils/handleError/dio_client.dart";
import "package:dongtam/utils/helper/helper_model.dart";
import "package:dongtam/utils/helper/helper_service.dart";
import "package:dongtam/utils/logger/app_logger.dart";
import "package:dongtam/utils/storage/secure_storage_service.dart";
import "package:file_picker/file_picker.dart";

class WarehouseService {
  final Dio dioService = DioClient().dio;

  //============================WAITTING CHECK QUANTITY================================
  Future<List<PlanningPaperModel>> getPaperWaitingChecked({required String isPaper}) async {
    return HelperService().fetchingData<PlanningPaperModel>(
      endpoint: "warehouse/waiting-check",
      queryParameters: {"isPaper": isPaper},
      fromJson: (json) => PlanningPaperModel.fromJson(json),
    );
  }

  Future<List<PlanningBoxModel>> getBoxWaitingChecked({required String isPaper}) async {
    return HelperService().fetchingData<PlanningBoxModel>(
      endpoint: "warehouse/waiting-check",
      queryParameters: {"isPaper": isPaper},
      fromJson: (json) => PlanningBoxModel.fromJson(json),
    );
  }

  Future<List<PlanningStageModel>> getBoxWaitingCheckedDetail({required int planningBoxId}) async {
    return HelperService().fetchingData(
      endpoint: "warehouse/waiting-check",
      queryParameters: {"planningBoxId": planningBoxId},
      fromJson: (json) => PlanningStageModel.fromJson(json),
    );
  }

  //============================INBOUND HISTORY================================

  Future<Map<String, dynamic>> getAllInboundHistory({
    required int page,
    required int pageSize,
    String? field,
    String? keyword,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    return HelperService().fetchPaginatedData<InboundHistoryModel>(
      endpoint: "warehouse/inbound",
      queryParameters: {
        "page": page,
        "pageSize": pageSize,
        if (field != null) "field": field,
        if (keyword != null) "keyword": keyword,
        if (startDate != null) "startDate": startDate.toIso8601String(),
        if (endDate != null) "endDate": endDate.toIso8601String(),
      },
      fromJson: (json) => InboundHistoryModel.fromJson(json),
      dataKey: "inbounds",
    );
  }

  Future<File?> exportExcelInbounds({DateTime? fromDate, DateTime? toDate}) async {
    try {
      final token = await SecureStorageService().getToken();

      final Map<String, dynamic> body = {};

      if (fromDate != null && toDate != null) {
        body["fromDate"] = fromDate.toIso8601String();
        body["toDate"] = toDate.toIso8601String();
      }

      final response = await dioService.post(
        "/api/warehouse/inbound/export",
        data: body,
        options: Options(
          headers: {"Authorization": "Bearer $token", "Content-Type": "application/json"},
          responseType: ResponseType.bytes,
        ),
      );

      if (response.statusCode == 200) {
        return await HelperService().saveExcelFile(
          bytes: response.data as List<int>,
          fileNamePrefix: "inbound_histories",
        );
      } else {
        AppLogger.w("Export failed with statusCode: ${response.statusCode}");
        return null;
      }
    } catch (e, s) {
      AppLogger.e("failed to export inbound histories", error: e, stackTrace: s);
      return null;
    }
  }

  //============================OUTBOUND HISTORY===============================

  //get outbound
  Future<OutboundHistoryResponseModel> getOutboundHistory({
    required int page,
    required int pageSize,
    String? field,
    String? keyword,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    final raw = await HelperService().fetchPaginatedData<OutboundHistoryModel>(
      endpoint: "warehouse/outbound",
      queryParameters: {
        "page": page,
        "pageSize": pageSize,
        if (field != null) "field": field,
        if (keyword != null) "keyword": keyword,
        if (startDate != null) "startDate": startDate.toIso8601String(),
        if (endDate != null) "endDate": endDate.toIso8601String(),
      },
      fromJson: (json) => OutboundHistoryModel.fromJson(json),
      dataKey: "outbounds",
    );

    final rawByDate =
        raw["totalPriceByDate"] is Map
            ? (raw["totalPriceByDate"] as Map).map((k, v) => MapEntry(k.toString(), toDouble(v)))
            : <String, double>{};
    final grandTotal =
        raw["grandTotal"] is Map
            ? OutboundGrandTotalModel.fromJson(
              Map<String, dynamic>.from(raw["grandTotal"] as Map),
            )
            : const OutboundGrandTotalModel();

    final parsedCurrentPage = toInt(raw["currentPage"]);
    final parsedTotalPages = toInt(raw["totalPages"]);

    return OutboundHistoryResponseModel(
      outbounds: raw["outbounds"] as List<OutboundHistoryModel>,
      currentPage: parsedCurrentPage > 0 ? parsedCurrentPage : 1,
      totalPages: parsedTotalPages > 0 ? parsedTotalPages : 1,
      totalPriceByDate: rawByDate,
      grandTotal: grandTotal,
    );
  }

  //get outbound detail
  Future<List<OutboundDetailModel>> getOutboundDetail({required int outboundId}) async {
    return HelperService().fetchingData(
      endpoint: "warehouse/outbound/detail",
      queryParameters: {"outboundId": outboundId},
      fromJson: (json) => OutboundDetailModel.fromJson(json),
    );
  }

  //auto complete
  Future<List<OrderModel>> searchOrderIds({
    required String orderId,
    String isSearch = "true",
  }) async {
    return HelperService().fetchingData(
      endpoint: "warehouse/outbound/get-search",
      queryParameters: {"orderId": orderId, "isSearch": isSearch},
      fromJson: (json) => OrderModel.fromJson(json),
    );
  }

  //auto complete
  Future<OrderModel?> getOrderInboundQty({
    required String orderId,
    String isSearch = "false",
  }) async {
    return HelperService().fetchSingleData(
      endpoint: "warehouse/outbound/get-search",
      queryParameters: {"orderId": orderId, "isSearch": isSearch},
      parser: (json) => OrderModel.fromJson(json as Map<String, dynamic>),
    );
  }

  //create outbound
  Future<bool> createOutbound({required List<OutboundTempItemModel> items}) async {
    return await HelperService().addItem(
      endpoint: "warehouse/outbound",
      body: {"outboundDetails": items.map((e) => e.toOutboundPayload()).toList()},
    );
  }

  Future<bool> updateOutbound({
    required int outboundId,
    required List<OutboundTempItemModel> items,
  }) async {
    return HelperService().updateItem(
      endpoint: "warehouse/outbound",
      queryParameters: const {},
      body: {
        "outboundId": outboundId,
        "outboundDetails": items.map((e) => e.toOutboundPayload(includeDetailId: true)).toList(),
      },
    );
  }

  Future<bool> deleteOutbound({required int outboundId}) async {
    return HelperService().deleteItem(
      endpoint: "warehouse/outbound",
      queryParameters: {"outboundId": outboundId},
    );
  }

  /// Lấy dữ liệu bytes của PDF phiếu xuất kho từ server để xem preview trực tiếp
  Future<Uint8List?> getOutboundPdfBytes({
    required int outboundId,
    required bool hasMoney,
  }) async {
    try {
      final token = await SecureStorageService().getToken();

      final response = await dioService.post(
        "/api/warehouse/outbound/export",
        data: {"outboundId": outboundId, "hasMoney": hasMoney},
        options: Options(
          headers: {"Authorization": "Bearer $token"},
          responseType: ResponseType.bytes,
        ),
      );

      if (response.statusCode == 200) {
        return Uint8List.fromList(response.data as List<int>);
      }
      return null;
    } catch (e, s) {
      AppLogger.e("failed to get outbound pdf bytes", error: e, stackTrace: s);
      return null;
    }
  }

  Future<File?> exportFilePDFOutbound({required int outboundId, required bool hasMoney}) async {
    try {
      final token = await SecureStorageService().getToken();

      final response = await dioService.post(
        "/api/warehouse/outbound/export",
        data: {"outboundId": outboundId, "hasMoney": hasMoney},
        options: Options(
          headers: {"Authorization": "Bearer $token"},
          responseType: ResponseType.bytes,
        ),
      );

      if (response.statusCode == 200) {
        final bytes = response.data as List<int>;
        AppLogger.d("Received ${bytes.length} bytes from API");

        // Cho người dùng chọn thư mục lưu
        final dirPath = await FilePicker.platform.getDirectoryPath();
        if (dirPath == null) {
          return null;
        }

        final contentDisposition = response.headers.value("content-disposition");

        String fileName = "phieu_xuat_kho.pdf";

        if (contentDisposition != null) {
          final match = RegExp(r'filename="?([^"]+)"?').firstMatch(contentDisposition);
          if (match != null) {
            fileName = match.group(1)!;
          }
        }

        final file = File("$dirPath/$fileName");
        await file.writeAsBytes(bytes, flush: true);

        await file.writeAsBytes(bytes, flush: true);
        AppLogger.i("Export pdf outbound to: ${file.path}");

        return file;
      } else {
        AppLogger.w("Export failed with statusCode: ${response.statusCode}");
        return null;
      }
    } catch (e, s) {
      AppLogger.e("failed to export pdf outbound", error: e, stackTrace: s);
      return null;
    }
  }

  // Export outbound detail
  Future<File?> exportOutboundDetail({DateTime? fromDate, DateTime? toDate}) async {
    try {
      final token = await SecureStorageService().getToken();

      final response = await dioService.post(
        "/api/warehouse/outbound/export-detail",
        data: {
          if (fromDate != null) "fromDate": fromDate.toIso8601String(),
          if (toDate != null) "toDate": toDate.toIso8601String(),
        },
        options: Options(
          headers: {"Authorization": "Bearer $token", "Content-Type": "application/json"},
          responseType: ResponseType.bytes,
        ),
      );

      if (response.statusCode == 200) {
        return await HelperService().saveExcelFile(
          bytes: response.data as List<int>,
          fileNamePrefix: "outbound_detail",
        );
      } else {
        AppLogger.w("Export failed with statusCode: ${response.statusCode}");
        return null;
      }
    } catch (e, s) {
      AppLogger.e("Failed to export outbound detail", error: e, stackTrace: s);
      return null;
    }
  }

  //============================INVENTORY===============================
  Future<Map<String, dynamic>> getInventory({
    required int page,
    required int pageSize,
    required String filter,
    String? field,
    String? keyword,
  }) async {
    return HelperService().fetchPaginatedData<InventoryModel>(
      endpoint: "warehouse/inventory",
      queryParameters: {
        "page": page,
        "pageSize": pageSize,
        "filter": filter,
        "field": field,
        "keyword": keyword,
      },
      fromJson: (json) => InventoryModel.fromJson(json),
      dataKey: "inventories",
    );
  }

  Future<bool> handleChangeQtyInventory({
    required String action,
    int? qtyTransfer,
    String? reason,
    String? sourceOrderId,
    String? targetOrderId,
    List<int>? inventoryId,
  }) async {
    final Map<String, dynamic> payload = {
      "action": action,
      "qtyTransfer": qtyTransfer,
      "reason": reason ?? "Không có lý do",
      "sourceOrderId": sourceOrderId,
      "targetOrderId": targetOrderId,
      "inventoryId": inventoryId,
    }..removeWhere((key, value) => value == null);

    return HelperService().addItem(endpoint: "warehouse/inventory", body: payload);
  }

  Future<bool> deleteFeeOrder({required String orderId}) async {
    return HelperService().deleteItem(
      endpoint: "warehouse/inventory/fee-order",
      queryParameters: {"orderId": orderId},
    );
  }

  //export inventory logs
  Future<File?> exportExcelInventory({DateTime? targetDate}) async {
    try {
      final token = await SecureStorageService().getToken();

      final Map<String, dynamic> body = {};

      if (targetDate != null) {
        body["targetDate"] = targetDate.toIso8601String();
      }

      final response = await dioService.post(
        "/api/warehouse/inventory-logs/export",
        data: body,
        options: Options(
          headers: {"Authorization": "Bearer $token", "Content-Type": "application/json"},
          responseType: ResponseType.bytes,
        ),
      );

      if (response.statusCode == 200) {
        return await HelperService().saveExcelFile(
          bytes: response.data as List<int>,
          fileNamePrefix: "inventory",
          dateTime: targetDate,
        );
      } else {
        AppLogger.w("Export failed with statusCode: ${response.statusCode}");
        return null;
      }
    } catch (e, s) {
      AppLogger.e("failed to export Excel inventory", error: e, stackTrace: s);
      return null;
    }
  }

  //============================INVENTORY WIP SHEETS===============================
  Future<Map<String, dynamic>> getInventoryWipSheets({
    required int page,
    required int pageSize,
    String? field,
    String? keyword,
  }) async {
    return HelperService().fetchPaginatedData<InventoryWipSheetModel>(
      endpoint: "warehouse/inventory-wip-sheets",
      queryParameters: {
        "page": page,
        "pageSize": pageSize,
        if (field != null) "field": field,
        if (keyword != null) "keyword": keyword,
      },
      fromJson: (json) => InventoryWipSheetModel.fromJson(json),
      dataKey: "wipSheets",
    );
  }

  Future<File?> exportExcelInventoryWip({DateTime? targetDate}) async {
    try {
      final token = await SecureStorageService().getToken();
      final Map<String, dynamic> body = {};

      if (targetDate != null) {
        body["targetDate"] = targetDate.toIso8601String();
      }

      final response = await dioService.post(
        "/api/warehouse/inventory-wip-sheets/export",
        data: body,
        options: Options(
          headers: {"Authorization": "Bearer $token", "Content-Type": "application/json"},
          responseType: ResponseType.bytes,
        ),
      );

      if (response.statusCode == 200) {
        return await HelperService().saveExcelFile(
          bytes: response.data as List<int>,
          fileNamePrefix: "inventory_wip_sheets",
          dateTime: targetDate,
        );
      } else {
        AppLogger.w("Export failed with statusCode: ${response.statusCode}");
        return null;
      }
    } catch (e, s) {
      AppLogger.e("failed to export Excel inventory wip", error: e, stackTrace: s);
      return null;
    }
  }

  //============================LIQUIDATION INVENTORY===============================
  Future<Map<String, dynamic>> getLiquidationInv({
    required int page,
    required int pageSize,
    String? field,
    String? keyword,
  }) async {
    return HelperService().fetchPaginatedData<LiquidationInventoryModel>(
      endpoint: "warehouse/liquidation",
      queryParameters: {"page": page, "pageSize": pageSize, "field": field, "keyword": keyword},
      fromJson: (json) => LiquidationInventoryModel.fromJson(json),
      dataKey: "liquidations",
    );
  }
}

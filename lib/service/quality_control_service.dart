import "package:dio/dio.dart";
import "package:dongtam/data/models/qualityControl/qcWaitingCheck/qc_sample_submit_model.dart";
import "package:dongtam/data/models/qualityControl/qc_shift.dart";
import "package:dongtam/data/models/qualityControl/qcInspection/inspection_request_model.dart";
import "package:dongtam/data/models/scrap/scrap_pallet_model.dart";
import "package:dongtam/utils/handleError/dio_client.dart";
import "package:dongtam/utils/helper/helper_service.dart";

class QualityControlService {
  final Dio dioService = DioClient().dio;

  //============================QC SUBMIT==================================
  Future<bool> submitQC({
    required int inboundQty,
    required String processType,
    int? planningId,
    int? planningBoxId,
    int totalSample = 3,
    required List<QcSampleSubmitModel> samples,
    bool? isFinal,
  }) async {
    final data = {
      "inboundQty": inboundQty,
      "processType": processType,
      "planningId": planningId,
      "planningBoxId": planningBoxId,
      "totalSample": totalSample,
      "samples": samples.map((sample) => sample.toJson()).toList(),
      if (isFinal != null) "isFinal": isFinal,
    };

    return HelperService().addItem(endpoint: "qc/submit", body: data);
  }

  //============================QC SHIFT=================================
  Future<QcShiftModel?> getCurrentShiftActive() async {
    return HelperService().fetchSingleData<QcShiftModel>(
      endpoint: "qc/shift",
      queryParameters: {},
      parser: (json) => QcShiftModel.fromJson(json as Map<String, dynamic>),
    );
  }

  Future<bool> startShift() async {
    return HelperService().addItem(endpoint: "qc/shift/start");
  }

  Future<bool> endShift() async {
    return HelperService().updateItem(endpoint: "qc/shift/end");
  }

  //========================INSPECTION REQUEST=============================

  // Lấy danh sách yêu cầu kiểm tra theo planningId
  Future<List<InspectionRequestModel>> getInspectionRequest({required int planningId}) async {
    return HelperService().fetchingData<InspectionRequestModel>(
      endpoint: "qc/inspection-request/planning",
      queryParameters: {"planningId": planningId},
      fromJson: (json) => InspectionRequestModel.fromJson(json),
    );
  }

  // Tạo yêu cầu kiểm tra mới từ sản xuất
  Future<bool> createInspectionRequest({required int planningId}) async {
    return HelperService().addItem(
      endpoint: "qc/inspection-request",
      queryParameters: {"planningId": planningId},
    );
  }

  // QC đã tiếp nhận yêu cầu
  Future<bool> qcReceivedRequest({required int inspectionId}) async {
    return HelperService().updateItem(
      endpoint: "qc/inspection-request/receive",
      queryParameters: {"inspectionId": inspectionId},
    );
  }

  // QC cập nhật kết quả kiểm tra
  Future<bool> updateInspectionRequest({required int inspectionId, required String status}) async {
    return HelperService().updateItem(
      endpoint: "qc/inspection-request",
      queryParameters: {"inspectionId": inspectionId, "status": status},
    );
  }

  //==========================SCRAP REPORT=================================
  Future<bool> handleUpdateScrapReport({
    required List<int> scrapIds,
    required String action,
    String? status,
    String? machine,
    String? rejectReason,
    DateTime? dayCompleted,
    String? shiftProduction,
  }) async {
    final data = {
      "scrapId": scrapIds,
      "action": action,
      if (status != null) "status": status,
      if (machine != null) "machine": machine,
      if (rejectReason != null) "rejectReason": rejectReason,
      if (dayCompleted != null) "dayCompleted": dayCompleted.toIso8601String(),
      if (shiftProduction != null) "shiftProduction": shiftProduction,
    };

    return HelperService().updateItem(endpoint: "qc/scrap-report", body: data);
  }

  //==========================SCRAP PALLET=================================
  /// QC từ chối phiếu phế liệu pallet
  Future<bool> rejectScrapPallet({
    required int palletScrapId,
    required String rejectReason,
  }) async {
    return HelperService().addItem(
      endpoint: "qc/scrap-pallet/reject",
      body: {
        "palletScrapId": palletScrapId,
        "rejectReason": rejectReason.trim(),
      },
    );
  }

  /// Xem trước bảng phân bổ phế liệu pallet theo từng máy (chưa lưu DB)
  Future<ScrapPalletPreviewModel?> previewAllocateScrapPallet({
    required int palletScrapId,
  }) async {
    return HelperService().fetchSingleData<ScrapPalletPreviewModel>(
      endpoint: "qc/scrap-pallet/preview-allocate",
      queryParameters: {"palletScrapId": palletScrapId},
      parser: (json) => ScrapPalletPreviewModel.fromJson(json as Map<String, dynamic>),
    );
  }

  /// Thực hiện phân bổ chính thức / phân bổ lại phiếu phế liệu pallet
  Future<bool> allocateScrapPallet({required int palletScrapId}) async {
    return HelperService().addItem(
      endpoint: "qc/scrap-pallet/allocate",
      body: {"palletScrapId": palletScrapId},
    );
  }

  //==========================INSPECTION=================================
  Future<T?> getQcInspectionErr<T>({
    required String isPaper,
    required int planningId,
    required int planningBoxId,
    required String machine,
    required T Function(Map<String, dynamic>) fromJson,
  }) async {
    return HelperService().fetchSingleData<T>(
      endpoint: "qc/inspection/check",
      queryParameters: {
        "isPaper": isPaper,
        "planningId": planningId,
        "planningBoxId": planningBoxId,
        "machine": machine,
      },
      parser: (json) => fromJson(json as Map<String, dynamic>),
    );
  }

  Future<bool> checkingInspection({
    required String isPaper,
    required String machine,
    required Map<String, bool?> errProgress,
    Map<String, num>? checking,
    int? planningId,
    int? planningBoxId,
    String? note,
    String? imgErr,
  }) async {
    return HelperService().addItem(
      endpoint: "qc/inspection",
      queryParameters: {"isPaper": isPaper},
      body: {
        "machine": machine,
        "errProgress": errProgress,
        if (checking != null) "checking": checking,
        if (planningBoxId != null) "planningBoxId": planningBoxId,
        if (planningId != null) "planningId": planningId,
        if (note != null) "note": note,
        if (imgErr != null) "imgErr": imgErr,
      },
    );
  }
}

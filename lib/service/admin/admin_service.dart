import "package:dio/dio.dart";
import "package:dongtam/data/models/admin/action_plan_model.dart";
import "package:dongtam/data/models/admin/admin_flute_ratio_model.dart";
import "package:dongtam/data/models/admin/admin_position_model.dart";
import "package:dongtam/data/models/admin/delivery_lead_time_model.dart";
import "package:dongtam/data/models/admin/machine/admin_machine_box_model.dart";
import "package:dongtam/data/models/admin/machine/admin_machine_paper_model.dart";
import "package:dongtam/data/models/admin/admin_vehicle_model.dart";
import "package:dongtam/data/models/admin/wasteNorm/admin_waste_paper_model.dart";
import "package:dongtam/data/models/admin/wasteNorm/admin_waste_box_model.dart";
import "package:dongtam/data/models/admin/wasteNorm/admin_wave_crest_model.dart";
import "package:dongtam/data/models/admin/qc_criteria_model.dart";
import "package:dongtam/data/models/order/order_model.dart";
import "package:dongtam/data/models/user/user_admin_model.dart";
import "package:dongtam/utils/handleError/api_exception.dart";
import "package:dongtam/utils/handleError/dio_client.dart";
import "package:dongtam/utils/helper/helper_service.dart";
import "package:dongtam/utils/logger/app_logger.dart";

class AdminService {
  final Dio dioService = DioClient().dio;

  //===============================ORDER====================================

  //get status order
  Future<List<OrderModel>> getOrderByPendingStatus() async {
    return HelperService().fetchingData<OrderModel>(
      endpoint: "admin/orders",
      queryParameters: const {},
      fromJson: (json) => OrderModel.fromJson(json),
    );
  }

  //update status order
  Future<bool> updateStatusOrder({
    required String orderId,
    required String newStatus,
    String? rejectReason,
    bool? confirmOverLimit,
    int? confirmationOTP,
  }) async {
    try {
      return await HelperService().updateItem(
        endpoint: "admin/orders",
        queryParameters: {"orderId": orderId},
        body: {
          "newStatus": newStatus,
          if (rejectReason != null) "rejectReason": rejectReason,
          if (confirmOverLimit != null) "confirmOverLimit": confirmOverLimit,
          if (confirmationOTP != null) "confirmationOTP": confirmationOTP,
        },
      );
    } on ApiException {
      rethrow;
    } on DioException catch (e) {
      HelperService().handleDioException(e, "Lỗi khi cập nhật trạng thái đơn hàng");
      return false;
    } catch (e, s) {
      AppLogger.e("Failed to update order status", error: e, stackTrace: s);
      throw Exception("Failed to update orders: $e");
    }
  }

  Future<bool> requestOtpCode({required String orderId}) async {
    try {
      return await HelperService().addItem(
        endpoint: "admin/orders/send-otp",
        queryParameters: {"orderId": orderId},
      );
    } on ApiException {
      rethrow;
    } on DioException catch (e) {
      HelperService().handleDioException(e, "Không thể gửi OTP về Telegram");
      return false;
    } catch (e, s) {
      AppLogger.e("Failed to request OTP code", error: e, stackTrace: s);
      throw Exception("Failed to request OTP code: $e");
    }
  }

  Future<bool> escalateOrderToAdmin({required String orderId}) async {
    try {
      return await HelperService().addItem(
        endpoint: "admin/orders/escalate",
        queryParameters: {"orderId": orderId},
      );
    } on ApiException {
      rethrow;
    } on DioException catch (e) {
      HelperService().handleDioException(e, "Không thể gửi yêu cầu lên Admin");
      return false;
    } catch (e, s) {
      AppLogger.e("Failed to escalate order", error: e, stackTrace: s);
      throw Exception("Failed to escalate order: $e");
    }
  }

  //===============================USER====================================

  // get all and search
  Future<List<UserAdminModel>> getUsersAdmin() async {
    return HelperService().fetchingData<UserAdminModel>(
      endpoint: "admin/users",
      queryParameters: const {},
      fromJson: (json) => UserAdminModel.fromJson(json),
    );
  }

  //update user
  Future<bool> updateInfoUser({
    int? userId,
    String? newRole,
    List<String>? permissions,
    List<int>? userIds,
    String? newPassword,
    String? newDepartment,
  }) async {
    return HelperService().updateItem(
      endpoint: "admin/users",
      queryParameters: {
        if (userId != null) "userId": userId,
        if (newRole != null && newRole.isNotEmpty) "newRole": newRole,
      },
      body: {
        if (permissions != null && permissions.isNotEmpty) "permissions": permissions,
        if (userIds != null && userIds.isNotEmpty) "userIds": userIds,
        if (newPassword != null && newPassword.isNotEmpty) "newPassword": newPassword,
        if (newDepartment != null && newDepartment.isNotEmpty) "newDepartment": newDepartment,
      },
    );
  }

  //delete user
  Future<bool> deleteUser({required int userId}) async {
    return HelperService().deleteItem(endpoint: "admin/users", queryParameters: {"userId": userId});
  }

  //===============================MACHINE PAPER====================================

  //get all machine
  Future<List<AdminMachinePaperModel>> getMachinePapers() async {
    return HelperService().fetchingData<AdminMachinePaperModel>(
      endpoint: "admin/machine-papers",
      fromJson: (json) => AdminMachinePaperModel.fromJson(json),
    );
  }

  Future<List<AdminMachinePaperModel>> getRawMachinePapers() async {
    return HelperService().fetchingData<AdminMachinePaperModel>(
      endpoint: "admin/machine-papers/machine-name",
      fromJson: (json) => AdminMachinePaperModel.fromJson(json),
    );
  }

  //update machine
  Future<bool> updateMachinePaper({
    required int machineId,
    required Map<String, dynamic> machineUpdate,
  }) async {
    return HelperService().updateItem(
      endpoint: "admin/machine-papers",
      queryParameters: {"machineId": machineId},
      body: machineUpdate,
    );
  }

  //delete machine
  Future<bool> deleteMachinePaper({required int machineId}) async {
    return HelperService().deleteItem(
      endpoint: "admin/machine-papers",
      queryParameters: {"machineId": machineId},
    );
  }

  //===============================MACHINE BOX====================================

  //get all machine
  Future<List<AdminMachineBoxModel>> getAllMachineBox() async {
    return HelperService().fetchingData<AdminMachineBoxModel>(
      endpoint: "admin/machine-boxes",
      queryParameters: const {},
      fromJson: (json) => AdminMachineBoxModel.fromJson(json),
    );
  }

  //update machine
  Future<bool> updateMachineBox({
    required int machineId,
    required Map<String, dynamic> machineUpdate,
  }) async {
    return HelperService().updateItem(
      endpoint: "admin/machine-boxes",
      queryParameters: {"machineId": machineId},
      body: machineUpdate,
    );
  }

  //delete machine
  Future<bool> deleteMachineBox({required int machineId}) async {
    return HelperService().deleteItem(
      endpoint: "admin/machine-boxes",
      queryParameters: {"machineId": machineId},
    );
  }

  //===============================WASTE NORM PAPER====================================

  //get all waste norm
  Future<List<AdminWastePaperModel>> getWastePapers() async {
    return HelperService().fetchingData<AdminWastePaperModel>(
      endpoint: "admin/waste-norms/papers",
      queryParameters: const {},
      fromJson: (json) => AdminWastePaperModel.fromJson(json),
    );
  }

  //update waste norm
  Future<bool> updateWastePaper({
    required int wasteNormId,
    required Map<String, dynamic> wasteNormUpdate,
  }) async {
    return HelperService().updateItem(
      endpoint: "admin/waste-norms/papers",
      queryParameters: {"wasteNormId": wasteNormId},
      body: wasteNormUpdate,
    );
  }

  //delete waste norm
  Future<bool> deleteWastePaper({required int wasteNormId}) async {
    return HelperService().deleteItem(
      endpoint: "admin/waste-norms/papers",
      queryParameters: {"wasteNormId": wasteNormId},
    );
  }

  //===============================WASTE NORM BOX====================================

  //get all waste box
  Future<List<AdminWasteBoxModel>> getWasteBoxes() async {
    return HelperService().fetchingData<AdminWasteBoxModel>(
      endpoint: "admin/waste-norms/boxes",
      queryParameters: const {},
      fromJson: (json) => AdminWasteBoxModel.fromJson(json),
    );
  }

  //update waste box
  Future<bool> updateWasteBox({
    required int wasteNormId,
    required Map<String, dynamic> wasteNormUpdate,
  }) async {
    return HelperService().updateItem(
      endpoint: "admin/waste-norms/boxes",
      queryParameters: {"wasteNormId": wasteNormId},
      body: wasteNormUpdate,
    );
  }

  //delete waste box
  Future<bool> deleteWasteBox({required int wasteNormId}) async {
    return HelperService().deleteItem(
      endpoint: "admin/waste-norms/boxes",
      queryParameters: {"wasteNormId": wasteNormId},
    );
  }

  //==========================WAVE CREST COEFFICIENT================================

  //get all wave crest
  Future<List<AdminWaveCrestCoeffModel>> getAllWaveCrest() async {
    return HelperService().fetchingData<AdminWaveCrestCoeffModel>(
      endpoint: "admin/wave-crest-coeff",
      queryParameters: const {},
      fromJson: (json) => AdminWaveCrestCoeffModel.fromJson(json),
    );
  }

  //update wave crest
  Future<bool> updateWaveCrest({
    required int waveCrestId,
    required Map<String, dynamic> waveCrestUpdate,
  }) async {
    return HelperService().updateItem(
      endpoint: "admin/wave-crest-coeff",
      queryParameters: {"waveCrestId": waveCrestId},
      body: waveCrestUpdate,
    );
  }

  //delete wave crest
  Future<bool> deleteWaveCrest({required int waveCrestId}) async {
    return HelperService().deleteItem(
      endpoint: "admin/wave-crest-coeff",
      queryParameters: {"waveCrestId": waveCrestId},
    );
  }

  //===========================CRITERIA======================================

  Future<List<QcCriteriaModel>> getAllQcCriteria({required String type}) async {
    return HelperService().fetchingData<QcCriteriaModel>(
      endpoint: "admin/criterias",
      queryParameters: {"type": type},
      fromJson: (json) => QcCriteriaModel.fromJson(json),
    );
  }

  Future<bool> createNewCriteria({required Map<String, dynamic> criteriaData}) async {
    return HelperService().addItem(endpoint: "admin/criterias", body: criteriaData);
  }

  Future<bool> updateCriteria({
    required int qcCriteriaId,
    required Map<String, dynamic> criteriaUpdated,
  }) async {
    return HelperService().updateItem(
      endpoint: "admin/criterias",
      queryParameters: {"qcCriteriaId": qcCriteriaId},
      body: criteriaUpdated,
    );
  }

  Future<bool> deleteCriteria({required int qcCriteriaId}) async {
    return HelperService().deleteItem(
      endpoint: "admin/criterias",
      queryParameters: {"qcCriteriaId": qcCriteriaId},
    );
  }

  //========================CRITERIA CHECK===================================
  Future<List<T>> getAllCriteriaCheck<T>({
    required bool isPaper,
    String? machine,
    required T Function(Map<String, dynamic>) fromJson,
  }) async {
    return HelperService().fetchingData<T>(
      endpoint: "admin/criteria-check",
      queryParameters: {"isPaper": isPaper.toString(), if (machine != null) "machine": machine},
      fromJson: fromJson,
    );
  }

  Future<bool> createNewCriteriaCheck({
    required bool isPaper,
    required Map<String, dynamic> criteriaData,
  }) async {
    return HelperService().addItem(
      endpoint: "admin/criteria-check",
      queryParameters: {"isPaper": isPaper.toString()},
      body: criteriaData,
    );
  }

  Future<bool> updateCriteriaCheck({
    required int criteriaId,
    required bool isPaper,
    required Map<String, dynamic> criteriaUpdated,
  }) async {
    return HelperService().updateItem(
      endpoint: "admin/criteria-check",
      queryParameters: {"criteriaId": criteriaId, "isPaper": isPaper.toString()},
      body: criteriaUpdated,
    );
  }

  Future<bool> deleteCriteriaCheck({required int criteriaId, required bool isPaper}) async {
    return HelperService().deleteItem(
      endpoint: "admin/criteria-check",
      queryParameters: {"criteriaId": criteriaId, "isPaper": isPaper.toString()},
    );
  }

  //==========================FLUTE RATIO====================================

  //get all flute ratio
  Future<List<AdminFluteRatioModel>> getAllFluteRatio() async {
    return HelperService().fetchingData<AdminFluteRatioModel>(
      endpoint: "admin/flute-ratios",
      queryParameters: const {},
      fromJson: (json) => AdminFluteRatioModel.fromJson(json),
    );
  }

  // add flute ratio
  Future<bool> addFluteRatio({required Map<String, dynamic> fluteRatioData}) async {
    return HelperService().addItem(endpoint: "admin/flute-ratios", body: fluteRatioData);
  }

  //update flute ratio
  Future<bool> updateFluteRatio({
    required int fluteRatioId,
    required Map<String, dynamic> fluteRatioUpdate,
  }) async {
    return HelperService().updateItem(
      endpoint: "admin/flute-ratios",
      queryParameters: {"fluteRatioId": fluteRatioId},
      body: fluteRatioUpdate,
    );
  }

  //delete flute ratio
  Future<bool> deleteFluteRatio({required int fluteRatioId}) async {
    return HelperService().deleteItem(
      endpoint: "admin/flute-ratios",
      queryParameters: {"fluteRatioId": fluteRatioId},
    );
  }

  //==========================VEHICLE====================================

  //get all vehicle
  Future<List<AdminVehicleModel>> getAllVehicle() async {
    return HelperService().fetchingData<AdminVehicleModel>(
      endpoint: "admin/vehicles",
      queryParameters: const {},
      fromJson: (json) => AdminVehicleModel.fromJson(json),
    );
  }

  //add vehicle
  Future<bool> addVehicle({required Map<String, dynamic> vehicleData}) async {
    return HelperService().addItem(endpoint: "admin/vehicles", body: vehicleData);
  }

  //update vehicle
  Future<bool> updateVehicle({
    required int vehicleId,
    required Map<String, dynamic> vehicleUpdate,
  }) async {
    return HelperService().updateItem(
      endpoint: "admin/vehicles",
      queryParameters: {"vehicleId": vehicleId},
      body: vehicleUpdate,
    );
  }

  //delete vehicle
  Future<bool> deleteVehicle({required int vehicleId}) async {
    return HelperService().deleteItem(
      endpoint: "admin/vehicles",
      queryParameters: {"vehicleId": vehicleId},
    );
  }

  //===============================ACTION PLAN==============================
  Future<ActionPlanModel?> getYearlyActionPlan({required int year}) async {
    return HelperService().fetchSingleData<ActionPlanModel>(
      endpoint: "admin/action-plan",
      queryParameters: {"year": year},
      parser: (json) => ActionPlanModel.fromJson(Map<String, dynamic>.from(json as Map)),
    );
  }

  Future<bool> saveYearlyTargets({
    required int year,
    required List<ActionPlanTargetPayload> targets,
  }) async {
    return HelperService().addItem(
      endpoint: "admin/action-plan/targets",
      body: {"year": year, "targets": targets.map((t) => t.toJson()).toList()},
    );
  }

  Future<bool> triggerDebtSnapshot({int? year, int? month, int? closingDay}) async {
    return HelperService().addItem(
      endpoint: "admin/action-plan/debt-snapshot",
      body: {
        if (year != null) "year": year,
        if (month != null) "month": month,
        if (closingDay != null) "closingDay": closingDay,
      },
    );
  }

  //===============================DELIVERY LEAD TIME==============================
  Future<List<DeliveryLeadTimeModel>> getDeliveryLeadTimes() async {
    return HelperService().fetchingData<DeliveryLeadTimeModel>(
      endpoint: "admin/delivery-lead-times",
      fromJson: (json) => DeliveryLeadTimeModel.fromJson(json),
    );
  }

  Future<bool> createDeliveryLeadTime({required Map<String, dynamic> data}) async {
    return HelperService().addItem(
      endpoint: "admin/delivery-lead-times",
      body: data,
    );
  }

  Future<bool> updateDeliveryLeadTime({
    required int leadTimeId,
    required Map<String, dynamic> data,
  }) async {
    return HelperService().updateItem(
      endpoint: "admin/delivery-lead-times",
      queryParameters: {"leadTimeId": leadTimeId},
      body: data,
    );
  }

  Future<bool> deleteDeliveryLeadTime({required int leadTimeId}) async {
    return HelperService().deleteItem(
      endpoint: "admin/delivery-lead-times",
      queryParameters: {"leadTimeId": leadTimeId},
    );
  }

  //===============================COMPANY POSITIONS==============================
  Future<List<AdminPositionModel>> getCompanyPositions() async {
    return HelperService().fetchingData<AdminPositionModel>(
      endpoint: "admin/positions",
      fromJson: (json) => AdminPositionModel.fromJson(json),
    );
  }

  Future<bool> createCompanyPosition({required Map<String, dynamic> data}) async {
    return HelperService().addItem(
      endpoint: "admin/positions",
      body: data,
    );
  }

  Future<bool> updateCompanyPosition({
    required int positionId,
    required Map<String, dynamic> data,
  }) async {
    return HelperService().updateItem(
      endpoint: "admin/positions",
      queryParameters: {"positionId": positionId},
      body: data,
    );
  }

  Future<bool> deleteCompanyPositions({required List<int> positionIds}) async {
    return HelperService().deleteItem(
      endpoint: "admin/positions",
      body: {"positionIds": positionIds},
    );
  }
}

import "package:dongtam/data/models/admin/delivery_lead_time_model.dart";
import "package:dongtam/service/admin/admin_service.dart";
import "package:dongtam/utils/logger/app_logger.dart";
import "package:get/get.dart";

class SystemConfigController extends GetxController {
  final RxList<DeliveryLeadTimeModel> deliveryLeadTimes = <DeliveryLeadTimeModel>[].obs;

  bool _isLoading = false;

  Future<void> loadAllConfigs({bool force = false}) async {
    if (_isLoading) return;
    if (!force && deliveryLeadTimes.isNotEmpty) return;

    _isLoading = true;
    try {
      await refreshDeliveryLeadTimes();
    } finally {
      _isLoading = false;
    }
  }

  Future<List<DeliveryLeadTimeModel>> refreshDeliveryLeadTimes() async {
    try {
      final list = await AdminService().getDeliveryLeadTimes();
      deliveryLeadTimes.assignAll(list);
      return list;
    } catch (e) {
      AppLogger.e("Không thể tải bảng định mức ngày giao hàng", error: e);
      return [];
    }
  }

  void clearConfigs() {
    deliveryLeadTimes.clear();
  }
}

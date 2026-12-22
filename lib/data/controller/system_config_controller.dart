import "package:dongtam/data/models/admin/debt_banner_config_model.dart";
import "package:dongtam/data/models/admin/delivery_lead_time_model.dart";
import "package:dongtam/service/admin/admin_service.dart";
import "package:dongtam/utils/logger/app_logger.dart";
import "package:get/get.dart";

class SystemConfigController extends GetxController {
  final RxMap<String, String> debtBannerTitles = <String, String>{}.obs;
  final RxList<DeliveryLeadTimeModel> deliveryLeadTimes = <DeliveryLeadTimeModel>[].obs;

  bool _isLoading = false;

  Future<void> loadAllConfigs({bool force = false}) async {
    if (_isLoading) return;
    if (!force && debtBannerTitles.isNotEmpty && deliveryLeadTimes.isNotEmpty) return;

    _isLoading = true;
    try {
      await Future.wait([
        refreshDebtBannerTitles(),
        refreshDeliveryLeadTimes(),
      ]);
    } finally {
      _isLoading = false;
    }
  }

  Future<List<DebtBannerConfigModel>> refreshDebtBannerTitles() async {
    try {
      final list = await AdminService().getDebtBannerConfigs();
      final nextMap = <String, String>{};
      for (final item in list) {
        if (item.bannerKey.isNotEmpty && item.title.trim().isNotEmpty) {
          nextMap[item.bannerKey] = item.title.trim();
        }
      }
      debtBannerTitles.assignAll(nextMap);
      return list;
    } catch (e) {
      AppLogger.e("Không thể tải cấu hình tiêu đề cảnh báo công nợ", error: e);
      return [];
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

  String resolveBannerTitle(String bannerKey, String fallback) {
    final custom = debtBannerTitles[bannerKey]?.trim();
    return (custom != null && custom.isNotEmpty) ? custom : fallback;
  }

  void clearConfigs() {
    debtBannerTitles.clear();
    deliveryLeadTimes.clear();
  }
}

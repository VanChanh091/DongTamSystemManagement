import "dart:async";
import "package:dongtam/data/controller/notification_controller.dart";
import "package:dongtam/data/controller/system_config_controller.dart";
import "package:dongtam/data/controller/user_controller.dart";
import "package:dongtam/service/badge/badge_service.dart";
import "package:dongtam/socket/socket_service.dart";
import "package:dongtam/utils/logger/app_logger.dart";
import "package:get/get.dart";

class BadgesController extends GetxController {
  final UserController _userController = Get.find<UserController>();
  Timer? _refreshTimer;

  //admin order
  RxInt numberPendingApproval = 0.obs;

  //order pending planning
  RxInt numberOrderPendingPlanning = 0.obs;

  //order waiting plan confirm delivery date
  RxInt numberPlanDeliveryConfirm = 0.obs;

  //planning stop
  RxInt numberPlanningStop = 0.obs;

  //waiting check
  RxInt numberPaperWaiting = 0.obs;
  RxInt numberBoxWaiting = 0.obs;
  RxInt numberScrapWaiting = 0.obs;

  //scrap report rejected (shift + pallet)
  RxInt numberScrapRejected = 0.obs;

  //delivery
  RxInt numberDeliveryRequest = 0.obs;
  RxInt numberPrepareGoods = 0.obs;

  //debt deduction
  RxInt numberDebtDeduction = 0.obs;

  //customer credit request (Admin: pending_admin, Sale Manager: pending)
  RxInt numberCreditRequest = 0.obs;
  RxInt numberSaleManagerCreditRequest = 0.obs;

  @override
  void onInit() {
    super.onInit();

    // Theo dõi role: Nếu role thay đổi, tự động refresh badge
    ever(_userController.role, (role) {
      if (role.isNotEmpty) {
        refreshAllBadges();
      } else {
        clearAllBadge();
        stopTimer();
      }
    });
  }

  void startTimer() {
    // Hủy timer cũ nếu đang chạy để tránh tạo nhiều timer chồng chéo
    stopTimer();

    _refreshTimer = Timer.periodic(const Duration(minutes: 30), (timer) {
      AppLogger.i("🔄 Auto-refreshing all badges...");
      refreshAllBadges();
    });
  }

  void stopTimer() {
    _refreshTimer?.cancel();
    _refreshTimer = null;
  }

  @override
  void onClose() {
    stopTimer();
    super.onClose();
  }

  void initializeAfterLogin(int userId) async {
    final configController =
        Get.isRegistered<SystemConfigController>()
            ? Get.find<SystemConfigController>()
            : Get.put(SystemConfigController(), permanent: true);
    configController.loadAllConfigs(force: true);

    await refreshAllBadges();
    startTimer();

    //init socket
    final socketService = SocketService();
    await socketService.connectSocket(); // Đợi tạo socket xong

    if (Get.isRegistered<NotificationController>()) {
      final notifController = Get.find<NotificationController>();
      await notifController.reInitialize();
    }
  }

  Future<void> refreshAllBadges() async {
    final List<Future<void>> tasks = [];

    // badge cho duyệt đơn
    if (_userController.canView(departments: ["Sale"], roles: ["manager"], requireDept: true)) {
      tasks.add(fetchPendingApprovals());
    } else {
      numberPendingApproval.value = 0;
    }

    // badge cho đơn dừng sản xuất và chờ lên kế hoạch
    if (_userController.canView(departments: ["Operation", "Sale"], requireDept: true)) {
      tasks.add(fetchPlanningStop());
      tasks.add(fetchOrderPendingPlanning());
    } else {
      numberPlanningStop.value = 0;
      numberOrderPendingPlanning.value = 0;
    }

    if (_userController.canView(departments: ["Operation"], requireDept: true)) {
      tasks.add(fetchDeliveryRequest());
      if (_userController.canView(
        departments: ["Operation"],
        permissions: ["plan"],
        requireDept: true,
      )) {
        tasks.add(fetchPlanDeliveryConfirm());
      } else {
        numberPlanDeliveryConfirm.value = 0;
      }
    } else {
      numberDeliveryRequest.value = 0;
      numberPlanDeliveryConfirm.value = 0;
    }

    // badge cho giấy tấm và thùng chờ kiểm
    if (_userController.canView(
      departments: ["QC", "Sale", "Operation", "Delivery"],
      requireDept: true,
    )) {
      tasks.add(fetchPaperWaitingCheck());
      tasks.add(fetchBoxWaitingCheck());
    } else {
      numberPaperWaiting.value = 0;
      numberBoxWaiting.value = 0;
    }

    if (_userController.canView(
      departments: ["Production"],
      roles: ["manager"],
      requireDept: true,
    )) {
      tasks.add(fetchScrapReportWaitingCheck());
    } else {
      numberScrapWaiting.value = 0;
    }

    if (_userController.canView(
      departments: ["Delivery"],
      permissions: ["storekeeper"],
      requireDept: true,
    )) {
      tasks.add(fetchScrapReportRejected());
    } else {
      numberScrapRejected.value = 0;
    }

    //badge cho chuẩn bị hàng
    if (_userController.canView(
      departments: ["Delivery"],
      permissions: ["delivery"],
      requireDept: true,
    )) {
      tasks.add(fetchPrepareGoods());
    } else {
      numberPrepareGoods.value = 0;
    }

    // badge cho cấn trừ công nợ
    if (_userController.canView(
      departments: ["Accountant"],
      roles: ["manager"],
      requireDept: true,
    )) {
      tasks.add(fetchDebtDeduction());
    } else {
      numberDebtDeduction.value = 0;
    }

    // badge cho yêu cầu duyệt công nợ KH (Admin/Auditor thấy cả pending_admin và pending; Sale Manager thấy pending)
    final isAdmin = _userController.canViewAll;
    final isSaleManager = _userController.canView(
      departments: ["Sale"],
      roles: ["manager"],
      requireDept: true,
    );

    if (isAdmin) {
      tasks.add(fetchCreditRequests());
    } else if (isSaleManager) {
      tasks.add(fetchSaleManagerCreditRequests());
      numberCreditRequest.value = 0;
    } else {
      numberCreditRequest.value = 0;
      numberSaleManagerCreditRequest.value = 0;
    }

    if (tasks.isNotEmpty) {
      try {
        await Future.wait(tasks);
      } catch (e) {
        AppLogger.e("❌ Malfunction: Failed to execute collective badge refresh.", error: e);
      }
    }
  }

  //helper
  Future<void> fetchBadgeCount({
    required RxInt badgeCount,
    required Future<int> Function() fetcher,
  }) async {
    try {
      final result = await fetcher();
      badgeCount.value = result;
    } catch (e) {
      AppLogger.e("Lỗi khi cập nhật badge: $e");
      badgeCount.value = 0;
    }
  }

  // Hàm gọi API để lấy số đơn chờ duyệt
  Future<void> fetchPendingApprovals() async {
    await fetchBadgeCount(
      badgeCount: numberPendingApproval,
      fetcher: () => BadgeService().countOrderPending(),
    );
  }

  // Hàm gọi API để lấy đơn dừng sản xuất
  Future<void> fetchPlanningStop() async {
    await fetchBadgeCount(
      badgeCount: numberPlanningStop,
      fetcher: () => BadgeService().countPlanningStop(),
    );
  }

  // Hàm gọi API để lấy đơn chờ lên kế hoạch
  Future<void> fetchOrderPendingPlanning() async {
    await fetchBadgeCount(
      badgeCount: numberOrderPendingPlanning,
      fetcher: () => BadgeService().countOrderPendingPlanning(),
    );
  }

  // Hàm gọi API để lấy số đơn chờ Kế hoạch xác nhận ngày giao
  Future<void> fetchPlanDeliveryConfirm() async {
    await fetchBadgeCount(
      badgeCount: numberPlanDeliveryConfirm,
      fetcher: () => BadgeService().countPlanDeliveryConfirm(),
    );
  }

  // Hàm gọi API để lấy đơn chờ kiểm
  Future<void> fetchPaperWaitingCheck() async {
    await fetchBadgeCount(
      badgeCount: numberPaperWaiting,
      fetcher: () => BadgeService().countWaitingCheck("paper"),
    );
  }

  Future<void> fetchBoxWaitingCheck() async {
    await fetchBadgeCount(
      badgeCount: numberBoxWaiting,
      fetcher: () => BadgeService().countWaitingCheck("box"),
    );
  }

  Future<void> fetchScrapReportWaitingCheck() async {
    if (!_userController.canView(
      departments: ["Production"],
      roles: ["manager"],
      requireDept: true,
    )) {
      numberScrapWaiting.value = 0;
      return;
    }
    await fetchBadgeCount(
      badgeCount: numberScrapWaiting,
      fetcher: () => BadgeService().countScrapPending(),
    );
  }

  Future<void> fetchScrapReportRejected() async {
    if (!_userController.canView(
      departments: ["Delivery"],
      permissions: ["storekeeper"],
      requireDept: true,
    )) {
      numberScrapRejected.value = 0;
      return;
    }
    await fetchBadgeCount(
      badgeCount: numberScrapRejected,
      fetcher: () => BadgeService().countScrapRejected(),
    );
  }

  //hàm api để lấy đơn chờ giao hàng
  Future<void> fetchDeliveryRequest() async {
    await fetchBadgeCount(
      badgeCount: numberDeliveryRequest,
      fetcher: () => BadgeService().countDeliveryRequest(),
    );
  }

  //hàm api để lấy đơn chuẩn bị hàng
  Future<void> fetchPrepareGoods() async {
    await fetchBadgeCount(
      badgeCount: numberPrepareGoods,
      fetcher: () => BadgeService().countPrepareGoods(),
    );
  }

  //hàm api để lấy số yêu cầu cấn trừ công nợ chờ duyệt
  Future<void> fetchDebtDeduction() async {
    await fetchBadgeCount(
      badgeCount: numberDebtDeduction,
      fetcher: () => BadgeService().countDebtDeduction(),
    );
  }

  //hàm api để lấy số yêu cầu xin công nợ khách hàng chờ Admin duyệt (và QLKD nếu là Admin)
  Future<void> fetchCreditRequests() async {
    final isAdmin = _userController.canViewAll;
    if (isAdmin) {
      await Future.wait([
        fetchBadgeCount(
          badgeCount: numberCreditRequest,
          fetcher: () => BadgeService().countCreditRequest(type: "admin"),
        ),
        fetchSaleManagerCreditRequests(),
      ]);
      return;
    }

    if (_userController.canView(departments: ["Sale"], roles: ["manager"], requireDept: true)) {
      await fetchSaleManagerCreditRequests();
    }
  }

  //hàm api để lấy số yêu cầu xin công nợ khách hàng chờ Quản lý Kinh doanh duyệt (pending)
  Future<void> fetchSaleManagerCreditRequests() async {
    await fetchBadgeCount(
      badgeCount: numberSaleManagerCreditRequest,
      fetcher: () => BadgeService().countCreditRequest(type: "manager"),
    );
  }

  void clearAllBadge() {
    numberPendingApproval.value = 0;
    numberOrderPendingPlanning.value = 0;
    numberPlanDeliveryConfirm.value = 0;
    numberPlanningStop.value = 0;
    numberPaperWaiting.value = 0;
    numberBoxWaiting.value = 0;
    numberDeliveryRequest.value = 0;
    numberPrepareGoods.value = 0;
    numberScrapWaiting.value = 0;
    numberScrapRejected.value = 0;
    numberDebtDeduction.value = 0;
    numberCreditRequest.value = 0;
    numberSaleManagerCreditRequest.value = 0;
  }
}

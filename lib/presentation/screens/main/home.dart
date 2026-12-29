import "package:dongtam/presentation/screens/main/admin/admin_action_plan.dart";
import "package:dongtam/presentation/screens/main/admin/admin_position.dart";
import "package:dongtam/presentation/screens/main/admin/toptab/top_tab_admin_paper_code.dart";
import "package:dongtam/presentation/screens/main/admin/toptab/top_tab_admin_paper_type.dart";
import "package:dongtam/presentation/screens/main/admin/toptab/top_tab_delivery_time.dart";
import "package:dongtam/presentation/screens/main/debt/customer_credit_request.dart";
import "package:dongtam/presentation/screens/main/debt/debt_deduction_request.dart";
import "package:dongtam/presentation/screens/main/planning/requirement/paper_requirements.dart";
import "package:dongtam/presentation/screens/main/report/report_debt_deduction.dart";
import "package:dongtam/presentation/screens/main/synthetic/report/errorProduction/top_tab_err_production.dart";
import "package:dongtam/presentation/screens/main/synthetic/report/sales/top_tab_synthetic_revenue.dart";
import "package:dongtam/presentation/screens/main/synthetic/report/production/synthetic_production_report.dart";
import "package:dongtam/presentation/screens/main/warehouse/top_tab_inventory.dart";
import "package:dongtam/service/quality_control_service.dart";
import "package:get/get.dart";
import "package:flutter/material.dart";
import "package:google_fonts/google_fonts.dart";
import "package:dongtam/service/auth_service.dart";
import "package:dongtam/service/customer_service.dart";
import "package:dongtam/service/order_service.dart";
import "package:dongtam/service/product_service.dart";
import "package:dongtam/socket/socket_service.dart";
import "package:page_transition/page_transition.dart";
import "package:dongtam/utils/logger/app_logger.dart";
import "package:dongtam/utils/helper/custom_title_bar.dart";
import "package:dongtam/utils/color/theme_picker_color.dart";
import "package:dongtam/data/controller/user_controller.dart";
import "package:dongtam/presentation/screens/auth/login.dart";
import "package:dongtam/utils/handleError/show_snack_bar.dart";
import "package:dongtam/utils/helper/home/sidebar_config.dart";
import "package:dongtam/data/controller/theme_controller.dart";
import "package:dongtam/data/controller/badges_controller.dart";
import "package:dongtam/utils/helper/home/leaf_menu_config.dart";
import "package:dongtam/data/controller/sidebar_controller.dart";
import "package:dongtam/utils/storage/secure_storage_service.dart";
import "package:dongtam/utils/helper/home/sidebar_three_level.dart";
import "package:dongtam/data/controller/notification_controller.dart";
import "package:dongtam/data/controller/unsaved_change_controller.dart";
import "package:dongtam/presentation/screens/main/product/product.dart";
import "package:dongtam/presentation/screens/main/admin/admin_order.dart";
import "package:dongtam/presentation/screens/main/employee/employee.dart";
import "package:dongtam/presentation/screens/main/customer/customer.dart";
import "package:dongtam/presentation/screens/main/dashboard/dashboard.dart";
import "package:dongtam/presentation/screens/main/order/top_tab_order.dart";
import "package:dongtam/presentation/screens/main/admin/admin_criteria.dart";
import "package:dongtam/presentation/screens/main/admin/admin_mange_user.dart";
import "package:dongtam/presentation/screens/main/planning/plan_delivery_confirm.dart";
import "package:dongtam/presentation/screens/main/planning/planning_stop.dart";
import "package:dongtam/presentation/screens/main/synthetic/synthetic_order.dart";
import "package:dongtam/presentation/screens/main/warehouse/outbound_history.dart";
import "package:dongtam/presentation/screens/main/debt/debt_customer_summary.dart";
import "package:dongtam/presentation/screens/main/delivery/delivery_schedule.dart";
import "package:dongtam/presentation/screens/main/delivery/delivery_planning.dart";
import "package:dongtam/presentation/screens/main/manufacture/paper_production.dart";
import "package:dongtam/presentation/screens/main/planning/waiting_for_planing.dart";
import "package:dongtam/presentation/screens/main/synthetic/synthetic_planning.dart";
import "package:dongtam/presentation/screens/main/manufacture/scrap_report_paper.dart";
import "package:dongtam/presentation/screens/main/admin/toptab/top_tab_admin_box.dart";
import "package:dongtam/presentation/screens/main/warehouse/liquidation_inventory.dart";
import "package:dongtam/presentation/screens/main/delivery/delivery_estimate_time.dart";
import "package:dongtam/presentation/screens/main/delivery/delivery_prepare_goods.dart";
import "package:dongtam/presentation/screens/main/admin/toptab/top_tab_admin_paper.dart";
import "package:dongtam/presentation/screens/main/QC/waitingCheck/waiting_check_box.dart";
import "package:dongtam/presentation/screens/main/manufacture/box_production.dart";
import "package:dongtam/presentation/screens/main/QC/waitingCheck/waiting_check_paper.dart";
import "package:dongtam/presentation/screens/main/admin/toptab/top_tab_admin_criteria_check.dart";
import "package:dongtam/presentation/screens/main/QC/waitingCheck/waiting_check_scrap_report.dart";
import "package:dongtam/presentation/screens/main/QC/inspectionCheck/top_tab_inspection_check.dart";
import "package:dongtam/presentation/screens/main/report/reportPlanning/top_tab_history_report.dart";
import "package:dongtam/presentation/screens/main/report/reportWarehouse/report_inbound_history.dart";
import "package:dongtam/presentation/screens/main/planning/production_queue/production_queue_box.dart";
import "package:dongtam/presentation/screens/main/planning/production_queue/production_queue_paper.dart";
import "package:dongtam/presentation/screens/main/report/reportInspection/top_tab_inspection_report.dart";

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  // true: bật cache menu, false: build lại menu mỗi lần reload khi dev
  static const bool _enableMenuCache = true;

  List<Widget>? _cachedPages;
  List<SidebarItem>? _cachedMenuConfigs;

  final AuthService authService = AuthService();
  final socketService = SocketService();

  final userController = Get.find<UserController>();
  final themeController = Get.find<ThemeController>();
  final badgesController = Get.find<BadgesController>();
  final notiController = Get.find<NotificationController>();

  final sidebarController = Get.put(SidebarController());
  final unsavedChangeController = Get.put(UnsavedChangeController());

  bool _isSidebarOpen = false;
  bool isQC = false;

  static const double _sidebarOpenWidth = 310;
  static const double _sidebarCollapsedWidth = 65;

  @override
  void initState() {
    super.initState();
    isQC = userController.canAccess(departments: ["QC"], permissions: ["QC"], requireDept: true);

    if (_enableMenuCache) {
      _cachedPages = _initPages();
      _cachedMenuConfigs = getSidebarConfigs(badgesController, () => showThemeColorDialog(context));
    }
  }

  List<Widget> get _pages => _enableMenuCache ? (_cachedPages ??= _initPages()) : _initPages();

  List<SidebarItem> get _menuConfigs =>
      _enableMenuCache
          ? (_cachedMenuConfigs ??= getSidebarConfigs(
            badgesController,
            () => showThemeColorDialog(context),
          ))
          : getSidebarConfigs(badgesController, () => showThemeColorDialog(context));

  List<Widget> getAppPages() {
    return const [
      DashboardPage(),
      SyntheticPlanning(),
      ProductionQueuePaper(),
      ProductionQueueBox(),
      ScrapReportPaper(),
      TopTabHistoryReport(),
      ReportInboundHistory(),
      TopTabInspectionReport(),
      SyntheticProductionReport(),
      TopTabAdminErrProduction(),
      AdminOrder(),
      TopTabOrder(),
      CustomerPage(),
      ProductPage(),
      DebtDeductionRequest(),
      CustomerCreditRequestScreen(),
      AdminCustomerCreditRequestScreen(),
      DeliveryEstimateTime(),
      DebtCustomerSummary(),
      TopTabSyntheticRevenue(),
      TopTabBusinessRevenue(),
      TopTabAdminRevenue(),
      OutboundHistory(),
      TopTabInventory(),
      DeliveryPlanning(),
      DeliverySchedule(),
      DeliveryPrepareGoods(),
      WaitingForPlanning(),
      PlanDeliveryConfirmScreen(),
      PlanningStop(),
      PaperRequirements(),
      SyntheticOrder(),
      WaitingCheckPaper(),
      WaitingCheckBox(),
      WaitingCheckScrapReport(),
      TopTabInspectionCheck(),
      LiquidationInventory(),
      Employee(),
      TopTabAdminPaper(),
      TopTabAdminBox(),
      AdminMangeUser(),
      AdminPosition(),
      TopTabDeliveryTime(),
      TopTabAdminPaperType(),
      TopTabAdminPaperCode(),
      AdminCriteria(),
      TopTabCriteriaCheck(),
      AdminActionPlanPage(),
      PaperProduction(),
      BoxProduction(),
      ReportDebtDeduction(),
    ];
  }

  // build danh sách pages dựa vào quyền/role
  List<Widget> _initPages() => getAppPages();

  //sidebar
  Widget buildSidebar() {
    final pages = _pages;

    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTap: () {
        if (!_isSidebarOpen) {
          setState(() => _isSidebarOpen = true);
        }
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: _isSidebarOpen ? _sidebarOpenWidth : _sidebarCollapsedWidth,
        decoration: BoxDecoration(color: themeController.currentColor.value), //theme sidebar

        child: Material(
          color: Colors.transparent,
          child: Column(
            children: [
              const SizedBox(height: 8),

              if (_isSidebarOpen)
                _buildLogoSection()
              else
                Padding(
                  padding: const EdgeInsets.only(top: 8, bottom: 6),
                  child: Image.asset("assets/images/logoDT.png", width: 40, height: 40),
                ),
              SizedBox(height: _isSidebarOpen ? 8 : 16),

              Expanded(
                child: SingleChildScrollView(
                  physics: const ClampingScrollPhysics(),
                  child: _buildMenuList(pages),
                ),
              ),

              const Divider(color: Colors.white70, height: 1),
              _buildLogoutSection(),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMenuList(List<Widget> pages) {
    return SidebarThreeLevel(
      isSidebarOpen: _isSidebarOpen,
      onSidebarToggle: (open) {
        setState(() => _isSidebarOpen = open);
      },
      pages: pages,
      menuConfigs: _menuConfigs,
    );
  }

  //logo DT
  Widget _buildLogoSection() {
    return ClipRect(
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        physics: const NeverScrollableScrollPhysics(),
        child: SizedBox(
          width: _sidebarOpenWidth,
          child: Column(
            children: [
              Image.asset("assets/images/logoDT.png", width: 150, height: 150),
              const SizedBox(height: 5),
              Text(
                "Bao Bì Đồng Tâm",
                style: GoogleFonts.inter(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              _buildUserBadge(),
              const SizedBox(height: 12),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 16),
                child: Divider(color: Colors.white24, height: 1),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildUserBadge() {
    return Obx(() {
      final isAdmin = userController.isAdmin;
      final fullName = userController.fullName.value.trim();

      if (fullName.isEmpty) {
        return const SizedBox.shrink();
      }

      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.16),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.white.withValues(alpha: 0.28)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                isAdmin ? Icons.admin_panel_settings_outlined : Icons.person_outline,
                color: Colors.white,
                size: 16,
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  "Xin Chào: $fullName",
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    });
  }

  //logout
  Widget _buildLogoutSection() {
    return _isSidebarOpen
        ? Material(
          color: Colors.transparent,
          child: ListTile(
            leading: const Icon(Icons.logout, color: Colors.white),
            title: const Text("Đăng xuất", style: TextStyle(color: Colors.white, fontSize: 18)),
            onTap: () => {logout(), badgesController.stopTimer()},
            contentPadding: const EdgeInsets.symmetric(horizontal: 16),
          ),
        )
        : const Padding(
          padding: EdgeInsets.symmetric(vertical: 12),
          child: Center(child: Icon(Icons.logout, color: Colors.white)),
        );
  }

  void logout() async {
    try {
      if (isQC) {
        try {
          await QualityControlService().endShift();
        } catch (qcError) {
          AppLogger.e("Lỗi kết thúc ca QC, tiếp tục đăng xuất...", error: qcError);
        }
      }

      // Dọn dẹp dữ liệu controller & cache in-memory trước khi xoá khỏi memory
      badgesController.clearAllBadge();
      CustomerService.invalidateAllCustomersCache();
      ProductService.invalidateAllProductsCache();
      OrderService.invalidatePaperCodeCache();

      final secureStorage = SecureStorageService();
      await secureStorage.clearAll();

      await authService.logout();
      sidebarController.reset();

      socketService.off("updateBadgeCount");
      socketService.disconnect();

      if (Get.isRegistered<BadgesController>()) {
        Get.delete<BadgesController>(force: true);
        AppLogger.i("BadgesController has been forcibly terminated.");
      }

      if (Get.isRegistered<NotificationController>()) {
        Get.delete<NotificationController>(force: true);
        AppLogger.i("NotificationController has been forcibly terminated.");
      }

      if (!mounted) return;
      showSnackBarSuccess(context, "Đăng xuất thành công");

      Navigator.pushAndRemoveUntil(
        context,
        PageTransition(
          type: PageTransitionType.fade,
          duration: Duration(milliseconds: 500),
          child: LoginScreen(),
        ),
        (route) => false,
      );
    } catch (e, s) {
      AppLogger.e("Lỗi khi đăng xuất", error: e, stackTrace: s);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: themeController.currentColor.value, //theme title bar
      body: Column(
        children: [
          const CustomTitleBar(),

          Expanded(
            child: Stack(
              children: [
                Row(
                  children: [
                    buildSidebar(),

                    Expanded(
                      child: Container(
                        decoration: const BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.only(topLeft: Radius.circular(12)),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: Obx(() {
                          final pages = _pages;
                          final index = sidebarController.selectedIndex.value;

                          Widget page;
                          if (index < 0 || index >= pages.length) {
                            page = Center(
                              key: const ValueKey("not_found"),
                              child: const Text("Trang không tồn tại"),
                            );
                          } else {
                            page = Container(key: ValueKey(index), child: pages[index]);
                          }

                          return AnimatedSwitcher(
                            duration: const Duration(milliseconds: 400),
                            transitionBuilder: (child, animation) {
                              final offsetAnimation = Tween<Offset>(
                                begin: const Offset(0.05, 0),
                                end: Offset.zero,
                              ).animate(
                                CurvedAnimation(parent: animation, curve: Curves.easeInOut),
                              );

                              return FadeTransition(
                                opacity: animation,
                                child: SlideTransition(position: offsetAnimation, child: child),
                              );
                            },
                            child: page,
                          );
                        }),
                      ),
                    ),
                  ],
                ),

                // OVERLAY: Bắt click ngoài sidebar để tự đóng
                if (_isSidebarOpen)
                  Positioned(
                    left: _sidebarOpenWidth,
                    top: 0,
                    right: 0,
                    bottom: 0,
                    child: GestureDetector(
                      behavior: HitTestBehavior.translucent,
                      onTap: () {
                        setState(() => _isSidebarOpen = false);
                      },
                      child: const SizedBox.expand(),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

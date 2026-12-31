import 'package:dongtam/data/controller/badges_controller.dart';
import 'package:dongtam/data/controller/notification_controller.dart';
import 'package:dongtam/presentation/components/dialog/other/dialog_show_notification.dart';
import 'package:dongtam/presentation/screens/main/QC/inspectionCheck/top_tab_inspection_check.dart';
import 'package:dongtam/presentation/screens/main/QC/waitingCheck/waiting_check_box.dart';
import 'package:dongtam/presentation/screens/main/QC/waitingCheck/waiting_check_paper.dart';
import 'package:dongtam/presentation/screens/main/QC/waitingCheck/waiting_check_scrap_report.dart';
import 'package:dongtam/presentation/screens/main/admin/admin_action_plan.dart';
import 'package:dongtam/presentation/screens/main/admin/admin_criteria.dart';
import 'package:dongtam/presentation/screens/main/admin/admin_mange_user.dart';
import 'package:dongtam/presentation/screens/main/admin/admin_order.dart';
import 'package:dongtam/presentation/screens/main/admin/admin_position.dart';
import 'package:dongtam/presentation/screens/main/admin/toptab/top_tab_admin_box.dart';
import 'package:dongtam/presentation/screens/main/admin/toptab/top_tab_admin_criteria_check.dart';
import 'package:dongtam/presentation/screens/main/admin/toptab/top_tab_admin_paper.dart';
import 'package:dongtam/presentation/screens/main/admin/toptab/top_tab_admin_paper_code.dart';
import 'package:dongtam/presentation/screens/main/admin/toptab/top_tab_admin_paper_type.dart';
import 'package:dongtam/presentation/screens/main/admin/toptab/top_tab_delivery_time.dart';
import 'package:dongtam/presentation/screens/main/customer/customer.dart';
import 'package:dongtam/presentation/screens/main/dashboard/dashboard.dart';
import 'package:dongtam/presentation/screens/main/debt/customer_credit_request.dart';
import 'package:dongtam/presentation/screens/main/debt/debt_customer_summary.dart';
import 'package:dongtam/presentation/screens/main/debt/debt_deduction_request.dart';
import 'package:dongtam/presentation/screens/main/delivery/delivery_estimate_time.dart';
import 'package:dongtam/presentation/screens/main/delivery/delivery_planning.dart';
import 'package:dongtam/presentation/screens/main/delivery/delivery_prepare_goods.dart';
import 'package:dongtam/presentation/screens/main/delivery/delivery_schedule.dart';
import 'package:dongtam/presentation/screens/main/employee/employee.dart';
import 'package:dongtam/presentation/screens/main/manufacture/box_production.dart';
import 'package:dongtam/presentation/screens/main/manufacture/paper_production.dart';
import 'package:dongtam/presentation/screens/main/manufacture/scrap_report_paper.dart';
import 'package:dongtam/presentation/screens/main/order/top_tab_order.dart';
import 'package:dongtam/presentation/screens/main/planning/plan_delivery_confirm.dart';
import 'package:dongtam/presentation/screens/main/planning/planning_stop.dart';
import 'package:dongtam/presentation/screens/main/planning/production_queue/production_queue_box.dart';
import 'package:dongtam/presentation/screens/main/planning/production_queue/production_queue_paper.dart';
import 'package:dongtam/presentation/screens/main/planning/requirement/paper_requirements.dart';
import 'package:dongtam/presentation/screens/main/planning/waiting_for_planing.dart';
import 'package:dongtam/presentation/screens/main/product/product.dart';
import 'package:dongtam/presentation/screens/main/report/reportInspection/top_tab_inspection_report.dart';
import 'package:dongtam/presentation/screens/main/report/reportPlanning/top_tab_history_report.dart';
import 'package:dongtam/presentation/screens/main/report/reportWarehouse/report_inbound_history.dart';
import 'package:dongtam/presentation/screens/main/report/report_debt_deduction.dart';
import 'package:dongtam/presentation/screens/main/synthetic/report/errorProduction/top_tab_err_production.dart';
import 'package:dongtam/presentation/screens/main/synthetic/report/production/synthetic_production_report.dart';
import 'package:dongtam/presentation/screens/main/synthetic/report/sales/top_tab_synthetic_revenue.dart';
import 'package:dongtam/presentation/screens/main/synthetic/synthetic_order.dart';
import 'package:dongtam/presentation/screens/main/synthetic/synthetic_planning.dart';
import 'package:dongtam/presentation/screens/main/warehouse/liquidation_inventory.dart';
import 'package:dongtam/presentation/screens/main/warehouse/outbound_history.dart';
import 'package:dongtam/presentation/screens/main/warehouse/top_tab_inventory.dart';
import 'package:dongtam/utils/helper/home/leaf_menu_config.dart';
import 'package:dongtam/utils/helper/home/page_rule.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:material_symbols_icons/material_symbols_icons.dart';

class AppMenuCatalog {
  final BadgesController badges;
  final VoidCallback onChangeTheme;
  final NotificationController notifController;

  AppMenuCatalog({
    required this.badges,
    required this.onChangeTheme,
    required this.notifController,
  });

  LeafMenuConfig _leaf(
    IconData icon,
    String label, {
    Type? page,
    RxInt? badge,
    bool includeInParentBadge = true,
    VoidCallback? onTap,
    PageRule? rule,
  }) => LeafMenuConfig(
    icon: icon,
    label: label,
    pageType: page,
    badge: badge,
    includeInParentBadge: includeInParentBadge,
    onTap: onTap,
    rule: rule,
  );

  // --- SYSTEM ---
  LeafMenuConfig dashboard([PageRule? rule]) =>
      _leaf(Icons.dashboard, "Dashboard", page: DashboardPage, rule: rule);

  LeafMenuConfig notification([PageRule? rule]) => _leaf(
    Icons.notifications,
    "Thông Báo",
    page: Container,
    badge: notifController.unreadCount,
    onTap: () {
      notifController.fetchOldNotifications();
      showNotificationDialog(notifController);
    },
    rule: rule,
  );

  LeafMenuConfig changeTheme() => _leaf(Icons.color_lens, "Đổi Màu Theme", onTap: onChangeTheme);

  // --- SYNTHETIC ---
  LeafMenuConfig syntheticOrder([PageRule? rule]) =>
      _leaf(Symbols.orders, "Tổng Hợp Đơn Hàng", page: SyntheticOrder, rule: rule);

  LeafMenuConfig syntheticPlanning([PageRule? rule]) =>
      _leaf(Symbols.dual_screen, "Tổng Hợp Sản Xuất", page: SyntheticPlanning, rule: rule);

  // --- STATISTIC ---
  LeafMenuConfig statRevenue([PageRule? rule]) =>
      _leaf(Symbols.analytics, "Thống Kê Doanh Số", page: TopTabSyntheticRevenue, rule: rule);

  LeafMenuConfig statBusinessRevenue([PageRule? rule]) =>
      _leaf(Symbols.analytics, "Thống Kê Doanh Số", page: TopTabBusinessRevenue, rule: rule);

  LeafMenuConfig statAdminRevenue([PageRule? rule]) =>
      _leaf(Symbols.analytics, "Thống Kê Doanh Số", page: TopTabAdminRevenue, rule: rule);

  LeafMenuConfig statProduction([PageRule? rule]) => _leaf(
    Symbols.precision_manufacturing,
    "Thống Kê Sản Xuất",
    page: SyntheticProductionReport,
    rule: rule,
  );

  LeafMenuConfig statErrProduction([PageRule? rule]) => _leaf(
    Symbols.engineering,
    "Thống Kê Lỗi Vận Hành",
    page: TopTabAdminErrProduction,
    rule: rule,
  );

  // --- HISTORY / REPORT ---
  LeafMenuConfig historyProduction([PageRule? rule]) =>
      _leaf(Icons.article, "Lịch Sử Sản Xuất", page: TopTabHistoryReport, rule: rule);

  LeafMenuConfig historyInbound([PageRule? rule]) => _leaf(
    Icons.production_quantity_limits_outlined,
    "Lịch Sử Nhập Kho",
    page: ReportInboundHistory,
    rule: rule,
  );

  LeafMenuConfig historyInspection([PageRule? rule]) => _leaf(
    Icons.engineering_outlined,
    "Lịch Sử Kiểm Hàng",
    page: TopTabInspectionReport,
    rule: rule,
  );

  LeafMenuConfig historyPayment([PageRule? rule]) =>
      _leaf(Icons.payment_outlined, "Lịch Sử Thanh Toán", page: ReportDebtDeduction, rule: rule);

  // --- HR & INVENTORY ---
  LeafMenuConfig employee([PageRule? rule]) =>
      _leaf(Symbols.people_outline, "Nhân Viên", page: Employee, rule: rule);

  LeafMenuConfig outboundHistory([PageRule? rule]) =>
      _leaf(Symbols.lab_profile, "Xuất Kho", page: OutboundHistory, rule: rule);

  LeafMenuConfig inventoryFinished([PageRule? rule]) =>
      _leaf(Symbols.garage_home, "Tồn Kho", page: TopTabInventory, rule: rule);

  LeafMenuConfig inventoryLiquidation([PageRule? rule]) =>
      _leaf(Symbols.garage_home, "Kho Thanh Lý", page: LiquidationInventory, rule: rule);

  // --- DEBT & DELIVERY ---
  LeafMenuConfig debtCustomer([PageRule? rule]) => _leaf(
    Symbols.account_balance_wallet,
    "Công Nợ Khách Hàng",
    page: DebtCustomerSummary,
    rule: rule,
  );

  LeafMenuConfig debtDeductionRequest([PageRule? rule]) => _leaf(
    Icons.payment_outlined,
    "Thanh Toán và Cọc Tiền",
    page: DebtDeductionRequest,
    badge: badges.numberDebtDeduction,
    rule: rule,
  );

  LeafMenuConfig customerCreditRequest([PageRule? rule, bool showManagerBadge = false]) => _leaf(
    Symbols.request_quote,
    "Hạn Mức Chờ Duyệt",
    page: CustomerCreditRequestScreen,
    badge: showManagerBadge ? badges.numberSaleManagerCreditRequest : null,
    rule: rule,
  );

  LeafMenuConfig adminCustomerCreditRequest([PageRule? rule]) => _leaf(
    Symbols.request_quote,
    "Công Nợ Chờ Duyệt",
    page: AdminCustomerCreditRequestScreen,
    badge: badges.numberCreditRequest,
    rule: rule,
  );

  LeafMenuConfig registerDelivery([PageRule? rule]) =>
      _leaf(Symbols.pending_actions, "Đăng Ký Giao Hàng", page: DeliveryEstimateTime, rule: rule);

  LeafMenuConfig deliveryPlanning([PageRule? rule]) => _leaf(
    Symbols.calendar_add_on,
    "Xếp Xe Giao Hàng",
    page: DeliveryPlanning,
    badge: badges.numberDeliveryRequest,
    rule: rule,
  );

  LeafMenuConfig deliverySchedule([PageRule? rule]) =>
      _leaf(Symbols.schedule, "Lịch Giao Hàng", page: DeliverySchedule, rule: rule);

  LeafMenuConfig deliveryPrepareGood([PageRule? rule]) => _leaf(
    Symbols.local_shipping,
    "Lệnh Xuất Hàng",
    page: DeliveryPrepareGoods,
    badge: badges.numberPrepareGoods,
    rule: rule,
  );

  // --- ORDER & MASTER DATA ---
  LeafMenuConfig adminOrder([PageRule? rule]) => _leaf(
    Icons.gavel,
    "Duyệt Đơn",
    page: AdminOrder,
    badge: badges.numberPendingApproval,
    rule: rule,
  );

  LeafMenuConfig order([PageRule? rule]) =>
      _leaf(Icons.assignment_turned_in, "Đơn Hàng", page: TopTabOrder, rule: rule);

  LeafMenuConfig customer([PageRule? rule]) =>
      _leaf(Icons.person, "Danh Sách Khách Hàng", page: CustomerPage, rule: rule);

  LeafMenuConfig product([PageRule? rule]) =>
      _leaf(Icons.inventory_2, "Danh Mục Sản Phẩm", page: ProductPage, rule: rule);

  // --- OPERATION & MANUFACTURE ---
  LeafMenuConfig planDeliveryConfirm([PageRule? rule]) => _leaf(
    Icons.schedule_send_rounded,
    "Xác Nhận Ngày Giao",
    page: PlanDeliveryConfirmScreen,
    badge: badges.numberPlanDeliveryConfirm,
    rule: rule,
  );

  LeafMenuConfig waitingForPlanning([PageRule? rule]) => _leaf(
    Icons.outbox_rounded,
    "Chờ Lên Kế Hoạch",
    page: WaitingForPlanning,
    badge: badges.numberOrderPendingPlanning,
    rule: rule,
  );

  LeafMenuConfig planningPaper([PageRule? rule]) =>
      _leaf(Icons.article, "Sản Xuất Giấy Tấm", page: ProductionQueuePaper, rule: rule);

  LeafMenuConfig planningBox([PageRule? rule]) =>
      _leaf(Icons.view_in_ar, "Sản Xuất Công Đoạn 2", page: ProductionQueueBox, rule: rule);

  LeafMenuConfig planningStop([PageRule? rule]) => _leaf(
    Icons.queue,
    "Hàng Chờ Xử Lý",
    page: PlanningStop,
    badge: badges.numberPlanningStop,
    rule: rule,
  );

  LeafMenuConfig paperRequirement([PageRule? rule]) =>
      _leaf(Icons.queue, "Định Mức Giấy Sản Xuất", page: PaperRequirements, rule: rule);

  LeafMenuConfig paperProduction([PageRule? rule]) =>
      _leaf(Icons.article, "Sản Xuất Giấy Tấm", page: PaperProduction, rule: rule);

  LeafMenuConfig boxProduction([PageRule? rule]) =>
      _leaf(Symbols.package_2, "Sản Xuất Công Đoạn 2", page: BoxProduction, rule: rule);

  LeafMenuConfig scrapReport([PageRule? rule]) => _leaf(
    Symbols.delete_sweep,
    "Báo Cáo Phế Liệu",
    page: ScrapReportPaper,
    badge: badges.numberScrapRejected,
    includeInParentBadge: false,
    rule: rule,
  );

  // --- QC ---
  LeafMenuConfig waitingCheckPaper([PageRule? rule]) => _leaf(
    Icons.article,
    "Giấy Tấm Chờ Kiểm",
    page: WaitingCheckPaper,
    badge: badges.numberPaperWaiting,
    rule: rule,
  );

  LeafMenuConfig waitingCheckBox([PageRule? rule]) => _leaf(
    Symbols.package_2,
    "Thùng Chờ Kiểm",
    page: WaitingCheckBox,
    badge: badges.numberBoxWaiting,
    rule: rule,
  );

  LeafMenuConfig waitingCheckScrap([PageRule? rule]) => _leaf(
    Symbols.delete_sweep,
    "Phế Liệu Chờ Kiểm",
    page: WaitingCheckScrapReport,
    badge: badges.numberScrapWaiting,
    rule: rule,
  );

  // Lưu ý: chỗ này code cũ bạn đang gắn badge: badges.numberScrapWaiting (có vẻ bị copy nhầm từ trên)
  LeafMenuConfig inspectionCheck([PageRule? rule]) => _leaf(
    Symbols.precision_manufacturing,
    "Tiến Trình Sản Xuất",
    page: TopTabInspectionCheck,
    badge: badges.numberScrapWaiting,
    rule: rule,
  );

  // --- ADMIN ---
  LeafMenuConfig vehicleAnddeliveryTime([PageRule? rule]) =>
      _leaf(Icons.gif_box, "Thời Gian và Xe GH", page: TopTabDeliveryTime, rule: rule);

  LeafMenuConfig adminPaper([PageRule? rule]) =>
      _leaf(Icons.gif_box, "Máy Sóng và Phế Liệu", page: TopTabAdminPaper, rule: rule);

  LeafMenuConfig adminBox([PageRule? rule]) =>
      _leaf(Icons.gif_box, "In Ấn và Phế Liệu", page: TopTabAdminBox, rule: rule);

  LeafMenuConfig adminUser([PageRule? rule]) =>
      _leaf(Icons.people, "Người Dùng", page: AdminMangeUser, rule: rule);

  LeafMenuConfig adminPosition([PageRule? rule]) =>
      _leaf(Icons.badge, "Chức Vụ Công Ty", page: AdminPosition, rule: rule);

  LeafMenuConfig adminPaperType([PageRule? rule]) =>
      _leaf(Symbols.category, "Phân Loại Giấy", page: TopTabAdminPaperType, rule: rule);

  LeafMenuConfig adminPaperCode([PageRule? rule]) =>
      _leaf(Symbols.category, "Phân Loại Mã Giấy", page: TopTabAdminPaperCode, rule: rule);

  LeafMenuConfig adminCriteria([PageRule? rule]) =>
      _leaf(Icons.rule, "Kiểm Tra Thành Phẩm", page: AdminCriteria, rule: rule);

  LeafMenuConfig adminCriteriaCheck([PageRule? rule]) =>
      _leaf(Icons.rule, "Tiến Trình Sản Xuất", page: TopTabCriteriaCheck, rule: rule);

  LeafMenuConfig actionPlan([PageRule? rule]) =>
      _leaf(Icons.event_note, "Kế Hoạch Hành Động", page: AdminActionPlanPage, rule: rule);
}

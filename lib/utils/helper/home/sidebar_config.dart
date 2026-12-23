import 'package:dongtam/data/controller/badges_controller.dart';
import 'package:dongtam/data/controller/notification_controller.dart';
import 'package:dongtam/utils/helper/home/app_menu_catalog.dart';
import 'package:dongtam/utils/helper/home/leaf_menu_config.dart';
import 'package:dongtam/utils/helper/home/page_rule.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:material_symbols_icons/material_symbols_icons.dart';

List<SidebarItem> getSidebarConfigs(BadgesController badges, VoidCallback onChangeTheme) {
  final c = AppMenuCatalog(
    badges: badges,
    onChangeTheme: onChangeTheme,
    notifController: Get.find<NotificationController>(),
  );

  // Các cụm dùng chung nhiều phòng ban
  GroupMenuConfig waitingCheckGroup([String label = "Hàng Chờ Kiểm"]) => GroupMenuConfig(
    icon: Icons.schedule,
    label: label,
    items: [c.waitingCheckPaper(), c.waitingCheckBox()],
  );

  List<LeafMenuConfig> inventoryItems() => [c.inventoryFinished(), c.inventoryLiquidation()];
  List<LeafMenuConfig> deliveryExecItems() => [c.deliverySchedule(), c.deliveryPrepareGood()];
  List<LeafMenuConfig> prodStatAndHistory() => [
    c.statProduction(),
    c.historyProduction(),
    c.historyInbound(),
  ];

  return [
    c.dashboard(),
    c.notification(),

    //Synthetic
    DepartmentMenuConfig(
      icon: Icons.analytics,
      label: "Báo Cáo & Tổng Hợp",
      rule: const PageRule(roles: ["admin", "manager"]),
      children: [
        GroupMenuConfig(
          icon: Icons.stacked_bar_chart,
          label: "Tổng Hợp",
          items: [
            c.syntheticOrder(),
            c.syntheticPlanning(),
            c.statRevenue(),
            c.statProduction(),
            c.actionPlan(),
          ],
        ),
        GroupMenuConfig(
          icon: Icons.folder_shared,
          label: "Lịch Sử",
          items: [c.historyInspection(), c.historyPayment()],
        ),
      ],
    ),

    //HR
    DepartmentMenuConfig(
      icon: Icons.people,
      label: "Nhân Sự",
      rule: const PageRule(departments: ["HR"], requireDept: true),
      children: [c.employee()],
    ),

    //Accountant
    DepartmentMenuConfig(
      label: "Kế Toán",
      icon: Icons.account_balance_wallet,
      rule: const PageRule(departments: ["Accountant"], requireDept: true),
      children: [
        c.syntheticOrder(),
        c.syntheticPlanning(),
        c.statRevenue(),
        c.debtCustomer(),
        c.debtDeductionRequest(),
        c.historyPayment(),
        c.outboundHistory(),
        ...inventoryItems(),
        ...deliveryExecItems(),
        ...prodStatAndHistory(),
      ],
    ),

    //Sale
    DepartmentMenuConfig(
      label: "Kinh Doanh",
      icon: Icons.business,
      rule: const PageRule(departments: ["Sale"], requireDept: true),
      children: [
        c.order(),
        c.adminOrder(const PageRule(roles: ["manager"])),
        c.registerDelivery(),
        c.customer(),
        c.product(),
        c.statBusinessRevenue(),
        c.syntheticOrder(),

        // debt
        GroupMenuConfig(
          icon: Icons.account_balance_wallet,
          label: "Công Nợ",
          items: [
            c.debtCustomer(),
            c.customerCreditRequest(null, true),
            c.debtDeductionRequest(),
            c.historyPayment(),
          ],
        ),

        //warehouse
        GroupMenuConfig(
          icon: Icons.warehouse,
          label: "Tồn Kho",
          items: [c.outboundHistory(), ...inventoryItems()],
        ),

        c.planningStop(),
        waitingCheckGroup(),

        //planning
        GroupMenuConfig(
          icon: Icons.schedule,
          label: "Kế Hoạch",
          items: [
            c.waitingForPlanning(),
            c.paperProduction(),
            c.boxProduction(),
            c.deliveryPlanning(),
            ...deliveryExecItems(),
          ],
        ),
      ],
    ),

    //Operation
    DepartmentMenuConfig(
      icon: Icons.business_center,
      label: "Nghiệp Vụ",
      rule: const PageRule(departments: ["Operation"], requireDept: true),
      children: [
        GroupMenuConfig(
          icon: Icons.schedule,
          label: "Kế Hoạch",
          items: [
            c.order(),
            c.planDeliveryConfirm(
              const PageRule(departments: ["Operation"], permissions: ["plan"], requireDept: true),
            ),
            c.waitingForPlanning(),
            c.planningPaper(),
            c.planningBox(),
            c.deliveryPlanning(),
            c.deliverySchedule(),
            c.registerDelivery(),
          ],
        ),
        c.planningStop(),
        c.paperRequirement(),
        c.syntheticOrder(),
        c.statRevenue(),
        ...prodStatAndHistory(),
        GroupMenuConfig(
          icon: Icons.precision_manufacturing,
          label: "Sản Xuất",
          items: [c.paperProduction(), c.boxProduction()],
        ),
        waitingCheckGroup(),
        GroupMenuConfig(
          icon: Icons.warehouse,
          label: "Tồn Kho",
          items: [c.outboundHistory(), ...inventoryItems()],
        ),
      ],
    ),

    //Production
    DepartmentMenuConfig(
      icon: Icons.precision_manufacturing,
      label: "Sản Xuất",
      rule: const PageRule(departments: ["Production"], requireDept: true),
      children: [
        c.syntheticPlanning(),
        c.paperProduction(),
        c.boxProduction(),
        c.scrapReport(),
        c.historyProduction(),
        c.historyInbound(),
        c.historyInspection(),
        c.statProduction(),
        c.statErrProduction(),
      ],
    ),

    //QC
    DepartmentMenuConfig(
      icon: Icons.fact_check,
      label: "Chất Lượng",
      rule: const PageRule(departments: ["QC"], requireDept: true),
      children: [
        c.inspectionCheck(),
        waitingCheckGroup("Kiểm Hàng Nhập Kho"),
        c.waitingCheckScrap(),
        GroupMenuConfig(
          icon: Icons.analytics_outlined,
          label: "Thống Kê",
          items: [c.statErrProduction(), ...prodStatAndHistory(), c.historyInspection()],
        ),
        ...inventoryItems(),
        ...deliveryExecItems(),
        c.planningStop(),
      ],
    ),

    //Delivery
    DepartmentMenuConfig(
      icon: Icons.local_shipping,
      label: "Kho Vận",
      rule: const PageRule(departments: ["Delivery"], requireDept: true),
      children: [
        GroupMenuConfig(
          label: "Giao Hàng",
          icon: Symbols.airport_shuttle,
          items: [
            c.deliveryPlanning(),
            ...deliveryExecItems(),
            c.outboundHistory(),
            ...inventoryItems(),
          ],
        ),
        waitingCheckGroup(),
        GroupMenuConfig(
          icon: Icons.production_quantity_limits,
          label: "Hàng Chờ Sản Xuất",
          items: [c.paperProduction(), c.boxProduction()],
        ),
      ],
    ),

    //Admin
    DepartmentMenuConfig(
      icon: Icons.admin_panel_settings,
      label: "Quản Trị Hệ Thống",
      rule: const PageRule(roles: ["admin"]),
      children: [
        GroupMenuConfig(
          icon: Icons.settings_applications,
          label: "Danh Mục",
          items: [
            c.adminDeliveryLeadTime(),
            c.adminPaper(),
            c.adminBox(),
            c.adminVehicle(),
            c.adminUser(),
          ],
        ),
        GroupMenuConfig(
          icon: Icons.account_balance_wallet,
          label: "Công Nợ",
          items: [c.debtCustomer(), c.adminCustomerCreditRequest()],
        ),
        GroupMenuConfig(
          icon: Icons.analytics_outlined,
          label: "Thống Kê",
          items: [c.actionPlan(), c.statAdminRevenue(), c.statErrProduction(), c.statProduction()],
        ),
        GroupMenuConfig(
          icon: Icons.category,
          label: "Loại Giấy và NCC",
          items: [c.adminPaperType(), c.adminPaperCode()],
        ),
        GroupMenuConfig(
          icon: Icons.rule_folder,
          label: "Tiêu Chí Kiểm Tra",
          items: [c.adminCriteria(), c.adminCriteriaCheck()],
        ),
      ],
    ),

    c.changeTheme(),
  ];
}

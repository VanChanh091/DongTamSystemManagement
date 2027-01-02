import "package:dongtam/data/controller/user_controller.dart";
import "package:dongtam/data/models/scrap/scrap_pallet_model.dart";
import "package:dongtam/data/models/synthetic/production/production_stage1_report_model.dart";
import "package:dongtam/data/models/user/user_admin_model.dart";
import "package:dongtam/presentation/components/dialog/add/dialog_add_scrap_pallet.dart";
import "package:dongtam/presentation/components/dialog/chart/production_chart_helper.dart";
import "package:dongtam/utils/helper/home/leaf_menu_config.dart";
import "package:dongtam/utils/helper/home/page_rule.dart";
import "package:dongtam/utils/validation/validation_helper.dart";
import "package:flutter/material.dart";
import "package:flutter_test/flutter_test.dart";
import "package:get/get.dart";

void main() {
  group("ValidationHelper.validatePalletScrapQty", () {
    test("chặn rỗng, không phải số, số 0 và số âm; chấp nhận số dương", () {
      expect(ValidationHelper.validatePalletScrapQty(null), "Không được để trống");
      expect(ValidationHelper.validatePalletScrapQty("   "), "Không được để trống");
      expect(ValidationHelper.validatePalletScrapQty("abc"), "Vui lòng nhập một giá trị số hợp lệ");
      expect(
        ValidationHelper.validatePalletScrapQty("0"),
        "Khối lượng phế liệu pallet phải lớn hơn 0",
      );
      expect(
        ValidationHelper.validatePalletScrapQty("-12.5"),
        "Khối lượng phế liệu pallet phải lớn hơn 0",
      );
      expect(ValidationHelper.validatePalletScrapQty("0.5"), isNull);
      expect(ValidationHelper.validatePalletScrapQty("125.75"), isNull);
    });
  });

  group("ScrapPallet Models & ProductionReportModel & ChartHelper", () {
    test("parse DECIMAL dạng String an toàn và kiểm tra cờ canEditOrDelete / canAllocate", () {
      final pending = ScrapPalletReportModel.fromJson({
        "palletScrapId": 1,
        "dayCompleted": "2026-12-01",
        "qtyPalletScrap": "120.50",
        "status": "pending",
        "reportedBy": "An",
      });
      expect(pending.qtyPalletScrap, 120.5);
      expect(pending.canEditOrDelete, isTrue);
      expect(pending.canAllocate, isTrue);

      final rejected = ScrapPalletReportModel.fromJson({
        "palletScrapId": 3,
        "dayCompleted": "2026-12-01",
        "qtyPalletScrap": "50.00",
        "status": "rejected",
        "reportedBy": "An",
      });
      expect(rejected.canEditOrDelete, isTrue);
      expect(rejected.canAllocate, isFalse);

      final allocated = ScrapPalletReportModel.fromJson({
        "palletScrapId": 2,
        "dayCompleted": "2026-12-01",
        "qtyPalletScrap": "100.00",
        "status": "allocated",
        "reportedBy": "An",
        "allocatedBy": "QC 1",
      });
      expect(allocated.canEditOrDelete, isFalse);
      expect(allocated.canAllocate, isFalse);
      expect(allocated.allocatedBy, "QC 1");
    });

    test("ProductionReportModel tách palletScrapKg và biểu đồ chỉ hiện cho Theo Máy", () {
      final machine = ProductionReportModel.fromJson({
        "dimensionKey": "Máy 1800",
        "totalPaperTon": 10,
        "totalLength": 500,
        "totalScrapKg": 100,
        "palletScrapKg": 50,
        "scrapRate": 1.5,
        "averageSpeed": 50,
        "totalRevenue": 10000000,
        "totalQcErrors": 0,
        "qcErrorPerTon": 0,
      });
      final worker = ProductionReportModel.fromJson({
        "dimensionKey": "THỢ A",
        "totalPaperTon": 10,
        "totalLength": 500,
        "totalScrapKg": 100,
        "scrapRate": 1.0,
        "averageSpeed": 50,
        "totalRevenue": 10000000,
        "totalQcErrors": 0,
        "qcErrorPerTon": 0,
      });

      expect(machine.palletScrapKg, 50);
      expect(worker.palletScrapKg, isNull);

      final machineMetrics =
          ProductionChartHelper.availableMetricsForTarget("machine").map((e) => e.type).toList();
      final workerMetrics =
          ProductionChartHelper.availableMetricsForTarget("worker").map((e) => e.type).toList();
      expect(machineMetrics, contains(ProductionMetricType.palletScrapKg));
      expect(workerMetrics, isNot(contains(ProductionMetricType.palletScrapKg)));
    });
  });

  group("DialogAddScrapPallet widget tests", () {
    testWidgets("render gọn đẹp và chặn submit khi trống / 0 / số âm", (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: DialogAddScrapPallet(onSubmit: () {}),
          ),
        ),
      );

      expect(find.text("Thêm Phiếu Phế Liệu Pallet"), findsOneWidget);
      expect(find.text("kg"), findsOneWidget);

      await tester.tap(find.text("Lưu phiếu"));
      await tester.pump();
      expect(find.text("Không được để trống"), findsOneWidget);

      await tester.enterText(find.byType(TextFormField).first, "0");
      await tester.tap(find.text("Lưu phiếu"));
      await tester.pump();
      expect(find.text("Khối lượng phế liệu pallet phải lớn hơn 0"), findsOneWidget);
    });
  });

  group("LeafMenuConfig includeInParentBadge", () {
    test("badge báo cáo phế liệu chỉ hiển thị ở mục con, không cộng lên mục cha Sản Xuất", () {
      final userController = UserController()..role.value = "admin";
      final rejectedBadge = 4.obs;
      final otherBadge = 2.obs;

      final scrapLeaf = LeafMenuConfig(
        icon: Icons.delete,
        label: "Báo Cáo Phế Liệu",
        pageType: DialogAddScrapPallet,
        badge: rejectedBadge,
        includeInParentBadge: false,
      );
      final normalLeaf = LeafMenuConfig(
        icon: Icons.list,
        label: "Mục khác",
        pageType: SizedBox,
        badge: otherBadge,
      );

      final dept = DepartmentMenuConfig(
        icon: Icons.factory,
        label: "Sản Xuất",
        children: [scrapLeaf, normalLeaf],
      );

      final pageMap = <Type, int>{DialogAddScrapPallet: 0, SizedBox: 1};

      // Bản thân mục Báo Cáo Phế Liệu vẫn hiện badge = 4
      expect(scrapLeaf.getBadgeValue(), 4);
      // Mục cha Sản Xuất chỉ cộng các mục mặc định (2), không cộng scrapLeaf (4)
      expect(dept.getBadgeValue(pageTypeMap: pageMap, userController: userController), 2);
    });
  });

  group("Storekeeper permission (PageRule.storekeeper & UserAdminModel)", () {
    bool canView(UserController u) => u.canView(
      departments: PageRule.storekeeper.departments,
      permissions: PageRule.storekeeper.permissions,
      requireDept: PageRule.storekeeper.requireDept,
    );
    bool canAccess(UserController u) => u.canAccess(
      departments: PageRule.storekeeper.departments,
      permissions: PageRule.storekeeper.permissions,
      requireDept: PageRule.storekeeper.requireDept,
    );

    UserController makeUser({
      required String role,
      required String department,
      List<String> permissions = const [],
    }) =>
        UserController()
          ..role.value = role
          ..department.value = department
          ..permissions.value = permissions;

    test("hiển thị nhãn Thủ Kho và phân quyền chính xác theo ma trận", () {
      expect(UserAdminModel.formatPermissions(["storekeeper"]), "Thủ Kho");

      final admin = makeUser(role: "admin", department: "Operation");
      final auditor = makeUser(role: "auditor", department: "Operation");
      final storekeeper = makeUser(
        role: "user",
        department: "Delivery",
        permissions: ["storekeeper"],
      );
      final deliveryManager = makeUser(role: "manager", department: "Delivery");
      final deliveryNoPerm = makeUser(
        role: "user",
        department: "Delivery",
        permissions: ["delivery"],
      );
      final prodWithPerm = makeUser(
        role: "user",
        department: "Production",
        permissions: ["storekeeper"],
      );
      final qcUser = makeUser(role: "user", department: "QC", permissions: ["QC"]);

      expect(canView(admin), isTrue);
      expect(canAccess(admin), isTrue);
      expect(canView(auditor), isTrue);
      expect(canAccess(auditor), isFalse);
      expect(canView(storekeeper), isTrue);
      expect(canAccess(storekeeper), isTrue);
      expect(canView(deliveryManager), isTrue);
      expect(canAccess(deliveryManager), isTrue);

      expect(canView(deliveryNoPerm), isFalse);
      expect(canAccess(deliveryNoPerm), isFalse);
      expect(canView(prodWithPerm), isFalse);
      expect(canAccess(prodWithPerm), isFalse);
      expect(canView(qcUser), isFalse);
      expect(canAccess(qcUser), isFalse);
    });

    test("PageRule.productionManager phân quyền đúng và badge dồn lên mục cha Sản Xuất", () {
      bool canViewPm(UserController u) => u.canView(
        departments: PageRule.productionManager.departments,
        roles: PageRule.productionManager.roles,
        requireDept: PageRule.productionManager.requireDept,
      );
      bool canAccessPm(UserController u) => u.canAccess(
        departments: PageRule.productionManager.departments,
        roles: PageRule.productionManager.roles,
        requireDept: PageRule.productionManager.requireDept,
      );

      final admin = makeUser(role: "admin", department: "Operation");
      final auditor = makeUser(role: "auditor", department: "Operation");
      final prodManager = makeUser(role: "manager", department: "Production");
      final prodUser = makeUser(role: "user", department: "Production", permissions: ["production"]);
      final storekeeper = makeUser(
        role: "user",
        department: "Delivery",
        permissions: ["storekeeper"],
      );
      final qcUser = makeUser(role: "user", department: "QC", permissions: ["QC"]);

      expect(canViewPm(admin), isTrue);
      expect(canAccessPm(admin), isTrue);
      expect(canViewPm(auditor), isTrue);
      expect(canAccessPm(auditor), isFalse);
      expect(canViewPm(prodManager), isTrue);
      expect(canAccessPm(prodManager), isTrue);

      expect(canViewPm(prodUser), isFalse);
      expect(canAccessPm(prodUser), isFalse);
      expect(canViewPm(storekeeper), isFalse);
      expect(canAccessPm(storekeeper), isFalse);
      expect(canViewPm(qcUser), isFalse);
      expect(canAccessPm(qcUser), isFalse);

      // Badge của Phế Liệu Chờ Kiểm mặc định includeInParentBadge = true -> cộng lên mục cha Sản Xuất
      final waitingScrapLeaf = LeafMenuConfig(
        icon: Icons.delete_sweep,
        label: "Phế Liệu Chờ Kiểm",
        pageType: DialogAddScrapPallet,
        badge: 7.obs,
        rule: PageRule.productionManager,
      );
      final prodDept = DepartmentMenuConfig(
        icon: Icons.precision_manufacturing,
        label: "Sản Xuất",
        children: [waitingScrapLeaf],
      );
      final pageMap = <Type, int>{DialogAddScrapPallet: 0};

      expect(prodDept.getBadgeValue(pageTypeMap: pageMap, userController: prodManager), 7);
      expect(prodDept.getBadgeValue(pageTypeMap: pageMap, userController: prodUser), 0);
    });
  });
}

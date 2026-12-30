import "package:dongtam/data/models/scrap/scrap_pallet_model.dart";
import "package:dongtam/data/models/synthetic/production/production_stage1_report_model.dart";
import "package:dongtam/presentation/components/dialog/add/dialog_add_scrap_pallet.dart";
import "package:dongtam/presentation/components/dialog/chart/production_chart_helper.dart";
import "package:dongtam/presentation/components/dialog/other/dialog_preview_scrap_pallet_allocation.dart";
import "package:dongtam/utils/handleError/api_exception.dart";
import "package:dongtam/utils/validation/validation_helper.dart";
import "package:flutter/material.dart";
import "package:flutter_test/flutter_test.dart";

ScrapPalletReportModel _makePalletReport({String status = "confirmed"}) {
  return ScrapPalletReportModel(
    palletScrapId: 15,
    dayCompleted: "2026-12-01",
    qtyPalletScrap: 100,
    status: status,
    reportedBy: "Nguyễn Văn A",
    reportedAt: DateTime(2026, 12, 1, 17, 30),
  );
}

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
        "allocations": [],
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
        "allocations": [],
      });
      expect(rejected.canEditOrDelete, isTrue);
      expect(rejected.canAllocate, isFalse);

      final allocated = ScrapPalletReportModel.fromJson({
        "palletScrapId": 2,
        "dayCompleted": "2026-12-01",
        "qtyPalletScrap": "100.00",
        "status": "allocated",
        "reportedBy": "An",
        "allocations": [
          {
            "allocationId": 10,
            "palletScrapId": 2,
            "dayCompleted": "2026-12-01",
            "machine": "Máy 1800",
            "paperUsedKg": "3000.00",
            "allocationRatio": "100.00",
            "allocatedScrapKg": "100.00",
          },
        ],
      });
      expect(allocated.canEditOrDelete, isFalse);
      expect(allocated.canAllocate, isTrue);
      expect(allocated.allocations.first.paperUsedTon, 3.0);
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

  group("ScrapPalletAllocationDialog widget tests", () {
    testWidgets("hiển thị bảng preview phân bổ + dòng tổng và gọi allocateAction khi xác nhận", (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      int? allocatedId;
      bool onAllocatedCalled = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ScrapPalletAllocationDialog(
              palletReport: _makePalletReport(status: "pending"),
              isPreviewMode: true,
              previewLoader: (_) async => ScrapPalletPreviewModel(
                palletScrapId: 15,
                dayCompleted: "2026-12-01",
                qtyPalletScrap: 100,
                status: "pending",
                totalPaperUsedKg: 3000,
                totalAllocationRatio: 100,
                totalAllocatedScrapKg: 100,
                allocations: const [
                  ScrapPalletAllocationModel(
                    allocationId: 0,
                    palletScrapId: 15,
                    dayCompleted: "2026-12-01",
                    machine: "Máy 1350",
                    paperUsedKg: 1000,
                    allocationRatio: 33.34,
                    allocatedScrapKg: 33.34,
                  ),
                  ScrapPalletAllocationModel(
                    allocationId: 0,
                    palletScrapId: 15,
                    dayCompleted: "2026-12-01",
                    machine: "Máy 1800",
                    paperUsedKg: 2000,
                    allocationRatio: 66.66,
                    allocatedScrapKg: 66.66,
                  ),
                ],
              ),
              allocateAction: (id) async {
                allocatedId = id;
                return true;
              },
              onAllocated: () => onAllocatedCalled = true,
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text("Máy 1350"), findsOneWidget);
      expect(find.text("Máy 1800"), findsOneWidget);
      expect(find.text("33.34%"), findsOneWidget);
      expect(find.text("66.66%"), findsOneWidget);
      expect(find.text("Tổng cộng"), findsOneWidget);

      await tester.tap(find.text("Xác nhận phân bổ"));
      await tester.pump();
      // Đợi loading dialog tối thiểu 1s + timer auto-dismiss snackbar (2.5s)
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();

      expect(allocatedId, 15);
      expect(onAllocatedCalled, isTrue);
    });

    testWidgets("hiển thị thông báo lỗi và vô hiệu hóa nút xác nhận khi ngày chưa có dữ liệu SX", (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ScrapPalletAllocationDialog(
              palletReport: _makePalletReport(status: "pending"),
              isPreviewMode: true,
              previewLoader: (_) async {
                throw ApiException(
                  status: 400,
                  errorCode: "NO_PRODUCTION_PAPER_USAGE",
                  message:
                      "Chưa có dữ liệu sản lượng giấy sử dụng trong ngày để phân bổ phế liệu pallet",
                );
              },
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(
        find.text("Chưa có dữ liệu sản lượng giấy sử dụng trong ngày để phân bổ phế liệu pallet"),
        findsOneWidget,
      );

      final confirmButton = tester.widget<ElevatedButton>(
        find.ancestor(of: find.text("Xác nhận phân bổ"), matching: find.byType(ElevatedButton)),
      );
      expect(confirmButton.onPressed, isNull);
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
}

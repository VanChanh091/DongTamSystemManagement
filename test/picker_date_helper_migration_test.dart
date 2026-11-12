import 'package:dongtam/presentation/components/dialog/export/dialog_export_cus_or_prod.dart';
import 'package:dongtam/presentation/components/dialog/export/dialog_export_inbound.dart';
import 'package:dongtam/presentation/components/dialog/export/dialog_export_orders.dart';
import 'package:dongtam/presentation/components/dialog/qc/dialog_summary_inspec_err.dart';
import 'package:dongtam/presentation/components/shared/other/left_button_search.dart';
import 'package:dongtam/utils/helper/picker_date_helper.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';

void main() {
  Future<void> setDesktopSurface(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1400, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  Widget wrapWithApp(Widget child) {
    return MaterialApp(home: Scaffold(body: Center(child: child)));
  }

  String formatExpectedRange(DateTimeRange range) {
    final fmt = DateFormat('dd/MM/yyyy');
    return '${fmt.format(range.start)} - ${fmt.format(range.end)}';
  }

  group('PickerDateHelper backward compatibility & extensions', () {
    testWidgets('Chế độ mặc định giữ nguyên hành vi hiển thị và chọn khoảng ngày', (tester) async {
      await setDesktopSurface(tester);
      DateTimeRange? pickedRange;

      await tester.pumpWidget(
        wrapWithApp(
          StatefulBuilder(
            builder: (context, setState) {
              return PickerDateHelper(
                width: 260,
                height: 48,
                startDate: pickedRange?.start,
                endDate: pickedRange?.end,
                hintText: 'Chọn khoảng thời gian',
                onDateRangeChanged: (range) {
                  setState(() => pickedRange = range);
                },
              );
            },
          ),
        ),
      );

      expect(find.byType(TextField), findsOneWidget);
      expect(find.byType(TextFormField), findsNothing);
      expect(find.text('Chọn khoảng thời gian'), findsOneWidget);

      await tester.tap(find.byType(PickerDateHelper));
      await tester.pumpAndSettle();

      expect(find.text('Chọn khoảng thời gian'), findsWidgets);
      expect(find.text('Áp dụng'), findsOneWidget);

      await tester.tap(find.text('Áp dụng'));
      await tester.pumpAndSettle();

      expect(pickedRange, isNotNull);
      final textField = tester.widget<TextField>(find.byType(TextField));
      expect(textField.controller?.text, formatExpectedRange(pickedRange!));
    });

    testWidgets('Chế độ mở rộng (validator + onClear) validate và xóa dữ liệu đúng', (tester) async {
      await setDesktopSurface(tester);
      final formKey = GlobalKey<FormState>();
      DateTime? startDate;
      DateTime? endDate;
      bool clearCalled = false;

      await tester.pumpWidget(
        wrapWithApp(
          StatefulBuilder(
            builder: (context, setState) {
              return Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    PickerDateHelper(
                      height: null,
                      startDate: startDate,
                      endDate: endDate,
                      hintText: 'Vui lòng chọn khoảng ngày...',
                      onDateRangeChanged: (range) {
                        setState(() {
                          startDate = range.start;
                          endDate = range.end;
                        });
                      },
                      onClear: () {
                        setState(() {
                          clearCalled = true;
                          startDate = null;
                          endDate = null;
                        });
                      },
                      validator: (_) {
                        if (startDate == null || endDate == null) {
                          return 'Vui lòng chọn thời gian!';
                        }
                        return null;
                      },
                    ),
                    ElevatedButton(
                      onPressed: () => formKey.currentState?.validate(),
                      child: const Text('Validate'),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      );

      expect(find.byType(TextField), findsOneWidget);
      expect(find.byType(FormField<String>), findsOneWidget);
      expect(find.byIcon(Icons.clear), findsNothing);

      // Chưa chọn ngày -> báo lỗi validator
      await tester.tap(find.text('Validate'));
      await tester.pumpAndSettle();
      expect(find.text('Vui lòng chọn thời gian!'), findsOneWidget);

      // Mở picker và chọn khoảng ngày
      await tester.tap(find.byType(PickerDateHelper));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Áp dụng'));
      await tester.pumpAndSettle();

      expect(startDate, isNotNull);
      expect(endDate, isNotNull);
      expect(find.byIcon(Icons.clear), findsOneWidget);

      // Validate lại sau khi chọn -> hết lỗi
      await tester.tap(find.text('Validate'));
      await tester.pumpAndSettle();
      expect(find.text('Vui lòng chọn thời gian!'), findsNothing);

      // Bấm clear -> gọi onClear, xóa state và ẩn nút clear
      await tester.tap(find.byIcon(Icons.clear));
      await tester.pumpAndSettle();
      expect(clearCalled, isTrue);
      expect(startDate, isNull);
      expect(endDate, isNull);
      expect(find.byIcon(Icons.clear), findsNothing);
    });
  });

  group('Migration verification trên các dialog và màn hình', () {
    testWidgets('DialogExportCusOrProd hiển thị PickerDateHelper và cập nhật khi chọn ngày', (
      tester,
    ) async {
      await setDesktopSurface(tester);

      await tester.pumpWidget(wrapWithApp(const DialogExportCusOrProd(isProduct: false)));

      await tester.tap(find.text('Hạn Thanh Toán'));
      await tester.pumpAndSettle();

      expect(find.byType(PickerDateHelper), findsOneWidget);
      expect(find.text('Chưa chọn khoảng thời gian'), findsOneWidget);

      await tester.tap(find.byType(PickerDateHelper));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Áp dụng'));
      await tester.pumpAndSettle();

      expect(find.text('Chưa chọn khoảng thời gian'), findsNothing);
    });

    testWidgets('DialogExportInbound hiển thị PickerDateHelper (firstDate 2025) và chọn ngày OK', (
      tester,
    ) async {
      await setDesktopSurface(tester);

      await tester.pumpWidget(wrapWithApp(const DialogExportInbound()));

      await tester.tap(find.text('Ngày Nhập Kho'));
      await tester.pumpAndSettle();

      final helper = tester.widget<PickerDateHelper>(find.byType(PickerDateHelper));
      expect(helper.firstDate, DateTime(2025));
      expect(find.text('Chưa chọn khoảng thời gian'), findsOneWidget);

      await tester.tap(find.byType(PickerDateHelper));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Áp dụng'));
      await tester.pumpAndSettle();

      expect(find.text('Chưa chọn khoảng thời gian'), findsNothing);
    });

    testWidgets(
      'DialogExportOrders hiển thị PickerDateHelper và chặn submit khi chưa chọn ngày (dayReceive)',
      (tester) async {
        await setDesktopSurface(tester);

        await tester.pumpWidget(wrapWithApp(const DialogExportOrders()));

        await tester.tap(find.text('Ngày Nhận Đơn'));
        await tester.pumpAndSettle();

        expect(find.byType(PickerDateHelper), findsOneWidget);
        expect(find.text('Chưa chọn khoảng thời gian'), findsOneWidget);

        // Kiểm tra fix "dayReceive" trong submit(): chưa chọn ngày phải chặn lại và hiện snackbar lỗi
        await tester.tap(find.text('Xác nhận'));
        await tester.pump();
        expect(find.text('Vui lòng chọn khoảng thời gian'), findsOneWidget);

        // Chờ timer tự đóng của showSnackBarError (2500ms) kết thúc sạch trước khi tearDown
        await tester.pump(const Duration(seconds: 3));

        // Chọn ngày -> cảnh báo biến mất
        await tester.tap(find.byType(PickerDateHelper));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Áp dụng'));
        await tester.pumpAndSettle();

        expect(find.text('Chưa chọn khoảng thời gian'), findsNothing);
      },
    );

    testWidgets('DialogSummaryInspecErr dùng PickerDateHelper validate + chọn ngày + clear OK', (
      tester,
    ) async {
      await setDesktopSurface(tester);

      await tester.pumpWidget(
        wrapWithApp(
          const DialogSummaryInspecErr(
            machine: 'Máy A',
            type: InspectionType.paper,
            machineList: ['Máy A', 'Máy B'],
          ),
        ),
      );

      expect(find.byType(PickerDateHelper), findsOneWidget);
      expect(find.byIcon(Icons.clear), findsNothing);

      // Chưa chọn ngày -> bấm Lọc đơn phải hiện lỗi validator
      await tester.tap(find.text('Lọc đơn'));
      await tester.pumpAndSettle();
      expect(find.text('Vui lòng chọn thời gian!'), findsOneWidget);

      // Chọn khoảng ngày qua PickerDateHelper
      await tester.tap(find.byType(PickerDateHelper));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Áp dụng'));
      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.clear), findsOneWidget);

      // Bấm clear -> xóa text và ẩn icon clear
      await tester.tap(find.byIcon(Icons.clear));
      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.clear), findsNothing);
    });

    testWidgets('CustomerPage search pattern (LeftButtonSearch + PickerDateHelper) đồng bộ controller', (
      tester,
    ) async {
      await setDesktopSurface(tester);
      final searchController = TextEditingController();
      addTearDown(searchController.dispose);

      String searchType = 'Tất cả';
      DateTime? startDate;
      DateTime? endDate;
      bool searchTriggered = false;

      await tester.pumpWidget(
        wrapWithApp(
          StatefulBuilder(
            builder: (context, setState) {
              return LeftButtonSearch(
                selectedType: searchType,
                types: const ['Tất cả', 'Mã Khách Hàng', 'Ngày Tạo'],
                controller: searchController,
                textFieldEnabled: searchType != 'Tất cả',
                onTypeChanged: (value) {
                  setState(() {
                    searchType = value;
                    startDate = null;
                    endDate = null;
                    if (searchType == 'Ngày Tạo') {
                      searchController.clear();
                    }
                  });
                },
                onSearch: () {
                  if (searchController.text.trim().isEmpty) return;
                  searchTriggered = true;
                },
                customInputBuilder: (inputWidth) {
                  if (searchType != 'Ngày Tạo') return null;
                  return PickerDateHelper(
                    controller: searchController,
                    width: inputWidth,
                    height: 45,
                    startDate: startDate,
                    endDate: endDate,
                    firstDate: DateTime(2025),
                    hintText: 'Chọn khoảng thời gian...',
                    onDateRangeChanged: (range) {
                      setState(() {
                        startDate = range.start;
                        endDate = range.end;
                      });
                    },
                  );
                },
              );
            },
          ),
        ),
      );

      // Nhập text ở mode Mã Khách Hàng rồi chuyển sang Ngày Tạo -> controller phải được clear
      await tester.tap(find.text('Tất cả'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Mã Khách Hàng').last);
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'KH001');
      await tester.pump();

      await tester.tap(find.text('Mã Khách Hàng'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ngày Tạo').last);
      await tester.pumpAndSettle();

      expect(find.byType(PickerDateHelper), findsOneWidget);
      expect(searchController.text, isEmpty);

      // Chọn ngày -> searchController cập nhật và cho phép search
      await tester.tap(find.byType(PickerDateHelper));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Áp dụng'));
      await tester.pumpAndSettle();

      expect(startDate, isNotNull);
      expect(endDate, isNotNull);
      expect(
        searchController.text,
        formatExpectedRange(DateTimeRange(start: startDate!, end: endDate!)),
      );

      await tester.tap(find.text('Tìm kiếm'));
      await tester.pump();
      expect(searchTriggered, isTrue);
    });
  });
}

import "dart:convert";

import "package:dio/dio.dart";
import "package:dongtam/data/controller/badges_controller.dart";
import "package:dongtam/data/controller/sidebar_controller.dart";
import "package:dongtam/data/controller/theme_controller.dart";
import "package:dongtam/data/controller/user_controller.dart";
import "package:dongtam/data/models/order/order_model.dart";
import "package:dongtam/presentation/components/shared/animation/animated_button.dart";
import "package:dongtam/presentation/screens/main/planning/waiting_for_planing.dart";
import "package:dongtam/utils/handleError/dio_client.dart";
import "package:dongtam/utils/handleError/show_snack_bar.dart";
import "package:flutter/material.dart";
import "package:flutter/services.dart";
import "package:flutter_test/flutter_test.dart";
import "package:get/get.dart" hide Response;
import "package:intl/intl.dart";
import "package:shared_preferences/shared_preferences.dart";

typedef _RecordedRequest = ({
  String method,
  String path,
  Map<String, dynamic> query,
  dynamic data,
});

class _FakeAdapter implements HttpClientAdapter {
  final List<_RecordedRequest> requests = [];
  Future<ResponseBody> Function(RequestOptions options)? handler;

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add((
      method: options.method,
      path: options.path,
      query: Map<String, dynamic>.from(options.queryParameters),
      data: options.data,
    ));
    if (handler != null) {
      return handler!(options);
    }
    return _jsonBody({"data": []});
  }
}

ResponseBody _jsonBody(Map<String, dynamic> payload, {int statusCode = 200}) {
  return ResponseBody.fromString(
    jsonEncode(payload),
    statusCode,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );
}

Map<String, dynamic> _sampleOrderJson({
  String orderId = "DH001/12/26/D001",
  String status = "waiting_plan_confirm",
  String? dayReceiveOrder = "2026-12-24T01:00:00.000Z",
  String? dateRequestShipping = "2026-12-25T17:00:00.000Z",
  bool includeConfirmation = true,
  int minRequiredDays = 3,
  String confRequestedDate = "2026-12-26T02:00:00.000Z",
}) => {
  "orderId": orderId,
  "status": status,
  "dayReceiveOrder": dayReceiveOrder,
  "dateRequestShipping": dateRequestShipping,
  "lengthPaperCustomer": 100,
  "lengthPaperManufacture": 100,
  "paperSizeCustomer": 50,
  "paperSizeManufacture": 50,
  "quantityCustomer": 10,
  "quantityManufacture": 10,
  "numberChild": 1,
  "acreage": 5,
  "dvt": "Tấm",
  "price": 10000,
  "pricePaper": 10000,
  "totalPrice": 100000,
  "totalPriceVAT": 108000,
  "volume": 2,
  "profit": 10,
  "vat": 8,
  "daoXa": "X",
  "isBox": false,
  "chongTham": false,
  "isFSC": false,
  "Customer": {"customerId": "KH01", "customerName": "Khách A", "companyName": "Cty A"},
  "Product": {"productId": "SP01", "productName": "Thùng A", "typeProduct": "Giấy Tấm"},
  "PlanningPapers": [],
  if (includeConfirmation)
    "latestDeliveryConfirmation": {
      "confirmationId": 1,
      "orderId": orderId,
      "requestedShippingDate": confRequestedDate,
      "minRequiredDays": minRequiredDays,
      "status": "pending",
    },
};

class _SpyBadgesController extends BadgesController {
  int planConfirmCalls = 0;
  int pendingApprovalsCalls = 0;

  @override
  Future<void> refreshAllBadges() async {}

  @override
  Future<void> fetchPlanDeliveryConfirm() async {
    planConfirmCalls++;
  }

  @override
  Future<void> fetchPendingApprovals() async {
    pendingApprovalsCalls++;
  }
}

void main() {
  const secureStorageChannel = MethodChannel("plugins.it_nomads.com/flutter_secure_storage");
  late _FakeAdapter fakeAdapter;
  late UserController userController;
  late SidebarController sidebarController;
  late _SpyBadgesController badgesController;

  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      secureStorageChannel,
      (call) async {
        if (call.method == "read") return "fake-token";
        return null;
      },
    );

    fakeAdapter = _FakeAdapter();
    DioClient().dio = Dio(BaseOptions(baseUrl: "http://localhost"))
      ..httpClientAdapter = fakeAdapter;

    Get.put(ThemeController());
    userController = Get.put(UserController());
    sidebarController = Get.put(SidebarController());
    badgesController = _SpyBadgesController();
    Get.put<BadgesController>(badgesController);

    // Default: Operation + plan user
    userController.role.value = "user";
    userController.department.value = "Operation";
    userController.permissions.assignAll(["plan"]);
  });

  tearDown(() {
    Get.reset();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      secureStorageChannel,
      null,
    );
  });

  Future<void> pumpScreen(
    WidgetTester tester, {
    Size size = const Size(1800, 900),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      GetMaterialApp(
        navigatorKey: navigatorKey,
        home: const WaitingForPlanning(),
      ),
    );
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
  }

  Future<void> switchToPlanConfirmTab(WidgetTester tester) async {
    final dropdown = find.byType(DropdownButtonFormField<String>).last;
    await tester.ensureVisible(dropdown);
    await tester.pumpAndSettle();
    await tester.tap(dropdown);
    await tester.pumpAndSettle();
    await tester.tap(find.text("Chờ xác nhận").last);
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
  }

  Future<void> selectOrderAndOpenDialog(WidgetTester tester, String orderId) async {
    await tester.tap(find.text(orderId));
    await tester.pumpAndSettle();
    final openBtn = find.text("Xác nhận ngày giao");
    await tester.ensureVisible(openBtn);
    await tester.pumpAndSettle();
    await tester.tap(openBtn);
    await tester.pumpAndSettle();
  }

  bool isAnimatedButtonEnabled(WidgetTester tester, String label) {
    final finder = find.ancestor(
      of: find.text(label),
      matching: find.byType(AnimatedButton),
    );
    final btn = tester.widget<AnimatedButton>(finder);
    return btn.onPressed != null;
  }

  testWidgets("HP-01 & BD-13: chuyển sang tab Chờ xác nhận gọi delivery-confirmations và reset search", (tester) async {
    fakeAdapter.handler = (options) async {
      if (options.path.contains("delivery-confirmations")) {
        return _jsonBody({"data": [_sampleOrderJson()]});
      }
      return _jsonBody({"data": []});
    };

    await pumpScreen(tester);
    fakeAdapter.requests.clear();

    await switchToPlanConfirmTab(tester);

    expect(
      fakeAdapter.requests.any((r) => r.method == "GET" && r.path.contains("delivery-confirmations")),
      isTrue,
    );
    expect(
      fakeAdapter.requests.any((r) => r.path.contains("planning-orders")),
      isFalse,
    );
    // Search disabled on waiting_plan_confirm
    expect(find.text("DH001/12/26/D001"), findsOneWidget);
  });

  testWidgets("HP-02: openWaitingForPlanning hoạt động cả lúc initState và khi màn đang mở", (tester) async {
    fakeAdapter.handler = (options) async {
      if (options.path.contains("delivery-confirmations")) {
        return _jsonBody({"data": [_sampleOrderJson(orderId: "DH002/12/26/D002")]});
      }
      return _jsonBody({"data": []});
    };

    sidebarController.openWaitingForPlanning(filter: OrderModel.statusWaitingConfirm);
    await pumpScreen(tester);
    expect(sidebarController.waitingPlanFilter.value, isNull);
    expect(find.text("DH002/12/26/D002"), findsOneWidget);

    // Switch away then trigger again while screen is mounted
    await tester.tap(find.byType(DropdownButtonFormField<String>).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text("Chưa xếp").last);
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();

    fakeAdapter.requests.clear();
    sidebarController.openWaitingForPlanning(filter: OrderModel.statusWaitingConfirm);
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(sidebarController.waitingPlanFilter.value, isNull);
    expect(
      fakeAdapter.requests.any((r) => r.path.contains("delivery-confirmations")),
      isTrue,
    );
  });

  testWidgets("HP-03, HP-04 & HP-06: confirm gửi PUT đúng contract, refresh badge & reload", (tester) async {
    fakeAdapter.handler = (options) async {
      if (options.method == "GET" && options.path.contains("delivery-confirmations")) {
        return _jsonBody({"data": [_sampleOrderJson()]});
      }
      if (options.method == "PUT" && options.path.contains("delivery-confirmations")) {
        return _jsonBody({"message": "OK"});
      }
      return _jsonBody({"data": []});
    };

    sidebarController.openWaitingForPlanning(filter: OrderModel.statusWaitingConfirm);
    await pumpScreen(tester);
    await selectOrderAndOpenDialog(tester, "DH001/12/26/D001");

    expect(find.text("#DH001/12/26/D001"), findsOneWidget);
    expect(find.textContaining("Định mức tối thiểu: 3 ngày"), findsOneWidget);
    expect(find.text("Ngày lên đơn"), findsOneWidget);
    expect(find.text("Ngày yêu cầu giao"), findsOneWidget);

    await tester.tap(find.text("Xác nhận"));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text("Đã xác nhận ngày giao hàng — đơn đã chuyển sang Chờ Duyệt"), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();

    final putReq = fakeAdapter.requests.firstWhere((r) => r.method == "PUT");
    expect(putReq.path, "/api/planning/delivery-confirmations");
    expect(putReq.query["orderId"], "DH001/12/26/D001");
    expect(putReq.data, {"action": "confirm"});
    expect((putReq.data as Map).containsKey("rejectReason"), isFalse);

    expect(badgesController.planConfirmCalls, 1);
    expect(badgesController.pendingApprovalsCalls, 1);
  });

  testWidgets("HP-07, HP-09, EX-01, EX-02, UI-03: validate rỗng, giữ text khi Quay lại, reject trim lý do & không gọi fetchPendingApprovals", (tester) async {
    fakeAdapter.handler = (options) async {
      if (options.method == "GET" && options.path.contains("delivery-confirmations")) {
        return _jsonBody({"data": [_sampleOrderJson()]});
      }
      if (options.method == "PUT" && options.path.contains("delivery-confirmations")) {
        return _jsonBody({"message": "OK"});
      }
      return _jsonBody({"data": []});
    };

    sidebarController.openWaitingForPlanning(filter: OrderModel.statusWaitingConfirm);
    await pumpScreen(tester);
    await selectOrderAndOpenDialog(tester, "DH001/12/26/D001");

    await tester.tap(find.text("Từ chối"));
    await tester.pumpAndSettle();

    // EX-01: empty
    await tester.tap(find.text("Xác nhận từ chối"));
    await tester.pumpAndSettle();
    expect(find.text("Vui lòng nhập lý do từ chối"), findsOneWidget);
    expect(fakeAdapter.requests.where((r) => r.method == "PUT"), isEmpty);

    // EX-02: whitespace only
    await tester.enterText(find.byType(TextFormField).last, "   \n\t  ");
    await tester.tap(find.text("Xác nhận từ chối"));
    await tester.pumpAndSettle();
    expect(find.text("Vui lòng nhập lý do từ chối"), findsOneWidget);
    expect(fakeAdapter.requests.where((r) => r.method == "PUT"), isEmpty);

    // UI-03: keep text when clicking Quay lại
    await tester.enterText(find.byType(TextFormField).last, "  Máy kín lịch  ");
    await tester.tap(find.text("Quay lại"));
    await tester.pumpAndSettle();
    await tester.tap(find.text("Từ chối"));
    await tester.pumpAndSettle();
    expect(find.text("  Máy kín lịch  "), findsOneWidget);

    await tester.tap(find.text("Xác nhận từ chối"));
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();

    final putReq = fakeAdapter.requests.firstWhere((r) => r.method == "PUT");
    expect(putReq.data, {"action": "reject", "rejectReason": "Máy kín lịch"});
    expect(badgesController.planConfirmCalls, 1);
    expect(badgesController.pendingApprovalsCalls, 0);
  });

  testWidgets("PM-03, PM-04, PM-05, PM-06, PM-08, PM-09: kiểm tra phân quyền & guard tab/selection", (tester) async {
    fakeAdapter.handler = (options) async {
      if (options.path.contains("delivery-confirmations") || options.path.contains("planning-orders")) {
        return _jsonBody({"data": [_sampleOrderJson()]});
      }
      return _jsonBody({"data": []});
    };

    // PM-09: tab Chờ xác nhận chưa chọn dòng -> disabled
    sidebarController.openWaitingForPlanning(filter: OrderModel.statusWaitingConfirm);
    await pumpScreen(tester);
    expect(isAnimatedButtonEnabled(tester, "Xác nhận ngày giao"), isFalse);

    // PM-08: ở tab unplanned có chọn dòng -> Xác nhận ngày giao vẫn disabled
    await tester.tap(find.byType(DropdownButtonFormField<String>).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text("Chưa xếp").last);
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    await tester.tap(find.text("DH001/12/26/D001"));
    await tester.pumpAndSettle();
    expect(isAnimatedButtonEnabled(tester, "Xác nhận ngày giao"), isFalse);

    // PM-03: drain any pending DataGrid timers before resetting Get
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 100));
    Get.reset();
    Get.put(ThemeController());
    userController = Get.put(UserController());
    sidebarController = Get.put(SidebarController());
    badgesController = _SpyBadgesController();
    Get.put<BadgesController>(badgesController);
    userController.role.value = "auditor";
    userController.department.value = "Audit";
    expect(userController.canViewPlanConfirm, isTrue);
    expect(userController.canHandlePlanConfirm, isFalse);

    // PM-04: Operation manager thiếu "plan" -> false cả view lẫn handle
    userController.role.value = "manager";
    userController.department.value = "Operation";
    userController.permissions.clear();
    expect(userController.canViewPlanConfirm, isFalse);
    expect(userController.canHandlePlanConfirm, isFalse);

    // PM-05: Operation user thiếu "plan" -> false
    userController.role.value = "user";
    expect(userController.canViewPlanConfirm, isFalse);

    // PM-06: Sale -> false
    userController.department.value = "Sale";
    userController.permissions.assignAll(["plan"]);
    expect(userController.canViewPlanConfirm, isFalse);
  });

  testWidgets("EX-10 & EX-11: ApiException và lỗi mạng giữ dialog mở và reset submitting", (tester) async {
    int putAttempt = 0;
    fakeAdapter.handler = (options) async {
      if (options.method == "GET" && options.path.contains("delivery-confirmations")) {
        return _jsonBody({"data": [_sampleOrderJson()]});
      }
      if (options.method == "PUT" && options.path.contains("delivery-confirmations")) {
        putAttempt++;
        if (putAttempt == 1) {
          throw DioException(
            requestOptions: options,
            response: Response(
              requestOptions: options,
              statusCode: 400,
              data: {"message": "Đơn đã được xử lý", "errorCode": "ORDER_NOT_WAITING_PLAN_CONFIRM"},
            ),
            type: DioExceptionType.badResponse,
          );
        }
        throw DioException(
          requestOptions: options,
          type: DioExceptionType.connectionError,
          message: "No internet",
        );
      }
      return _jsonBody({"data": []});
    };

    sidebarController.openWaitingForPlanning(filter: OrderModel.statusWaitingConfirm);
    await pumpScreen(tester);
    await selectOrderAndOpenDialog(tester, "DH001/12/26/D001");

    // EX-10
    await tester.tap(find.text("Xác nhận"));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text("Đơn đã được xử lý"), findsOneWidget);
    expect(find.text("#DH001/12/26/D001"), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));

    // EX-11
    await tester.tap(find.text("Xác nhận"));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text("Có lỗi xảy ra, vui lòng thử lại"), findsOneWidget);
    expect(find.text("#DH001/12/26/D001"), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets("BD-01, BD-03, BD-04, BD-05, BD-06, BD-09: dữ liệu null, minDays=0, orderId dài không crash/overflow", (tester) async {
    fakeAdapter.handler = (options) async {
      if (options.path.contains("delivery-confirmations")) {
        return _jsonBody({
          "data": [
            _sampleOrderJson(
              orderId: "KHTESTLONG/12/26/D99999",
              dayReceiveOrder: null,
              dateRequestShipping: null,
              includeConfirmation: true,
              minRequiredDays: 0,
              confRequestedDate: "2026-12-26T02:00:00.000Z",
            ),
          ],
        });
      }
      return _jsonBody({"data": []});
    };

    sidebarController.openWaitingForPlanning(filter: OrderModel.statusWaitingConfirm);
    await pumpScreen(tester);
    await selectOrderAndOpenDialog(tester, "KHTESTLONG/12/26/D99999");

    // BD-03: banner ẩn khi minDays == 0
    expect(find.textContaining("Định mức tối thiểu"), findsNothing);
    // BD-04: dayReceiveOrder == null hiển thị "-"
    expect(find.text("-"), findsWidgets);
    // BD-05: fallback sang conf.requestedShippingDate (converted toLocal)
    final expectedLocalDate = DateFormat(
      "dd/MM/yyyy HH:mm",
    ).format(DateTime.parse("2026-12-26T02:00:00.000Z").toLocal());
    expect(find.text(expectedLocalDate), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets("UI-04, UI-05, UI-06, UI-07: chống double-click, barrierDismissible=false, dispose an toàn & màn hình thấp", (tester) async {
    int putCount = 0;
    fakeAdapter.handler = (options) async {
      if (options.method == "GET" && options.path.contains("delivery-confirmations")) {
        return _jsonBody({"data": [_sampleOrderJson()]});
      }
      if (options.method == "PUT" && options.path.contains("delivery-confirmations")) {
        putCount++;
        await Future.delayed(const Duration(milliseconds: 500));
        return _jsonBody({"message": "OK"});
      }
      return _jsonBody({"data": []});
    };

    sidebarController.openWaitingForPlanning(filter: OrderModel.statusWaitingConfirm);
    await pumpScreen(tester, size: const Size(1024, 540));
    await selectOrderAndOpenDialog(tester, "DH001/12/26/D001");

    // UI-07: tapping barrier does not dismiss
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    expect(find.text("#DH001/12/26/D001"), findsOneWidget);

    // UI-06: open reject form in short viewport without overflow
    await tester.tap(find.text("Từ chối"));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    // UI-05: close cleanly via X button
    await tester.tap(find.byTooltip("Đóng"));
    await tester.pumpAndSettle();
    expect(find.text("#DH001/12/26/D001"), findsNothing);
    expect(tester.takeException(), isNull);

    // UI-04: reopen and double-tap Xác nhận -> only 1 PUT
    final openBtn = find.text("Xác nhận ngày giao");
    await tester.ensureVisible(openBtn);
    await tester.pumpAndSettle();
    await tester.tap(openBtn);
    await tester.pumpAndSettle();
    await tester.tap(find.text("Xác nhận"));
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.tap(find.byTooltip("Đóng"));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(putCount, 1);
  });
}

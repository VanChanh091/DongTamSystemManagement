import "dart:async";
import "dart:typed_data";
import "package:dongtam/data/controller/badges_controller.dart";
import "package:dongtam/data/controller/upload_process_controller.dart";
import "package:dongtam/data/models/admin/delivery_lead_time_model.dart";
import "package:dongtam/data/models/common/uploaded_image_result.dart";
import "package:dongtam/data/models/customer/customer_model.dart";
import "package:dongtam/data/models/order/model_helper/paper_classification_item.dart";
import "package:dongtam/data/models/order/order_model.dart";
import "package:dongtam/data/models/product/product_model.dart";
import "package:dongtam/presentation/components/dialog/add/order/order_dialog_coordinator.dart";
import "package:dongtam/presentation/components/dialog/add/order/order_form_controller.dart";
import "package:dongtam/service/config/upload_cloudinary_service.dart";
import "package:dongtam/service/order_service.dart";
import "package:dongtam/utils/handleError/api_exception.dart";
import "package:dongtam/utils/helper/orderHelper/delivery_lead_time_helper.dart";
import "package:flutter_test/flutter_test.dart";
import "package:get/get.dart";

class _FakeLookupDataSource implements OrderLookupDataSource {
  Future<OrderModel?> Function(String orderId)? onFetchOrderDetail;
  Future<List<ProductModel>> Function()? onFetchAllProducts;
  Future<List<ProductModel>> Function(String pattern)? onSearchProducts;
  Future<CustomerModel?> Function(String customerId)? onFetchCustomerById;
  List<CustomerModel> customers = [];
  List<DeliveryLeadTimeModel> leadTimes = [];

  @override
  Future<List<OrderModel>> searchOrderIds(String pattern) async => [];

  @override
  Future<OrderModel?> fetchOrderDetail(String orderId) async {
    return onFetchOrderDetail != null ? onFetchOrderDetail!(orderId) : null;
  }

  @override
  Future<List<CustomerModel>> fetchAllCustomers({bool forceRefresh = false}) async => customers;

  @override
  Future<CustomerModel?> fetchCustomerById(String customerId) async {
    return onFetchCustomerById != null ? onFetchCustomerById!(customerId) : null;
  }

  @override
  Future<List<ProductModel>> fetchAllProducts({bool forceRefresh = false}) async {
    return onFetchAllProducts != null ? onFetchAllProducts!() : [];
  }

  @override
  Future<List<ProductModel>> searchProducts(String pattern) async {
    return onSearchProducts != null ? onSearchProducts!(pattern) : [];
  }

  @override
  Future<List<PaperClassificationItem>> fetchAllPaperCodes() async => [];

  @override
  Future<List<DeliveryLeadTimeModel>> fetchDeliveryLeadTimes() async => leadTimes;
}

class _FakeOrderService implements OrderService {
  Future<Map<String, dynamic>> Function(Map<String, dynamic> orderData)? onAdd;
  Future<bool> Function(String orderId, Map<String, dynamic> orderUpdated)? onUpdate;

  @override
  Future<Map<String, dynamic>> addOrders({
    required Map<String, dynamic> orderData,
    Uint8List? imageBytes,
  }) async {
    return onAdd != null ? onAdd!(orderData) : {"orderId": "DH001", "status": "pending"};
  }

  @override
  Future<bool> updateOrder({
    required String orderId,
    required Map<String, dynamic> orderUpdated,
    Uint8List? imageBytes,
  }) async {
    return onUpdate != null ? onUpdate!(orderId, orderUpdated) : true;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeUploadService implements UploadCloudinaryService {
  @override
  Future<UploadedImageResult?> uploadToCloudinary({
    required String folderName,
    required List<int> imageBytes,
    required Function(double) onProgress,
    String fileName = "order_image.jpg",
  }) async {
    onProgress(1.0);
    return const UploadedImageResult(
      imageUrl: "https://cdn.example.com/a.jpg",
      publicId: "pid_1",
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeUploadController extends GetxController implements UploadProcessController {
  @override
  RxDouble progress = 0.0.obs;
  @override
  RxBool isUploading = false.obs;
  @override
  RxString statusMessage = "".obs;
  String? completedMessage;
  String? errorMessage;

  @override
  void updateProgress(double value, String message) {
    progress.value = value;
    statusMessage.value = message;
  }

  @override
  void complete(String successMessage) {
    isUploading.value = false;
    completedMessage = successMessage;
  }

  @override
  void handleError(String error) {
    isUploading.value = false;
    errorMessage = error;
  }
}

class _FakeBadgesController extends GetxController implements BadgesController {
  int planDeliveryFetchCount = 0;
  int pendingApprovalsFetchCount = 0;

  @override
  Future<void> fetchPlanDeliveryConfirm() async => planDeliveryFetchCount++;

  @override
  Future<void> fetchPendingApprovals() async => pendingApprovalsFetchCount++;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

OrderModel _sampleOrder({
  String orderId = "DH001/12/26/D",
  String customerId = "KH01",
  String productId = "SP01",
  CustomerModel? customer,
  ProductModel? product,
  DateTime? dateRequestShipping,
}) {
  return OrderModel(
    orderId: orderId,
    dayReceiveOrder: DateTime(2026, 12, 24),
    customerId: customerId,
    productId: productId,
    daoXa: "Tề Gọn",
    lengthPaperCustomer: 100,
    lengthPaperManufacture: 100,
    paperSizeCustomer: 50,
    paperSizeManufacture: 50,
    quantityCustomer: 10,
    quantityManufacture: 10,
    numberChild: 1,
    dvt: "M2",
    price: 10000,
    profit: 5,
    dateRequestShipping: dateRequestShipping,
    chongTham: false,
    isBox: false,
    isFSC: false,
    status: "pending",
    customer: customer,
    product: product,
  );
}

void main() {
  late OrderFormController form;
  late _FakeLookupDataSource lookup;
  late _FakeOrderService orderService;
  late _FakeUploadService uploadService;
  late _FakeUploadController uploadCtrl;
  late _FakeBadgesController badgesCtrl;
  late OrderDialogCoordinator coordinator;

  setUp(() {
    form = OrderFormController();
    lookup = _FakeLookupDataSource();
    orderService = _FakeOrderService();
    uploadService = _FakeUploadService();
    uploadCtrl = _FakeUploadController();
    badgesCtrl = _FakeBadgesController();
    coordinator = OrderDialogCoordinator(
      form: form,
      lookup: lookup,
      orderService: orderService,
      uploadService: uploadService,
      uploadController: uploadCtrl,
      badgesController: badgesCtrl,
      debounceDuration: const Duration(milliseconds: 20),
      postProgressDelay: Duration.zero,
      postErrorDelay: Duration.zero,
    );
  });

  tearDown(() {
    coordinator.dispose();
    form.dispose();
  });

  group("buildLeadTimeWarningText", () {
    test("format đúng cho banner với giấy tấm + thùng", () {
      final eval = DeliveryLeadTimeResult(
        requiresPlanConfirm: true,
        layerCount: 5,
        isBox: true,
        paperDays: 3,
        boxDays: 2,
        minRequiredDays: 5,
        earliestValidDate: DateTime(2026, 12, 30),
      );

      final bannerText = buildLeadTimeWarningText(eval);
      expect(bannerText, contains("Cần tối thiểu 5 ngày giao hàng"));
      expect(bannerText, contains("Giấy 5 lớp: 3 ngày + CĐ 2: 2 ngày"));
      expect(bannerText, contains("30/12/2026"));
    });

    test("hiển thị thêm HH:mm khi earliestValidDate trùng ngày lịch với selectedShippingDate", () {
      final eval = DeliveryLeadTimeResult(
        requiresPlanConfirm: true,
        layerCount: 5,
        isBox: false,
        paperDays: 10,
        boxDays: 0,
        minRequiredDays: 10,
        earliestValidDate: DateTime(2027, 1, 7, 15, 22),
      );

      final bannerText = buildLeadTimeWarningText(
        eval,
        selectedShippingDate: DateTime(2027, 1, 7, 9, 0),
      );
      expect(bannerText, contains("07/01/2027 15:22"));
    });

    test("syncTimeWithNow đồng bộ giờ shippingDate theo now khi chờ quá 1 phút sau lúc chọn ngày", () async {
      lookup.leadTimes = [
        DeliveryLeadTimeModel(
          leadTimeId: 1,
          category: "PAPER",
          layerCount: 3,
          minDays: 10,
          isActive: true,
        ),
      ];
      await coordinator.loadDeliveryLeadTimes();
      form.dayController.text = "M";
      form.songEController.text = "E";
      form.matEController.text = "M";
      // User picks 07/01/2027 at 15:20:00 on Saturday 26/12/2026 (2 Sundays skipped -> 10 working days)
      form.setShippingDate(DateTime(2027, 1, 7), now: DateTime(2026, 12, 26, 15, 20));

      final laterNow = DateTime(2026, 12, 26, 15, 30);
      final withoutSync = coordinator.evaluateLeadTime(
        referenceNow: laterNow,
        syncTimeWithNow: false,
      );
      final withSync = coordinator.evaluateLeadTime(
        referenceNow: laterNow,
        syncTimeWithNow: true,
      );

      expect(withoutSync.requiresPlanConfirm, isTrue);
      expect(withSync.requiresPlanConfirm, isFalse);
    });
  });

  group("OrderDialogCoordinator state & race guards", () {
    test("selectOrderTemplate dùng generation guard bỏ qua response cũ đến sau", () async {
      final firstCompleter = Completer<OrderModel?>();
      final secondCompleter = Completer<OrderModel?>();
      lookup.onFetchOrderDetail = (id) => id == "FIRST" ? firstCompleter.future : secondCompleter.future;

      final f1 = coordinator.selectOrderTemplate("FIRST");
      final f2 = coordinator.selectOrderTemplate("SECOND");

      secondCompleter.complete(_sampleOrder(orderId: "SECOND", customerId: "", productId: ""));
      await f2;
      firstCompleter.complete(_sampleOrder(orderId: "FIRST", customerId: "", productId: ""));
      await f1;

      expect(form.orderIdController.text, "SECOND");
      expect(coordinator.customerBanner.value.customer, isNull);
      expect(coordinator.selectedProduct.value, isNull);
    });

    test("onProductIdChanged bỏ qua kết quả API nếu user đã đổi mã SP khác", () async {
      final completer = Completer<List<ProductModel>>();
      lookup.onSearchProducts = (_) => completer.future;

      form.productIdController.text = "SP_OLD";
      coordinator.onProductIdChanged("SP_OLD");
      await Future.delayed(const Duration(milliseconds: 40));

      // User gõ mã khác trong khi request SP_OLD chưa về
      form.productIdController.text = "SP_NEW";
      completer.complete([ProductModel(productId: "SP_OLD", typeProduct: "Thùng/hộp")]);
      await Future.delayed(const Duration(milliseconds: 10));

      expect(coordinator.selectedProduct.value, isNull);
      expect(form.typeProduct.text, "");
    });

    test("clearCustomerIfEmpty chỉ reset khi customerIdController rỗng", () {
      final customer = CustomerModel(
        customerId: "KH01",
        customerName: "An",
        companyName: "Cty An",
        companyAddress: "Addr",
        shippingAddress: "Ship",
        customerSource: "Web",
        mst: "123",
        phone: "0900",
        cskh: "CSKH",
      );
      form.applySelectedCustomer(customer);
      coordinator.customerBanner.value = CustomerBannerState(customer: customer, showDebtBanner: true);

      coordinator.clearCustomerIfEmpty();
      expect(coordinator.customerBanner.value.customer, isNotNull);
      expect(form.customerNameController.text, "An");

      form.customerIdController.clear();
      coordinator.clearCustomerIfEmpty();
      expect(coordinator.customerBanner.value.customer, isNull);
      expect(form.customerNameController.text, "");
    });

    test("fetchAllProducts tự khớp selectedProduct và notify leadTimeListenable", () async {
      var notified = 0;
      coordinator.leadTimeListenable.addListener(() => notified++);

      form.productIdController.text = "sp99";
      lookup.onFetchAllProducts =
          () async => [ProductModel(productId: "SP99", typeProduct: "Giấy Quấn Cuồn")];

      await coordinator.fetchAllProducts();

      expect(coordinator.selectedProduct.value?.productId, "SP99");
      expect(notified, 1);
    });
  });

  group("OrderDialogCoordinator.uploadAndSave", () {
    test("thêm đơn thành công có ảnh, refresh badges và gọi callback", () async {
      String? callbackId;
      orderService.onAdd = (data) async {
        expect(data["imageData"]["imageUrl"], "https://cdn.example.com/a.jpg");
        return {"orderId": "DH001/12/26/D999", "status": "waiting_plan_confirm"};
      };

      final result = await coordinator.uploadAndSave(
        order: _sampleOrder(dateRequestShipping: DateTime(2026, 12, 25)),
        imageBytes: Uint8List.fromList([1, 2, 3]),
        isDeleteImage: false,
        isAdd: true,
        originalOrderId: null,
        requiresPlanConfirmOnUpdate: false,
        onOrderAddOrUpdate: (id) => callbackId = id,
      );

      expect(result.success, isTrue);
      expect(callbackId, "DH001/12/26/D999");
      expect(badgesCtrl.planDeliveryFetchCount, 1);
      expect(badgesCtrl.pendingApprovalsFetchCount, 1);
      expect(uploadCtrl.completedMessage, "Đã tạo đơn hàng và gửi Kế hoạch xác nhận ngày giao");
    });

    test("ApiException có message == null không crash và trả fallback message", () async {
      orderService.onAdd = (_) async {
        throw ApiException(status: 400, message: null, errorCode: "PREFIX_CUSTOMER_MISMATCH");
      };

      final result = await coordinator.uploadAndSave(
        order: _sampleOrder(dateRequestShipping: DateTime(2026, 12, 25)),
        imageBytes: null,
        isDeleteImage: false,
        isAdd: true,
        originalOrderId: null,
        requiresPlanConfirmOnUpdate: false,
      );

      expect(result.success, isFalse);
      expect(result.apiErrorMessage, "Có lỗi xảy ra, vui lòng thử lại");
      expect(result.shouldRevalidateForm, isTrue);
      expect(uploadCtrl.isUploading.value, isFalse);
    });
  });
}

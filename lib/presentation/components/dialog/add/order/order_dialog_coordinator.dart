import "dart:async";
import "package:dongtam/data/controller/badges_controller.dart";
import "package:dongtam/data/controller/system_config_controller.dart";
import "package:dongtam/data/controller/upload_process_controller.dart";
import "package:dongtam/data/models/admin/delivery_lead_time_model.dart";
import "package:dongtam/data/models/customer/customer_model.dart";
import "package:dongtam/data/models/order/model_helper/paper_classification_item.dart";
import "package:dongtam/data/models/order/order_model.dart";
import "package:dongtam/data/models/product/product_model.dart";
import "package:dongtam/presentation/components/dialog/add/order/order_form_controller.dart";
import "package:dongtam/service/admin/admin_service.dart";
import "package:dongtam/service/config/upload_cloudinary_service.dart";
import "package:dongtam/service/customer_service.dart";
import "package:dongtam/service/order_service.dart";
import "package:dongtam/service/product_service.dart";
import "package:dongtam/utils/handleError/api_exception.dart";
import "package:dongtam/utils/helper/customer_search_helper.dart";
import "package:dongtam/utils/helper/orderHelper/delivery_lead_time_helper.dart";
import "package:dongtam/utils/logger/app_logger.dart";
import "package:flutter/foundation.dart";
import "package:get/get.dart";
import "package:intl/intl.dart";

class OrderSubmitResult {
  final bool success;
  final String? apiErrorMessage;
  final bool shouldRevalidateForm;

  const OrderSubmitResult({
    required this.success,
    this.apiErrorMessage,
    this.shouldRevalidateForm = false,
  });
}

class CustomerBannerState {
  final CustomerModel? customer;
  final bool showDebtBanner;
  final bool hasOverdueDebt;
  final int maxOverdueDays;
  final double totalOverdueAmount;
  final double minDepositRate;

  const CustomerBannerState({
    this.customer,
    this.showDebtBanner = false,
    this.hasOverdueDebt = false,
    this.maxOverdueDays = 0,
    this.totalOverdueAmount = 0,
    this.minDepositRate = 0.3,
  });

  bool get isBlockedToSell => customer?.payment?.isAllowedToSell == false;
}

class RejectedPlanState {
  final DateTime? shippingDate;
  final String? reason;

  const RejectedPlanState({this.shippingDate, this.reason});
}

class OrderStageOneState {
  final bool isEdit;
  final ValueListenable<CustomerBannerState> customerBanner;
  final ValueListenable<RejectedPlanState> rejectedPlan;
  final Listenable leadTimeListenable;
  final DeliveryLeadTimeResult Function() evaluateLeadTime;

  const OrderStageOneState({
    required this.isEdit,
    required this.customerBanner,
    required this.rejectedPlan,
    required this.leadTimeListenable,
    required this.evaluateLeadTime,
  });
}

abstract class OrderLookupDataSource {
  Future<List<OrderModel>> searchOrderIds(String pattern);
  Future<OrderModel?> fetchOrderDetail(String orderId);
  Future<List<CustomerModel>> fetchAllCustomers({bool forceRefresh = false});
  Future<CustomerModel?> fetchCustomerById(String customerId);
  Future<List<ProductModel>> fetchAllProducts({bool forceRefresh = false});
  Future<List<ProductModel>> searchProducts(String pattern);
  Future<List<PaperClassificationItem>> fetchAllPaperCodes();
  Future<List<DeliveryLeadTimeModel>> fetchDeliveryLeadTimes();
}

class _DefaultOrderLookupDataSource implements OrderLookupDataSource {
  const _DefaultOrderLookupDataSource();

  @override
  Future<List<OrderModel>> searchOrderIds(String pattern) async {
    if (pattern.trim().length < 3) return [];
    return OrderService().getOrderIdRaw(orderId: pattern);
  }

  @override
  Future<OrderModel?> fetchOrderDetail(String orderId) {
    return OrderService().getOrderDetail(orderId: orderId);
  }

  @override
  Future<List<CustomerModel>> fetchAllCustomers({bool forceRefresh = false}) {
    return CustomerService().getCachedAllCustomers(forceRefresh: forceRefresh);
  }

  @override
  Future<CustomerModel?> fetchCustomerById(String customerId) {
    return CustomerService().getCustomerById(customerId);
  }

  @override
  Future<List<ProductModel>> fetchAllProducts({bool forceRefresh = false}) {
    return ProductService().getCachedAllProducts(forceRefresh: forceRefresh);
  }

  @override
  Future<List<ProductModel>> searchProducts(String pattern) async {
    final result = await ProductService().getProducts(field: "productId", keyword: pattern);
    if (result["products"] != null && result["products"] is List<ProductModel>) {
      return result["products"] as List<ProductModel>;
    }
    return [];
  }

  @override
  Future<List<PaperClassificationItem>> fetchAllPaperCodes() {
    return OrderService().getPaperCodeForStructure();
  }

  @override
  Future<List<DeliveryLeadTimeModel>> fetchDeliveryLeadTimes() async {
    if (Get.isRegistered<SystemConfigController>()) {
      final configCtrl = Get.find<SystemConfigController>();
      if (configCtrl.deliveryLeadTimes.isNotEmpty) {
        return List.from(configCtrl.deliveryLeadTimes);
      }
      return configCtrl.refreshDeliveryLeadTimes();
    }
    return AdminService().getDeliveryLeadTimes();
  }
}

class OrderStageOneActions {
  final Future<List<OrderModel>> Function(String pattern) searchOrderIds;
  final Future<void> Function(String orderId) onOrderTemplateSelected;
  final Future<List<CustomerModel>> Function(String pattern) searchCustomers;
  final Future<void> Function(CustomerModel customer) onCustomerSelected;
  final VoidCallback onCustomerCleared;
  final VoidCallback onAddCustomerTap;
  final Future<List<ProductModel>> Function(String pattern) searchProducts;
  final ValueChanged<ProductModel> onProductSelected;
  final ValueChanged<String> onProductIdChanged;
  final VoidCallback onProductCleared;
  final VoidCallback onAddProductTap;
  final Future<void> Function() onPickShippingDate;
  final Future<void> Function() onOpenStructureBuilder;

  const OrderStageOneActions({
    required this.searchOrderIds,
    required this.onOrderTemplateSelected,
    required this.searchCustomers,
    required this.onCustomerSelected,
    required this.onCustomerCleared,
    required this.onAddCustomerTap,
    required this.searchProducts,
    required this.onProductSelected,
    required this.onProductIdChanged,
    required this.onProductCleared,
    required this.onAddProductTap,
    required this.onPickShippingDate,
    required this.onOpenStructureBuilder,
  });
}

/// Formatter cảnh báo ngày giao hàng gấp
String buildLeadTimeWarningText(
  DeliveryLeadTimeResult eval, {
  DateTime? selectedShippingDate,
}) {
  final sameCalendarDay =
      eval.earliestValidDate != null &&
      selectedShippingDate != null &&
      eval.earliestValidDate!.toLocal().year == selectedShippingDate.toLocal().year &&
      eval.earliestValidDate!.toLocal().month == selectedShippingDate.toLocal().month &&
      eval.earliestValidDate!.toLocal().day == selectedShippingDate.toLocal().day;
  final earliestText =
      eval.earliestValidDate != null
          ? DateFormat(sameCalendarDay ? "dd/MM/yyyy HH:mm" : "dd/MM/yyyy")
              .format(eval.earliestValidDate!.toLocal())
          : "";
  final breakdown =
      eval.isBox && eval.boxDays > 0
          ? " (${eval.isRollPaper ? "Giấy Quấn Cuồn" : "Giấy ${eval.layerCount} lớp"}: ${eval.paperDays} ngày + CĐ 2: ${eval.boxDays} ngày)"
          : "";

  return "Cần tối thiểu ${eval.minRequiredDays} ngày giao hàng $breakdown (không tính CN) — "
      "Đủ điều kiện từ ngày: $earliestText.";
}

class OrderDialogCoordinator {
  final OrderFormController form;
  final OrderLookupDataSource _lookup;
  final OrderService? _orderService;
  final UploadCloudinaryService? _uploadService;
  final UploadProcessController? _uploadController;
  final BadgesController? _badgesController;
  final Duration _debounceDuration;
  final Duration _postProgressDelay;
  final Duration _postErrorDelay;

  final customerBanner = ValueNotifier<CustomerBannerState>(const CustomerBannerState());
  final rejectedPlan = ValueNotifier<RejectedPlanState>(const RejectedPlanState());
  final selectedProduct = ValueNotifier<ProductModel?>(null);
  final _leadTimesVersion = ValueNotifier<int>(0);

  late final Listenable leadTimeListenable = Listenable.merge([
    form.isBoxChecked,
    form.dateShippingNotifier,
    form.structureVersion,
    selectedProduct,
    _leadTimesVersion,
  ]);

  List<CustomerModel> allCustomers = [];
  List<ProductModel> allProducts = [];
  List<PaperClassificationItem> allPapers = [];
  List<DeliveryLeadTimeModel> _deliveryLeadTimes = [];

  Timer? _productIdDebounce;
  int _templateGeneration = 0;
  int _customerDetailGeneration = 0;
  bool _disposed = false;

  OrderDialogCoordinator({
    required this.form,
    OrderLookupDataSource? lookup,
    OrderService? orderService,
    UploadCloudinaryService? uploadService,
    UploadProcessController? uploadController,
    BadgesController? badgesController,
    Duration debounceDuration = const Duration(milliseconds: 300),
    Duration postProgressDelay = const Duration(milliseconds: 800),
    Duration postErrorDelay = const Duration(milliseconds: 1500),
  }) : _lookup = lookup ?? const _DefaultOrderLookupDataSource(),
       _orderService = orderService,
       _uploadService = uploadService,
       _uploadController = uploadController,
       _badgesController = badgesController,
       _debounceDuration = debounceDuration,
       _postProgressDelay = postProgressDelay,
       _postErrorDelay = postErrorDelay;

  bool get isDisposed => _disposed;

  OrderStageOneState buildStageOneState({required bool isEdit}) {
    return OrderStageOneState(
      isEdit: isEdit,
      customerBanner: customerBanner,
      rejectedPlan: rejectedPlan,
      leadTimeListenable: leadTimeListenable,
      evaluateLeadTime:
          () => evaluateLeadTime(syncTimeWithNow: !isEdit || form.hasChangedShippingDate),
    );
  }

  void initFromOrder(OrderModel order) {
    rejectedPlan.value = RejectedPlanState(
      shippingDate: order.rejectedPlanShippingDate,
      reason: order.rejectedPlanReason,
    );
    fillFormWithOrder(order, fromTemplate: false);
  }

  void fillFormWithOrder(OrderModel selectedOrder, {bool fromTemplate = false}) {
    if (_disposed) return;

    if (fromTemplate) {
      rejectedPlan.value = RejectedPlanState(
        shippingDate: selectedOrder.rejectedPlanShippingDate,
        reason: selectedOrder.rejectedPlanReason,
      );
    }

    if (selectedOrder.customer != null) {
      customerBanner.value = CustomerBannerState(
        customer: selectedOrder.customer,
        showDebtBanner: fromTemplate ? true : customerBanner.value.showDebtBanner,
        hasOverdueDebt: selectedOrder.hasOverdueDebt,
        maxOverdueDays: selectedOrder.maxOverdueDays,
        totalOverdueAmount: selectedOrder.totalOverdueAmount,
        minDepositRate: selectedOrder.minDepositRate ?? 0.3,
      );
    } else {
      customerBanner.value = const CustomerBannerState();
    }

    selectedProduct.value = selectedOrder.product;
    form.fillFromOrder(selectedOrder);

    if (selectedOrder.customerId.trim().isNotEmpty) {
      refreshSelectedCustomerDetails(selectedOrder.customerId);
    }
  }

  Future<void> selectOrderTemplate(String orderId) async {
    final generation = ++_templateGeneration;
    try {
      final detail = await _lookup.fetchOrderDetail(orderId);
      if (_disposed || generation != _templateGeneration || detail == null) return;
      fillFormWithOrder(detail, fromTemplate: true);
    } catch (e, s) {
      AppLogger.e("Lỗi khi tải chi tiết đơn mẫu", error: e, stackTrace: s);
    }
  }

  Future<void> refreshSelectedCustomerDetails(String customerId) async {
    final generation = ++_customerDetailGeneration;
    final normalizedId = customerId.trim().toUpperCase();
    try {
      final detailed = await _lookup.fetchCustomerById(customerId);
      if (_disposed ||
          generation != _customerDetailGeneration ||
          detailed == null ||
          form.customerIdController.text.trim().toUpperCase() != normalizedId) {
        return;
      }
      customerBanner.value = CustomerBannerState(
        customer: detailed,
        showDebtBanner: true,
        hasOverdueDebt: detailed.hasOverdueDebt,
        maxOverdueDays: detailed.maxOverdueDays,
        totalOverdueAmount: detailed.totalOverdueAmount,
        minDepositRate: detailed.minDepositRate ?? 0.3,
      );
    } catch (_) {}
  }

  Future<void> fetchAllCustomers({bool forceRefresh = false}) async {
    try {
      final fetched = await _lookup.fetchAllCustomers(forceRefresh: forceRefresh);
      if (!_disposed) allCustomers = fetched;
    } catch (e, s) {
      AppLogger.e("Lỗi khi tải danh sách khách hàng", error: e, stackTrace: s);
    }
  }

  Future<void> fetchAllProducts({bool forceRefresh = false}) async {
    try {
      final fetched = await _lookup.fetchAllProducts(forceRefresh: forceRefresh);
      if (_disposed) return;
      allProducts = fetched;

      if (selectedProduct.value == null && form.productIdController.text.trim().isNotEmpty) {
        final code = form.productIdController.text.trim().toUpperCase();
        final matched = allProducts.firstWhereOrNull(
          (p) => p.productId.trim().toUpperCase() == code,
        );
        if (matched != null) {
          selectedProduct.value = matched;
        }
      }
    } catch (e, s) {
      AppLogger.e("Lỗi khi tải danh sách sản phẩm", error: e, stackTrace: s);
    }
  }

  Future<void> fetchAllPaperCodes() async {
    try {
      final fetched = await _lookup.fetchAllPaperCodes();
      if (!_disposed) allPapers = fetched;
    } catch (e, s) {
      AppLogger.e("Lỗi khi tải danh sách giấy", error: e, stackTrace: s);
    }
  }

  Future<void> loadDeliveryLeadTimes() async {
    try {
      final fetched = await _lookup.fetchDeliveryLeadTimes();
      if (_disposed) return;
      _deliveryLeadTimes = fetched;
      _leadTimesVersion.value++;
    } catch (e, s) {
      AppLogger.e("Lỗi khi tải bảng định mức ngày giao hàng", error: e, stackTrace: s);
    }
  }

  Future<List<OrderModel>> searchOrderIds(String pattern) => _lookup.searchOrderIds(pattern);

  Future<List<CustomerModel>> searchCustomers(String pattern) async {
    if (allCustomers.isEmpty) {
      await fetchAllCustomers();
    }
    return CustomerSearchHelper.search(allCustomers, pattern);
  }

  Future<List<ProductModel>> searchProducts(String pattern) => _lookup.searchProducts(pattern);

  Future<void> selectCustomer(CustomerModel customer) async {
    if (_disposed) return;
    customerBanner.value = CustomerBannerState(
      customer: customer,
      showDebtBanner: true,
      hasOverdueDebt: customer.hasOverdueDebt,
      maxOverdueDays: customer.maxOverdueDays,
      totalOverdueAmount: customer.totalOverdueAmount,
      minDepositRate: customer.minDepositRate ?? 0.3,
    );
    form.applySelectedCustomer(customer);
    await refreshSelectedCustomerDetails(customer.customerId);
  }

  void clearCustomerIfEmpty() {
    if (_disposed || form.customerIdController.text.isNotEmpty) return;
    _customerDetailGeneration++;
    customerBanner.value = const CustomerBannerState();
    form.clearCustomerFields();
  }

  void selectProduct(ProductModel product) {
    if (_disposed) return;
    selectedProduct.value = product;
    form.applySelectedProduct(product, updateProductId: true);
  }

  void clearProductIfEmpty() {
    if (_disposed || form.productIdController.text.isNotEmpty) return;
    _productIdDebounce?.cancel();
    selectedProduct.value = null;
    form.clearProductFields();
  }

  void onProductIdChanged(String value) {
    _productIdDebounce?.cancel();
    _productIdDebounce = Timer(_debounceDuration, () async {
      final code = value.trim().toUpperCase();
      if (_disposed || code.isEmpty) return;

      ProductModel? matched = allProducts.firstWhereOrNull(
        (p) => p.productId.trim().toUpperCase() == code,
      );

      if (matched == null) {
        try {
          final list = await _lookup.searchProducts(code);
          matched = list.firstWhereOrNull((p) => p.productId.trim().toUpperCase() == code);
        } catch (e) {
          AppLogger.e("Lỗi tìm kiếm sản phẩm theo mã: $e");
        }
      }

      if (_disposed || form.productIdController.text.trim().toUpperCase() != code) return;
      if (matched != null) {
        selectedProduct.value = matched;
        form.applySelectedProduct(matched);
      }
    });
  }

  ProductModel? resolveCurrentProduct() {
    return selectedProduct.value ??
        allProducts.firstWhereOrNull(
          (p) =>
              p.productId.trim().toUpperCase() ==
              form.productIdController.text.trim().toUpperCase(),
        );
  }

  DeliveryLeadTimeResult evaluateLeadTime({
    DateTime? referenceNow,
    DateTime? shippingDateOverride,
    bool syncTimeWithNow = false,
  }) {
    final now = referenceNow ?? DateTime.now();
    DateTime? effectiveShipping = shippingDateOverride ?? form.dateShippingNotifier.value;
    if (effectiveShipping != null && shippingDateOverride == null && syncTimeWithNow) {
      effectiveShipping = DateTime(
        effectiveShipping.year,
        effectiveShipping.month,
        effectiveShipping.day,
        now.hour,
        now.minute,
        now.second,
      );
    }
    return DeliveryLeadTimeHelper.evaluate(
      layerCount: form.countLayersFromForm(),
      isBox: form.isBoxChecked.value,
      typeProduct: selectedProduct.value?.typeProduct ?? form.typeProduct.text,
      baseDate: now,
      shippingDate: effectiveShipping,
      rules: _deliveryLeadTimes,
    );
  }

  Future<OrderSubmitResult> uploadAndSave({
    required OrderModel order,
    required Uint8List? imageBytes,
    required bool isDeleteImage,
    required bool isAdd,
    required String? originalOrderId,
    required bool requiresPlanConfirmOnUpdate,
    void Function(String orderId)? onOrderAddOrUpdate,
  }) async {
    UploadProcessController? uploadCtrl;

    try {
      uploadCtrl = _uploadController ?? Get.find<UploadProcessController>();
      final badgesCtrl = _badgesController ?? Get.find<BadgesController>();
      final orderService = _orderService ?? OrderService();
      final uploadService = _uploadService ?? UploadCloudinaryService();

      uploadCtrl.isUploading.value = true;
      uploadCtrl.updateProgress(0.15, "Đang xử lý...");

      String? finalImageUrl;
      String? finalPublicId;

      if (imageBytes != null) {
        final uploadResult = await uploadService.uploadToCloudinary(
          folderName: "orders",
          imageBytes: imageBytes,
          onProgress: (p) {
            final totalProgress = 0.15 + (p * 0.65);
            uploadCtrl!.updateProgress(totalProgress, "Đang tải ảnh...");
          },
        );
        finalImageUrl = uploadResult?.imageUrl;
        finalPublicId = uploadResult?.publicId;
      } else {
        uploadCtrl.updateProgress(0.8, "Bỏ qua tải ảnh...");
      }

      uploadCtrl.updateProgress(0.85, "Đang lưu đơn hàng vào hệ thống...");

      AppLogger.i(
        isAdd ? "Thêm đơn hàng mới: ${order.orderId}" : "Cập nhật đơn hàng: ${order.orderId}",
      );

      final orderJson = order.toJson();
      orderJson["imageData"] = {"imageUrl": finalImageUrl, "publicId": finalPublicId};
      orderJson["isDeleteImage"] = isDeleteImage;

      String? orderId;
      bool requiresPlanConfirm = false;
      if (isAdd) {
        final response = await orderService.addOrders(orderData: orderJson);
        orderId = response["orderId"]?.toString();
        requiresPlanConfirm = response["status"] == "waiting_plan_confirm";
      } else {
        if (originalOrderId == null || originalOrderId.isEmpty) {
          throw StateError("Thiếu mã đơn hàng gốc khi cập nhật đơn");
        }
        await orderService.updateOrder(orderId: originalOrderId, orderUpdated: orderJson);
        requiresPlanConfirm = requiresPlanConfirmOnUpdate;
      }

      uploadCtrl.updateProgress(1.0, "Đã lưu xong!");
      if (_postProgressDelay > Duration.zero) {
        await Future.delayed(_postProgressDelay);
      }

      final successMessage =
          requiresPlanConfirm
              ? (isAdd
                  ? "Đã tạo đơn hàng và gửi Kế hoạch xác nhận ngày giao"
                  : "Đã cập nhật đơn hàng và gửi Kế hoạch xác nhận ngày giao")
              : (isAdd ? "Tạo đơn hàng thành công" : "Cập nhật đơn hàng thành công");

      uploadCtrl.complete(successMessage);
      badgesCtrl.fetchPlanDeliveryConfirm();
      badgesCtrl.fetchPendingApprovals();
      onOrderAddOrUpdate?.call(orderId ?? order.orderId);

      return const OrderSubmitResult(success: true);
    } on ApiException catch (e) {
      uploadCtrl?.updateProgress(0.7, "Có lỗi xảy ra");
      if (_postErrorDelay > Duration.zero) {
        await Future.delayed(_postErrorDelay);
      }
      uploadCtrl?.isUploading.value = false;

      const fallback = "Có lỗi xảy ra, vui lòng thử lại";
      final message = (e.message != null && e.message!.isNotEmpty) ? e.message! : fallback;

      return OrderSubmitResult(
        success: false,
        apiErrorMessage: message,
        shouldRevalidateForm: true,
      );
    } catch (e, s) {
      AppLogger.e("Lỗi lưu dữ liệu ngầm", error: e, stackTrace: s);
      uploadCtrl?.handleError("Không thể lưu dữ liệu đơn hàng");
      return const OrderSubmitResult(success: false);
    }
  }

  void dispose() {
    _disposed = true;
    _productIdDebounce?.cancel();
    customerBanner.dispose();
    rejectedPlan.dispose();
    selectedProduct.dispose();
    _leadTimesVersion.dispose();
  }
}

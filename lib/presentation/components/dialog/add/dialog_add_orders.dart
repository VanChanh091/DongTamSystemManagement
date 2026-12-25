import "dart:async";
import "package:dongtam/data/models/order/model_helper/paper_structure_result.dart";
import "package:dongtam/data/models/order/order_model.dart";
import "package:dongtam/presentation/components/dialog/add/dialog_add_customer.dart";
import "package:dongtam/presentation/components/dialog/add/dialog_add_product.dart";
import "package:dongtam/presentation/components/dialog/add/order/order_dialog_coordinator.dart";
import "package:dongtam/presentation/components/dialog/add/order/order_dialog_sections.dart";
import "package:dongtam/presentation/components/dialog/add/order/order_form_controller.dart";
import "package:dongtam/presentation/components/shared/other/dialog_shared.dart";
import "package:dongtam/presentation/components/shared/other/resizable_dialog.dart";
import "package:dongtam/utils/handleError/show_snack_bar.dart";
import "package:dongtam/utils/helper/image/paste_image_order.dart";
import "package:dongtam/utils/helper/orderHelper/delivery_lead_time_helper.dart";
import "package:dongtam/utils/helper/orderHelper/paper_structure_helper.dart";
import "package:dongtam/utils/helper/reponsive/reponsive_dialog.dart";
import "package:dongtam/utils/logger/app_logger.dart";
import "package:flutter/material.dart";

class OrderDialog extends StatefulWidget {
  final OrderModel? order;
  final void Function(String orderId)? onOrderAddOrUpdate;

  const OrderDialog({super.key, this.order, required this.onOrderAddOrUpdate});

  @override
  State<OrderDialog> createState() => _OrderDialogState();
}

class _OrderDialogState extends State<OrderDialog> {
  final formKey = GlobalKey<FormState>();
  final _form = OrderFormController();
  late final OrderDialogCoordinator _coordinator;
  late final _OrderDialogUiActions _uiActions;
  late final OrderStageOneState _stageOneState;
  late final OrderStageOneActions _stageOneActions;
  Timer? _deferredPrefetchTimer;
  bool _isLoadingPaperCodes = false;
  String? originalOrderId;

  @override
  void initState() {
    super.initState();
    final isEdit = widget.order != null;
    _coordinator = OrderDialogCoordinator(form: _form);
    _uiActions = _OrderDialogUiActions(this);
    _stageOneState = _coordinator.buildStageOneState(isEdit: isEdit);
    _stageOneActions = _uiActions.buildStageOneActions();

    if (isEdit) {
      originalOrderId = widget.order!.orderId;
      _coordinator.initFromOrder(widget.order!);
    } else {
      _form.vatController.text = "8";
    }

    _coordinator.loadDeliveryLeadTimes();
    _form.attachFieldListeners();

    // Hoãn tải danh mục khách hàng & sản phẩm sau animation mở dialog để tránh khựng frame đầu
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _deferredPrefetchTimer = Timer(const Duration(milliseconds: 200), () {
        if (!mounted) return;
        _coordinator.fetchAllCustomers();
        _coordinator.fetchAllProducts();
      });
    });
  }

  Future<void> _submit() async {
    if (_coordinator.customerBanner.value.isBlockedToSell) {
      showSnackBarError(
        context,
        "Khách hàng này đang bị tạm ngưng bán hàng, không thể xác nhận đơn!",
      );
      return;
    }

    if (!formKey.currentState!.validate()) return;

    // Chặn lưu khi Mã sản phẩm không khớp Sóng / Số lớp với Kết cấu
    if (_form.structureController.text.trim().isNotEmpty) {
      final structWave = _form.detectWaveFromForm();
      final structLayers = _form.countLayersFromForm();
      final prod = _coordinator.resolveCurrentProduct();

      if (prod != null) {
        final prodWave = prod.wave?.trim().toUpperCase();
        final prodLayers = prod.layerCount;
        final waveMismatch =
            prodWave != null &&
            prodWave.isNotEmpty &&
            structWave.isNotEmpty &&
            prodWave != structWave;
        final layerMismatch =
            prodLayers != null && prodLayers > 0 && structLayers > 0 && prodLayers != structLayers;

        if (waveMismatch || layerMismatch) {
          showSnackBarError(
            context,
            "Không thể lưu: Sản phẩm '${prod.productId}' (Sóng ${prod.wave}, ${prod.layerCount} lớp) không khớp với kết cấu đang nhập (Sóng $structWave, $structLayers lớp). Vui lòng kiểm tra lại!",
          );
          return;
        }
      }
    }

    // Chặn lưu nếu đơn bị Kế hoạch từ chối mà Sale chưa tăng ngày giao hàng
    final rejectedDate = _coordinator.rejectedPlan.value.shippingDate;
    if (rejectedDate != null) {
      final currentShipping = _form.dateShippingNotifier.value;
      if (currentShipping == null ||
          !DeliveryLeadTimeHelper.isLaterCalendarDay(currentShipping, rejectedDate)) {
        showSnackBarError(
          context,
          "Đơn hàng đã bị kế hoạch từ chối ngày giao hàng. Vui lòng chọn ngày giao muộn hơn!",
        );
        return;
      }
    }

    // Tính ngày giao hiệu lực ở biến cục bộ, KHÔNG mutate dateShippingNotifier trước khi user xác nhận
    final submitNow = DateTime.now();
    DateTime effectiveShippingDate = _form.dateShippingNotifier.value ?? submitNow;
    if (widget.order == null || _form.hasChangedShippingDate) {
      effectiveShippingDate = DateTime(
        effectiveShippingDate.year,
        effectiveShippingDate.month,
        effectiveShippingDate.day,
        submitNow.hour,
        submitNow.minute,
        submitNow.second,
      );
    }

    final leadTimeEval = _coordinator.evaluateLeadTime(
      referenceNow: submitNow,
      shippingDateOverride: effectiveShippingDate,
    );

    try {
      final newOrder = _form.buildOrderModel(effectiveShippingDate: effectiveShippingDate);
      final isAdd = widget.order == null;

      final result = await _coordinator.uploadAndSave(
        order: newOrder,
        imageBytes: _form.pickedOrderImage,
        isDeleteImage: _form.isDeleteImage,
        isAdd: isAdd,
        originalOrderId: originalOrderId,
        requiresPlanConfirmOnUpdate: leadTimeEval.requiresPlanConfirm,
        onOrderAddOrUpdate: widget.onOrderAddOrUpdate,
      );

      if (!mounted) return;

      if (result.success) {
        Navigator.of(context).pop();
      } else if (result.apiErrorMessage != null) {
        showSnackBarError(context, result.apiErrorMessage!);
        if (result.shouldRevalidateForm) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted && formKey.currentState != null) {
              formKey.currentState!.validate();
            }
          });
        }
      }
    } catch (e, s) {
      if (!mounted) return;
      AppLogger.e(
        widget.order == null ? "Lỗi khi thêm đơn hàng" : "Lỗi khi sửa đơn hàng",
        error: e,
        stackTrace: s,
      );
      showSnackBarError(context, "Lỗi: Không thể lưu dữ liệu");
    }
  }

  @override
  void dispose() {
    _deferredPrefetchTimer?.cancel();
    _coordinator.dispose();
    _form.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ResizableDialog(
      initialWidth: ResponsiveSize.getWidth(context, ResponsiveType.xLarge),
      minWidth: 1100,
      maxWidth: 1500,
      minHeight: 600,
      actions: [
        ValueListenableBuilder<CustomerBannerState>(
          valueListenable: _coordinator.customerBanner,
          builder:
              (context, banner, _) => Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 8,
                children: buildDialogActions(
                  context: context,
                  onConfirm: banner.isBlockedToSell ? null : _submit,
                ),
              ),
        ),
      ],
      child: Material(
        color: Colors.transparent,
        child: SingleChildScrollView(
          scrollDirection: Axis.vertical,
          child: Form(
            key: formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                OrderStageOneSection(form: _form, state: _stageOneState, actions: _stageOneActions),
                OrderStageTwoSection(form: _form),
                const SizedBox(height: 20),
                ValueListenableBuilder<int>(
                  valueListenable: _form.structureVersion,
                  builder:
                      (context, _, _) => PasteImageOrder(
                        initialImage: _form.pickedOrderImage,
                        initialImageUrl: _form.orderImageUrl,
                        initialIsDelete: _form.isDeleteImage,
                        onImageChanged: (bytes, url, isDelete) {
                          _form.pickedOrderImage = bytes;
                          _form.orderImageUrl = url;
                          _form.isDeleteImage = isDelete;
                        },
                      ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _OrderDialogUiActions {
  final _OrderDialogState _state;

  const _OrderDialogUiActions(this._state);

  OrderStageOneActions buildStageOneActions() {
    final coordinator = _state._coordinator;
    return OrderStageOneActions(
      searchOrderIds: coordinator.searchOrderIds,
      onOrderTemplateSelected: coordinator.selectOrderTemplate,
      searchCustomers: coordinator.searchCustomers,
      onCustomerSelected: coordinator.selectCustomer,
      onCustomerCleared: coordinator.clearCustomerIfEmpty,
      onAddCustomerTap: _openAddCustomerDialog,
      searchProducts: coordinator.searchProducts,
      onProductSelected: coordinator.selectProduct,
      onProductIdChanged: coordinator.onProductIdChanged,
      onProductCleared: coordinator.clearProductIfEmpty,
      onAddProductTap: _openAddProductDialog,
      onPickShippingDate: _pickShippingDate,
      onOpenStructureBuilder: _openStructureBuilder,
    );
  }

  void _openAddCustomerDialog() {
    if (!_state.mounted) return;
    showDialog(
      context: _state.context,
      builder:
          (_) => CustomerDialog(
            customer: null,
            onCustomerAddOrUpdate: () {
              _state._coordinator.fetchAllCustomers(forceRefresh: true);
            },
          ),
    );
  }

  void _openAddProductDialog() {
    if (!_state.mounted) return;
    showDialog(
      context: _state.context,
      builder:
          (_) => ProductDialog(
            product: null,
            onProductAddOrUpdate: () {
              _state._coordinator.fetchAllProducts(forceRefresh: true);
            },
          ),
    );
  }

  Future<void> _pickShippingDate() async {
    if (!_state.mounted) return;
    final now = DateTime.now();
    final firstDate = DateTime(now.year, now.month, now.day);
    final candidateInit = _state._form.dateShippingNotifier.value ?? firstDate;
    final initialDate = candidateInit.isBefore(firstDate) ? firstDate : candidateInit;

    final pickedDate = await showDatePicker(
      context: _state.context,
      initialDate: initialDate,
      firstDate: firstDate,
      lastDate: DateTime(2100),
      builder: (BuildContext context, Widget? child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: Colors.blue,
              onPrimary: Colors.white,
              onSurface: Colors.black,
            ),
            dialogTheme: const DialogThemeData(backgroundColor: Colors.white12),
          ),
          child: child!,
        );
      },
    );

    if (pickedDate != null && _state.mounted) {
      _state._form.setShippingDate(pickedDate);
    }
  }

  Future<void> _openStructureBuilder() async {
    if (!_state.mounted || _state._isLoadingPaperCodes) return;

    // Lazy-load danh sách mã giấy khi user thực sự mở popup kết cấu
    if (_state._coordinator.allPapers.isEmpty) {
      _state._isLoadingPaperCodes = true;
      try {
        await _state._coordinator.fetchAllPaperCodes();
      } finally {
        _state._isLoadingPaperCodes = false;
      }
      if (!_state.mounted) return;
    }

    final selectedProduct = _state._coordinator.selectedProduct.value;
    String? initialWave;
    int? initialLayerCount;

    if (selectedProduct != null) {
      final layer = selectedProduct.layerCount;
      final wave = selectedProduct.wave?.trim();
      if (layer != null && layer > 0) initialLayerCount = layer;
      if (wave != null && wave.isNotEmpty) initialWave = wave;
    }

    final result = await showDialog<PaperStructureResult>(
      barrierDismissible: false,
      context: _state.context,
      builder:
          (ctx) => PaperStructureHelper(
            productName: selectedProduct?.productName ?? _state._form.nameSpController.text,
            allPapers: _state._coordinator.allPapers,
            initialData: _state._form.buildStructureInitialData(),
            initialWave: initialWave,
            initialLayerCount: initialLayerCount,
          ),
    );

    if (result != null && _state.mounted) {
      _state._form.applyStructureResult(result);

      if (result.wave != null &&
          selectedProduct?.wave != null &&
          selectedProduct!.wave!.isNotEmpty &&
          result.wave!.toUpperCase() != selectedProduct.wave!.toUpperCase()) {
        showSnackBarWarning(
          _state.context,
          "Cảnh báo: Kết cấu vừa chọn (Sóng ${result.wave}) khác với sóng của mã sản phẩm (Sóng ${selectedProduct.wave})",
        );
      }
    }
  }
}

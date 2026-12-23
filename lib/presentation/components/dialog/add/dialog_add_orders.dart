import "dart:async";
import "dart:typed_data";
import "package:dongtam/data/controller/badges_controller.dart";
import "package:dongtam/data/controller/system_config_controller.dart";
import "package:dongtam/data/controller/upload_process_controller.dart";
import "package:dongtam/data/models/admin/delivery_lead_time_model.dart";
import "package:dongtam/data/models/order/model_helper/paper_classification_item.dart";
import "package:dongtam/data/models/customer/customer_model.dart";
import "package:dongtam/data/models/order/box_model.dart";
import "package:dongtam/data/models/order/model_helper/paper_structure_result.dart";
import "package:dongtam/data/models/order/order_model.dart";
import "package:dongtam/data/models/product/product_model.dart";
import "package:dongtam/presentation/components/dialog/add/dialog_add_customer.dart";
import "package:dongtam/presentation/components/dialog/add/dialog_add_product.dart";
import "package:dongtam/presentation/components/shared/other/dialog_shared.dart";
import "package:dongtam/service/admin/admin_service.dart";
import "package:dongtam/service/config/upload_cloudinary_service.dart";
import "package:dongtam/service/customer_service.dart";
import "package:dongtam/service/order_service.dart";
import "package:dongtam/service/product_service.dart";
import "package:dongtam/utils/helper/orderHelper/delivery_lead_time_helper.dart";
import "package:dongtam/utils/extension/extension_helper.dart";
import "package:dongtam/utils/handleError/api_exception.dart";
import "package:dongtam/presentation/components/shared/other/auto_complete_field.dart";
import "package:dongtam/presentation/components/shared/cardForm/building_card_form.dart";
import "package:dongtam/presentation/components/shared/cardForm/format_key_value_card.dart";
import "package:dongtam/presentation/components/shared/other/debt_warning_banner.dart";
import "package:dongtam/utils/helper/customer_search_helper.dart";
import "package:dongtam/utils/helper/orderHelper/paper_structure_helper.dart";
import "package:dongtam/utils/helper/image/paste_image_order.dart";
import "package:dongtam/utils/helper/reponsive/reponsive_dialog.dart";
import "package:dongtam/presentation/components/shared/other/resizable_dialog.dart";
import "package:dongtam/utils/logger/app_logger.dart";
import "package:dongtam/utils/handleError/show_snack_bar.dart";
import "package:dongtam/utils/validation/validation_helper.dart";
import "package:get/get.dart";
import "package:google_fonts/google_fonts.dart";
import "package:intl/intl.dart";
import "package:flutter/material.dart";
import "package:material_symbols_icons/material_symbols_icons.dart";

class OrderDialog extends StatefulWidget {
  final OrderModel? order;
  final void Function(String orderId)? onOrderAddOrUpdate;

  const OrderDialog({super.key, this.order, required this.onOrderAddOrUpdate});

  @override
  State<OrderDialog> createState() => _OrderDialogState();
}

class _OrderDialogState extends State<OrderDialog> {
  final formKey = GlobalKey<FormState>();
  final badgesController = Get.find<BadgesController>();

  Timer? _customerIdDebounce;
  Timer? _productIdDebounce;
  String lastSearchedCustomerId = "";
  String lastSearchedProductId = "";

  final List<String> itemsDvt = ["M2", "Tấm Bao Khổ", "Kg", "Cái", "Cuộn", "Lần"];
  final List<String> itemsDaoXa = ["Tề Gọn", "Tề Biên Đẹp", "Tề Biên Cột", "Quấn Cuồn"];

  late String originalOrderId;

  final List<VoidCallback> _fieldListeners = [];
  List<CustomerModel> allCustomers = [];
  List<ProductModel> allProducts = [];
  List<PaperClassificationItem> allPapers = [];
  List<DeliveryLeadTimeModel> _deliveryLeadTimes = [];
  bool _hasChangedShippingDate = false;
  DateTime? _rejectedPlanShippingDate;
  String? _rejectedPlanReason;
  CustomerModel? selectedCustomer;
  bool _showDebtBanner = false;
  bool _selectedCustomerHasOverdueDebt = false;
  double _selectedCustomerMinDepositRate = 0.3;
  ProductModel? selectedProduct;

  double uploadProgress = 0.0;
  bool isUploading = false;

  Uint8List? pickedOrderImage;
  String? orderImageUrl;
  bool isDeleteImage = false; //to track if user wants to delete existing image

  //order
  final orderIdController = TextEditingController();
  final qcBoxController = TextEditingController();
  final canLanController = TextEditingController();

  //structure
  final structureController = TextEditingController();

  final dayController = TextEditingController();
  final matEController = TextEditingController();
  final matBController = TextEditingController();
  final matCController = TextEditingController();
  final matAController = TextEditingController();
  final matE2Controller = TextEditingController();

  final songEController = TextEditingController();
  final songBController = TextEditingController();
  final songCController = TextEditingController();
  final songAController = TextEditingController();
  final songE2Controller = TextEditingController();

  //specs
  final lengthCustomerController = TextEditingController();
  final lengthManufactureController = TextEditingController();
  final sizeCustomerController = TextEditingController();
  final sizeManufactureController = TextEditingController();
  final quantityCustomerController = TextEditingController();
  final quantityManufactureController = TextEditingController();

  final numberChildController = TextEditingController();
  final priceController = TextEditingController();
  final pricePaperController = TextEditingController();
  final discountController = TextEditingController();
  final profitController = TextEditingController();
  final vatController = TextEditingController();
  final orderIdCustomerController = TextEditingController();

  //instruct special & note
  final instructSpecialController = TextEditingController();
  final noteController = TextEditingController();

  final dvtController = TextEditingController();
  final daoXaController = TextEditingController();
  late String typeDVT = "M2";
  late String typeDaoXa = "Tề Gọn";

  final dateShippingController = TextEditingController(); //ngày giao
  DateTime? dateShipping; //ngày giao
  DateTime? dayReceive = DateTime.now(); //ngày nhận

  final customerIdController = TextEditingController();
  final nameSpController = TextEditingController();
  final typeProduct = TextEditingController();

  final productIdController = TextEditingController();
  final customerNameController = TextEditingController();
  final customerCompanyController = TextEditingController();

  //box
  ValueNotifier<bool> isBoxChecked = ValueNotifier<bool>(false);
  ValueNotifier<bool> isFSCChecked = ValueNotifier<bool>(false);
  ValueNotifier<bool> chongThamPaperChecked = ValueNotifier<bool>(false);

  final inMatTruocController = TextEditingController();
  final inMatSauController = TextEditingController();
  final dongGoiController = TextEditingController();
  final maKhuonController = TextEditingController();
  ValueNotifier<bool> canMangChecked = ValueNotifier<bool>(false);
  ValueNotifier<bool> xaChecked = ValueNotifier<bool>(false);
  ValueNotifier<bool> catKheChecked = ValueNotifier<bool>(false);
  ValueNotifier<bool> canLanChecked = ValueNotifier<bool>(false);
  ValueNotifier<bool> beChecked = ValueNotifier<bool>(false);
  ValueNotifier<bool> dan1ManhChecked = ValueNotifier<bool>(false);
  ValueNotifier<bool> dan2ManhChecked = ValueNotifier<bool>(false);
  ValueNotifier<bool> chongThamChecked = ValueNotifier<bool>(false);
  ValueNotifier<bool> dongGhim1ManhChecked = ValueNotifier<bool>(false);
  ValueNotifier<bool> dongGhim2ManhChecked = ValueNotifier<bool>(false);

  @override
  void initState() {
    super.initState();

    if (widget.order != null) {
      _orderInitState();
    }

    _fetchAllCustomers();
    _fetchAllProducts();
    _fetchAllPaperCodes();
    _loadDeliveryLeadTimes();

    addListenerForField();

    if (widget.order == null) {
      vatController.text = "8";
    }
  }

  //init data to update
  void _orderInitState() {
    final order = widget.order!;

    originalOrderId = order.orderId;
    if (order.status == "reject" && order.latestDeliveryConfirmation?.isRejected == true) {
      _rejectedPlanShippingDate =
          order.latestDeliveryConfirmation?.requestedShippingDate ?? order.dateRequestShipping;
      _rejectedPlanReason =
          order.latestDeliveryConfirmation?.rejectReason ?? order.rejectReason;
    }
    _fillFormWithOrder(order);
  }

  void _fillFormWithOrder(OrderModel selectedOrder) {
    orderIdController.text = selectedOrder.orderId;
    customerIdController.text = selectedOrder.customerId;
    productIdController.text = selectedOrder.productId;
    qcBoxController.text = selectedOrder.QC_box ?? "";
    canLanController.text = selectedOrder.canLan ?? "";
    orderIdCustomerController.text = selectedOrder.orderIdCustomer ?? "";

    if (selectedOrder.customer != null) {
      selectedCustomer = selectedOrder.customer;
      _selectedCustomerHasOverdueDebt = selectedOrder.hasOverdueDebt;
      _selectedCustomerMinDepositRate = selectedOrder.minDepositRate ?? 0.3;
      customerNameController.text = selectedOrder.customer!.customerName;
      customerCompanyController.text = selectedOrder.customer!.companyName;
    }
    if (selectedOrder.product != null) {
      selectedProduct = selectedOrder.product;
      typeProduct.text = selectedOrder.product!.typeProduct;
      nameSpController.text = selectedOrder.product!.productName ?? "";
    }

    // Cụm các field Sóng/Mặt
    dayController.text = selectedOrder.day ?? "";
    matEController.text = selectedOrder.matE ?? "";
    matBController.text = selectedOrder.matB ?? "";
    matCController.text = selectedOrder.matC ?? "";
    matAController.text = selectedOrder.matA ?? "";
    matE2Controller.text = selectedOrder.matE2 ?? "";
    songEController.text = selectedOrder.songE ?? "";
    songBController.text = selectedOrder.songB ?? "";
    songCController.text = selectedOrder.songC ?? "";
    songAController.text = selectedOrder.songA ?? "";
    songE2Controller.text = selectedOrder.songE2 ?? "";

    structureController.text = selectedOrder.formatterStructureOrder;

    // Cụm các field Số
    lengthCustomerController.text = selectedOrder.lengthPaperCustomer.toString();
    lengthManufactureController.text = selectedOrder.lengthPaperManufacture.toString();
    sizeCustomerController.text = selectedOrder.paperSizeCustomer.toString();
    sizeManufactureController.text = selectedOrder.paperSizeManufacture.toString();
    quantityCustomerController.text = selectedOrder.quantityCustomer.toString();
    quantityManufactureController.text = selectedOrder.quantityManufacture.toString();
    numberChildController.text = selectedOrder.numberChild.toString();

    // Định dạng số tiền
    priceController.text = selectedOrder.price.toStringAsFixed(2);
    pricePaperController.text = selectedOrder.pricePaper?.toStringAsFixed(2) ?? "0.00";
    discountController.text = selectedOrder.discount?.toStringAsFixed(1) ?? "0.0";
    profitController.text = selectedOrder.profit.toStringAsFixed(1);
    vatController.text = selectedOrder.vat?.toString() ?? "8";

    // Dropdown & Date
    setState(() {
      typeDVT = selectedOrder.dvt;
      typeDaoXa = selectedOrder.daoXa;
    });

    instructSpecialController.text = selectedOrder.instructSpecial ?? "";
    noteController.text = selectedOrder.note ?? "";

    if (selectedOrder.dateRequestShipping != null) {
      dateShipping = selectedOrder.dateRequestShipping;
      dateShippingController.text = DateFormat("dd/MM/yyyy").format(dateShipping!);
    }

    //image
    orderImageUrl = selectedOrder.orderImage?.imageUrl;
    if (orderImageUrl != null && orderImageUrl!.isEmpty) {
      orderImageUrl = null;
    }

    // 2. Cập nhật Box Fields (Chỉ cập nhật .value, không khởi tạo lại Notifier)
    chongThamPaperChecked.value = selectedOrder.chongTham;
    isBoxChecked.value = selectedOrder.isBox;
    isFSCChecked.value = selectedOrder.isFSC;

    final box = selectedOrder.box;
    inMatTruocController.text = box?.inMatTruoc?.toString() ?? "";
    inMatSauController.text = box?.inMatSau?.toString() ?? "";
    dongGoiController.text = box?.dongGoi ?? "";
    maKhuonController.text = selectedOrder.product?.maKhuon ?? box?.maKhuon ?? "";

    // Cập nhật cụm Checkbox
    canMangChecked.value = box?.canMang ?? false;
    xaChecked.value = box?.Xa ?? false;
    catKheChecked.value = box?.catKhe ?? false;
    canLanChecked.value = box?.canLan ?? false;
    beChecked.value = box?.be ?? false;
    dan1ManhChecked.value = box?.dan_1_Manh ?? false;
    dan2ManhChecked.value = box?.dan_2_Manh ?? false;
    chongThamChecked.value = box?.chongTham ?? false;
    dongGhim1ManhChecked.value = box?.dongGhim1Manh ?? false;
    dongGhim2ManhChecked.value = box?.dongGhim2Manh ?? false;

    if (selectedOrder.customerId.trim().isNotEmpty) {
      _refreshSelectedCustomerDetails(selectedOrder.customerId);
    }
  }

  Future<void> _refreshSelectedCustomerDetails(String customerId) async {
    try {
      final detailed = await CustomerService().getCustomerById(customerId);
      if (detailed != null &&
          mounted &&
          customerIdController.text.trim().toUpperCase() == customerId.trim().toUpperCase()) {
        setState(() {
          selectedCustomer = detailed;
          _showDebtBanner = true;
          _selectedCustomerHasOverdueDebt = detailed.hasOverdueDebt;
          _selectedCustomerMinDepositRate = detailed.minDepositRate ?? 0.3;
        });
      }
    } catch (_) {}
  }

  //fetch all customer for create in dialog
  Future<void> _fetchAllCustomers({bool forceRefresh = false}) async {
    try {
      allCustomers = await CustomerService().getCachedAllCustomers(forceRefresh: forceRefresh);
    } catch (e, s) {
      AppLogger.e("Lỗi khi tải danh sách khách hàng", error: e, stackTrace: s);
    }
  }

  //fetch all product for create in dialog
  Future<void> _fetchAllProducts() async {
    try {
      final result = await ProductService().getProducts(noPaging: true);
      allProducts = result["products"] as List<ProductModel>;
      if (selectedProduct == null && productIdController.text.trim().isNotEmpty) {
        final code = productIdController.text.trim().toUpperCase();
        selectedProduct = allProducts.firstWhereOrNull(
          (p) => p.productId.trim().toUpperCase() == code,
        );
      }
    } catch (e, s) {
      AppLogger.e("Lỗi khi tải danh sách sản phẩm", error: e, stackTrace: s);
    }
  }

  Future<void> _fetchAllPaperCodes() async {
    try {
      final result = await OrderService().getPaperCodeForStructure();
      allPapers = result;
    } catch (e, s) {
      AppLogger.e("Lỗi khi tải danh sách giấy", error: e, stackTrace: s);
    }
  }

  Future<void> _loadDeliveryLeadTimes() async {
    try {
      if (Get.isRegistered<SystemConfigController>()) {
        final configCtrl = Get.find<SystemConfigController>();
        if (configCtrl.deliveryLeadTimes.isNotEmpty) {
          if (mounted) {
            setState(() => _deliveryLeadTimes = List.from(configCtrl.deliveryLeadTimes));
          }
          return;
        }
        final refreshed = await configCtrl.refreshDeliveryLeadTimes();
        if (mounted) {
          setState(() => _deliveryLeadTimes = refreshed);
        }
        return;
      }

      final fetched = await AdminService().getDeliveryLeadTimes();
      if (mounted) {
        setState(() => _deliveryLeadTimes = fetched);
      }
    } catch (e, s) {
      AppLogger.e("Lỗi khi tải bảng định mức ngày giao hàng", error: e, stackTrace: s);
    }
  }

  DeliveryLeadTimeResult _evaluateCurrentLeadTime({DateTime? referenceNow}) {
    final now = referenceNow ?? DateTime.now();
    final layerCount = _countLayersFromForm();
    return DeliveryLeadTimeHelper.evaluate(
      layerCount: layerCount,
      isBox: isBoxChecked.value,
      typeProduct: selectedProduct?.typeProduct ?? typeProduct.text,
      baseDate: now,
      shippingDate: dateShipping,
      rules: _deliveryLeadTimes,
    );
  }

  void _onProductIdChanged(String value) {
    _productIdDebounce?.cancel();
    _productIdDebounce = Timer(const Duration(milliseconds: 300), () async {
      final code = value.trim().toUpperCase();
      if (code.isEmpty || !mounted) return;

      // 1. Tìm nhanh trong cache danh sách allProducts
      ProductModel? matched = allProducts.firstWhereOrNull(
        (p) => p.productId.trim().toUpperCase() == code,
      );

      // 2. Nếu chưa có trong cache, gọi API tìm kiếm
      if (matched == null) {
        try {
          final result = await ProductService().getProducts(field: "productId", keyword: code);
          if (result["products"] != null && result["products"] is List<ProductModel>) {
            final list = result["products"] as List<ProductModel>;
            matched = list.firstWhereOrNull((p) => p.productId.trim().toUpperCase() == code);
          }
        } catch (e) {
          AppLogger.e("Lỗi tìm kiếm sản phẩm theo mã: $e");
        }
      }

      if (matched != null && mounted) {
        setState(() {
          selectedProduct = matched;
          typeProduct.text = matched!.typeProduct;
          nameSpController.text = matched.productName ?? "";
          maKhuonController.text = matched.maKhuon ?? "";
          _autoSetDvtByProduct(matched.typeProduct);
        });
      }
    });
  }

  void addListenerForField() {
    _fieldListeners.add(
      OrderModel.listenerForFieldNeed(lengthCustomerController, lengthManufactureController),
    );
    _fieldListeners.add(
      OrderModel.listenerForFieldNeed(sizeCustomerController, sizeManufactureController),
    );
    _fieldListeners.add(
      OrderModel.listenerForFieldNeed(quantityCustomerController, quantityManufactureController),
    );
  }

  void _autoSetDvtByProduct(String productType) {
    setState(() {
      switch (productType) {
        case "Phí Khác":
          typeDVT = "Lần";
          // Auto-fill: length & size = 0, numberChild & quantity = 1
          lengthCustomerController.text = "0";
          lengthManufactureController.text = "0";
          sizeCustomerController.text = "0";
          sizeManufactureController.text = "0";
          numberChildController.text = "1";
          quantityCustomerController.text = "1";
          quantityManufactureController.text = "1";
          break;
        case "Thùng/hộp":
          typeDVT = "Cái";
          break;
        case "Giấy Quấn Cuồn":
          typeDVT = "Kg";
          break;
        default:
          typeDVT = "M2";
          break;
      }
    });
  }

  void submit() async {
    if (selectedCustomer?.payment?.isAllowedToSell == false) {
      showSnackBarError(
        context,
        "Khách hàng này đang bị tạm ngưng bán hàng, không thể xác nhận đơn!",
      );
      return;
    }

    //bắt validate form
    if (!formKey.currentState!.validate()) {
      return;
    }

    // Chặn lưu khi Mã sản phẩm không khớp Sóng / Số lớp với Kết cấu
    if (structureController.text.trim().isNotEmpty) {
      final structWave = _detectWaveFromForm();
      final structLayers = _countLayersFromForm();
      final prod =
          selectedProduct ??
          allProducts.firstWhereOrNull(
            (p) =>
                p.productId.trim().toUpperCase() == productIdController.text.trim().toUpperCase(),
          );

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
    if (_rejectedPlanShippingDate != null) {
      if (dateShipping == null ||
          !DeliveryLeadTimeHelper.isLaterCalendarDay(dateShipping!, _rejectedPlanShippingDate!)) {
        showSnackBarError(
          context,
          "Đơn hàng đã bị Kế hoạch từ chối ngày giao (${DateFormat("dd/MM/yyyy").format(_rejectedPlanShippingDate!)}). Vui lòng chọn ngày giao muộn hơn!",
        );
        return;
      }
    }

    // Đồng bộ giờ phút giây tại thời điểm lưu khi tạo mới hoặc vừa chọn lại ngày giao
    final submitNow = DateTime.now();
    DateTime effectiveShippingDate = dateShipping ?? submitNow;
    if (widget.order == null || _hasChangedShippingDate) {
      effectiveShippingDate = DateTime(
        effectiveShippingDate.year,
        effectiveShippingDate.month,
        effectiveShippingDate.day,
        submitNow.hour,
        submitNow.minute,
        submitNow.second,
      );
      dateShipping = effectiveShippingDate;
    }

    // Kiểm tra định mức ngày giao hàng và cảnh báo xác nhận nếu giao gấp
    final leadTimeEval = _evaluateCurrentLeadTime(referenceNow: submitNow);
    if (leadTimeEval.requiresPlanConfirm) {
      final earliestText =
          leadTimeEval.earliestValidDate != null
              ? DateFormat("dd/MM/yyyy").format(leadTimeEval.earliestValidDate!)
              : "";
      final baseLabel =
          leadTimeEval.isRollPaper ? "Giấy Quấn Cuồn" : "giấy ${leadTimeEval.layerCount} lớp";
      final boxDetail =
          leadTimeEval.isBox && leadTimeEval.boxDays > 0
              ? " (${leadTimeEval.isRollPaper ? 'Giấy Quấn Cuồn' : 'Giấy tấm'}: ${leadTimeEval.paperDays} ngày + Thùng/Hộp: ${leadTimeEval.boxDays} ngày)"
              : "";
      final confirmUrgent = await showConfirmDialog(
        context: context,
        title: "⚠️ Cảnh báo ngày giao hàng gấp",
        content:
            "Đơn hàng $baseLabel${leadTimeEval.isBox ? ' có làm thùng' : ''} yêu cầu tối thiểu ${leadTimeEval.minRequiredDays} ngày làm việc$boxDetail (không tính Chủ Nhật).\n"
            "Hiện chỉ có ${leadTimeEval.workingDays} ngày (sớm nhất đạt định mức: $earliestText).\n\n"
            "Nếu vẫn tiếp tục lên đơn, đơn hàng sẽ được chuyển sang phòng Kế hoạch xác nhận ngày giao trước khi chuyển duyệt. Bạn có chắc muốn tiếp tục?",
        confirmText: "Vẫn Lên Đơn",
      );
      if (!confirmUrgent || !mounted) return;
    }

    try {
      final prefix = orderIdController.text.toUpperCase();

      // determine wave fields
      final String songEValue = OrderModel.addPrefixIfNeeded(songEController.text, "E");
      final String songBValue = OrderModel.addPrefixIfNeeded(songBController.text, "B");
      final String songCValue = OrderModel.addPrefixIfNeeded(songCController.text, "C");
      final String songAValue = OrderModel.addPrefixIfNeeded(songAController.text, "A");
      final String songE2Value = OrderModel.addPrefixIfNeeded(songE2Controller.text, "E");

      final newBox = BoxModel(
        inMatTruoc: int.tryParse(inMatTruocController.trimmed) ?? 0,
        inMatSau: int.tryParse(inMatSauController.trimmed) ?? 0,
        canMang: canMangChecked.value,
        canLan: canLanChecked.value,
        Xa: xaChecked.value,
        catKhe: catKheChecked.value,
        be: beChecked.value,
        dan_1_Manh: dan1ManhChecked.value,
        dan_2_Manh: dan2ManhChecked.value,
        dongGhim1Manh: dongGhim1ManhChecked.value,
        dongGhim2Manh: dongGhim2ManhChecked.value,
        chongTham: chongThamChecked.value,
        dongGoi: dongGoiController.superClean,
        maKhuon: maKhuonController.trimmed,
      );

      final newOrder = OrderModel(
        orderId: OrderModel.generateOrderCode(prefix),
        orderIdCustomer: orderIdCustomerController.trimmed.toUpperCase(),
        customerId: customerIdController.trimmed.toUpperCase(),
        productId: productIdController.trimmed.toUpperCase(),

        dayReceiveOrder: dayReceive ?? DateTime.now(),
        QC_box: qcBoxController.trimmed,
        canLan: canLanController.trimmed,
        daoXa: typeDaoXa,

        day: dayController.trimmed.toUpperCase(),
        matE: matEController.trimmed.toUpperCase(),
        matB: matBController.trimmed.toUpperCase(),
        matC: matCController.trimmed.toUpperCase(),
        matA: matAController.trimmed.toUpperCase(),
        matE2: matE2Controller.trimmed.toUpperCase(),
        songE: songEValue,
        songB: songBValue,
        songC: songCValue,
        songA: songAValue,
        songE2: songE2Value,

        lengthPaperCustomer: lengthCustomerController.toDoubleRound,
        lengthPaperManufacture: lengthManufactureController.toDoubleRound,
        paperSizeCustomer: sizeCustomerController.toDoubleRound,
        paperSizeManufacture: sizeManufactureController.toDoubleRound,
        quantityCustomer: int.tryParse(quantityCustomerController.trimmed) ?? 0,
        quantityManufacture: int.tryParse(quantityManufactureController.trimmed) ?? 0,

        numberChild: int.tryParse(numberChildController.trimmed) ?? 0,
        dvt: typeDVT,

        price: double.tryParse(priceController.trimmed) ?? 0.0,
        pricePaper: double.tryParse(pricePaperController.trimmed) ?? 0.0,
        discount: double.tryParse(discountController.trimmed) ?? 0.0,
        profit: double.tryParse(profitController.trimmed) ?? 0.0,

        dateRequestShipping: effectiveShippingDate,
        vat: int.tryParse(vatController.trimmed) ?? 0,

        instructSpecial: instructSpecialController.trimmed,
        note: noteController.trimmed,

        chongTham: chongThamPaperChecked.value,
        isBox: isBoxChecked.value,
        isFSC: isFSCChecked.value,
        box: newBox,
        status: "pending",
      );

      final bool isAdd = widget.order == null;
      final imageBytes = pickedOrderImage;
      final callback = widget.onOrderAddOrUpdate;

      final bool success = await _startBackgroundUpload(newOrder, imageBytes, isAdd, callback);

      if (success) {
        if (!mounted) return;
        Navigator.of(context).pop(); // Đóng Form nhập đơn
      }
    } catch (e, s) {
      if (!mounted) return;
      Navigator.pop(context); // đóng dialog loading

      AppLogger.e(
        widget.order == null ? "Lỗi khi thêm đơn hàng" : "Lỗi khi sửa đơn hàng",
        error: e,
        stackTrace: s,
      );

      showSnackBarError(context, "Lỗi: Không thể lưu dữ liệu");
    }
  }

  Future<bool> _startBackgroundUpload(
    OrderModel order,
    Uint8List? imageBytes,
    bool isAdd,
    void Function(String)? callback,
  ) async {
    final uploadCtrl = Get.find<UploadProcessController>();

    try {
      uploadCtrl.isUploading.value = true;

      //khởi tạo dữ liệu (15%)
      uploadCtrl.updateProgress(0.15, "Đang xử lý...");

      String? finalImageUrl;
      String? finalPublicId;

      //upload ảnh (15% -> 80%)
      if (imageBytes != null) {
        final uploadResult = await UploadCloudinaryService().uploadToCloudinary(
          folderName: "orders",
          imageBytes: imageBytes,
          onProgress: (p) {
            double totalProgress = 0.15 + (p * 0.65);
            uploadCtrl.updateProgress(totalProgress, "Đang tải ảnh...");
          },
        );
        finalImageUrl = uploadResult?["imageUrl"];
        finalPublicId = uploadResult?["publicId"];
      } else {
        uploadCtrl.updateProgress(0.8, "Bỏ qua tải ảnh...");
      }

      // Lưu dữ liệu (80% -> 85%)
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
        final response = await OrderService().addOrders(orderData: orderJson);
        orderId = response["orderId"];
        requiresPlanConfirm = response["status"] == "waiting_plan_confirm";
      } else {
        await OrderService().updateOrder(orderId: originalOrderId, orderUpdated: orderJson);
        requiresPlanConfirm = _evaluateCurrentLeadTime().requiresPlanConfirm;
      }

      // Hoàn thành (85% -> 100%)
      uploadCtrl.updateProgress(1.0, "Đã lưu xong!");
      await Future.delayed(const Duration(milliseconds: 800));

      final successMessage =
          requiresPlanConfirm
              ? (isAdd
                  ? "Đã tạo đơn hàng và gửi Kế hoạch xác nhận ngày giao"
                  : "Đã cập nhật đơn hàng và gửi Kế hoạch xác nhận ngày giao")
              : (isAdd ? "Tạo đơn hàng thành công" : "Cập nhật đơn hàng thành công");
      uploadCtrl.complete(successMessage);
      badgesController.fetchPlanDeliveryConfirm();
      badgesController.fetchPendingApprovals();
      callback?.call(orderId ?? order.orderId);

      return true;
    } on ApiException catch (e) {
      uploadCtrl.updateProgress(0.7, "Có lỗi xảy ra");
      await Future.delayed(const Duration(milliseconds: 1500));

      setState(() {
        switch (e.errorCode) {
          case "PREFIX_CUSTOMER_MISMATCH":
          case "CUSTOMER_NOT_ALLOWED_TO_SELL":
          case "SHIPPING_DATE_MUST_INCREASE":
            showSnackBarError(context, e.message!);
            break;
          default:
            showSnackBarError(context, e.message ?? "Có lỗi xảy ra, vui lòng thử lại");
        }
      });

      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && formKey.currentState != null) {
          formKey.currentState!.validate();
        }
      });

      uploadCtrl.isUploading.value = false;
      return false;
    } catch (e, s) {
      AppLogger.e("Lỗi lưu dữ liệu ngầm", error: e, stackTrace: s);
      uploadCtrl.handleError("Không thể lưu dữ liệu đơn hàng");
      return false;
    }
  }

  @override
  void dispose() {
    super.dispose();

    for (final removeListener in _fieldListeners) {
      removeListener();
    }
    _fieldListeners.clear();

    _customerIdDebounce?.cancel();
    _productIdDebounce?.cancel();

    orderIdController.dispose();
    orderIdCustomerController.dispose();
    instructSpecialController.dispose();
    noteController.dispose();
    structureController.dispose();
    customerIdController.dispose();
    productIdController.dispose();
    dateShippingController.dispose();
    customerNameController.dispose();
    customerCompanyController.dispose();
    typeProduct.dispose();
    qcBoxController.dispose();
    nameSpController.dispose();
    dayController.dispose();
    matEController.dispose();
    matBController.dispose();
    matCController.dispose();
    matAController.dispose();
    matE2Controller.dispose();
    songEController.dispose();
    songBController.dispose();
    songCController.dispose();
    songAController.dispose();
    songE2Controller.dispose();
    lengthCustomerController.dispose();
    lengthManufactureController.dispose();
    sizeCustomerController.dispose();
    sizeManufactureController.dispose();
    quantityCustomerController.dispose();
    quantityManufactureController.dispose();
    numberChildController.dispose();
    dvtController.dispose();
    daoXaController.dispose();
    priceController.dispose();
    pricePaperController.dispose();
    discountController.dispose();
    profitController.dispose();
    vatController.dispose();
    inMatTruocController.dispose();
    inMatSauController.dispose();
    dongGoiController.dispose();
    maKhuonController.dispose();
    canLanController.dispose();

    canMangChecked.dispose();
    canLanChecked.dispose();
    xaChecked.dispose();
    catKheChecked.dispose();
    beChecked.dispose();
    dan1ManhChecked.dispose();
    dan2ManhChecked.dispose();
    chongThamChecked.dispose();
    dongGhim1ManhChecked.dispose();
    dongGhim2ManhChecked.dispose();
    isBoxChecked.dispose();
    isFSCChecked.dispose();
    chongThamPaperChecked.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.order != null;

    final List<Map<String, dynamic>> infoBasicRows = [
      {
        "leftKey": "Mã Đơn Hàng",
        "leftValue": AutoCompleteField<OrderModel>(
          controller: orderIdController,
          labelText: "Mã Đơn Hàng",
          icon: Symbols.orders,
          readOnly: isEdit,
          checkId: !isEdit,
          suggestionsCallback: (pattern) async {
            if (pattern.trim().length < 3) return [];
            return await OrderService().getOrderIdRaw(orderId: pattern);
          },
          displayStringForItem: (order) => order.orderId,
          itemBuilder: (context, order) {
            return Material(
              color: Colors.transparent,
              child: ListTile(
                title: Text(order.orderId),
                subtitle: Text(order.customer?.customerName ?? ""),
              ),
            );
          },
          onSelected: (order) async {
            final selectedOrder = await OrderService().getOrderDetail(orderId: order.orderId);

            if (selectedOrder == null) return;

            _showDebtBanner = selectedOrder.customer != null;
            _fillFormWithOrder(selectedOrder);
          },
          onChanged: (value) {
            if (value.isEmpty) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (mounted) {
                  orderIdController.clear();
                }
              });
            }
          },
        ),
        "middleKey": "QC Thùng",
        "middleValue": ValidationHelper.orderInput(
          label: "QC Thùng",
          controller: qcBoxController,
          icon: Symbols.deployed_code,
        ),
        "rightKey": "Ngày Giao",
        "rightValue": ValidationHelper.orderInput(
          label: "Ngày Yêu Cầu Giao",
          controller: dateShippingController,
          icon: Symbols.calendar_month,
          readOnly: true,
          onTap: () async {
            final now = DateTime.now();
            final firstDate = DateTime(now.year, now.month, now.day);
            final candidateInit = dateShipping ?? firstDate;
            final initialDate =
                candidateInit.isBefore(firstDate) ? firstDate : candidateInit;

            DateTime? pickedDate = await showDatePicker(
              context: context,
              initialDate: initialDate,
              firstDate: firstDate,
              lastDate: DateTime(2100),
              builder: (BuildContext context, Widget? child) {
                return Theme(
                  data: Theme.of(context).copyWith(
                    colorScheme: ColorScheme.light(
                      primary: Colors.blue,
                      onPrimary: Colors.white,
                      onSurface: Colors.black,
                    ),
                    dialogTheme: DialogThemeData(backgroundColor: Colors.white12),
                  ),
                  child: child!,
                );
              },
            );
            if (pickedDate != null) {
              final pickNow = DateTime.now();
              setState(() {
                dateShipping = DateTime(
                  pickedDate.year,
                  pickedDate.month,
                  pickedDate.day,
                  pickNow.hour,
                  pickNow.minute,
                  pickNow.second,
                );
                _hasChangedShippingDate = true;
                dateShippingController.text = DateFormat("dd/MM/yyyy").format(dateShipping!);
              });
            }
          },
        ),
      },

      {
        "leftKey": "Mã Khách Hàng",
        "leftValue": AutoCompleteField<CustomerModel>(
          controller: customerIdController,
          labelText: "Mã Khách Hàng",
          icon: Symbols.badge,
          suggestionsCallback: (pattern) async {
            if (allCustomers.isEmpty) {
              await _fetchAllCustomers();
            }
            return CustomerSearchHelper.search(allCustomers, pattern);
          },
          displayStringForItem: (customer) => customer.customerId,
          itemBuilder: (context, customer) {
            return Material(
              color: Colors.transparent,
              child: ListTile(
                title: Text(customer.customerId),
                subtitle: Text(customer.customerName),
              ),
            );
          },
          onSelected: (customer) async {
            setState(() {
              selectedCustomer = customer;
              _showDebtBanner = true;
              _selectedCustomerHasOverdueDebt = customer.hasOverdueDebt;
              _selectedCustomerMinDepositRate = customer.minDepositRate ?? 0.3;
            });
            customerIdController.text = customer.customerId;
            customerNameController.text = customer.customerName;
            customerCompanyController.text = customer.companyName;

            await _refreshSelectedCustomerDetails(customer.customerId);
          },
          onPlusTap: () {
            showDialog(
              context: context,
              builder:
                  (_) => CustomerDialog(
                    customer: null,
                    onCustomerAddOrUpdate: () {
                      _fetchAllCustomers(forceRefresh: true);
                    },
                  ),
            );
          },
          onChanged: (value) {
            if (value.isEmpty) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (mounted) {
                  setState(() {
                    selectedCustomer = null;
                    _showDebtBanner = false;
                    _selectedCustomerHasOverdueDebt = false;
                    _selectedCustomerMinDepositRate = 0.3;
                  });
                  customerNameController.clear();
                  customerCompanyController.clear();
                }
              });
            }
          },
        ),

        "middleKey": "Tên Khách Hàng",
        "middleValue": ValidationHelper.orderInput(
          label: "Tên Khách Hàng",
          controller: customerNameController,
          icon: Symbols.person,
          readOnly: true,
        ),
        "rightKey": "Tên Công Ty",
        "rightValue": ValidationHelper.orderInput(
          label: "Tên Công Ty KH",
          controller: customerCompanyController,
          icon: Symbols.business,
          readOnly: true,
        ),
      },

      {
        "leftKey": "Mã Sản Phẩm",
        "leftValue": AutoCompleteField<ProductModel>(
          controller: productIdController,
          labelText: "Mã Sản Phẩm",
          icon: Symbols.box,
          suggestionsCallback: (pattern) async {
            final result = await ProductService().getProducts(field: "productId", keyword: pattern);
            if (result["products"] != null && result["products"] is List<ProductModel>) {
              return result["products"] as List<ProductModel>;
            }

            return [];
          },
          displayStringForItem: (product) => product.productId,
          itemBuilder: (context, product) {
            return Material(
              color: Colors.transparent,
              child: ListTile(
                title: Text(product.productId),
                subtitle: Text(product.productName ?? ""),
              ),
            );
          },
          onSelected: (product) {
            selectedProduct = product;
            productIdController.text = product.productId;
            typeProduct.text = product.typeProduct;
            nameSpController.text = product.productName ?? "";
            maKhuonController.text = product.maKhuon ?? "";
            _autoSetDvtByProduct(product.typeProduct);
          },
          onPlusTap: () {
            showDialog(
              context: context,
              builder:
                  (_) => ProductDialog(
                    product: null,
                    onProductAddOrUpdate: () {
                      _fetchAllProducts();
                    },
                  ),
            );
          },
          onChanged: (value) {
            if (value.isEmpty) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (mounted) {
                  setState(() {
                    selectedProduct = null;
                    typeProduct.clear();
                    nameSpController.clear();
                    maKhuonController.clear();
                  });
                }
              });
            } else {
              _onProductIdChanged(value);
            }
          },
        ),

        "middleKey": "Loại Sản Phẩm",
        "middleValue": ValidationHelper.orderInput(
          label: "Loại Sản Phẩm",
          controller: typeProduct,
          icon: Symbols.comment,
          readOnly: true,
        ),
        "rightKey": "Tên Sản Phẩm",
        "rightValue": ValidationHelper.orderInput(
          label: "Tên Sản Phẩm",
          controller: nameSpController,
          icon: Symbols.box,
          readOnly: true,
        ),
      },

      {
        "leftKey": "Dài Tính Tiền",
        "leftValue": ValidationHelper.orderInput(
          label: "Dài Tính Tiền (cm)",
          controller: lengthCustomerController,
          icon: Symbols.vertical_distribute,
        ),
        "middleKey": "Khổ Tính Tiền",
        "middleValue": ValidationHelper.orderInput(
          label: "Khổ Tính Tiền (cm)",
          controller: sizeCustomerController,
          icon: Symbols.horizontal_distribute,
          isCalculate: true,
        ),
        "rightKey": "Số Lượng",
        "rightValue": ValidationHelper.orderInput(
          label: "Số Lượng Tính Tiền",
          controller: quantityCustomerController,
          icon: Symbols.filter_9_plus,
        ),
      },

      {
        "leftKey": "Dài sản xuất",
        "leftValue": ValidationHelper.orderInput(
          label: "Dài sản xuất (cm)",
          controller: lengthManufactureController,
          icon: Symbols.vertical_distribute,
        ),
        "middleKey": "Khổ sản xuất",
        "middleValue": ValidationHelper.orderInput(
          label: "Khổ sản xuất (cm)",
          controller: sizeManufactureController,
          icon: Symbols.horizontal_distribute,
        ),
        "rightKey": "Số lượng",
        "rightValue": ValidationHelper.orderInput(
          label: "Số lượng (SX)",
          controller: quantityManufactureController,
          icon: Symbols.filter_9_plus,
        ),
      },

      {
        "leftKey": "Dao Tề",
        "leftValue": ValidationHelper.dropdownForTypes(
          items: itemsDaoXa,
          type: typeDaoXa,
          onChanged: (value) {
            setState(() {
              typeDaoXa = value!;
            });
          },
        ),
        "middleKey": "Số Con",
        "middleValue": ValidationHelper.orderInput(
          label: "Số Con",
          controller: numberChildController,
          icon: Symbols.box,
        ),
        "rightKey": "PO Khách",
        "rightValue": ValidationHelper.orderInput(
          label: "PO Khách",
          controller: orderIdCustomerController,
          icon: Symbols.orders,
        ),
      },
    ];

    final List<Map<String, dynamic>> costRows = [
      {
        "leftKey": "Đơn Giá",
        "leftValue": ValidationHelper.orderInput(
          label: "Đơn Giá (M2)",
          controller: priceController,
          icon: Symbols.price_change,
        ),
        "middleKey": "Chiết Khấu",
        "middleValue": ValidationHelper.orderInput(
          label: "Chiết Khấu",
          controller: discountController,
          icon: Symbols.price_change,
        ),
        "rightKey": "Lợi Nhuận",
        "rightValue": ValidationHelper.orderInput(
          label: "Lợi Nhuận",
          controller: profitController,
          icon: Symbols.price_change,
        ),
      },

      {
        "leftKey": "VAT",
        "leftValue": ValidationHelper.orderInput(
          label: "VAT",
          controller: vatController,
          icon: Symbols.percent,
        ),
        "middleKey": "Giá Tấm Bao Khổ",
        "middleValue": ValidationHelper.orderInput(
          label: "Giá Tấm Bao Khổ (M2)",
          controller: pricePaperController,
          icon: Symbols.price_change,
          readOnly: typeDVT != "Tấm Bao Khổ",
        ),
        "rightKey": "Đơn Vị Tính",
        "rightValue": ValidationHelper.dropdownForTypes(
          items: itemsDvt,
          type: typeDVT,
          onChanged: (value) {
            setState(() {
              typeDVT = value!;
            });
          },
        ),
      },
    ];

    final List<Map<String, dynamic>> structureRows = [
      {
        "leftKey": "Cấn Lằn",
        "leftValue": ValidationHelper.orderInput(
          label: "Cấn Lằn",
          controller: canLanController,
          icon: Symbols.bottom_sheets,
        ),
        "middle_1Key": "",
        "middle_1Value": ValidationHelper.checkboxForBox(
          label: "Chống Thấm",
          notifier: chongThamPaperChecked,
        ),
        "middle_2Key": "",
        "middle_2Value": const SizedBox(),
        "rightKey": "",
        "rightValue": const SizedBox(),
      },
      {
        "leftKey": "Kết Cấu",
        "leftValue": InkWell(
          onTap: _handleOpenStructureBuilder,
          borderRadius: BorderRadius.circular(8),
          child: AbsorbPointer(
            child: ValidationHelper.orderInput(
              label: "Bấm để thiết lập kết cấu...",
              controller: structureController,
              icon: Symbols.layers,
              readOnly: true,
            ),
          ),
        ),
      },
    ];

    //box
    List<Map<String, dynamic>> buildBoxes(bool isEnabled) {
      return [
        {
          "left":
              () => ValidationHelper.orderInput(
                label: "Số Màu In Mặt Trước",
                controller: inMatTruocController,
                icon: Symbols.print,
                enabled: isEnabled,
              ),
          "middle_1":
              () => ValidationHelper.orderInput(
                label: "Số Màu In Mặt Sau",
                controller: inMatSauController,
                icon: Symbols.print,
                enabled: isEnabled,
              ),
          "middle_2":
              () => ValidationHelper.orderInput(
                label: "Cách Đóng Gói",
                controller: dongGoiController,
                icon: Symbols.box,
                enabled: isEnabled,
              ),
          "middle_3":
              () => ValidationHelper.orderInput(
                label: "Mã Khuôn",
                controller: maKhuonController,
                icon: Symbols.box,
                readOnly: true,
                enabled: isEnabled,
              ),
          "right": () => const SizedBox(),
        },
        {
          "left":
              () => ValidationHelper.checkboxForBox(
                label: "Chống Thấm",
                notifier: chongThamChecked,
                enabled: isEnabled,
              ),
          "middle_1":
              () => ValidationHelper.checkboxForBox(
                label: "Xả",
                notifier: xaChecked,
                enabled: isEnabled,
              ),
          "middle_2":
              () => ValidationHelper.checkboxForBox(
                label: "Cắt Khe",
                notifier: catKheChecked,
                enabled: isEnabled,
              ),
          "middle_3":
              () => ValidationHelper.checkboxForBox(
                label: "Dán 1 Mảnh",
                notifier: dan1ManhChecked,
                enabled: isEnabled,
              ),
          "right":
              () => ValidationHelper.checkboxForBox(
                label: "Dán 2 Mảnh",
                notifier: dan2ManhChecked,
                enabled: isEnabled,
              ),
        },
        {
          "left":
              () => ValidationHelper.checkboxForBox(
                label: "Cán Màng",
                notifier: canMangChecked,
                enabled: isEnabled,
              ),
          "middle_1":
              () => ValidationHelper.checkboxForBox(
                label: "Bế",
                notifier: beChecked,
                enabled: isEnabled,
              ),
          "middle_2":
              () => ValidationHelper.checkboxForBox(
                label: "Cấn Lằn",
                notifier: canLanChecked,
                enabled: isEnabled,
              ),

          "middle_3":
              () => ValidationHelper.checkboxForBox(
                label: "Đóng Ghim 1 Mảnh",
                notifier: dongGhim1ManhChecked,
                enabled: isEnabled,
              ),

          "right":
              () => ValidationHelper.checkboxForBox(
                label: "Đóng Ghim 2 Mảnh",
                notifier: dongGhim2ManhChecked,
                enabled: isEnabled,
              ),
        },
      ];
    }

    final bool isCustomerBlockedToSell = selectedCustomer?.payment?.isAllowedToSell == false;

    return StatefulBuilder(
      builder: (context, state) {
        return ResizableDialog(
          initialWidth: ResponsiveSize.getWidth(context, ResponsiveType.xLarge),
          minWidth: 1100,
          maxWidth: 1500,
          minHeight: 600,

          //btn
          actions: buildDialogActions(
            context: context,
            onConfirm: isCustomerBlockedToSell ? null : submit,
          ),

          //scroll view
          child: Material(
            color: Colors.transparent,
            child: SingleChildScrollView(
              scrollDirection: Axis.vertical,
              child: Form(
                key: formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    //paper
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Text(
                              "📜 CÔNG ĐOẠN 1",
                              style: GoogleFonts.inter(fontWeight: FontWeight.bold, fontSize: 20),
                            ),
                            SizedBox(
                              width: 150,
                              child: ValidationHelper.checkboxForBox(
                                label: "Đơn FSC?",
                                notifier: isFSCChecked,
                              ),
                            ),
                          ],
                        ),
                        DebtWarningBanner(
                          payment: selectedCustomer?.payment,
                          minDepositRate: _selectedCustomerMinDepositRate,
                          hasOverdueDebt: _selectedCustomerHasOverdueDebt,
                          isForAdmin: _showDebtBanner,
                          alwaysShow: _showDebtBanner,
                        ),

                        // Banner cảnh báo định mức ngày giao hàng / Kế hoạch từ chối
                        ValueListenableBuilder<bool>(
                          valueListenable: isBoxChecked,
                          builder: (context, _, _) => _buildDeliveryLeadTimeBanner(),
                        ),

                        //base info
                        buildingCard(
                          title: "📃 Thông Tin Cơ Bản",
                          children: formatKeyValueRows(
                            rows: infoBasicRows,
                            labelWidth: 150,
                            centerAlign: true,
                            columnCount: 3,
                          ),
                        ),

                        //costing
                        buildingCard(
                          title: "📃 Chi Phí",
                          children: formatKeyValueRows(
                            rows: costRows,
                            labelWidth: 150,
                            centerAlign: true,
                            columnCount: 3,
                          ),
                        ),

                        //structure
                        buildingCard(
                          title: "🗜 Kết Cấu Giấy",
                          children: formatKeyValueRows(
                            rows: structureRows,
                            labelWidth: 80,
                            centerAlign: true,
                            columnCount: 4,
                          ),
                        ),
                      ],
                    ),

                    //box
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Text(
                              "📦 CÔNG ĐOẠN 2",
                              style: GoogleFonts.inter(fontWeight: FontWeight.bold, fontSize: 20),
                            ),
                            SizedBox(
                              width: 150,
                              child: ValidationHelper.checkboxForBox(
                                label: "Làm thùng?",
                                notifier: isBoxChecked,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),

                        buildingCard(
                          title: "Làm Thùng",
                          children: [
                            // Render các dòng field
                            ValueListenableBuilder<bool>(
                              valueListenable: isBoxChecked,
                              builder: (context, isEnabled, _) {
                                final boxes = buildBoxes(isEnabled);

                                return Column(
                                  children:
                                      boxes.map((row) {
                                        return buildFieldRow(
                                          children: [
                                            row["left"] is Function ? row["left"]() : row["left"],
                                            row["middle_1"] is Function
                                                ? row["middle_1"]()
                                                : row["middle_1"],
                                            row["middle_2"] is Function
                                                ? row["middle_2"]()
                                                : row["middle_2"],
                                            row["middle_3"] is Function
                                                ? row["middle_3"]()
                                                : row["middle_3"],
                                            row["right"] is Function
                                                ? row["right"]()
                                                : row["right"],
                                          ],
                                        );
                                      }).toList(),
                                );
                              },
                            ),
                            const SizedBox(height: 16),

                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        "Hướng dẫn đặc biệt:",
                                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                                      ),
                                      const SizedBox(height: 8),
                                      TextFormField(
                                        controller: instructSpecialController,
                                        decoration: InputDecoration(
                                          hintText: "Nhập nội dung...",
                                          fillColor: Colors.white,
                                          filled: true,
                                          border: OutlineInputBorder(
                                            borderRadius: BorderRadius.circular(8),
                                          ),
                                        ),
                                        maxLines: 3,
                                      ),
                                    ],
                                  ),
                                ),

                                const SizedBox(width: 16),

                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        "Ghi Chú:",
                                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                                      ),
                                      const SizedBox(height: 8),
                                      TextFormField(
                                        controller: noteController,
                                        decoration: InputDecoration(
                                          hintText: "Nhập ghi chú...",
                                          fillColor: Colors.white,
                                          filled: true,
                                          border: OutlineInputBorder(
                                            borderRadius: BorderRadius.circular(8),
                                          ),
                                        ),
                                        maxLines: 3,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),

                    //upload image
                    PasteImageOrder(
                      initialImage: pickedOrderImage,
                      initialImageUrl: orderImageUrl,
                      initialIsDelete: isDeleteImage,
                      onImageChanged: (bytes, url, isDelete) {
                        pickedOrderImage = bytes;
                        orderImageUrl = url;
                        isDeleteImage = isDelete;
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Future<void> _handleOpenStructureBuilder() async {
    String? initialWave;
    int? initialLayerCount;

    if (selectedProduct != null) {
      final layer = selectedProduct!.layerCount;
      final wave = selectedProduct!.wave?.trim();

      if (layer != null && layer > 0) {
        initialLayerCount = layer;
      }
      if (wave != null && wave.isNotEmpty) {
        initialWave = wave;
      }
    }

    final result = await showDialog<PaperStructureResult>(
      barrierDismissible: false,
      context: context,
      builder:
          (ctx) => PaperStructureHelper(
            productName: selectedProduct?.productName ?? nameSpController.text,
            allPapers: allPapers,
            initialData: {
              "day": dayController.text,
              "songE": songEController.text,
              "matE": matEController.text,
              "songB": songBController.text,
              "matB": matBController.text,
              "songC": songCController.text,
              "matC": matCController.text,
              "songA": songAController.text,
              "matA": matAController.text,
              "songE2": songE2Controller.text,
              "matE2": matE2Controller.text,
            },
            initialWave: initialWave,
            initialLayerCount: initialLayerCount,
          ),
    );

    // Nếu người dùng bấm "Áp dụng vào đơn"
    if (result != null) {
      setState(() {
        // Hiển thị chuỗi gộp ra UI
        structureController.text = result.formattedString;

        // Tự động đổ vào controller con để submit đọc
        dayController.text = result.day ?? "";
        songEController.text = result.songE ?? "";
        matEController.text = result.matE ?? "";
        songBController.text = result.songB ?? "";
        matBController.text = result.matB ?? "";
        songAController.text = result.songA ?? "";
        matAController.text = result.matA ?? "";
        songCController.text = result.songC ?? "";
        matCController.text = result.matC ?? "";
        songE2Controller.text = result.songE2 ?? "";
        matE2Controller.text = result.matE2 ?? "";
      });

      if (!mounted) return;
      if (result.wave != null &&
          selectedProduct?.wave != null &&
          selectedProduct!.wave!.isNotEmpty) {
        if (result.wave!.toUpperCase() != selectedProduct!.wave!.toUpperCase()) {
          showSnackBarWarning(
            context,
            "Cảnh báo: Kết cấu vừa chọn (Sóng ${result.wave}) khác với sóng của mã sản phẩm (Sóng ${selectedProduct!.wave})",
          );
        }
      }
    }
  }

  Widget _buildDeliveryLeadTimeBanner() {
    final List<Widget> banners = [];

    if (_rejectedPlanShippingDate != null) {
      final isStillInvalid =
          dateShipping == null ||
          !DeliveryLeadTimeHelper.isLaterCalendarDay(dateShipping!, _rejectedPlanShippingDate!);
      banners.add(
        Container(
          width: double.infinity,
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: const Color(0xFFFEF2F2),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: const Color(0xFFEF4444), width: 1.2),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.event_busy_rounded, color: Color(0xFF991B1B), size: 24),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "KẾ HOẠCH TỪ CHỐI NGÀY GIAO HÀNG (${DateFormat("dd/MM/yyyy").format(_rejectedPlanShippingDate!)})",
                      style: GoogleFonts.inter(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                        color: const Color(0xFF991B1B),
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      "${(_rejectedPlanReason ?? '').isNotEmpty ? 'Lý do: $_rejectedPlanReason  |  ' : ''}"
                      "${isStillInvalid ? 'Bắt buộc chọn ngày giao muộn hơn ngày bị từ chối mới có thể lưu.' : 'Đã chọn ngày giao mới muộn hơn ngày bị từ chối.'}",
                      style: GoogleFonts.inter(fontSize: 13, color: const Color(0xFF7F1D1D)),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }

    final eval = _evaluateCurrentLeadTime();
    if (eval.requiresPlanConfirm) {
      final earliestStr =
          eval.earliestValidDate != null
              ? DateFormat("dd/MM/yyyy").format(eval.earliestValidDate!)
              : "";
      final baseLabel = eval.isRollPaper ? "Giấy Quấn Cuồn" : "Giấy ${eval.layerCount} lớp";
      final breakdown =
          eval.isBox && eval.boxDays > 0
              ? " (${eval.isRollPaper ? 'Giấy Quấn Cuồn' : 'Giấy tấm'}: ${eval.paperDays} ngày + Thùng/Hộp: ${eval.boxDays} ngày)"
              : "";
      banners.add(
        Container(
          width: double.infinity,
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: const Color(0xFFFFFBEB),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: const Color(0xFFF59E0B), width: 1.2),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.schedule_rounded, color: Color(0xFF92400E), size: 24),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "CẢNH BÁO NGÀY GIAO HÀNG GẤP: Cần Kế hoạch xác nhận trước khi duyệt đơn",
                      style: GoogleFonts.inter(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                        color: const Color(0xFF92400E),
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      "$baseLabel${eval.isBox ? ' + Thùng/Hộp' : ''} cần tối thiểu ${eval.minRequiredDays} ngày$breakdown (không tính CN). "
                      "Hiện có ${eval.workingDays} ngày — đạt định mức từ: $earliestStr.",
                      style: GoogleFonts.inter(fontSize: 13, color: const Color(0xFF78350F)),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (banners.isEmpty) return const SizedBox.shrink();
    return Column(children: banners);
  }

  int _countLayersFromForm() {
    return [
      dayController,
      songEController,
      matEController,
      songBController,
      matBController,
      songCController,
      matCController,
      songAController,
      matAController,
      songE2Controller,
      matE2Controller,
    ].where((c) => c.text.trim().isNotEmpty).length;
  }

  String _detectWaveFromForm() {
    final hasE = songEController.text.trim().isNotEmpty || matEController.text.trim().isNotEmpty;
    final hasB = songBController.text.trim().isNotEmpty || matBController.text.trim().isNotEmpty;
    final hasC = songCController.text.trim().isNotEmpty || matCController.text.trim().isNotEmpty;
    final hasA = songAController.text.trim().isNotEmpty || matAController.text.trim().isNotEmpty;
    final hasE2 = songE2Controller.text.trim().isNotEmpty || matE2Controller.text.trim().isNotEmpty;

    if (hasE2) return hasB ? "EBE" : (hasC ? "ECE" : "EE");
    return [if (hasE) "E", if (hasB) "B", if (hasC) "C", if (hasA) "A"].join();
  }
}

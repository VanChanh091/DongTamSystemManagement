import "dart:typed_data";
import "package:dongtam/data/models/customer/customer_model.dart";
import "package:dongtam/data/models/order/box_model.dart";
import "package:dongtam/data/models/order/model_helper/paper_structure_result.dart";
import "package:dongtam/data/models/order/order_model.dart";
import "package:dongtam/data/models/product/product_model.dart";
import "package:dongtam/utils/extension/extension_helper.dart";
import "package:flutter/material.dart";
import "package:intl/intl.dart";

class OrderFormController {
  static const List<String> itemsDvt = ["M2", "Tấm Bao Khổ", "Kg", "Cái", "Cuộn", "Lần"];
  static const List<String> itemsDaoXa = ["Tề Gọn", "Tề Biên Đẹp", "Tề Biên Cột", "Quấn Cuồn"];

  final List<VoidCallback> _fieldListeners = [];

  // Order
  final orderIdController = TextEditingController();
  final qcBoxController = TextEditingController();
  final canLanController = TextEditingController();
  final orderIdCustomerController = TextEditingController();

  // Structure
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

  // Specs
  final lengthCustomerController = TextEditingController();
  final lengthManufactureController = TextEditingController();
  final sizeCustomerController = TextEditingController();
  final sizeManufactureController = TextEditingController();
  final quantityCustomerController = TextEditingController();
  final quantityManufactureController = TextEditingController();
  final numberChildController = TextEditingController();

  // Pricing
  final priceController = TextEditingController();
  final pricePaperController = TextEditingController();
  final discountController = TextEditingController();
  final profitController = TextEditingController();
  final vatController = TextEditingController();

  // Notes
  final instructSpecialController = TextEditingController();
  final noteController = TextEditingController();

  // Customer & Product
  final customerIdController = TextEditingController();
  final customerNameController = TextEditingController();
  final customerCompanyController = TextEditingController();
  final productIdController = TextEditingController();
  final nameSpController = TextEditingController();
  final typeProduct = TextEditingController();

  // Dropdown & Dates (ValueNotifier để cô lập rebuild)
  final dateShippingController = TextEditingController();
  final typeDvt = ValueNotifier<String>("M2");
  final typeDaoXa = ValueNotifier<String>("Tề Gọn");
  final dateShippingNotifier = ValueNotifier<DateTime?>(null);
  final structureVersion = ValueNotifier<int>(0);
  DateTime? dayReceive = DateTime.now();
  bool hasChangedShippingDate = false;

  // Image
  Uint8List? pickedOrderImage;
  String? orderImageUrl;
  bool isDeleteImage = false;

  // Box flags & fields
  final isBoxChecked = ValueNotifier<bool>(false);
  final isFSCChecked = ValueNotifier<bool>(false);
  final chongThamPaperChecked = ValueNotifier<bool>(false);

  final inMatTruocController = TextEditingController();
  final inMatSauController = TextEditingController();
  final dongGoiController = TextEditingController();
  final maKhuonController = TextEditingController();

  final canMangChecked = ValueNotifier<bool>(false);
  final xaChecked = ValueNotifier<bool>(false);
  final catKheChecked = ValueNotifier<bool>(false);
  final canLanChecked = ValueNotifier<bool>(false);
  final beChecked = ValueNotifier<bool>(false);
  final dan1ManhChecked = ValueNotifier<bool>(false);
  final dan2ManhChecked = ValueNotifier<bool>(false);
  final chongThamChecked = ValueNotifier<bool>(false);
  final dongGhim1ManhChecked = ValueNotifier<bool>(false);
  final dongGhim2ManhChecked = ValueNotifier<bool>(false);

  void attachFieldListeners() {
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

  void fillFromOrder(OrderModel selectedOrder) {
    orderIdController.text = selectedOrder.orderId;
    customerIdController.text = selectedOrder.customerId;
    productIdController.text = selectedOrder.productId;
    qcBoxController.text = selectedOrder.QC_box ?? "";
    canLanController.text = selectedOrder.canLan ?? "";
    orderIdCustomerController.text = selectedOrder.orderIdCustomer ?? "";

    // Reset hoặc điền thông tin khách hàng
    if (selectedOrder.customer != null) {
      customerNameController.text = selectedOrder.customer!.customerName;
      customerCompanyController.text = selectedOrder.customer!.companyName;
    } else {
      clearCustomerFields();
    }

    // Reset hoặc điền thông tin sản phẩm
    if (selectedOrder.product != null) {
      typeProduct.text = selectedOrder.product!.typeProduct;
      nameSpController.text = selectedOrder.product!.productName ?? "";
    } else {
      typeProduct.clear();
      nameSpController.clear();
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

    // Dropdown & Date (reset rõ ràng khi null)
    typeDvt.value = selectedOrder.dvt;
    typeDaoXa.value = selectedOrder.daoXa;

    instructSpecialController.text = selectedOrder.instructSpecial ?? "";
    noteController.text = selectedOrder.note ?? "";

    hasChangedShippingDate = false;
    if (selectedOrder.dateRequestShipping != null) {
      dateShippingNotifier.value = selectedOrder.dateRequestShipping;
      dateShippingController.text = DateFormat("dd/MM/yyyy").format(dateShippingNotifier.value!);
    } else {
      dateShippingNotifier.value = null;
      dateShippingController.clear();
    }

    // Image (reset state ảnh cục bộ khi load đơn mới)
    pickedOrderImage = null;
    isDeleteImage = false;
    final rawUrl = selectedOrder.orderImage?.imageUrl;
    orderImageUrl = (rawUrl != null && rawUrl.isNotEmpty) ? rawUrl : null;

    // Box fields
    chongThamPaperChecked.value = selectedOrder.chongTham;
    isBoxChecked.value = selectedOrder.isBox;
    isFSCChecked.value = selectedOrder.isFSC;

    final box = selectedOrder.box;
    inMatTruocController.text = box?.inMatTruoc?.toString() ?? "";
    inMatSauController.text = box?.inMatSau?.toString() ?? "";
    dongGoiController.text = box?.dongGoi ?? "";
    maKhuonController.text = selectedOrder.product?.maKhuon ?? box?.maKhuon ?? "";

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
    structureVersion.value++;
  }

  void applySelectedCustomer(CustomerModel customer) {
    customerIdController.text = customer.customerId;
    customerNameController.text = customer.customerName;
    customerCompanyController.text = customer.companyName;
  }

  void applySelectedProduct(ProductModel product, {bool updateProductId = false}) {
    if (updateProductId) {
      productIdController.text = product.productId;
    }
    typeProduct.text = product.typeProduct;
    nameSpController.text = product.productName ?? "";
    maKhuonController.text = product.maKhuon ?? "";
    autoSetDvtByProduct(product.typeProduct);
  }

  void clearCustomerFields() {
    customerNameController.clear();
    customerCompanyController.clear();
  }

  void clearProductFields() {
    typeProduct.clear();
    nameSpController.clear();
    maKhuonController.clear();
  }

  void autoSetDvtByProduct(String productType) {
    switch (productType) {
      case "Phí Khác":
        typeDvt.value = "Lần";
        lengthCustomerController.text = "0";
        lengthManufactureController.text = "0";
        sizeCustomerController.text = "0";
        sizeManufactureController.text = "0";
        numberChildController.text = "1";
        quantityCustomerController.text = "1";
        quantityManufactureController.text = "1";
        break;
      case "Thùng/hộp":
        typeDvt.value = "Cái";
        break;
      case "Giấy Quấn Cuồn":
        typeDvt.value = "Kg";
        break;
      default:
        typeDvt.value = "M2";
        break;
    }
  }

  void setShippingDate(DateTime pickedDate, {DateTime? now}) {
    final pickNow = now ?? DateTime.now();
    final updated = DateTime(
      pickedDate.year,
      pickedDate.month,
      pickedDate.day,
      pickNow.hour,
      pickNow.minute,
      pickNow.second,
    );
    dateShippingNotifier.value = updated;
    hasChangedShippingDate = true;
    dateShippingController.text = DateFormat("dd/MM/yyyy").format(updated);
  }

  Map<String, String> buildStructureInitialData() {
    return {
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
    };
  }

  void applyStructureResult(PaperStructureResult result) {
    structureController.text = result.formattedString;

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
    structureVersion.value++;
  }

  int countLayersFromForm() {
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

  String detectWaveFromForm() {
    final hasE = songEController.text.trim().isNotEmpty || matEController.text.trim().isNotEmpty;
    final hasB = songBController.text.trim().isNotEmpty || matBController.text.trim().isNotEmpty;
    final hasC = songCController.text.trim().isNotEmpty || matCController.text.trim().isNotEmpty;
    final hasA = songAController.text.trim().isNotEmpty || matAController.text.trim().isNotEmpty;
    final hasE2 = songE2Controller.text.trim().isNotEmpty || matE2Controller.text.trim().isNotEmpty;

    if (hasE2) return hasB ? "EBE" : (hasC ? "ECE" : "EE");
    return [if (hasE) "E", if (hasB) "B", if (hasC) "C", if (hasA) "A"].join();
  }

  OrderModel buildOrderModel({required DateTime effectiveShippingDate}) {
    final prefix = orderIdController.text.toUpperCase();

    final songEValue = OrderModel.addPrefixIfNeeded(songEController.text, "E");
    final songBValue = OrderModel.addPrefixIfNeeded(songBController.text, "B");
    final songCValue = OrderModel.addPrefixIfNeeded(songCController.text, "C");
    final songAValue = OrderModel.addPrefixIfNeeded(songAController.text, "A");
    final songE2Value = OrderModel.addPrefixIfNeeded(songE2Controller.text, "E");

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

    return OrderModel(
      orderId: OrderModel.generateOrderCode(prefix),
      orderIdCustomer: orderIdCustomerController.trimmed.toUpperCase(),
      customerId: customerIdController.trimmed.toUpperCase(),
      productId: productIdController.trimmed.toUpperCase(),
      dayReceiveOrder: dayReceive ?? DateTime.now(),
      QC_box: qcBoxController.trimmed,
      canLan: canLanController.trimmed,
      daoXa: typeDaoXa.value,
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
      dvt: typeDvt.value,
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
  }

  void dispose() {
    for (final removeListener in _fieldListeners) {
      removeListener();
    }
    _fieldListeners.clear();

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

    typeDvt.dispose();
    typeDaoXa.dispose();
    dateShippingNotifier.dispose();
    structureVersion.dispose();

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
}

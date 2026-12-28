import "package:dongtam/data/models/customer/customer_model.dart";
import "package:dongtam/data/models/order/box_model.dart";
import "package:dongtam/data/models/order/model_helper/paper_structure_result.dart";
import "package:dongtam/data/models/order/order_images.dart";
import "package:dongtam/data/models/order/order_delivery_confirmation_model.dart";
import "package:dongtam/data/models/planning/planning_box_model.dart";
import "package:dongtam/data/models/planning/planning_paper_model.dart";
import "package:dongtam/data/models/product/product_model.dart";
import "package:dongtam/data/models/user/user_user_model.dart";
import "package:dongtam/data/models/warehouse/inventory/inventory_model.dart";
import "package:dongtam/utils/helper/helper_model.dart";
import "package:flutter/widgets.dart";
import "package:intl/intl.dart";

class OrderModel {
  static const String statusWaitingConfirm = "waiting_plan_confirm";
  static const String statusPending = "pending";
  static const String statusAccept = "accept";
  static const String statusReject = "reject";
  static const String statusPlanning = "planning";
  static const String statusCompleted = "completed";

  static const List<String> statusValues = [
    statusWaitingConfirm,
    statusPending,
    statusAccept,
    statusReject,
    statusPlanning,
    statusCompleted,
  ];

  static String statusLabel(String status, {bool forSynthetic = false}) {
    switch (status) {
      case statusWaitingConfirm:
        return "Chờ xác nhận";
      case statusPending:
        return "Chờ Duyệt";
      case statusAccept:
        return forSynthetic ? "Chờ lên kế hoạch" : "Chấp nhận";
      case statusReject:
        return "Từ chối";
      case statusPlanning:
        return "Đã lên kế hoạch";
      case statusCompleted:
        return "Hoàn thành";
      default:
        return forSynthetic ? "Chờ Duyệt" : status;
    }
  }

  final String orderId;
  final String daoXa, dvt, status;
  final double lengthPaperCustomer, paperSizeCustomer;
  final double lengthPaperManufacture, paperSizeManufacture;
  final double profit, price;
  final int quantityCustomer, quantityManufacture;
  final int numberChild;
  final bool chongTham, isBox, isFSC;

  final String? flute, QC_box, canLan;
  final String? day, matE, matB, matC, matA, matE2, songE, songB, songC, songA, songE2;
  final String? instructSpecial, rejectReason, orderIdCustomer, note;
  final double? discount, acreage, pricePaper, totalPrice, totalPriceVAT, volume;
  final DateTime? dateRequestShipping, dayReceiveOrder;
  final int? vat;

  //temp field
  final int? remainingQty;
  final int? totalOutbound;
  final bool isEscalated;
  final int otpRemainingSeconds;
  final double approvedDeposit;
  final double? usableDeposit;
  final double? groupTotalPriceVAT;
  final int? itemCount;
  final double? minDepositRate;
  final bool hasOverdueDebt;
  final int maxOverdueDays;
  final double totalOverdueAmount;

  //association
  final String customerId, productId;
  final CustomerModel? customer;
  final ProductModel? product;
  final BoxModel? box;
  final OrderImageModel? orderImage;
  final OrderDeliveryConfirmationModel? latestDeliveryConfirmation;
  final UserUserModel? user;
  final List<PlanningPaperModel>? planningPaper;
  final List<PlanningBoxModel>? planningBox;
  final InventoryModel? Inventory;

  OrderModel({
    required this.orderId,
    required this.dayReceiveOrder,
    required this.customerId,
    required this.productId,
    this.flute,
    this.QC_box,
    this.canLan,
    required this.daoXa,
    this.day,
    this.matE,
    this.matB,
    this.matC,
    this.matA,
    this.matE2,
    this.songE,
    this.songB,
    this.songC,
    this.songA,
    this.songE2,
    required this.lengthPaperCustomer,
    required this.lengthPaperManufacture,
    required this.paperSizeCustomer,
    required this.paperSizeManufacture,
    required this.quantityCustomer,
    required this.quantityManufacture,
    required this.numberChild,
    this.acreage,
    required this.dvt,
    required this.price,
    this.pricePaper,
    this.discount,
    this.volume,
    required this.profit,
    required this.dateRequestShipping,
    this.instructSpecial,
    this.vat,
    required this.status,
    this.rejectReason,
    this.orderIdCustomer,
    this.note,
    this.totalPrice,
    this.totalPriceVAT,

    required this.chongTham,
    required this.isBox,
    required this.isFSC,

    this.remainingQty,
    this.totalOutbound,
    this.isEscalated = false,
    this.otpRemainingSeconds = 0,
    this.approvedDeposit = 0,
    this.usableDeposit,
    this.groupTotalPriceVAT,
    this.itemCount,
    this.minDepositRate,
    this.hasOverdueDebt = false,
    this.maxOverdueDays = 0,
    this.totalOverdueAmount = 0,

    //association
    this.customer,
    this.box,
    this.product,
    this.user,
    this.planningPaper,
    this.planningBox,
    this.Inventory,
    this.orderImage,
    this.latestDeliveryConfirmation,
  });

  //format number
  static String formatCurrency(num value) {
    return NumberFormat("#,###.##").format(value);
  }

  String get formatterStructureOrder => PaperStructureResult.format(
    day: day,
    songE: songE,
    matE: matE,
    songB: songB,
    matB: matB,
    songC: songC,
    matC: matC,
    songA: songA,
    matA: matA,
    songE2: songE2,
    matE2: matE2,
  );

  bool get isRejectedByPlan =>
      status == "reject" && latestDeliveryConfirmation?.isRejected == true;

  DateTime? get rejectedPlanShippingDate =>
      isRejectedByPlan
          ? (latestDeliveryConfirmation?.requestedShippingDate ?? dateRequestShipping)
          : null;

  String? get rejectedPlanReason =>
      isRejectedByPlan ? (latestDeliveryConfirmation?.rejectReason ?? rejectReason) : null;

  //listener
  static VoidCallback listenerForFieldNeed(
    TextEditingController fieldController,
    TextEditingController fieldControllerReplace,
  ) {
    void listener() {
      if (fieldController.text != fieldControllerReplace.text) {
        fieldControllerReplace.text = fieldController.text;
      }
    }

    fieldController.addListener(listener);
    return () => fieldController.removeListener(listener);
  }

  // helper: only add prefix if not empty and not already present
  static String addPrefixIfNeeded(String value, String prefix) {
    value = value.trim().toUpperCase();
    if (value.isEmpty) return "";
    return value.startsWith(prefix) ? value : "$prefix$value";
  }

  // create a string after prefix
  static String generateOrderCode(String prefix) {
    if (prefix.contains("/D")) return prefix;

    final now = DateTime.now();
    final String month = now.month.toString().padLeft(2, "0");
    final String year = now.year.toString().substring(2);
    return "$prefix/$month/$year/D";
  }

  static String extractGroupPrefix(String orderId) {
    final trimmed = orderId.trim();
    if (trimmed.isEmpty) return "";
    final match = RegExp(r"^(.+/D)\d*$").firstMatch(trimmed);
    if (match != null) return match.group(1)!;
    return trimmed.replaceFirst(RegExp(r"\d{3}$"), "");
  }

  int getTotalByField(num? Function(PlanningPaperModel p) selector) {
    if (planningPaper == null || planningPaper!.isEmpty) return 0;
    return planningPaper!.fold<int>(0, (sum, p) => sum + (selector(p)?.toInt() ?? 0));
  }

  int get totalQtyProduced => getTotalByField((p) => p.qtyProduced);
  int get totalQtyWasteNorm => getTotalByField((p) => p.qtyWasteNorm);
  int get totalQtyRunningPlan => getTotalByField((p) => p.runningPlan);

  factory OrderModel.fromJson(Map<String, dynamic> json) {
    return OrderModel(
      orderId: json["orderId"] ?? "",
      customerId: json["customerId"] ?? "",
      productId: json["productId"] ?? "",
      dayReceiveOrder:
          json["dayReceiveOrder"] != null && json["dayReceiveOrder"].toString().isNotEmpty
              ? DateTime.tryParse(json["dayReceiveOrder"].toString())?.toLocal()
              : null,
      flute: json["flute"] ?? "",
      QC_box: json["QC_box"] ?? "",
      canLan: json["canLan"] ?? "",
      daoXa: json["daoXa"] ?? "",

      day: json["day"] ?? "",
      matE: json["matE"] ?? "",
      matB: json["matB"] ?? "",
      matC: json["matC"] ?? "",
      matA: json["matA"] ?? "",
      matE2: json["matE2"] ?? "",
      songE: json["songE"] ?? "",
      songB: json["songB"] ?? "",
      songC: json["songC"] ?? "",
      songA: json["songA"] ?? "",
      songE2: json["songE2"] ?? "",

      dvt: json["dvt"] ?? "",
      vat: json["vat"] ?? 0,
      quantityCustomer: json["quantityCustomer"] ?? 0,
      quantityManufacture: json["quantityManufacture"] ?? 0,
      lengthPaperCustomer: toDouble(json["lengthPaperCustomer"]),
      lengthPaperManufacture: toDouble(json["lengthPaperManufacture"]),
      paperSizeCustomer: toDouble(json["paperSizeCustomer"]),
      paperSizeManufacture: toDouble(json["paperSizeManufacture"]),
      numberChild: json["numberChild"] ?? 0,
      acreage: toDouble(json["acreage"]),
      price: toDouble(json["price"]),
      pricePaper: toDouble(json["pricePaper"]),
      discount: toDouble(json["discount"]),
      profit: toDouble(json["profit"]),
      totalPrice: toDouble(json["totalPrice"]),
      totalPriceVAT: toDouble(json["totalPriceVAT"]),
      volume: toDouble(json["volume"]),
      dateRequestShipping:
          json["dateRequestShipping"] != null && json["dateRequestShipping"] != ""
              ? DateTime.tryParse(json["dateRequestShipping"].toString())?.toLocal()
              : null,
      instructSpecial: json["instructSpecial"] ?? "",
      chongTham: json["chongTham"] ?? false,
      isBox: json["isBox"] ?? false,
      isFSC: json["isFSC"] ?? false,
      status: json["status"] ?? "",
      rejectReason: json["rejectReason"] ?? "",
      orderIdCustomer: json["orderIdCustomer"] ?? "",
      note: json["note"] ?? "",
      remainingQty: json["remainingQty"] ?? 0,
      totalOutbound: json["totalOutbound"] ?? 0,
      isEscalated: json["isEscalated"] ?? false,
      otpRemainingSeconds: toInt(json["otpRemainingSeconds"]),
      approvedDeposit: toDouble(json["approvedDeposit"]),
      usableDeposit: json["usableDeposit"] != null ? toDouble(json["usableDeposit"]) : null,
      groupTotalPriceVAT:
          json["groupTotalPriceVAT"] != null ? toDouble(json["groupTotalPriceVAT"]) : null,
      itemCount: json["itemCount"] != null ? toInt(json["itemCount"]) : null,
      minDepositRate: json["minDepositRate"] != null ? toDouble(json["minDepositRate"]) : null,
      hasOverdueDebt: json["hasOverdueDebt"] ?? false,
      maxOverdueDays: toInt(json["maxOverdueDays"]),
      totalOverdueAmount: toDouble(json["totalOverdueAmount"]),

      //association
      customer: json["Customer"] != null ? CustomerModel.fromJson(json["Customer"]) : null,
      product: json["Product"] != null ? ProductModel.fromJson(json["Product"]) : null,
      box: json["box"] != null ? BoxModel.fromJson(json["box"]) : null,
      orderImage: json["OrderImage"] != null ? OrderImageModel.fromJson(json["OrderImage"]) : null,
      latestDeliveryConfirmation:
          json["latestDeliveryConfirmation"] != null
              ? OrderDeliveryConfirmationModel.fromJson(json["latestDeliveryConfirmation"])
              : null,
      user: json["User"] != null ? UserUserModel.fromJson(json["User"]) : null,
      planningPaper:
          json["PlanningPapers"] != null
              ? List<PlanningPaperModel>.from(
                json["PlanningPapers"].map((x) => PlanningPaperModel.fromJson(x)),
              )
              : [],
      planningBox:
          json["PlanningBoxes"] != null
              ? List<PlanningBoxModel>.from(
                json["PlanningBoxes"].map((x) => PlanningBoxModel.fromJson(x)),
              )
              : [],
      Inventory: json["Inventory"] != null ? InventoryModel.fromJson(json["Inventory"]) : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      "prefix": orderId,
      "customerId": customerId,
      "productId": productId,
      "QC_box": QC_box,
      "canLan": canLan,
      "daoXa": daoXa,
      "day": day,
      "matE": matE,
      "matB": matB,
      "matC": matC,
      "matA": matA,
      "matE2": matE2,
      "songE": songE,
      "songB": songB,
      "songC": songC,
      "songA": songA,
      "songE2": songE2,
      "lengthPaperCustomer": lengthPaperCustomer,
      "lengthPaperManufacture": lengthPaperManufacture,
      "paperSizeCustomer": paperSizeCustomer,
      "paperSizeManufacture": paperSizeManufacture,
      "quantityCustomer": quantityCustomer,
      "quantityManufacture": quantityManufacture,
      "numberChild": numberChild,
      "dvt": dvt,
      "price": price,
      "pricePaper": pricePaper,
      "discount": discount,
      "profit": profit,
      "dateRequestShipping": dateRequestShipping!.toUtc().toIso8601String(),
      "instructSpecial": instructSpecial,
      "note": note,
      "chongTham": chongTham,
      "isBox": isBox,
      "isFSC": isFSC,
      "status": status,
      "rejectReason": rejectReason,
      "orderIdCustomer": orderIdCustomer,
      "vat": vat,
      "box": box?.toJson(),
    };
  }
}

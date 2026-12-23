import "package:dongtam/data/models/order/model_helper/paper_structure_result.dart";
import "package:dongtam/data/models/order/order_model.dart";
import "package:dongtam/data/models/planning/planning_box_model.dart";
import "package:dongtam/data/models/planning/planning_stages.dart";
import "package:dongtam/data/models/planning/time_overflow_planning.dart";
import "package:dongtam/data/models/warehouse/inbound_history_model.dart";
import "package:dongtam/utils/helper/helper_model.dart";
import "package:flutter/material.dart";

class PlanningPaperModel {
  static const String deliveryStatusNone = "none";
  static const String deliveryStatusPending = "pending";
  static const String deliveryStatusPlanned = "planned";
  static const String deliveryStatusDelivered = "delivered";

  static const List<String> deliveryPlannedValues = [
    deliveryStatusNone,
    deliveryStatusPending,
    deliveryStatusPlanned,
    deliveryStatusDelivered,
  ];

  static String deliveryPlannedLabel(String status) {
    switch (status) {
      case deliveryStatusNone:
        return "";
      case deliveryStatusPending:
        return "Đã Đăng Ký";
      case deliveryStatusPlanned:
        return "Đã Xếp Xe";
      case deliveryStatusDelivered:
        return "Đã Giao";
      default:
        return status;
    }
  }

  final int planningId;
  final DateTime? dayStart, dayCompleted;
  final TimeOfDay? timeRunning, timeStart;
  final String? dayReplace, matEReplace, matBReplace, matCReplace, matAReplace, matE2Replace;
  final String? songEReplace, songBReplace, songCReplace, songAReplace, songE2Replace;

  final double lengthPaperPlanning, sizePaperPLaning;
  final double? totalPrice;
  final int runningPlan, numberChild;
  final int? qtyProduced;
  final int ghepKho;

  final double? bottom, fluteE, fluteB, fluteC, fluteA, fluteE2, knife, totalLoss;
  final double? qtyWasteNorm;

  final String chooseMachine;
  final String? shiftProduction, shiftManagement, note;

  final String status;
  final String? statusRequest, statusCheck;

  final bool? hasBox;
  final bool? hasOverFlow;
  final String? deliveryPlanned;
  final int? sortPlanning;

  //field temp
  // String? itemStatus;
  double? tempVolume;

  //association
  final String orderId;
  final OrderModel? order;
  final TimeOverflowPlanningModel? timeOverflowPlanning;
  final PlanningBoxModel? planningBox;
  final List<PlanningStageModel>? stages;
  final List<InboundHistoryModel>? inbound;

  PlanningPaperModel({
    required this.planningId,
    required this.runningPlan,

    this.dayStart,
    this.timeRunning,
    this.timeStart,
    this.dayReplace,
    this.matEReplace,
    this.matBReplace,
    this.matCReplace,
    this.matAReplace,
    this.matE2Replace,
    this.songEReplace,
    this.songBReplace,
    this.songCReplace,
    this.songAReplace,
    this.songE2Replace,

    required this.lengthPaperPlanning,
    required this.sizePaperPLaning,
    required this.ghepKho,
    required this.numberChild,
    required this.chooseMachine,
    this.totalPrice,

    this.bottom,
    this.fluteE,
    this.fluteB,
    this.fluteC,
    this.fluteA,
    this.fluteE2,
    this.knife,
    this.totalLoss,
    this.sortPlanning,

    this.statusRequest,
    this.statusCheck,
    this.dayCompleted,
    this.qtyProduced,
    this.qtyWasteNorm,
    this.shiftManagement,
    this.shiftProduction,
    this.deliveryPlanned,
    this.hasOverFlow,
    this.note,

    required this.status,
    required this.hasBox,

    //field temp
    this.tempVolume,

    required this.orderId,
    this.order,
    this.timeOverflowPlanning,
    this.planningBox,
    this.stages,
    this.inbound,
  });

  String get formatterStructureOrder => PaperStructureResult.format(
    day: dayReplace,
    songE: songEReplace,
    matE: matEReplace,
    songB: songBReplace,
    matB: matBReplace,
    songC: songCReplace,
    matC: matCReplace,
    songA: songAReplace,
    matA: matAReplace,
    songE2: songE2Replace,
    matE2: matE2Replace,
  );

  int get getTotalQtyInbound => inbound?.fold(0, (sum, e) => sum! + e.qtyInbound) ?? 0;

  static String formatTimeOfDay({required TimeOfDay timeOfDay}) {
    final hour = timeOfDay.hour.toString().padLeft(2, "0");
    final minute = timeOfDay.minute.toString().padLeft(2, "0");
    return "$hour:$minute";
  }

  int get remainRunningPlan {
    final remain = runningPlan - (qtyProduced ?? 0);
    return remain > 0 ? remain : 0;
  }

  factory PlanningPaperModel.fromJson(Map<String, dynamic> json) {
    return PlanningPaperModel(
      planningId: json["planningId"] ?? 0,

      dayStart:
          json["dayStart"] != null && json["dayStart"] != ""
              ? DateTime.tryParse(json["dayStart"])
              : null,
      dayCompleted:
          json["dayCompleted"] != null && json["dayCompleted"] != ""
              ? DateTime.tryParse(json["dayCompleted"])
              : null,
      timeRunning:
          json["timeRunning"] != null && json["timeRunning"] != ""
              ? parseTimeOfDay(json["timeRunning"])
              : null,
      timeStart:
          json["timeStart"] != null && json["timeStart"] != ""
              ? parseTimeOfDay(json["timeStart"])
              : null,

      runningPlan: json["runningPlan"] ?? 0,

      dayReplace: json["dayReplace"] ?? "",
      matEReplace: json["matEReplace"] ?? "",
      matBReplace: json["matBReplace"] ?? "",
      matCReplace: json["matCReplace"] ?? "",
      matAReplace: json["matAReplace"] ?? "",
      matE2Replace: json["matE2Replace"] ?? "",

      songEReplace: json["songEReplace"] ?? "",
      songBReplace: json["songBReplace"] ?? "",
      songCReplace: json["songCReplace"] ?? "",
      songAReplace: json["songAReplace"] ?? "",
      songE2Replace: json["songE2Replace"] ?? "",

      lengthPaperPlanning: toDouble(json["lengthPaperPlanning"]),
      sizePaperPLaning: toDouble((json["sizePaperPLaning"])),

      ghepKho: json["ghepKho"] ?? 0,
      numberChild: json["numberChild"] ?? 0,
      chooseMachine: json["chooseMachine"] ?? "",
      totalPrice: toDouble(json["totalPrice"]),

      bottom: toDouble(json["bottom"]),
      fluteE: toDouble(json["fluteE"]),
      fluteB: toDouble(json["fluteB"]),
      fluteC: toDouble(json["fluteC"]),
      fluteA: toDouble(json["fluteA"]),
      fluteE2: toDouble(json["fluteE2"]),
      knife: toDouble(json["knife"]),

      totalLoss: toDouble(json["totalLoss"]),
      sortPlanning: json["sortPlanning"] ?? 0,
      status: json["status"] ?? "",
      statusRequest: json["statusRequest"] ?? "",
      statusCheck: json["statusCheck"] ?? "",

      qtyProduced: json["qtyProduced"] ?? 0,
      qtyWasteNorm: toDouble(json["qtyWasteNorm"]),

      shiftManagement: json["shiftManagement"] ?? "",
      shiftProduction: json["shiftProduction"] ?? "",
      note: json["note"] ?? "",

      hasBox: json["hasBox"] ?? false,
      hasOverFlow: json["hasOverFlow"] ?? false,
      deliveryPlanned: json["deliveryPlanned"] ?? "",

      orderId: json["orderId"] ?? "",
      order: json["Order"] != null ? OrderModel.fromJson(json["Order"]) : null,
      timeOverflowPlanning:
          json["timeOverFlow"] != null
              ? TimeOverflowPlanningModel.fromJson(json["timeOverFlow"])
              : null,
      planningBox:
          json["PlanningBox"] != null ? PlanningBoxModel.fromJson(json["PlanningBox"]) : null,
      stages:
          json["stages"] != null
              ? List<PlanningStageModel>.from(
                json["stages"].map((x) => PlanningStageModel.fromJson(x)),
              )
              : [],
      inbound:
          json["inbound"] != null
              ? List<InboundHistoryModel>.from(
                json["inbound"].map((x) => InboundHistoryModel.fromJson(x)),
              )
              : [],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      "runningPlan": runningPlan,
      "dayReplace": dayReplace,
      "matEReplace": matEReplace,
      "matBReplace": matBReplace,
      "matCReplace": matCReplace,
      "matAReplace": matAReplace,
      "matE2Replace": matE2Replace,
      "songEReplace": songEReplace,
      "songBReplace": songBReplace,
      "songCReplace": songCReplace,
      "songAReplace": songAReplace,
      "songE2Replace": songE2Replace,
      "lengthPaperPlanning": lengthPaperPlanning,
      "sizePaperPLaning": sizePaperPLaning,
      "ghepKho": ghepKho,
      "numberChild": numberChild,
      "chooseMachine": chooseMachine,
      "hasBox": hasBox,

      "orderId": orderId,
      "order": order?.toJson(),
    };
  }
}

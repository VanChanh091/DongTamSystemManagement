import "package:dongtam/data/controller/unsaved_change_controller.dart";
import "package:dongtam/data/models/order/order_model.dart";
import "package:dongtam/data/models/planning/planning_box_model.dart";
import "package:dongtam/presentation/components/shared/animation/pulsing_row_animation.dart";
import "package:dongtam/utils/helper/build_color_row.dart";
import "package:dongtam/utils/helper/planning_helper.dart";
import "package:dongtam/utils/helper/style_table.dart";
import "package:flutter/material.dart";
import "package:intl/intl.dart";
import "package:syncfusion_flutter_datagrid/datagrid.dart";

class MachineBoxDatasource extends DataGridSource {
  double zoom = 1.0;
  List<PlanningBoxModel> planning = [];
  List<String> selectedPlanningIds = [];
  UnsavedChangeController? unsavedChange;
  String machine;
  bool showGroup;
  String page;
  Function(PlanningBoxModel)? onRowTap;

  late List<DataGridRow> planningDataGridRows;
  final formatter = DateFormat("dd/MM/yyyy");
  final formatterDayCompleted = DateFormat("dd/MM/yyyy HH:mm:ss");

  MachineBoxDatasource({
    required this.planning,
    required this.selectedPlanningIds,
    required this.showGroup,
    required this.machine,
    required this.page,
    this.unsavedChange,
    this.onRowTap,
    this.zoom = 1.0,
  }) {
    buildDataGridRows();

    if (showGroup) {
      addColumnGroup(ColumnGroup(name: "dayStartProduction", sortGroupRows: false));
    }
  }

  @override
  List<DataGridRow> get rows => planningDataGridRows;

  List<DataGridCell> buildPlanningCells(PlanningBoxModel planning, String machine) {
    DataGridCell<num> buildCurrencyCell(String columnName, num value) {
      return DataGridCell<num>(columnName: columnName, value: value);
    }

    final order = planning.order;
    final customer = order?.customer;
    final product = order?.product;
    final boxMachineTime = planning.getBoxMachineTimeByMachine(machine);

    return [
      //14 items
      DataGridCell<String>(columnName: "orderId", value: planning.orderId),

      if (page == "planning") ...[
        DataGridCell<String>(
          columnName: "dateShipping",
          value:
              order?.dateRequestShipping != null
                  ? formatter.format(order!.dateRequestShipping!)
                  : "",
        ),
      ],

      DataGridCell<String>(columnName: "customerName", value: customer?.customerName ?? ""),
      DataGridCell<String>(columnName: "productId", value: order?.productId ?? ""),
      DataGridCell<String>(columnName: "productName", value: product?.productName ?? ""),
      DataGridCell<String>(columnName: "maKhuon", value: product?.maKhuon ?? ""),

      DataGridCell<String>(columnName: "structure", value: planning.formatterStructureOrder),
      DataGridCell<bool>(columnName: "isFSC", value: order?.isFSC),
      DataGridCell<String>(columnName: "QC_box", value: order?.QC_box ?? ""),

      buildCurrencyCell("size", planning.size),
      buildCurrencyCell("length", planning.length),

      DataGridCell<String>(columnName: "canLan", value: order?.canLan ?? ""),
      DataGridCell<String>(columnName: "instructSpecial", value: order?.instructSpecial ?? ""),

      DataGridCell<int>(columnName: "qtyPaper", value: planning.qtyPaper),
      DataGridCell<int>(columnName: "needProd", value: boxMachineTime?.remainRunningPlan ?? 0),

      DataGridCell<String>(
        columnName: "timeRunning",
        value:
            boxMachineTime?.timeRunning != null
                ? PlanningBoxModel.formatTimeOfDay(timeOfDay: boxMachineTime!.timeRunning!)
                : "",
      ),
    ];
  }

  List<DataGridCell> buildBoxCells(PlanningBoxModel planning, String machine) {
    final boxMachineTime = planning.getBoxMachineTimeByMachine(machine);

    /// Hàm dùng chung lấy qtyProduced
    int? getQtyProduced(String machineName, {bool zeroIfMissing = false}) {
      // check boxTimes theo machine
      final bt = planning.getBoxMachineTimeByMachine(machineName);
      if (bt != null && (bt.qtyProduced ?? 0) > 0) {
        return bt.qtyProduced;
      }

      // check allBoxTimes
      final all = planning.getAllBoxMachineTime(machineName);
      if (all != null && (all.qtyProduced ?? 0) > 0) {
        return all.qtyProduced;
      }

      return zeroIfMissing ? 0 : null;
    }

    return [
      DataGridCell<int>(columnName: "qtyPrinted", value: getQtyProduced("Máy In")),
      DataGridCell<int>(columnName: "qtyCanLan", value: getQtyProduced("Máy Cấn Lằn")),
      DataGridCell<int>(columnName: "qtyCanMang", value: getQtyProduced("Máy Cán Màng")),
      DataGridCell<int>(columnName: "qtyXa", value: getQtyProduced("Máy Xả")),
      DataGridCell<int>(columnName: "qtyCatKhe", value: getQtyProduced("Máy Cắt Khe")),
      DataGridCell<int>(columnName: "qtyBe", value: getQtyProduced("Máy Bế")),
      DataGridCell<int>(columnName: "qtyDan", value: getQtyProduced("Máy Dán")),
      DataGridCell<int>(columnName: "qtyDongGhim", value: getQtyProduced("Máy Đóng Ghim")),

      ...buildChildBoxCells(planning, machine),

      DataGridCell<String>(
        columnName: "dmWasteLoss",
        value: (boxMachineTime?.wasteBox ?? 0) > 0 ? "${boxMachineTime!.wasteBox} Cái" : "-",
      ),
      DataGridCell<String>(
        columnName: "wasteActually",
        value: (boxMachineTime?.rpWasteLoss ?? 0) > 0 ? "${boxMachineTime!.rpWasteLoss} Cái" : "-",
      ),
      DataGridCell<String>(
        columnName: "shiftManager",
        value: boxMachineTime?.shiftManagement ?? "",
      ),

      DataGridCell<String>(
        columnName: "dayStartProduction",
        value: boxMachineTime?.dayStart != null ? formatter.format(boxMachineTime!.dayStart!) : "",
      ),
      DataGridCell<String>(
        columnName: "dayCompletedProd",
        value:
            boxMachineTime?.dayCompleted != null
                ? formatterDayCompleted.format(boxMachineTime!.dayCompleted!)
                : "",
      ),
      if (page == "planning") ...[
        DataGridCell<String>(
          columnName: "totalPrice",
          value:
              (planning.order?.totalPrice ?? 0) > 0
                  ? OrderModel.formatCurrency(planning.order?.totalPrice ?? 0)
                  : "-",
        ),
      ],

      //isRequestCheck
      DataGridCell<String>(columnName: "statusRequest", value: planning.statusRequest),
      if (page == "production") ...[DataGridCell<String>(columnName: "action", value: "Hành Động")],

      // hidden
      DataGridCell<String>(columnName: "status", value: boxMachineTime?.status),
      DataGridCell<int>(columnName: "index", value: boxMachineTime?.sortPlanning ?? 0),
      DataGridCell<int>(columnName: "planningBoxId", value: planning.planningBoxId),
      DataGridCell<String>(columnName: "statusCheck", value: boxMachineTime?.statusCheck),
    ];
  }

  List<DataGridCell> buildChildBoxCells(PlanningBoxModel planning, String machine) {
    return [
      DataGridCell<int>(
        columnName: "inMatTruoc",
        value: machine == "Máy In" ? (planning.order!.box!.inMatTruoc ?? 0) : null,
      ),
      DataGridCell<int>(
        columnName: "inMatSau",
        value: machine == "Máy In" ? planning.order!.box!.inMatSau ?? 0 : null,
      ),
      DataGridCell<bool>(
        columnName: "dan_1_Manh",
        value: machine == "Máy Dán" ? planning.order!.box!.dan_1_Manh : false,
      ),
      DataGridCell<bool>(
        columnName: "dan_2_Manh",
        value: machine == "Máy Dán" ? planning.order!.box!.dan_2_Manh : false,
      ),
      DataGridCell<bool>(
        columnName: "dongGhim1Manh",
        value: machine == "Máy Đóng Ghim" ? planning.order!.box!.dongGhim1Manh : false,
      ),
      DataGridCell<bool>(
        columnName: "dongGhim2Manh",
        value: machine == "Máy Đóng Ghim" ? planning.order!.box!.dongGhim2Manh : false,
      ),
    ];
  }

  void buildDataGridRows() {
    planningDataGridRows =
        planning
            .map<DataGridRow>(
              (planning) => DataGridRow(
                cells: [
                  ...buildPlanningCells(planning, machine),
                  ...buildBoxCells(planning, machine),
                ],
              ),
            )
            .toList();

    notifyListeners();
  }

  // Di chuyển hàng lên
  void moveRowUp(List<String> idsToMove) {
    PlanningListHelper.moveRows<PlanningBoxModel>(
      list: planning,
      idsToMove: idsToMove,
      getId: (p) => p.planningBoxId.toString(),
      moveUp: true,
      onUpdate: buildDataGridRows,
      unsavedChangeController: unsavedChange,
    );
  }

  // Di chuyển hàng xuống
  void moveRowDown(List<String> idsToMove) {
    PlanningListHelper.moveRows<PlanningBoxModel>(
      list: planning,
      idsToMove: idsToMove,
      getId: (item) => item.planningBoxId.toString(),
      moveUp: false,
      unsavedChangeController: unsavedChange,
      onUpdate: buildDataGridRows,
    );
  }

  String _formatCellValueBool(DataGridCell dataCell) {
    final value = dataCell.value;

    if (value is num) {
      final numVal = value.toDouble();
      return numVal == 0 ? "-" : OrderModel.formatCurrency(numVal);
    }

    const boolColumns = ["dan_1_Manh", "dan_2_Manh", "dongGhim1Manh", "dongGhim2Manh", "isFSC"];

    if (boolColumns.contains(dataCell.columnName)) {
      if (value == null) return "";
      return value == true ? "✅" : "";
    }

    if (dataCell.columnName == "statusRequest") {
      switch (value) {
        case "requested":
          return "Chờ nhập kho";
        case "reject":
          return "Từ chối";
        case "inbounded":
          return "Đã nhập kho";
        case "finalize":
          return "Chốt nhập kho";
        case "none":
        default:
          return "";
      }
    }

    return value?.toString() ?? "";
  }

  @override
  Widget? buildGroupCaptionCellWidget(RowColumnIndex rowColumnIndex, String summaryValue) {
    // Bắt ngày và số item, không phân biệt hoa thường
    final regex = RegExp(r"^.*?:\s*(.*?)\s*-\s*(\d+)\s*items?$", caseSensitive: false);
    final match = regex.firstMatch(summaryValue);

    String displayDate = "";
    String itemCount = "";
    String totalPriceStr = "";

    if (match != null) {
      displayDate = match.group(1) ?? "";
      final count = match.group(2) ?? "0";
      itemCount = "$count đơn hàng";
    }

    return Container(
      width: double.infinity,
      color: Colors.grey.shade200,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      alignment: Alignment.centerLeft,
      child: Text(
        displayDate.isNotEmpty
            ? "📅 Ngày sản xuất: $displayDate – $itemCount$totalPriceStr"
            : "📅 Ngày sản xuất: Không xác định",
        style: TextStyle(fontWeight: FontWeight.bold, fontSize: (15 * zoom).clamp(12.0, 24.0)),
      ),
    );
  }

  @override
  DataGridRowAdapter? buildRow(DataGridRow row) {
    // ===== Index row =====
    final int rowIndex = planningDataGridRows.indexOf(row);
    final currentPlanning = planning[rowIndex];

    final planningBoxId =
        row.getCells().firstWhere((cell) => cell.columnName == "planningBoxId").value.toString();

    final isSelected = selectedPlanningIds.contains(planningBoxId);

    // Lấy giá trị các cột cần check
    final sortPlanning = getCellValue<int>(row, "index", 0);
    final dmWasteLoss = getCellValue<String>(row, "dmWasteLoss", "0");
    final wasteActually = getCellValue<String>(row, "wasteActually", "0");
    final needProd = getCellValue<int>(row, "needProd", 0);

    //status
    final status = getCellValue<String>(row, "status", "");
    final statusCheck = getCellValue<String>(row, "statusCheck", "");

    final bool isFailed = statusCheck == "failed";

    final Map<String, String> machineColumnMap = {
      "qtyPrinted": "Máy In",
      "qtyCanLan": "Máy Cấn Lằn",
      "qtyCanMang": "Máy Cán Màng",
      "qtyXa": "Máy Xả",
      "qtyCatKhe": "Máy Cắt Khe",
      "qtyBe": "Máy Bế",
      "qtyDan": "Máy Dán",
      "qtyDongGhim": "Máy Đóng Ghim",
    };

    //Chuyển từ "10 cái" -> 10
    final totalDmWasteLoss = double.tryParse(dmWasteLoss.replaceAll(" Cái", "")) ?? 0;
    final totalWasteActually = double.tryParse(wasteActually.replaceAll(" Cái", "")) ?? 0;

    // Màu nền cho cả hàng
    Color? rowColor;
    if (isSelected) {
      rowColor = Colors.blue.withValues(alpha: 0.3); //selected row
    } else if (sortPlanning > 0 && status == "producing") {
      rowColor = Colors.orange.withValues(alpha: 0.4); //confirm production
    } else if (sortPlanning > 0 && status == "requested") {
      rowColor = Colors.teal.withValues(alpha: 0.4);
    } else if (sortPlanning > 0 && statusCheck == "fixed") {
      rowColor = Colors.green.withValues(alpha: 0.3);
    } else if (sortPlanning == 0) {
      rowColor = Colors.amberAccent.withValues(alpha: 0.3); //no sorting
    }

    return DataGridRowAdapter(
      color: rowColor,
      cells:
          row.getCells().asMap().entries.map<Widget>((entry) {
            final DataGridCell dataCell = entry.value;
            final cellText = _formatCellValueBool(dataCell);

            Alignment alignment;
            if (dataCell.value is num) {
              alignment = Alignment.centerRight;
            } else if (cellText == "✅") {
              alignment = Alignment.center;
            } else {
              alignment = Alignment.centerLeft;
            }

            TextStyle? customTextStyle;
            if (page == "planning" && dataCell.columnName == "dateShipping") {
              final DateTime? shipDate = currentPlanning.order?.dateRequestShipping;
              if (shipDate != null) {
                final now = DateTime.now();
                final today = DateTime(now.year, now.month, now.day);
                final compareDate = DateTime(shipDate.year, shipDate.month, shipDate.day);

                if (today.isAfter(compareDate)) {
                  customTextStyle = const TextStyle(color: Colors.red, fontWeight: FontWeight.bold);
                } else if (today.isAtSameMomentAs(compareDate)) {
                  customTextStyle = const TextStyle(
                    color: Colors.orange,
                    fontWeight: FontWeight.bold,
                  );
                }
              }
            }

            Color cellColor = Colors.transparent;
            //tô màu cho waste loss
            if (dataCell.columnName == "wasteActually" && totalWasteActually > totalDmWasteLoss) {
              cellColor = Colors.red.withValues(alpha: 0.5);
            }

            // Kiểm tra cột máy dựa vào map
            final machineColumnName = machineColumnMap[dataCell.columnName];

            if (machineColumnName != null && machineColumnName == machine && status != "complete") {
              final qty = (dataCell.value is int) ? dataCell.value as int : 0;
              if (qty < needProd) {
                cellColor = Colors.red.withValues(alpha: 0.5);
              }
            }

            if (dataCell.columnName == "action") {
              return IconButton(
                icon: const Icon(Icons.fact_check, color: Colors.blueAccent, size: 20),
                onPressed: () {
                  onRowTap?.call(currentPlanning); //click để mở dialog
                },
              );
            }

            final cellWidget = formatDataTable(
              label: _formatCellValueBool(dataCell),
              alignment: alignment,
              cellColor: cellColor,
              textStyle: customTextStyle,
              zoom: zoom,
            );

            return PulsingRowAnimation(isFailed: isFailed, child: cellWidget);
          }).toList(),
    );
  }
}

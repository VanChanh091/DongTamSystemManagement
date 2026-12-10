import "package:dongtam/data/models/order/order_model.dart";
import "package:dongtam/data/models/planning/planning_paper_model.dart";
import "package:dongtam/utils/helper/build_color_row.dart";
import "package:dongtam/utils/helper/style_table.dart";
import "package:flutter/material.dart";
import "package:intl/intl.dart";
import "package:syncfusion_flutter_datagrid/datagrid.dart";

class DeliveryEstimateDataSource extends DataGridSource {
  List<PlanningPaperModel> delivery = [];
  List<int> selectedPaperIds = [];
  int currentPage;
  int pageSize;
  double zoom;

  late List<DataGridRow> dbPaperDataGridRows;
  final formatter = DateFormat("dd/MM/yyyy");

  DeliveryEstimateDataSource({
    required this.delivery,
    required this.selectedPaperIds,
    required this.currentPage,
    required this.pageSize,
    this.zoom = 1.0,
  }) {
    buildDataGridRows();
    addColumnGroup(ColumnGroup(name: "dateShipping", sortGroupRows: false));
  }

  @override
  List<DataGridRow> get rows => dbPaperDataGridRows;

  List<DataGridCell> buildDbPaperCells(PlanningPaperModel paper, int index) {
    final order = paper.order;
    final inventory = order?.Inventory;

    return [
      // Order
      DataGridCell<int>(columnName: "index", value: index + 1),
      DataGridCell<String>(columnName: "orderId", value: paper.orderId),
      DataGridCell<String>(columnName: "orderIdCust", value: order?.orderIdCustomer ?? ""),
      DataGridCell<String>(columnName: "delivered", value: paper.deliveryPlanned ?? ""),

      //customer
      DataGridCell<String>(columnName: "customerName", value: order?.customer?.customerName ?? ""),
      DataGridCell<String>(columnName: "productName", value: order?.product?.productName ?? ""),

      DataGridCell<String>(columnName: "QcBox", value: order?.QC_box ?? ""),
      DataGridCell<double>(columnName: "size", value: order!.paperSizeManufacture),
      DataGridCell<double>(columnName: "length", value: order.lengthPaperManufacture),

      //quantity
      DataGridCell<int>(columnName: "quantityOrd", value: order.quantityCustomer),
      DataGridCell<int>(columnName: "qtyProduced", value: paper.qtyProduced),
      DataGridCell<int>(columnName: "qtyOutbound", value: inventory?.totalQtyOutbound ?? 0),
      DataGridCell<int>(columnName: "qtyInventory", value: inventory?.qtyInventory ?? 0),

      DataGridCell<String>(columnName: "dvt", value: order.dvt),
      DataGridCell<double>(columnName: "volume", value: order.volume ?? 0),

      //structure
      DataGridCell<String>(columnName: "structure", value: paper.formatterStructureOrder),
      DataGridCell<String>(columnName: "instructSpecial", value: order.instructSpecial ?? ""),
      DataGridCell<String>(columnName: "note", value: order.note ?? ""),

      //user
      DataGridCell<String>(columnName: "staffOrder", value: order.user?.fullName ?? ""),

      // hidden technical fields
      DataGridCell<int>(columnName: "planningId", value: paper.planningId),
      DataGridCell<String>(
        columnName: "dateShipping",
        value:
            order.dateRequestShipping != null ? formatter.format(order.dateRequestShipping!) : "",
      ),
    ];
  }

  void buildDataGridRows() {
    final int offset = (currentPage - 1) * pageSize;

    // Sort a copy by shipping date ascending while preserving relative order for the same day.
    final indexedDelivery = delivery.asMap().entries.toList()
      ..sort((a, b) {
        final dateA = a.value.order?.dateRequestShipping;
        final dateB = b.value.order?.dateRequestShipping;

        if (dateA == null && dateB == null) return a.key.compareTo(b.key);
        if (dateA == null) return 1;
        if (dateB == null) return -1;

        final dayA = DateTime(dateA.year, dateA.month, dateA.day);
        final dayB = DateTime(dateB.year, dateB.month, dateB.day);
        final cmp = dayA.compareTo(dayB);
        return cmp != 0 ? cmp : a.key.compareTo(b.key);
      });

    dbPaperDataGridRows =
        indexedDelivery.asMap().entries.map<DataGridRow>((entry) {
          int globalIndex = offset + entry.key;
          final cells = buildDbPaperCells(entry.value.value, globalIndex);

          // debugPrint("Row has ${cells.length} cells");

          return DataGridRow(cells: cells);
        }).toList();
  }

  @override
  Widget? buildGroupCaptionCellWidget(RowColumnIndex rowColumnIndex, String summaryValue) {
    // Bắt ngày và số item, không phân biệt hoa thường
    final regex = RegExp(r"^.*?:\s*(.*?)\s*-\s*(\d+)\s*items?$", caseSensitive: false);
    final match = regex.firstMatch(summaryValue);

    String displayDate = "";

    if (match != null) {
      final fullDate = match.group(1) ?? "";
      displayDate = fullDate.split(" ").first; // chỉ lấy phần ngày
    }

    return Container(
      width: double.infinity,
      color: Colors.grey.shade200,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      alignment: Alignment.centerLeft,
      child: Text(
        displayDate.isNotEmpty
            ? "📅 Ngày Dự Kiến: $displayDate"
            : "📅 Ngày Dự Kiến: Không xác định",
        style: TextStyle(fontWeight: FontWeight.bold, fontSize: (15 * zoom).clamp(12.0, 24.0)),
      ),
    );
  }

  @override
  DataGridRowAdapter? buildRow(DataGridRow row) {
    final status = getCellValue<String>(row, "delivered", "");

    Color rowColor = Colors.transparent;
    if (status == "pending") {
      rowColor = Colors.orange.withValues(alpha: 0.3);
    } else if (status == "planned") {
      rowColor = Colors.green.withValues(alpha: 0.3);
    } else {
      rowColor = Colors.transparent;
    }

    String getStatusVi(String status) {
      switch (status) {
        case "none":
          return "";
        case "pending":
          return "Đã Đăng Ký";
        case "planned":
          return "Đã Xếp Xe";
        default:
          return status;
      }
    }

    return DataGridRowAdapter(
      color: rowColor,
      cells:
          row.getCells().map<Widget>((dataCell) {
            final value = dataCell.value;

            String displayValue = "";
            Alignment alignment;

            if (value is num) {
              alignment = Alignment.centerRight;

              final numVal = value.toDouble();
              displayValue = numVal == 0 ? "-" : OrderModel.formatCurrency(numVal);
            } else {
              alignment = Alignment.centerLeft;
              displayValue = value?.toString() ?? "";

              if (dataCell.columnName == "delivered") {
                displayValue = getStatusVi(displayValue);
              }
            }

            return formatDataTable(label: displayValue, alignment: alignment, zoom: zoom);
          }).toList(),
    );
  }
}

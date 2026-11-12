import "package:dongtam/data/models/order/order_model.dart";
import "package:dongtam/data/models/warehouse/inventory/inventory_wip_sheet_model.dart";
import "package:dongtam/utils/helper/style_table.dart";
import "package:flutter/material.dart";
import "package:intl/intl.dart";
import "package:syncfusion_flutter_datagrid/datagrid.dart";

class InventoryWipDataSource extends DataGridSource {
  List<InventoryWipSheetModel> wipSheets = [];
  List<int>? selectedWipSheetIds;
  int currentPage;
  int pageSize;
  double zoom;

  late List<DataGridRow> _dataGridRows;
  final dateFormatter = DateFormat("dd/MM/yyyy HH:mm");

  InventoryWipDataSource({
    required this.wipSheets,
    this.selectedWipSheetIds,
    required this.currentPage,
    required this.pageSize,
    this.zoom = 1.0,
  }) {
    buildDataGridRows();
  }

  @override
  List<DataGridRow> get rows => _dataGridRows;

  List<DataGridCell> buildWipCells(InventoryWipSheetModel item, int index) {
    final order = item.order;
    final paper = item.planningPaper;

    DataGridCell<num> buildNumericCell(String columnName, num value) {
      return DataGridCell<num>(columnName: columnName, value: value);
    }

    return [
      DataGridCell<int>(columnName: "index", value: index + 1),
      DataGridCell<String>(columnName: "orderId", value: item.orderId),
      DataGridCell<String>(columnName: "customerName", value: order?.customer?.customerName ?? ""),
      DataGridCell<String>(columnName: "productName", value: order?.product?.productName ?? ""),
      DataGridCell<String>(columnName: "structure", value: item.structure),
      DataGridCell<String>(columnName: "flute", value: (order?.flute != null && order?.flute != "0") ? order!.flute! : "-"),

      buildNumericCell("size", paper?.sizePaperPLaning ?? 0),
      buildNumericCell("length", paper?.lengthPaperPlanning ?? 0),

      DataGridCell<int>(columnName: "qtyProduced", value: item.qtyProduced),
      DataGridCell<int>(columnName: "qtyRemaining", value: item.qtyRemaining),

      DataGridCell<String>(columnName: "dvt", value: order?.dvt ?? ""),
      DataGridCell<String>(
        columnName: "unitPrice",
        value: "${OrderModel.formatCurrency(item.unitPrice)} VNĐ",
      ),
      DataGridCell<String>(
        columnName: "totalPrice",
        value: item.totalPrice != 0 ? "${OrderModel.formatCurrency(item.totalPrice)} VNĐ" : "-",
      ),
      DataGridCell<String>(
        columnName: "inboundedAt",
        value: item.inboundedAt != null ? dateFormatter.format(item.inboundedAt!.toLocal()) : "-",
      ),
      DataGridCell<bool>(columnName: "hasBox", value: paper?.hasBox ?? false),
      DataGridCell<String>(columnName: "status", value: item.statusLabel),

      // Hidden ID
      DataGridCell<int>(columnName: "wipSheetId", value: item.wipSheetId),
    ];
  }

  void buildDataGridRows() {
    final int offset = (currentPage - 1) * pageSize;

    _dataGridRows = wipSheets.asMap().entries.map<DataGridRow>((entry) {
      int globalIndex = offset + entry.key;
      final cells = buildWipCells(entry.value, globalIndex);
      return DataGridRow(cells: cells);
    }).toList();

    notifyListeners();
  }

  @override
  DataGridRowAdapter? buildRow(DataGridRow row) {
    return DataGridRowAdapter(
      cells: row.getCells().map<Widget>((dataCell) {
        final value = dataCell.value;
        String displayValue = "";
        Alignment alignment;

        if (value is num) {
          alignment = Alignment.centerRight;
          final numVal = value.toDouble();
          displayValue = numVal == 0 ? "-" : OrderModel.formatCurrency(numVal);
        } else if (dataCell.columnName == "hasBox") {
          alignment = Alignment.center;
          displayValue = (value == true) ? "✅" : "";
        } else if (["status", "flute", "index"].contains(dataCell.columnName)) {
          alignment = Alignment.center;
          displayValue = value?.toString() ?? "";
        } else if (["unitPrice", "totalPrice"].contains(dataCell.columnName)) {
          alignment = Alignment.centerRight;
          displayValue = value?.toString() ?? "";
        } else {
          alignment = Alignment.centerLeft;
          displayValue = value?.toString() ?? "";
        }

        return formatDataTable(
          label: displayValue,
          alignment: alignment,
          zoom: zoom,
        );
      }).toList(),
    );
  }
}

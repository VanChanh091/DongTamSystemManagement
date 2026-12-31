import "package:dongtam/data/models/scrap/scrap_pallet_model.dart";
import "package:dongtam/data/models/scrap/scrap_report_model.dart";
import "package:dongtam/utils/helper/build_color_row.dart";
import "package:dongtam/utils/helper/style_table.dart";
import "package:flutter/material.dart";
import "package:intl/intl.dart";
import "package:syncfusion_flutter_datagrid/datagrid.dart";

class ScrapPalletDataSource extends DataGridSource {
  double zoom = 1.0;
  List<ScrapPalletReportModel> scrapPallets = [];
  int? selectedPalletScrapId;
  int currentPage;
  int pageSize;

  late List<DataGridRow> _rows;
  final _dateFmt = DateFormat("dd/MM/yyyy");
  final _dateTimeFmt = DateFormat("dd/MM/yyyy HH:mm");
  final _numFmt = NumberFormat("#,##0.##");

  ScrapPalletDataSource({
    required this.scrapPallets,
    this.selectedPalletScrapId,
    required this.currentPage,
    required this.pageSize,
    this.zoom = 1.0,
  }) {
    _buildRows();
  }

  @override
  List<DataGridRow> get rows => _rows;

  void _buildRows() {
    final int offset = (currentPage - 1) * pageSize;

    _rows =
        scrapPallets.asMap().entries.map((entry) {
          final item = entry.value;
          final globalIndex = offset + entry.key + 1;
          final dayDate = item.dayCompletedDate;

          return DataGridRow(
            cells: [
              DataGridCell<int>(columnName: "index", value: globalIndex),
              DataGridCell<String>(columnName: "status", value: item.status),
              DataGridCell<String>(
                columnName: "dayCompleted",
                value: dayDate != null ? _dateFmt.format(dayDate) : item.dayCompleted,
              ),
              DataGridCell<double>(columnName: "qtyPalletScrap", value: item.qtyPalletScrap),
              DataGridCell<String>(columnName: "reportedBy", value: item.reportedBy),
              DataGridCell<String>(
                columnName: "reportedAt",
                value:
                    item.reportedAt != null ? _dateTimeFmt.format(item.reportedAt!.toLocal()) : "-",
              ),
              DataGridCell<String>(columnName: "allocatedBy", value: item.allocatedBy ?? "-"),
              DataGridCell<String>(columnName: "note", value: item.note ?? ""),
              DataGridCell<String>(columnName: "rejectReason", value: item.rejectReason ?? ""),
              DataGridCell<int>(columnName: "palletScrapId", value: item.palletScrapId),
            ],
          );
        }).toList();
  }

  @override
  DataGridRowAdapter? buildRow(DataGridRow row) {
    final palletScrapId = getCellValue<int>(row, "palletScrapId", 0);
    final isSelected = selectedPalletScrapId != null && selectedPalletScrapId == palletScrapId;
    final statusCell = getCellValue<String>(row, "status", "");

    Color backgroundColor = Colors.transparent;
    if (isSelected) {
      backgroundColor = Colors.blue.withValues(alpha: 0.3);
    } else if (statusCell == ScrapReportModel.statusRejected) {
      backgroundColor = Colors.red.withValues(alpha: 0.3);
    }

    return DataGridRowAdapter(
      color: backgroundColor,
      cells:
          row.getCells().map<Widget>((dataCell) {
            final colName = dataCell.columnName;
            final value = dataCell.value;

            Alignment alignment = Alignment.centerLeft;
            String displayValue = value?.toString() ?? "";

            if (colName == "index") {
              alignment = Alignment.center;
            } else if (colName == "qtyPalletScrap" && value is num) {
              alignment = Alignment.centerRight;
              displayValue = _numFmt.format(value);
            } else if (colName == "status") {
              displayValue = ScrapReportModel.statusLabel(displayValue);
            }

            return formatDataTable(label: displayValue, alignment: alignment, zoom: zoom);
          }).toList(),
    );
  }
}

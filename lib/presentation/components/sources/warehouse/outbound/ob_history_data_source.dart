import "package:dongtam/data/models/order/order_model.dart";
import "package:dongtam/data/models/warehouse/outbound/outbound_history_model.dart";
import "package:dongtam/utils/helper/style_table.dart";
import "package:dongtam/utils/logger/app_logger.dart";
import "package:flutter/material.dart";
import "package:intl/intl.dart";
import "package:material_symbols_icons/symbols.dart";
import "package:syncfusion_flutter_datagrid/datagrid.dart";

class ObHistoryDataSource extends DataGridSource {
  List<OutboundHistoryModel> outbounds = [];
  int? selectedOutboundId;
  Map<String, dynamic> totalPriceByDate = {};
  double zoom;

  int currentPage;
  int pageSize;
  final bool showAllocationHistory;
  final void Function(OutboundHistoryModel outbound)? onOpenAllocationHistory;

  late List<DataGridRow> dbPaperDataGridRows;
  final formatter = DateFormat("dd/MM/yyyy");

  ObHistoryDataSource({
    required this.outbounds,
    this.selectedOutboundId,
    required this.totalPriceByDate,
    required this.currentPage,
    required this.pageSize,
    this.showAllocationHistory = false,
    this.onOpenAllocationHistory,
    this.zoom = 1.0,
  }) {
    buildDataGridRows();
    addColumnGroup(ColumnGroup(name: "dateOutbound", sortGroupRows: false));
  }

  @override
  List<DataGridRow> get rows => dbPaperDataGridRows;

  List<DataGridCell> buildDbPaperCells(OutboundHistoryModel outbound, int index) {
    DataGridCell<num> buildDimensionCell(String columnName, num? value) {
      return DataGridCell<num>(
        columnName: columnName,
        value: (value != null && value > 0) ? value : 0,
      );
    }

    final detail =
        outbound.detail != null && outbound.detail!.isNotEmpty ? outbound.detail!.first : null;

    final customer = detail?.order?.customer;

    return [
      DataGridCell<int>(columnName: "index", value: index + 1),
      DataGridCell<String>(columnName: "outboundSlipCode", value: outbound.outboundSlipCode),

      DataGridCell<String>(columnName: "customerId", value: outbound.customerId),
      DataGridCell<String>(columnName: "customerName", value: customer?.customerName ?? ""),
      DataGridCell<String>(columnName: "companyName", value: customer?.companyName ?? ""),
      DataGridCell<int>(columnName: "totalOutboundQty", value: outbound.totalOutboundQty),
      DataGridCell<String>(
        columnName: "dueDate",
        value: outbound.dueDate != null ? formatter.format(outbound.dueDate!) : "",
      ),

      //money
      buildDimensionCell("totalPriceOrder", outbound.totalPriceOrder),
      buildDimensionCell("totalPriceVAT", outbound.totalPriceVAT),
      buildDimensionCell("totalPricePayment", outbound.totalPricePayment),
      buildDimensionCell("paidAmount", outbound.paidAmount),
      buildDimensionCell("remainingAmount", outbound.remainingAmount),

      DataGridCell<String>(columnName: "status", value: outbound.status),
      DataGridCell<String>(columnName: "outboundBy", value: outbound.outboundBy),
      if (showAllocationHistory)
        DataGridCell<OutboundHistoryModel>(columnName: "allocationHistory", value: outbound),

      //hidden
      DataGridCell<int>(columnName: "outboundId", value: outbound.outboundId),
      DataGridCell<String>(
        columnName: "dateOutbound",
        value: formatter.format(outbound.dateOutbound),
      ),
    ];
  }

  void buildDataGridRows() {
    final int offset = (currentPage - 1) * pageSize;

    dbPaperDataGridRows =
        outbounds.asMap().entries.map<DataGridRow>((entry) {
          int globalIndex = offset + entry.key;
          final cells = buildDbPaperCells(entry.value, globalIndex);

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
    String itemCount = "";
    num totalAmount = 0;

    if (match != null) {
      final fullDate = match.group(1) ?? "";
      displayDate = fullDate.split(" ").first; // chỉ lấy phần ngày
      final count = match.group(2) ?? "0";
      itemCount = "$count Phiếu";
    }

    try {
      if (displayDate.isNotEmpty) {
        // Ép formatter dùng đúng định dạng dd/MM/yyyy của UI cho chắc chắn
        final parsedDate = DateFormat("dd/MM/yyyy").parse(displayDate.trim());
        final lookupKey = DateFormat("yyyy-MM-dd").format(parsedDate);

        totalAmount = (totalPriceByDate[lookupKey] as num?) ?? 0;
      }
    } catch (e) {
      AppLogger.e("Lỗi khi parse ngày hoặc truy xuất tổng tiền: $e");
      totalAmount = 0;
    }

    final formattedTotal = totalAmount > 0 ? OrderModel.formatCurrency(totalAmount) : "0";

    return Container(
      width: double.infinity,
      color: Colors.grey.shade200,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      alignment: Alignment.centerLeft,
      child: Text(
        displayDate.isNotEmpty
            ? "📅 Ngày xuất kho: $displayDate – $itemCount – Tổng Tiền: $formattedTotal VNĐ"
            : "📅 Ngày xuất kho: Không xác định",
        style: TextStyle(fontWeight: FontWeight.bold, fontSize: (15 * zoom).clamp(12.0, 24.0)),
      ),
    );
  }

  @override
  DataGridRowAdapter? buildRow(DataGridRow row) {
    final outboundId = row.getCells().firstWhere((cell) => cell.columnName == "outboundId").value;

    Color backgroundColor;
    if (selectedOutboundId == outboundId) {
      backgroundColor = Colors.blue.withValues(alpha: 0.3);
    } else {
      backgroundColor = Colors.transparent;
    }

    String getStatusVi(String status) {
      switch (status) {
        case "paid":
          return "Đã Thanh Toán";
        case "unpaid":
          return "Chưa Thanh Toán";
        case "partial":
          return "Thanh Toán Một Phần";
        default:
          return status;
      }
    }

    return DataGridRowAdapter(
      color: backgroundColor,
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

              if (dataCell.columnName == "status") {
                displayValue = getStatusVi(displayValue);
              }

              if (dataCell.columnName == "allocationHistory") {
                final outbound = dataCell.value as OutboundHistoryModel?;
                return Center(
                  child: InkWell(
                    onTap: () {
                      if (outbound != null) {
                        onOpenAllocationHistory?.call(outbound);
                      }
                    },
                    borderRadius: BorderRadius.circular(6),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.blue.shade50,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: Colors.blue.shade200),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Symbols.history, size: 16, color: Colors.blue.shade700),
                          const SizedBox(width: 4),
                          Text(
                            "Chi tiết",
                            style: TextStyle(
                              color: Colors.blue.shade700,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }
            }

            return formatDataTable(label: displayValue, alignment: alignment, zoom: zoom);
          }).toList(),
    );
  }
}

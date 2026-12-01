import "package:dongtam/data/models/customer/customer_credit_request_model.dart";
import "package:dongtam/data/models/order/order_model.dart";
import "package:dongtam/utils/helper/build_color_row.dart";
import "package:dongtam/utils/helper/style_table.dart";
import "package:flutter/material.dart";
import "package:intl/intl.dart";
import "package:syncfusion_flutter_datagrid/datagrid.dart";

class CustomerCreditDataSource extends DataGridSource {
  double zoom = 1.0;
  final List<CustomerCreditRequestModel> creditRequests;
  final int? selectedRequestId;
  final int currentPage;
  final int pageSize;
  final formatter = DateFormat("dd/MM/yyyy HH:mm");

  late List<DataGridRow> _rows;

  static const Map<String, String> _paymentTypeLabels = {
    "daily": "Theo ngày",
    "weekly": "Theo tuần",
    "monthly": "Theo tháng",
    "custom_days": "Tùy chỉnh",
  };

  static const Map<int, String> _weekLabels = {
    0: "CN",
    1: "T2",
    2: "T3",
    3: "T4",
    4: "T5",
    5: "T6",
    6: "T7",
  };

  CustomerCreditDataSource({
    required this.creditRequests,
    required this.currentPage,
    required this.pageSize,
    this.selectedRequestId,
    this.zoom = 1.0,
  }) {
    buildDataGridRows();
  }

  @override
  List<DataGridRow> get rows => _rows;

  String _formatClosingDays(String paymentType, List<int> days) {
    if (paymentType == "daily" || days.isEmpty) return "-";
    if (paymentType == "weekly") {
      return days.map((d) => _weekLabels[d] ?? "$d").join(", ");
    }
    return days.join(", ");
  }

  String _formatOldConfig(CustomerCreditRequestModel r) {
    if (!r.oldHasCredit) return "KH mới (Chưa Công Nsợ)";
    final type = _paymentTypeLabels[r.oldPaymentType] ?? r.oldPaymentType;
    return "HM: ${OrderModel.formatCurrency(r.oldDebtLimit)} đ | $type | ${r.oldPaymentTermDays} ngày";
  }

  List<DataGridCell> buildCustomerCells(CustomerCreditRequestModel item, int index) {
    return [
      DataGridCell<int>(columnName: "index", value: index + 1),
      DataGridCell<String>(columnName: "customerName", value: item.customer?.customerName ?? ""),
      DataGridCell<String>(
        columnName: "createdAt",
        value: item.createdAt != null ? formatter.format(item.createdAt!) : "",
      ),

      DataGridCell<String>(columnName: "oldConfig", value: _formatOldConfig(item)),
      DataGridCell<double>(columnName: "proposedDebtLimit", value: item.proposedDebtLimit),
      DataGridCell<String>(
        columnName: "proposedPaymentType",
        value: _paymentTypeLabels[item.proposedPaymentType] ?? item.proposedPaymentType,
      ),
      DataGridCell<String>(
        columnName: "proposedClosingDays",
        value: _formatClosingDays(item.proposedPaymentType, item.proposedClosingDays),
      ),
      DataGridCell<int>(columnName: "proposedPaymentTermDays", value: item.proposedPaymentTermDays),

      DataGridCell<String>(columnName: "reason", value: item.reason),
      DataGridCell<String>(columnName: "rejectReason", value: item.rejectReason ?? ""),
      DataGridCell<String>(columnName: "requestedBy", value: item.requestedBy),
      DataGridCell<String>(columnName: "approvedBy", value: item.approvedBy ?? ""),
      DataGridCell<String>(columnName: "status", value: item.status),

      // hidden field
      DataGridCell<int>(columnName: "requestId", value: item.requestId),
    ];
  }

  void buildDataGridRows() {
    final int offset = (currentPage - 1) * pageSize;

    _rows =
        creditRequests.asMap().entries.map<DataGridRow>((entry) {
          int globalIndex = offset + entry.key;
          return DataGridRow(cells: buildCustomerCells(entry.value, globalIndex));
        }).toList();
  }

  @override
  DataGridRowAdapter? buildRow(DataGridRow row) {
    final status = getCellValue<String>(row, "status", "");

    Color rowColor = Colors.transparent;
    if (status == "rejected") {
      rowColor = Colors.red.withValues(alpha: 0.15);
    }

    String formatStatus(String status) {
      switch (status) {
        case "pending":
          return "Chờ duyệt";
        case "pending_admin":
          return "Chờ Admin duyệt";
        case "approved":
          return "Đã duyệt";
        case "rejected":
          return "Bị từ chối";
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
            Alignment alignment = Alignment.centerLeft;

            if (value is num) {
              alignment = Alignment.centerRight;

              final numVal = value.toDouble();
              displayValue = numVal == 0 ? "-" : OrderModel.formatCurrency(numVal);

              if (dataCell.columnName == "proposedPaymentTermDays") {
                displayValue = "$value ngày";
              }
            } else {
              displayValue = value?.toString() ?? "";
              if (dataCell.columnName == "status") {
                displayValue = formatStatus(displayValue);
              }
            }

            return formatDataTable(label: displayValue, alignment: alignment, zoom: zoom);
          }).toList(),
    );
  }
}

import "package:dongtam/data/models/customer/customer_credit_request_model.dart";
import "package:dongtam/data/models/order/order_model.dart";
import "package:dongtam/utils/helper/build_color_row.dart";
import "package:dongtam/utils/helper/image/paste_multi_images.dart";
import "package:dongtam/utils/helper/style_table.dart";
import "package:flutter/material.dart";
import "package:intl/intl.dart";
import "package:syncfusion_flutter_datagrid/datagrid.dart";

class CustomerCreditDataSource extends DataGridSource {
  final BuildContext context;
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
    required this.context,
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
    if (!r.oldHasCredit) return "Khách hàng mới";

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
      DataGridCell<List<CustomerCreditImageModel>>(columnName: "images", value: item.images),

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
            if (dataCell.columnName == "images") {
              final images =
                  dataCell.value is List<CustomerCreditImageModel>
                      ? dataCell.value as List<CustomerCreditImageModel>
                      : <CustomerCreditImageModel>[];
              return Container(
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  border: Border(right: BorderSide(color: Colors.grey.shade300, width: 1)),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                child:
                    images.isNotEmpty
                        ? TextButton(
                          onPressed:
                              () => showCreditImagesGalleryDialog(
                                context: context,
                                existingImages: images,
                              ),
                          child: Text(
                            "Xem ảnh (${images.length})",
                            style: TextStyle(
                              color: Colors.blue,
                              fontSize: (13 * zoom).clamp(10.0, 20.0),
                              decoration: TextDecoration.underline,
                            ),
                          ),
                        )
                        : Text(
                          "Không có ảnh",
                          style: TextStyle(
                            color: Colors.grey.shade600,
                            fontSize: (13 * zoom).clamp(10.0, 20.0),
                          ),
                        ),
              );
            }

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

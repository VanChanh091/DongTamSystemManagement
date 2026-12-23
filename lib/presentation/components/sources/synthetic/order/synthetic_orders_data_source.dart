import "package:dongtam/data/controller/user_controller.dart";
import "package:dongtam/data/models/order/order_model.dart";
import "package:dongtam/utils/helper/build_color_row.dart";
import "package:dongtam/utils/helper/style_table.dart";
import "package:flutter/material.dart";
import "package:get/get.dart";
import "package:intl/intl.dart";
import "package:syncfusion_flutter_datagrid/datagrid.dart";

class SyntheticOrdersDataSource extends DataGridSource {
  double zoom = 1.0;
  List<OrderModel> orders = [];
  List<String> selectedOrderIds;
  int currentPage;
  int pageSize;

  late List<DataGridRow> orderDataGridRows;
  final formatter = DateFormat("dd/MM/yyyy");
  final userController = Get.find<UserController>();

  SyntheticOrdersDataSource({required this.orders,
    required this.selectedOrderIds,
    required this.currentPage,
    required this.pageSize,
    this.zoom = 1.0,
  }) {
    buildDataCell();
  }

  List<DataGridCell> buildOrderCells(OrderModel order, int index) {
    DataGridCell<num> buildCurrencyCell(String columnName, num value) {
      return DataGridCell<num>(columnName: columnName, value: value);
    }

    final inventory = order.Inventory;

    return [
      DataGridCell<int>(columnName: "index", value: index + 1),
      DataGridCell<String>(columnName: "orderId", value: order.orderId),
      DataGridCell<String>(columnName: "orderIdCus", value: order.orderIdCustomer ?? ""),
      DataGridCell<String>(
        columnName: "dayReceive",
        value: formatter.format(order.dayReceiveOrder!),
      ),
      DataGridCell<String>(
        columnName: "dateShipping",
        value:
            order.dateRequestShipping != null ? formatter.format(order.dateRequestShipping!) : "",
      ),
      DataGridCell<String>(columnName: "customerName", value: order.customer?.customerName ?? ""),
      DataGridCell<String>(columnName: "productName", value: order.product?.productName ?? ""),
      DataGridCell<bool>(columnName: "isFSC", value: order.isFSC),

      DataGridCell<String>(columnName: "flute", value: order.flute != "0" ? order.flute : "-"),
      DataGridCell<String>(columnName: "QC_box", value: order.QC_box ?? ""),
      DataGridCell<String>(columnName: "structure", value: order.formatterStructureOrder),

      buildCurrencyCell("sizeCust", order.paperSizeCustomer),
      buildCurrencyCell("lengthCust", order.lengthPaperCustomer),
      buildCurrencyCell("sizeManu", order.paperSizeManufacture),
      buildCurrencyCell("lengthManu", order.lengthPaperManufacture),

      buildCurrencyCell("quantityCustomer", order.quantityCustomer),
      buildCurrencyCell("qtyInventory", inventory?.qtyInventory ?? 0),
      buildCurrencyCell("qtyOutbound", inventory?.totalQtyOutbound ?? 0),
      buildCurrencyCell("qtyVariance", inventory?.qtyVariance ?? 0),

      DataGridCell<String>(columnName: "unit", value: order.dvt),
      buildCurrencyCell("volume", order.volume ?? 0),

      DataGridCell<String>(
        columnName: "vat",
        value: order.vat != null && order.vat != 0 ? "${order.vat}%" : "-",
      ),

      buildCurrencyCell("price", order.price),
      buildCurrencyCell("pricePaper", order.pricePaper ?? 0),
      buildCurrencyCell("totalPrice", order.totalPrice ?? 0),
      buildCurrencyCell("totalPriceVAT", order.totalPriceVAT ?? 0),

      DataGridCell<String>(columnName: "instructSpecial", value: order.instructSpecial ?? ""),
      DataGridCell(columnName: "staffOrder", value: order.user?.fullName ?? ""),

      DataGridCell<bool>(columnName: "isBox", value: order.isBox),
      DataGridCell<String>(columnName: "status", value: order.status),
    ];
  }

  @override
  List<DataGridRow> get rows => orderDataGridRows;

  void buildDataCell() {
    final int offset = (currentPage - 1) * pageSize;

    orderDataGridRows =
        orders.asMap().entries.map<DataGridRow>((entry) {
          int globalIndex = offset + entry.key;

          return DataGridRow(cells: buildOrderCells(entry.value, globalIndex));
        }).toList();

    notifyListeners();
  }

  @override
  DataGridRowAdapter buildRow(DataGridRow row) {
    final orderId = getCellValue<String>(row, "orderId", "");

    //get value cell
    final status = getCellValue<String>(row, "status", "");

    final isSelected = selectedOrderIds.contains(orderId);

    // Chọn màu nền theo status
    Color backgroundColor;
    if (isSelected) {
      backgroundColor = Colors.blue.withValues(alpha: 0.3);
    } else {
      switch (status) {
        case OrderModel.statusReject:
          backgroundColor = Colors.red.withValues(alpha: 0.4);
          break;
        case OrderModel.statusPlanning:
          backgroundColor = Colors.white;
          break;
        default:
          backgroundColor = Colors.transparent;
      }
    }

    return DataGridRowAdapter(
      color: backgroundColor,
      cells:
          row.getCells().map<Widget>((dataCell) {
            final value = dataCell.value;
            String displayValue = "";

            Alignment alignment = Alignment.centerLeft;
            if (value is num) {
              alignment = Alignment.centerRight;

              final numVal = value.toDouble();
              displayValue = numVal == 0 ? "-" : OrderModel.formatCurrency(numVal);
            } else if (["isBox", "isFSC"].contains(dataCell.columnName)) {
              alignment = Alignment.center;
              displayValue = (value == true) ? "✅" : "";
            } else {
              alignment = Alignment.centerLeft;
              displayValue = value?.toString() ?? "";
              if (dataCell.columnName == "status") {
                displayValue = OrderModel.statusLabel(displayValue, forSynthetic: true);
              }
            }

            return formatDataTable(label: displayValue, alignment: alignment, zoom: zoom);
          }).toList(),
    );
  }
}

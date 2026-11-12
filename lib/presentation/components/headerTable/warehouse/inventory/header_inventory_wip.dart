import 'package:dongtam/data/controller/theme_controller.dart';
import 'package:dongtam/utils/helper/style_table.dart';
import 'package:flutter/material.dart';
import 'package:syncfusion_flutter_datagrid/datagrid.dart';

final List<Map<String, dynamic>> _inventoryWipColumns = [
  {"key": "index", "title": "STT"},
  {"key": "orderId", "title": "Mã Đơn Hàng"},
  {"key": "customerName", "title": "Khách Hàng"},
  {"key": "productName", "title": "Tên Sản Phẩm"},
  {"key": "structure", "title": "Kết Cấu"},
  {"key": "flute", "title": "Sóng"},
  {"key": "size", "title": "Khổ (SX)"},
  {"key": "length", "title": "Dài (SX)"},
  {"key": "qtyProduced", "title": "SL Sản Xuất"},
  {"key": "qtyRemaining", "title": "SL Còn Lại"},
  {"key": "dvt", "title": "ĐVT"},
  {"key": "unitPrice", "title": "Đơn Giá"},
  {"key": "totalPrice", "title": "Giá Trị Tồn"},
  {"key": "inboundedAt", "title": "Ngày Nhập Kho"},
  {"key": "hasBox", "title": "Làm Thùng?"},
  {"key": "status", "title": "Trạng Thái"},

  // Hidden
  {"key": "wipSheetId", "title": "", "visible": false},
];

List<GridColumn> buildInventoryWipColumn({
  required ThemeController themeController,
  required ValueNotifier<double> zoomNotifier,
}) => buildGridColumns(
  headerConfig: _inventoryWipColumns,
  themeController: themeController,
  zoomNotifier: zoomNotifier,
);

List<StackedHeaderRow> buildInventoryWipSHR({
  required ThemeController themeController,
  required double zoom,
}) {
  return [
    StackedHeaderRow(
      cells: [
        buildStackedHeaderCell(
          columnNames: ["size", "length"],
          label: "Quy Cách (SX)",
          themeController: themeController,
          zoom: zoom,
        ),
        buildStackedHeaderCell(
          columnNames: ["qtyProduced", "qtyRemaining"],
          label: "Số Lượng",
          themeController: themeController,
          zoom: zoom,
        ),
      ],
    ),
  ];
}

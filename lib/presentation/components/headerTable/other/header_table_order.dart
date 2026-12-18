import "package:dongtam/data/controller/theme_controller.dart";
import "package:dongtam/data/controller/user_controller.dart";
import "package:dongtam/utils/helper/style_table.dart";
import "package:flutter/material.dart";
import "package:syncfusion_flutter_datagrid/datagrid.dart";

final List<Map<String, dynamic>> _headerOrder = [
  // Order
  {"key": "index", "title": "STT"},
  {"key": "orderId", "title": "Mã Đơn Hàng"},

  {"key": "dateShipping", "title": "Ngày Dự Kiến"},

  {"key": "customerName", "title": "Tên Khách Hàng"},
  {"key": "typeProduct", "title": "Loại SP"},
  {"key": "productName", "title": "Tên SP"},

  {"key": "flute", "title": "Sóng"},
  {"key": "QC_box", "title": "QC Thùng"},
  {"key": "structure", "title": "Kết Cấu Đặt Hàng"},
  {"key": "isFSC", "title": "Đơn FSC"},
  {"key": "CTPaper", "title": "Chống Thấm"},
  {"key": "canLan", "title": "Cấn Lằn"},
  {"key": "daoXaOrd", "title": "Dao Xả"},

  {"key": "sizeCus", "title": "Khổ TT"},
  {"key": "lengthCus", "title": "Dài TT"},
  {"key": "sizeManu", "title": "Khổ (SX)"},
  {"key": "lengthManu", "title": "Dài (SX)"},

  {"key": "quantityCustomer", "title": "Số Lượng (KH)"},
  {"key": "qtyManufacture", "title": "Số Lượng (SX)"},

  {"key": "volume", "title": "Thể tích (m³)"},
  {"key": "child", "title": "Số con"},
  {"key": "dvt", "title": "ĐVT"},

  {"key": "acreage", "title": "Diện Tích"},
  {"key": "vat", "title": "VAT"},

  {"key": "price", "title": "Giá m²/pcs"},
  {"key": "pricePaper", "title": "Đơn Giá"},
  {"key": "discounts", "title": "Chiết Khấu"},
  {"key": "profitOrd", "title": "Lợi Nhuận"},
  {"key": "totalPrice", "title": "Tổng Tiền"},

  {"key": "instructSpecial", "title": "HD Đặc Biệt"},

  // Box
  {"key": "inMatTruoc", "title": "In Mặt Trước"},
  {"key": "inMatSau", "title": "In Mặt Sau"},

  {"key": "chongTham", "title": "Chống Thấm"},
  {"key": "canLanBox", "title": "Cấn Lằn"},
  {"key": "canMang", "title": "Cán Màng"},
  {"key": "xa", "title": "Xả"},
  {"key": "catKhe", "title": "Cắt Khe"},
  {"key": "be", "title": "Bế"},
  {"key": "dan_1_Manh", "title": "Dán 1 Mảnh"},
  {"key": "dan_2_Manh", "title": "Dán 2 Mảnh"},
  {"key": "dongGhimMotManh", "title": "Đóng Ghim 1 Mảnh"},
  {"key": "dongGhimHaiManh", "title": "Đóng Ghim 2 Mảnh"},
  {"key": "maKhuon", "title": "Mã Khuôn"},
  {"key": "dongGoi", "title": "Đóng Gói"},

  {"key": "orderIdCustomer", "title": "PO Khách"},

  // Role-based
  {
    "key": "staffOrder",
    "title": "Nhân Viên",
    "showIfRole": ["admin", "auditor", "manager"],
  },

  // Status
  {"key": "status", "title": "Trạng thái"},
  {"key": "rejectReason", "title": "Lý do"},
  {"key": "note", "title": "Ghi chú"},
  {"key": "orderImage", "title": "Hình ảnh"},
];

List<GridColumn> buildOrderColumns({
  required ThemeController themeController,
  required ValueNotifier<double> zoomNotifier,
  required UserController userController,
}) => buildGridColumns(
  headerConfig: [
    for (var item in _headerOrder)
      if (!item.containsKey("showIfRole") ||
          userController.hasAnyRole(roles: item["showIfRole"] as List<String>))
        item,
  ],
  themeController: themeController,
  zoomNotifier: zoomNotifier,
);

List<StackedHeaderRow> buildOrderStackedHeaderRows({
  required ThemeController themeController,
  required double zoom,
}) {
  return [
    StackedHeaderRow(
      cells: [
        buildStackedHeaderCell(
          columnNames: ["sizeCus", "lengthCus", "sizeManu", "lengthManu"],
          label: "Quy Cách Giấy (cm)",
          themeController: themeController,
          zoom: zoom,
        ),
        buildStackedHeaderCell(
          columnNames: ["price", "pricePaper", "discounts", "profitOrd", "totalPrice"],
          label: "Khoản Phí (VNĐ)",
          themeController: themeController,
          zoom: zoom,
        ),
        buildStackedHeaderCell(
          columnNames: [
            "inMatTruoc",
            "inMatSau",
            "canMang",
            "canLanBox",
            "xa",
            "catKhe",
            "be",
            "dan_1_Manh",
            "dan_2_Manh",
            "dongGhimMotManh",
            "dongGhimHaiManh",
            "chongTham",
            "dongGoi",
            "maKhuon",
          ],
          label: "Công Đoạn 2",
          themeController: themeController,
          zoom: zoom,
        ),
      ],
    ),
  ];
}

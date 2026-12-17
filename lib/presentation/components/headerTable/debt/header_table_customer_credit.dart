import "package:dongtam/data/controller/theme_controller.dart";
import "package:dongtam/utils/helper/style_table.dart";
import "package:flutter/material.dart";
import "package:syncfusion_flutter_datagrid/datagrid.dart";

List<GridColumn> buildCustomerCreditColumn({
  required ThemeController themeController,
  required ValueNotifier<double> zoomNotifier,
}) {
  final List<Map<String, dynamic>> headers = [
    {"key": "index", "title": "STT"},
    {"key": "customerName", "title": "Khách Hàng"},
    {"key": "createdAt", "title": "Ngày Gửi"},
    {"key": "oldConfig", "title": "Cấu Hình Cũ"},
    {"key": "proposedDebtLimit", "title": "Hạn Mức Đề Xuất"},
    {"key": "proposedPaymentType", "title": "Kiểu Thanh Toán"},
    {"key": "proposedClosingDays", "title": "Ngày Chốt"},
    {"key": "proposedPaymentTermDays", "title": "Số Ngày Công Nợ"},
    {"key": "reason", "title": "Đề Xuất"},
    {"key": "rejectReason", "title": "Từ Chối"},
    {"key": "requestedBy", "title": "Người Gửi"},
    {"key": "approvedBy", "title": "Người Duyệt"},
    {"key": "status", "title": "Trạng Thái"},
    {"key": "images", "title": "Hình Ảnh"},

    // hidden field
    {"key": "requestId", "title": "", "visible": false},
  ];

  return buildGridColumns(
    headerConfig: headers,
    themeController: themeController,
    zoomNotifier: zoomNotifier,
  );
}

List<StackedHeaderRow> buildCustomerCreditSHR({
  required ThemeController themeController,
  double zoom = 1.0,
}) {
  return [
    StackedHeaderRow(
      cells: [
        buildStackedHeaderCell(
          columnNames: [
            "proposedDebtLimit",
            "proposedPaymentType",
            "proposedClosingDays",
            "proposedPaymentTermDays",
          ],
          label: "Cấu Hình Đề Xuất",
          themeController: themeController,
          zoom: zoom,
        ),

        buildStackedHeaderCell(
          columnNames: ["reason", "rejectReason"],
          label: "Lý Do",
          themeController: themeController,
          zoom: zoom,
        ),
      ],
    ),
  ];
}

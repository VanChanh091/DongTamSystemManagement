import "package:dongtam/data/controller/theme_controller.dart";
import "package:dongtam/utils/helper/style_table.dart";
import "package:flutter/material.dart";
import "package:syncfusion_flutter_datagrid/datagrid.dart";

const List<Map<String, dynamic>> _headerScrapPallet = [
  {"key": "index", "title": "STT"},
  {"key": "status", "title": "Trạng Thái"},
  {"key": "dayCompleted", "title": "Ngày Sản Xuất"},
  {"key": "qtyPalletScrap", "title": "Tổng Kg Pallet"},
  {"key": "reportedBy", "title": "Người Lập"},
  {"key": "reportedAt", "title": "Ngày Lập"},
  {"key": "allocatedBy", "title": "Người Phân Bổ"},
  {"key": "note", "title": "Ghi Chú"},
  {"key": "rejectReason", "title": "Lý Do Từ Chối"},

  // hidden field
  {"key": "palletScrapId", "title": "", "visible": false},
];

List<GridColumn> buildScrapPalletColumns({
  required ThemeController themeController,
  required ValueNotifier<double> zoomNotifier,
}) => buildGridColumns(
  headerConfig: _headerScrapPallet,
  themeController: themeController,
  zoomNotifier: zoomNotifier,
);

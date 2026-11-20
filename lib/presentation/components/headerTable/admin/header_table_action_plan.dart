import "package:dongtam/data/controller/theme_controller.dart";
import "package:dongtam/utils/helper/style_table.dart";
import "package:get/get.dart";
import "package:syncfusion_flutter_datagrid/datagrid.dart";

// Cấu hình các cột của bảng Kế hoạch hành động
List<GridColumn> buildActionPlanColumns({
  required ThemeController themeController,
  required double zoom,
  Map<String, double>? columnWidths,
}) {
  final fontSize = (15.0 * zoom).clamp(12.0, 22.0);
  final specs = [
    ("label", "Chỉ tiêu", 170.0, 130.0),
    ("sum", "Σ (Cả năm)", 135.0, 110.0),
    for (int m = 1; m <= 12; m++) ("m$m", "T$m", double.nan, 80.0),
  ];

  return specs.map((col) {
    final (key, title, defaultW, minW) = col;
    return GridColumn(
      columnName: key,
      width: columnWidths?[key] ?? defaultW,
      minimumWidth: minW,
      label: Obx(
        () => formatColumn(label: title, themeController: themeController, fontSize: fontSize),
      ),
    );
  }).toList();
}

// Stacked Header Row gom 12 tháng vào nhóm Năm để quản lý chung
List<StackedHeaderRow> buildActionPlanSHR({
  required ThemeController themeController,
  required int selectedYear,
  double zoom = 1.0,
}) {
  return [
    StackedHeaderRow(
      cells: [
        buildStackedHeaderCell(
          columnNames: [for (int m = 1; m <= 12; m++) "m$m"],
          label: "Năm $selectedYear",
          themeController: themeController,
          zoom: zoom,
        ),
      ],
    ),
  ];
}

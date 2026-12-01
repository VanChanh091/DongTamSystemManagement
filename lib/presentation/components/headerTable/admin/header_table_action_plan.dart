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
    ("label", "Chỉ tiêu", (185.0 * zoom).clamp(150.0, 260.0), (165.0 * zoom).clamp(140.0, 220.0)),
    ("sum", "Σ (Cả năm)", (140.0 * zoom).clamp(115.0, 200.0), (130.0 * zoom).clamp(110.0, 180.0)),
    for (int m = 1; m <= 12; m++)
      ("m$m", "T$m", double.nan, (108.0 * zoom).clamp(90.0, 160.0)),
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

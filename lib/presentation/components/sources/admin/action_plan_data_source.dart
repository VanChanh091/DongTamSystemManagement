import "package:dongtam/data/models/admin/action_plan_model.dart";
import "package:dongtam/data/models/order/order_model.dart";
import "package:dongtam/presentation/screens/main/admin/admin_action_plan.dart";
import "package:dongtam/utils/helper/style_table.dart";
import "package:flutter/material.dart";
import "package:syncfusion_flutter_datagrid/datagrid.dart";

enum ActionPlanCellFormat { number, currency, percent }

class ActionPlanRowConfig {
  final String label;
  final MetricSeries series;
  final ActionPlanCellFormat format;
  final bool isHighlight;
  final bool isSigned;
  final bool lowerIsBetter;
  final MetricSeries? targetSeries;
  final String suffix;

  const ActionPlanRowConfig({
    required this.label,
    required this.series,
    this.format = ActionPlanCellFormat.number,
    this.isHighlight = false,
    this.isSigned = false,
    this.lowerIsBetter = false,
    this.targetSeries,
    this.suffix = "",
  });

  factory ActionPlanRowConfig.currency(String label, MetricSeries? s, {bool highlight = false}) =>
      ActionPlanRowConfig(
        label: label,
        series: s ?? const MetricSeries(),
        format: ActionPlanCellFormat.currency,
        isHighlight: highlight,
      );

  factory ActionPlanRowConfig.percent(
    String label,
    MetricSeries? s, {
    bool highlight = false,
    bool signed = false,
    bool lowerIsBetter = false,
    MetricSeries? targetSeries,
  }) => ActionPlanRowConfig(
    label: label,
    series: s ?? const MetricSeries(),
    format: ActionPlanCellFormat.percent,
    isHighlight: highlight,
    isSigned: signed,
    lowerIsBetter: lowerIsBetter,
    targetSeries: targetSeries,
  );

  factory ActionPlanRowConfig.number(
    String label,
    MetricSeries? s, {
    String suffix = "",
    bool highlight = false,
  }) => ActionPlanRowConfig(
    label: label,
    series: s ?? const MetricSeries(),
    suffix: suffix,
    isHighlight: highlight,
  );
}

class ActionPlanDataGridSource extends DataGridSource {
  final List<ActionPlanRowConfig> rowConfigs;
  double zoom;
  late final List<DataGridRow> _rows;

  ActionPlanDataGridSource({required this.rowConfigs, this.zoom = 1.0}) {
    _rows =
        rowConfigs.map((r) {
          return DataGridRow(
            cells: [
              DataGridCell<String>(columnName: "label", value: r.label),
              DataGridCell<num?>(columnName: "sum", value: r.series.sum),
              for (int i = 0; i < 12; i++)
                DataGridCell<num?>(columnName: "m${i + 1}", value: r.series.monthAt(i)),
            ],
          );
        }).toList();
  }

  void updateZoom(double newZoom) {
    if (zoom == newZoom) return;
    zoom = newZoom;
    notifyListeners();
  }

  @override
  List<DataGridRow> get rows => _rows;

  @override
  DataGridRowAdapter buildRow(DataGridRow row) {
    final config = rowConfigs[_rows.indexOf(row)];

    return DataGridRowAdapter(
      color: config.isHighlight ? Colors.blue.withValues(alpha: 0.04) : Colors.white,
      cells:
          row.getCells().map((cell) {
            if (cell.columnName == "label") {
              return formatDataTable(
                label: cell.value?.toString() ?? "",
                alignment: Alignment.centerLeft,
                textStyle: TextStyle(
                  fontWeight: config.isHighlight ? FontWeight.bold : FontWeight.w600,
                  fontSize: 13,
                  color: config.isHighlight ? Colors.blue.shade900 : Colors.black87,
                ),
                zoom: zoom,
              );
            }

            final isSum = cell.columnName == "sum";
            final val = cell.value as num?;
            final num? targetVal =
                isSum
                    ? config.targetSeries?.sum
                    : config.targetSeries?.monthAt(
                      (int.tryParse(cell.columnName.replaceFirst("m", "")) ?? 0) - 1,
                    );

            return Container(
              alignment: val == null ? Alignment.center : Alignment.centerRight,
              padding: EdgeInsets.symmetric(horizontal: (8.0 * zoom).clamp(3.0, 12.0)),
              decoration: BoxDecoration(
                color: isSum ? const Color(0xFFF8FAFC) : Colors.transparent,
                border: Border(right: BorderSide(color: Colors.grey.shade300, width: 1)),
              ),
              child: _buildCellContent(val, config, isSum, targetVal: targetVal),
            );
          }).toList(),
    );
  }

  Widget _buildCellContent(num? val, ActionPlanRowConfig config, bool isSum, {num? targetVal}) {
    if (val == null) {
      return Text(
        "-",
        style: TextStyle(
          color: Colors.grey.shade600,
          fontWeight: FontWeight.w600,
          fontSize: (13.0 * zoom).clamp(10.0, 18.0),
        ),
      );
    }

    if (config.isHighlight && config.format == ActionPlanCellFormat.percent) {
      return RateBadge(
        rate: val.toDouble(),
        target: targetVal?.toDouble(),
        lowerIsBetter: config.lowerIsBetter,
        fontSize: (12.0 * zoom).clamp(9.0, 16.0),
        padding: EdgeInsets.symmetric(
          horizontal: (8.0 * zoom).clamp(4.0, 12.0),
          vertical: (3.0 * zoom).clamp(1.0, 5.0),
        ),
      );
    }

    final sign = (config.isSigned && val > 0) ? "+" : "";
    final text = switch (config.format) {
      ActionPlanCellFormat.currency => OrderModel.formatCurrency(val),
      ActionPlanCellFormat.percent => "$sign${val.toStringAsFixed(1)}%",
      ActionPlanCellFormat.number => "$val${config.suffix}",
    };

    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerRight,
      child: Text(
        text,
        style: TextStyle(
          fontWeight: isSum ? FontWeight.bold : FontWeight.w600,
          fontSize: (13.0 * zoom).clamp(10.0, 18.0),
          color: isSum ? Colors.black : Colors.black87,
        ),
      ),
    );
  }
}

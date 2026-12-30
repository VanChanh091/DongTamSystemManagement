import 'package:dongtam/data/models/synthetic/production/production_stage1_report_model.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:syncfusion_flutter_charts/charts.dart';

enum ProductionMetricType {
  totalPaperTon,
  totalLength,
  totalScrapKg,
  palletScrapKg,
  scrapRate,
  averageSpeed,
  totalRevenue,
  fulfillmentRate,
  timeAdherenceRate,
  totalQcErrors,
  qcErrorPerTon,
}

class AppNumberFormatters {
  static final currency = NumberFormat("#,##0", "vi_VN");
  static final decimal = NumberFormat("#,##0.00", "vi_VN");
  static final compact = NumberFormat.compact(locale: "vi_VN");
  static final percent = NumberFormat("#,##0.##'%'");
}

class MetricOption {
  final ProductionMetricType type;
  final String label;
  final String unit;
  final bool isPercentage;
  final bool isCurrency;
  final bool onlyMachine;

  const MetricOption({
    required this.type,
    required this.label,
    required this.unit,
    this.isPercentage = false,
    this.isCurrency = false,
    this.onlyMachine = false,
  });
}

class ProductionChartHelper {
  static const Color primaryBlue = Color(0xFF2563EB);

  static const List<Color> seriesColors = [
    Color(0xFFF97316), // Cam
    Color(0xFF2563EB), // Xanh dương
    Color(0xFF10B981), // Xanh lá
    Color(0xFF8B5CF6), // Tím
    Color(0xFFEF4444), // Đỏ
    Color(0xFF06B6D4), // Cyan
    Color(0xFF14B8A6), // Xanh ngọc
    Color(0xFFEC4899), // Hồng
    Color(0xFF6366F1), // Chàm
    Color(0xFFF59E0B), // Vàng hổ phách
    Color(0xFF84CC16), // Xanh cốm
    Color(0xFFA16207), // Nâu vàng
  ];

  static const List<MetricOption> metricOptions = [
    MetricOption(type: ProductionMetricType.totalPaperTon, label: "Số Tấn Giấy SD", unit: "Tấn"),
    MetricOption(type: ProductionMetricType.totalLength, label: "Số Mét Chạy", unit: "Mét"),
    MetricOption(type: ProductionMetricType.totalScrapKg, label: "Số Kg Phế", unit: "Kg"),
    MetricOption(
      type: ProductionMetricType.palletScrapKg,
      label: "Số Kg Phế Pallet",
      unit: "Kg",
      onlyMachine: true,
    ),
    MetricOption(
      type: ProductionMetricType.scrapRate,
      label: "% Phế Liệu",
      unit: "%",
      isPercentage: true,
    ),
    MetricOption(type: ProductionMetricType.averageSpeed, label: "Tốc Độ Máy", unit: "m/phút"),
    MetricOption(
      type: ProductionMetricType.totalRevenue,
      label: "Tổng Doanh Số",
      unit: "VNĐ",
      isCurrency: true,
    ),
    MetricOption(
      type: ProductionMetricType.fulfillmentRate,
      label: "% Đạt KH",
      unit: "%",
      isPercentage: true,
      onlyMachine: true,
    ),
    MetricOption(
      type: ProductionMetricType.timeAdherenceRate,
      label: "Chỉ Số Định Mức",
      unit: "%",
      isPercentage: true,
    ),
    MetricOption(type: ProductionMetricType.totalQcErrors, label: "Số Lỗi", unit: "Lỗi"),
    MetricOption(
      type: ProductionMetricType.qcErrorPerTon,
      label: "% Lỗi/Tấn Giấy",
      unit: "%",
      isPercentage: true,
    ),
  ];

  static List<MetricOption> availableMetricsForTarget(String target) {
    return metricOptions.where((m) => !(target == "worker" && m.onlyMachine)).toList();
  }

  static MetricOption getMetricOption(ProductionMetricType type) {
    return metricOptions.firstWhere((m) => m.type == type, orElse: () => metricOptions.first);
  }

  static double getMetricValue(ProductionReportModel item, ProductionMetricType type) {
    switch (type) {
      case ProductionMetricType.totalPaperTon:
        return item.totalPaperTon;
      case ProductionMetricType.totalLength:
        return item.totalLength;
      case ProductionMetricType.totalScrapKg:
        return item.totalScrapKg;
      case ProductionMetricType.palletScrapKg:
        return item.palletScrapKg ?? 0;
      case ProductionMetricType.scrapRate:
        return item.scrapRate;
      case ProductionMetricType.averageSpeed:
        return item.averageSpeed;
      case ProductionMetricType.totalRevenue:
        return item.totalRevenue;
      case ProductionMetricType.fulfillmentRate:
        return item.fulfillmentRate ?? 0;
      case ProductionMetricType.timeAdherenceRate:
        return item.timeAdherenceRate ?? 0;
      case ProductionMetricType.totalQcErrors:
        return item.totalQcErrors.toDouble();
      case ProductionMetricType.qcErrorPerTon:
        return item.qcErrorPerTon;
    }
  }

  static String formatMetricValue(double val, MetricOption opt) {
    if (opt.isCurrency) return AppNumberFormatters.currency.format(val);
    if (opt.isPercentage) return "${val.toStringAsFixed(2)}%";
    if (opt.type == ProductionMetricType.totalQcErrors) return val.toInt().toString();
    return AppNumberFormatters.decimal.format(val);
  }

  static double calculateSummaryValue(List<double> values, MetricOption opt) {
    if (values.isEmpty) return 0.0;
    if (opt.isPercentage || opt.type == ProductionMetricType.averageSpeed) {
      final validValues = values.where((v) => v > 0).toList();
      if (validValues.isEmpty) return 0.0;
      return validValues.reduce((a, b) => a + b) / validValues.length;
    }
    return values.reduce((a, b) => a + b);
  }

  static TrackballBehavior createTrackballBehavior() {
    return TrackballBehavior(
      enable: true,
      activationMode: ActivationMode.singleTap,
      tooltipDisplayMode: TrackballDisplayMode.groupAllPoints,
      lineType: TrackballLineType.vertical,
      lineColor: Colors.grey.shade400,
      lineWidth: 1.3,
    );
  }

  static List<CartesianSeries> buildColumnAndLineSeries({
    required String seriesKeyPrefix,
    required String columnName,
    String? lineName,
    required List<ProductionReportModel> monthList,
    required ProductionMetricType selectedMetric,
    required Color color,
    bool includeTrendLine = true,
  }) {
    return [
      ColumnSeries<ProductionReportModel, String>(
        key: ValueKey('col_$seriesKeyPrefix'),
        name: columnName,
        dataSource: monthList,
        xValueMapper: (_, idx) => 'T${idx + 1}',
        yValueMapper: (item, _) => getMetricValue(item, selectedMetric),
        color: color.withValues(alpha: 0.85),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
        spacing: 0.15,
      ),
      if (includeTrendLine)
        LineSeries<ProductionReportModel, String>(
          key: ValueKey('line_$seriesKeyPrefix'),
          name: lineName ?? 'Xu hướng $columnName',
          enableTrackball: false,
          isVisibleInLegend: true,
          dataSource: monthList,
          xValueMapper: (_, idx) => 'T${idx + 1}',
          yValueMapper: (item, _) => getMetricValue(item, selectedMetric),
          color: color,
          width: 2.5,
          markerSettings: MarkerSettings(
            isVisible: true,
            shape: DataMarkerType.circle,
            color: Colors.white,
            borderColor: color,
            borderWidth: 2,
            width: 6,
            height: 6,
          ),
        ),
    ];
  }

  static Widget buildDialogHeader({
    required BuildContext context,
    required String title,
    required String subtitle,
    required bool isSmallScreen,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: primaryBlue.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.bar_chart_rounded, color: primaryBlue, size: 22),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: isSmallScreen ? 16 : 18,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFF1F2937),
                  ),
                ),
                Text(
                  subtitle,
                  style: TextStyle(fontSize: isSmallScreen ? 11 : 12, color: Colors.grey.shade600),
                ),
              ],
            ),
          ],
        ),
        IconButton(
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(Icons.close, size: 22, color: Colors.grey),
          tooltip: "Đóng",
        ),
      ],
    );
  }

  static Widget buildTargetSelector({
    required String selectedTarget,
    required ValueChanged<String> onTargetChanged,
  }) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Text("Bảng:", style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
        const SizedBox(width: 8),
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.grey.shade300),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildTargetChip(
                label: "Theo Máy",
                isSelected: selectedTarget == "machine",
                onSelected: () => onTargetChanged("machine"),
              ),
              const SizedBox(width: 4),
              _buildTargetChip(
                label: "Theo Thợ",
                isSelected: selectedTarget == "worker",
                onSelected: () => onTargetChanged("worker"),
              ),
            ],
          ),
        ),
      ],
    );
  }

  static Widget _buildTargetChip({
    required String label,
    required bool isSelected,
    required VoidCallback onSelected,
  }) {
    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (val) {
        if (val && !isSelected) onSelected();
      },
      selectedColor: primaryBlue,
      checkmarkColor: Colors.white,
      labelStyle: TextStyle(
        color: isSelected ? Colors.white : Colors.black87,
        fontWeight: FontWeight.w600,
        fontSize: 12,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
    );
  }

  static Widget buildMetricDropdown({
    required List<MetricOption> availableMetrics,
    required ProductionMetricType selectedMetric,
    required ValueChanged<ProductionMetricType> onChanged,
  }) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Text(
          "Cột so sánh:",
          style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: primaryBlue),
        ),
        const SizedBox(width: 8),
        Container(
          height: 38,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: primaryBlue, width: 1.5),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<ProductionMetricType>(
              dropdownColor: Colors.white,
              value: selectedMetric,
              items:
                  availableMetrics.map((opt) {
                    return DropdownMenuItem<ProductionMetricType>(
                      value: opt.type,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            opt.label,
                            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            "(${opt.unit})",
                            style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
              onChanged: (val) {
                if (val != null) onChanged(val);
              },
            ),
          ),
        ),
      ],
    );
  }

  static Widget buildChartAndSummaryLayout({
    required Key chartKey,
    required String chartTitle,
    required MetricOption curOpt,
    required TrackballBehavior trackballBehavior,
    required List<CartesianSeries> seriesList,
    required String firstColumnLabel,
    required List<DataRow> tableRows,
  }) {
    final isAverageMetric =
        curOpt.isPercentage || curOpt.type == ProductionMetricType.averageSpeed;
    final summaryColumnLabel = isAverageMetric ? "TB" : "Tổng";

    return Column(
      children: [
        Expanded(
          flex: 6,
          child: SfCartesianChart(
            key: chartKey,
            title: ChartTitle(
              text: chartTitle,
              textStyle: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: Color(0xFF374151),
              ),
            ),
            legend: const Legend(
              isVisible: true,
              position: LegendPosition.top,
              overflowMode: LegendItemOverflowMode.wrap,
              toggleSeriesVisibility: true,
            ),
            trackballBehavior: trackballBehavior,
            primaryXAxis: const CategoryAxis(
              majorGridLines: MajorGridLines(width: 0),
              labelStyle: TextStyle(fontWeight: FontWeight.w600),
            ),
            primaryYAxis: NumericAxis(
              title: AxisTitle(text: "${curOpt.label} (${curOpt.unit})"),
              axisLine: const AxisLine(width: 1),
              numberFormat:
                  curOpt.isCurrency
                      ? NumberFormat.compact(locale: "vi_VN")
                      : (curOpt.isPercentage ? NumberFormat("#,##0.##'%'") : null),
            ),
            series: seriesList,
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          flex: 4,
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.grey.shade300),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  color: const Color(0xFFF3F4F6),
                  child: Row(
                    children: [
                      const Icon(Icons.table_chart_outlined, size: 16, color: Color(0xFF4B5563)),
                      const SizedBox(width: 6),
                      Text(
                        "Bảng Số Liệu Chi Tiết 12 Tháng - ${curOpt.label} (${curOpt.unit})",
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF374151),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      return SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: ConstrainedBox(
                          constraints: BoxConstraints(minWidth: constraints.maxWidth),
                          child: SingleChildScrollView(
                            child: DataTable(
                              columnSpacing: 14,
                              horizontalMargin: 14,
                              headingRowHeight: 32,
                              dataRowMinHeight: 30,
                              dataRowMaxHeight: 32,
                              headingRowColor: WidgetStateProperty.all(const Color(0xFFF9FAFB)),
                              columns: [
                                DataColumn(
                                  label: Text(
                                    firstColumnLabel,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 12.5,
                                    ),
                                  ),
                                ),
                                ...List.generate(
                                  12,
                                  (index) => DataColumn(
                                    label: Text(
                                      "T${index + 1}",
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 12.5,
                                      ),
                                    ),
                                  ),
                                ),
                                DataColumn(
                                  label: Text(
                                    summaryColumnLabel,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 12.5,
                                      color: primaryBlue,
                                    ),
                                  ),
                                ),
                              ],
                              rows: tableRows,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

import 'package:dongtam/data/models/synthetic/production/production_multi_year_comparison_model.dart';
import 'package:dongtam/presentation/components/dialog/chart/production_chart_helper.dart';
import 'package:dongtam/presentation/components/dialog/date/dialog_picker_year.dart';
import 'package:dongtam/presentation/components/shared/other/resizable_dialog.dart';
import 'package:dongtam/service/synthetic_service.dart';
import 'package:dongtam/utils/handleError/show_snack_bar.dart';
import 'package:dongtam/utils/helper/reponsive/reponsive_dialog.dart';
import 'package:flutter/material.dart';
import 'package:syncfusion_flutter_charts/charts.dart';

class DialogProductionComparisonChart extends StatefulWidget {
  final int initialYear;
  final List<String> machineList;
  final List<String> workerList;

  const DialogProductionComparisonChart({
    super.key,
    required this.initialYear,
    this.machineList = const [],
    this.workerList = const [],
  });

  @override
  State<DialogProductionComparisonChart> createState() =>
      _DialogProductionComparisonChartState();
}

class _DialogProductionComparisonChartState extends State<DialogProductionComparisonChart> {
  late String selectedTarget; // "machine" hoặc "worker"
  late String selectedEntity; // "Tất cả" hoặc tên máy/thợ
  late List<int> selectedYears;
  late ProductionMetricType selectedMetric;

  bool isLoading = false;
  String? errorMessage;
  ProductionMultiYearComparisonModel? comparisonData;

  late TrackballBehavior _trackballBehavior;

  @override
  void initState() {
    super.initState();
    selectedTarget = "machine";
    selectedEntity = "Tất cả";
    selectedMetric = ProductionMetricType.totalPaperTon;
    selectedYears = [widget.initialYear];
    _trackballBehavior = ProductionChartHelper.createTrackballBehavior();

    _fetchComparisonData();
  }

  Future<void> _fetchComparisonData() async {
    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      final res = await SyntheticService().getProductionMultiYearComparison(
        years: selectedYears,
        target: selectedTarget,
        dimensionKey: selectedEntity,
      );

      if (!mounted) return;
      setState(() {
        comparisonData = res;
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        errorMessage = "Lỗi tải dữ liệu so sánh: $e";
        isLoading = false;
      });
    }
  }

  List<String> get entityList {
    final list = ["Tất cả"];
    if (selectedTarget == "machine") {
      list.addAll(widget.machineList);
    } else {
      list.addAll(widget.workerList);
    }
    return list.toSet().toList();
  }

  List<int> get displayYears {
    final cur = widget.initialYear;
    final baseYears = [cur - 2, cur - 1, cur, cur + 1];
    return {...baseYears, ...selectedYears}.toList()..sort();
  }

  @override
  Widget build(BuildContext context) {
    final availableMetrics = ProductionChartHelper.availableMetricsForTarget(selectedTarget);
    final screenHeight = MediaQuery.of(context).size.height;
    final isSmallScreen = screenHeight < 760;

    return ResizableDialog(
      initialWidth: ResponsiveSize.getWidth(context, ResponsiveType.xLarge),
      minWidth: 1100,
      maxWidth: 1500,
      minHeight: 600,
      backgroundColor: Colors.white,
      child: Container(
        width: MediaQuery.of(context).size.width * 0.94,
        height: MediaQuery.of(context).size.height * 0.94,
        padding: EdgeInsets.all(isSmallScreen ? 12 : 18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ProductionChartHelper.buildDialogHeader(
              context: context,
              title: "BIỂU ĐỒ LỊCH SỬ SẢN XUẤT",
              subtitle: "So sánh cột số liệu qua 12 tháng giữa các năm (Tối đa chọn 3 năm)",
              isSmallScreen: isSmallScreen,
            ),
            Divider(height: isSmallScreen ? 14 : 20),
            _buildFilterControls(availableMetrics),
            const SizedBox(height: 10),
            Expanded(
              child:
                  isLoading
                      ? const Center(child: CircularProgressIndicator())
                      : errorMessage != null
                      ? Center(
                        child: Text(errorMessage!, style: const TextStyle(color: Colors.red)),
                      )
                      : _buildChartAndSummary(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterControls(List<MetricOption> availableMetrics) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: const Color(0xFFF9FAFB),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            ProductionChartHelper.buildTargetSelector(
              selectedTarget: selectedTarget,
              onTargetChanged: (newTarget) {
                setState(() {
                  selectedTarget = newTarget;
                  selectedEntity = "Tất cả";
                  if (newTarget == "worker" &&
                      selectedMetric == ProductionMetricType.fulfillmentRate) {
                    selectedMetric = ProductionMetricType.totalPaperTon;
                  }
                });
                _fetchComparisonData();
              },
            ),
            const SizedBox(width: 14),
            _buildEntityDropdown(),
            const SizedBox(width: 14),
            ProductionChartHelper.buildMetricDropdown(
              availableMetrics: availableMetrics,
              selectedMetric: selectedMetric,
              onChanged: (val) => setState(() => selectedMetric = val),
            ),
            const SizedBox(width: 16),
            _buildYearSelector(),
          ],
        ),
      ),
    );
  }

  Widget _buildEntityDropdown() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          selectedTarget == "machine" ? "Máy:" : "Thợ:",
          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
        ),
        const SizedBox(width: 8),
        Container(
          height: 38,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.grey.shade300),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              dropdownColor: Colors.white,
              value: entityList.contains(selectedEntity) ? selectedEntity : entityList.first,
              items:
                  entityList
                      .map(
                        (e) => DropdownMenuItem<String>(
                          value: e,
                          child: Text(e, style: const TextStyle(fontSize: 13)),
                        ),
                      )
                      .toList(),
              onChanged: (val) {
                if (val != null && val != selectedEntity) {
                  setState(() => selectedEntity = val);
                  _fetchComparisonData();
                }
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildYearSelector() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Text("Năm so sánh:", style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
        const SizedBox(width: 8),
        ...displayYears.map((y) {
          final isSelected = selectedYears.contains(y);
          final yearIndex = selectedYears.indexOf(y);
          final chipColor =
              yearIndex != -1
                  ? ProductionChartHelper.seriesColors[yearIndex %
                      ProductionChartHelper.seriesColors.length]
                  : null;

          return Padding(
            padding: const EdgeInsets.only(right: 6),
            child: FilterChip(
              avatar:
                  isSelected
                      ? Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(color: chipColor, shape: BoxShape.circle),
                      )
                      : null,
              label: Text(y.toString()),
              selected: isSelected,
              backgroundColor: Colors.white,
              selectedColor: ProductionChartHelper.primaryBlue.withValues(alpha: 0.12),
              checkmarkColor: ProductionChartHelper.primaryBlue,
              labelStyle: TextStyle(
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                color: isSelected ? ProductionChartHelper.primaryBlue : Colors.black87,
              ),
              side: BorderSide(
                color: isSelected ? ProductionChartHelper.primaryBlue : Colors.grey.shade300,
              ),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
              onSelected: (selected) {
                if (selected) {
                  if (selectedYears.length >= 3) {
                    showSnackBarError(context, "Chỉ được chọn tối đa 3 năm để so sánh dữ liệu!");
                    return;
                  }
                  if (!selectedYears.contains(y)) {
                    setState(() => selectedYears.add(y));
                    selectedYears.sort();
                    _fetchComparisonData();
                  }
                } else {
                  if (selectedYears.length > 1) {
                    setState(() => selectedYears.remove(y));
                    _fetchComparisonData();
                  } else {
                    showSnackBarError(context, "Phải chọn ít nhất 1 năm để hiển thị dữ liệu!");
                  }
                }
              },
            ),
          );
        }),
        InkWell(
          onTap: _openYearRangePicker,
          borderRadius: BorderRadius.circular(8),
          child: Container(
            height: 34,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: ProductionChartHelper.primaryBlue),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.calendar_month_outlined,
                  size: 16,
                  color: ProductionChartHelper.primaryBlue,
                ),
                SizedBox(width: 6),
                Text(
                  "Chọn khoảng năm",
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: ProductionChartHelper.primaryBlue,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _openYearRangePicker() async {
    final result = await showYearRangePickerDialog(
      context: context,
      initialFromYear: selectedYears.first,
      initialToYear: selectedYears.last,
      maxYears: 3,
      accentColor: ProductionChartHelper.primaryBlue,
    );

    if (result != null) {
      final newYears = <int>[for (int y = result.fromYear; y <= result.toYear; y++) y];
      setState(() => selectedYears = newYears);
      _fetchComparisonData();
    }
  }

  Widget _buildChartAndSummary() {
    if (comparisonData == null || comparisonData!.data.isEmpty) {
      return const Center(child: Text("Không có dữ liệu so sánh cho các năm đã chọn"));
    }

    final curOpt = ProductionChartHelper.getMetricOption(selectedMetric);
    final seriesList = <CartesianSeries>[];
    final tableRows = <DataRow>[];

    for (int i = 0; i < selectedYears.length; i++) {
      final year = selectedYears[i];
      final monthList = comparisonData!.data[year] ?? [];
      final color =
          ProductionChartHelper.seriesColors[i % ProductionChartHelper.seriesColors.length];

      seriesList.addAll(
        ProductionChartHelper.buildColumnAndLineSeries(
          seriesKeyPrefix: '$year',
          columnName: 'Năm $year',
          lineName: 'Xu hướng $year',
          monthList: monthList,
          selectedMetric: selectedMetric,
          color: color,
        ),
      );

      final values =
          monthList.map((m) => ProductionChartHelper.getMetricValue(m, selectedMetric)).toList();
      final summaryVal = ProductionChartHelper.calculateSummaryValue(values, curOpt);

      tableRows.add(
        DataRow(
          cells: [
            DataCell(
              Text(
                year.toString(),
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
              ),
            ),
            ...List.generate(12, (idx) {
              final val = idx < values.length ? values[idx] : 0.0;
              return DataCell(
                Text(
                  ProductionChartHelper.formatMetricValue(val, curOpt),
                  style: TextStyle(
                    fontSize: 12.5,
                    color: val > 0 ? const Color(0xFF1F2937) : Colors.grey.shade400,
                  ),
                ),
              );
            }),
            DataCell(
              Text(
                ProductionChartHelper.formatMetricValue(summaryVal, curOpt),
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 12.5,
                  color: ProductionChartHelper.primaryBlue,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return ProductionChartHelper.buildChartAndSummaryLayout(
      chartKey: ValueKey('chart_${selectedMetric.name}'),
      chartTitle: "SO SÁNH ${curOpt.label.toUpperCase()} (${curOpt.unit}) QUA 12 THÁNG",
      curOpt: curOpt,
      trackballBehavior: _trackballBehavior,
      seriesList: seriesList,
      firstColumnLabel: "Năm",
      tableRows: tableRows,
    );
  }
}

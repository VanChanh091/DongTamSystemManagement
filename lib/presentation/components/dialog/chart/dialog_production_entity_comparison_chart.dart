import 'package:dongtam/data/models/synthetic/production/production_entity_comparison_model.dart';
import 'package:dongtam/presentation/components/dialog/chart/production_chart_helper.dart';
import 'package:dongtam/presentation/components/dialog/date/dialog_picker_year.dart';
import 'package:dongtam/presentation/components/shared/other/resizable_dialog.dart';
import 'package:dongtam/service/synthetic_service.dart';
import 'package:dongtam/utils/handleError/show_snack_bar.dart';
import 'package:dongtam/utils/helper/reponsive/reponsive_dialog.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:syncfusion_flutter_charts/charts.dart';

class DialogProductionEntityComparisonChart extends StatefulWidget {
  final int initialYear;

  const DialogProductionEntityComparisonChart({super.key, required this.initialYear});

  @override
  State<DialogProductionEntityComparisonChart> createState() =>
      _DialogProductionEntityComparisonChartState();
}

class _DialogProductionEntityComparisonChartState
    extends State<DialogProductionEntityComparisonChart> {
  static const int defaultSelectedCount = 3;

  late String selectedTarget; // "machine" hoặc "worker"
  late int selectedYear;
  late ProductionMetricType selectedMetric;
  List<String> selectedEntities = [];

  bool isLoading = false;
  String? errorMessage;
  ProductionEntityComparisonModel? comparisonData;

  late TrackballBehavior _trackballBehavior;
  final ScrollController _entityScrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    selectedTarget = "machine";
    selectedYear = widget.initialYear;
    selectedMetric = ProductionMetricType.totalPaperTon;
    _trackballBehavior = ProductionChartHelper.createTrackballBehavior();

    _fetchComparisonData();
  }

  @override
  void dispose() {
    _entityScrollController.dispose();
    super.dispose();
  }

  Future<void> _fetchComparisonData() async {
    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      final res = await SyntheticService().getProductionEntityComparison(
        year: selectedYear,
        target: selectedTarget,
      );

      final sortedEntities = _sortEntitiesByMetric(res?.entities ?? [], selectedMetric);
      final sortedData =
          res != null
              ? ProductionEntityComparisonModel(
                year: res.year,
                target: res.target,
                entities: sortedEntities,
              )
              : null;
      final defaultSelection =
          sortedEntities.take(defaultSelectedCount).map((e) => e.dimensionKey).toList();

      if (!mounted) return;
      setState(() {
        comparisonData = sortedData;
        selectedEntities = defaultSelection;
        isLoading = false;
      });
      if (_entityScrollController.hasClients) {
        _entityScrollController.jumpTo(0);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        errorMessage = "Lỗi tải dữ liệu so sánh: $e";
        isLoading = false;
      });
    }
  }

  List<ProductionEntitySeriesModel> _sortEntitiesByMetric(
    List<ProductionEntitySeriesModel> entities,
    ProductionMetricType metric,
  ) {
    if (entities.isEmpty) return [];
    final curOpt = ProductionChartHelper.getMetricOption(metric);
    final scored =
        entities.map((e) {
            final values =
                e.months.map((m) => ProductionChartHelper.getMetricValue(m, metric)).toList();
            return (entity: e, score: ProductionChartHelper.calculateSummaryValue(values, curOpt));
          }).toList()
          ..sort((a, b) {
            final cmp = b.score.compareTo(a.score);
            return cmp != 0 ? cmp : a.entity.dimensionKey.compareTo(b.entity.dimensionKey);
          });

    return scored.map((e) => e.entity).toList();
  }

  List<int> get displayYears {
    final cur = widget.initialYear;
    final baseYears = [cur - 2, cur - 1, cur, cur + 1];
    return {...baseYears, selectedYear}.toList()..sort();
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
              title: "BIỂU ĐỒ SO SÁNH THEO MÁY / THỢ",
              subtitle: "So sánh cột số liệu qua 12 tháng giữa các máy hoặc thợ",
              isSmallScreen: isSmallScreen,
            ),
            Divider(height: isSmallScreen ? 14 : 20),
            _buildFilterControls(availableMetrics),
            _buildEntitySelectorBar(),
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
                  if (newTarget == "worker" &&
                      selectedMetric == ProductionMetricType.fulfillmentRate) {
                    selectedMetric = ProductionMetricType.totalPaperTon;
                  }
                });
                _fetchComparisonData();
              },
            ),
            const SizedBox(width: 14),
            ProductionChartHelper.buildMetricDropdown(
              availableMetrics: availableMetrics,
              selectedMetric: selectedMetric,
              onChanged: (val) => setState(() => selectedMetric = val),
            ),
            const SizedBox(width: 16),
            _buildSingleYearSelector(),
          ],
        ),
      ),
    );
  }

  Widget _buildEntitySelectorBar() {
    final entities = comparisonData?.entities ?? [];
    if (isLoading || errorMessage != null || entities.isEmpty) {
      return const SizedBox.shrink();
    }

    final targetName = selectedTarget == "machine" ? "máy" : "thợ";

    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(12, 6, 12, 4),
        decoration: BoxDecoration(
          color: const Color(0xFFF9FAFB),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: Row(
          children: [
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                "Chọn $targetName:",
                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Listener(
                onPointerSignal: (event) {
                  if (event is PointerScrollEvent && _entityScrollController.hasClients) {
                    final pos = _entityScrollController.position;
                    if (pos.maxScrollExtent <= 0) return;
                    final delta =
                        event.scrollDelta.dx != 0 ? event.scrollDelta.dx : event.scrollDelta.dy;
                    final targetOffset = (_entityScrollController.offset + delta).clamp(
                      0.0,
                      pos.maxScrollExtent,
                    );
                    _entityScrollController.jumpTo(targetOffset);
                  }
                },
                child: Scrollbar(
                  controller: _entityScrollController,
                  thumbVisibility: true,
                  interactive: true,
                  child: ScrollConfiguration(
                    behavior: ScrollConfiguration.of(context).copyWith(
                      dragDevices: {
                        PointerDeviceKind.touch,
                        PointerDeviceKind.mouse,
                        PointerDeviceKind.trackpad,
                      },
                    ),
                    child: SingleChildScrollView(
                      controller: _entityScrollController,
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        children:
                            entities.map((entity) {
                              final key = entity.dimensionKey;
                              final selectedIndex = selectedEntities.indexOf(key);
                              final isSelected = selectedIndex != -1;
                              final chipColor =
                                  isSelected
                                      ? ProductionChartHelper.seriesColors[selectedIndex %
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
                                            decoration: BoxDecoration(
                                              color: chipColor,
                                              shape: BoxShape.circle,
                                            ),
                                          )
                                          : null,
                                  label: Text(key),
                                  selected: isSelected,
                                  backgroundColor: Colors.white,
                                  selectedColor: ProductionChartHelper.primaryBlue.withValues(
                                    alpha: 0.12,
                                  ),
                                  checkmarkColor: ProductionChartHelper.primaryBlue,
                                  labelStyle: TextStyle(
                                    fontSize: 12,
                                    fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                                    color:
                                        isSelected
                                            ? ProductionChartHelper.primaryBlue
                                            : Colors.black87,
                                  ),
                                  side: BorderSide(
                                    color:
                                        isSelected
                                            ? ProductionChartHelper.primaryBlue
                                            : Colors.grey.shade300,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  onSelected: (selected) {
                                    if (selected) {
                                      if (!selectedEntities.contains(key)) {
                                        setState(() => selectedEntities.add(key));
                                      }
                                    } else {
                                      if (selectedEntities.length > 1) {
                                        setState(() => selectedEntities.remove(key));
                                      } else {
                                        showSnackBarError(
                                          context,
                                          "Phải chọn ít nhất 1 $targetName để hiển thị biểu đồ!",
                                        );
                                      }
                                    }
                                  },
                                ),
                              );
                            }).toList(),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSingleYearSelector() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Text("Năm so sánh:", style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
        const SizedBox(width: 8),
        ...displayYears.map((y) {
          final isSelected = selectedYear == y;
          return Padding(
            padding: const EdgeInsets.only(right: 6),
            child: ChoiceChip(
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
                if (selected && selectedYear != y) {
                  setState(() => selectedYear = y);
                  _fetchComparisonData();
                }
              },
            ),
          );
        }),
        InkWell(
          onTap: _openSingleYearPicker,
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
                  "Chọn năm",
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

  Future<void> _openSingleYearPicker() async {
    final result = await showYearRangePickerDialog(
      context: context,
      initialFromYear: selectedYear,
      initialToYear: selectedYear,
      maxYears: 1,
      accentColor: ProductionChartHelper.primaryBlue,
    );

    if (result != null && result.fromYear != selectedYear) {
      setState(() => selectedYear = result.fromYear);
      _fetchComparisonData();
    }
  }

  Widget _buildChartAndSummary() {
    if (comparisonData == null || comparisonData!.entities.isEmpty) {
      return Center(
        child: Text(
          "Không có dữ liệu ${selectedTarget == 'machine' ? 'máy' : 'thợ'} trong năm $selectedYear",
        ),
      );
    }

    final curOpt = ProductionChartHelper.getMetricOption(selectedMetric);
    final entities = comparisonData!.entities;
    final entityMap = {for (final e in entities) e.dimensionKey: e};

    final seriesList = <CartesianSeries>[];
    final tableRows = <DataRow>[];

    for (int i = 0; i < selectedEntities.length; i++) {
      final entityKey = selectedEntities[i];
      final entity = entityMap[entityKey];
      if (entity == null) continue;

      final color =
          ProductionChartHelper.seriesColors[i % ProductionChartHelper.seriesColors.length];
      seriesList.addAll(
        ProductionChartHelper.buildColumnAndLineSeries(
          seriesKeyPrefix: '${selectedTarget}_$entityKey',
          columnName: entity.dimensionKey,
          monthList: entity.months,
          selectedMetric: selectedMetric,
          color: color,
          includeTrendLine: false,
        ),
      );

      final values =
          entity.months
              .map((m) => ProductionChartHelper.getMetricValue(m, selectedMetric))
              .toList();
      final summaryVal = ProductionChartHelper.calculateSummaryValue(values, curOpt);

      tableRows.add(
        DataRow(
          cells: [
            DataCell(
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    entity.dimensionKey,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                      color: Color(0xFF1F2937),
                    ),
                  ),
                ],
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

    final entityLabel = selectedTarget == "machine" ? "MÁY" : "THỢ";
    return ProductionChartHelper.buildChartAndSummaryLayout(
      chartKey: ValueKey(
        'entity_chart_${selectedTarget}_${selectedYear}_${selectedMetric.name}_${selectedEntities.join(",")}',
      ),
      chartTitle:
          "SO SÁNH ${curOpt.label.toUpperCase()} (${curOpt.unit}) GIỮA CÁC $entityLabel - NĂM $selectedYear",
      curOpt: curOpt,
      trackballBehavior: _trackballBehavior,
      seriesList: seriesList,
      firstColumnLabel: selectedTarget == "machine" ? "Máy sản xuất" : "Thợ vận hành",
      tableRows: tableRows,
    );
  }
}

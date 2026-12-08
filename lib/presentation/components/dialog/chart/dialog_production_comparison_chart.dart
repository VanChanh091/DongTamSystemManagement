import 'package:dongtam/presentation/components/shared/other/resizable_dialog.dart';
import 'package:dongtam/utils/handleError/show_snack_bar.dart';
import 'package:dongtam/utils/helper/reponsive/reponsive_dialog.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:syncfusion_flutter_charts/charts.dart';
import 'package:dongtam/data/controller/theme_controller.dart';
import 'package:dongtam/data/models/synthetic/production/production_multi_year_comparison_model.dart';
import 'package:dongtam/data/models/synthetic/production/production_stage1_report_model.dart';
import 'package:dongtam/presentation/components/dialog/date/dialog_picker_year.dart';
import 'package:dongtam/service/synthetic_service.dart';

enum ProductionMetricType {
  totalPaperTon,
  totalLength,
  totalScrapKg,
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
  State<DialogProductionComparisonChart> createState() => _DialogProductionComparisonChartState();
}

class _DialogProductionComparisonChartState extends State<DialogProductionComparisonChart> {
  final ThemeController themeController = Get.find<ThemeController>();

  late String selectedTarget; // "machine" hoặc "worker"
  late String selectedEntity; // "Tất cả" hoặc tên máy/thợ
  late List<int> selectedYears;
  late ProductionMetricType selectedMetric;

  bool isLoading = false;
  String? errorMessage;
  ProductionMultiYearComparisonModel? comparisonData;

  late TrackballBehavior _trackballBehavior;

  // Bảng danh mục các cột số liệu (loại bỏ STT, Máy SX, Thợ VH)
  final List<MetricOption> metricOptions = const [
    MetricOption(type: ProductionMetricType.totalPaperTon, label: "Số Tấn Giấy SD", unit: "Tấn"),
    MetricOption(type: ProductionMetricType.totalLength, label: "Số Mét Chạy", unit: "Mét"),
    MetricOption(type: ProductionMetricType.totalScrapKg, label: "Số Kg Phế", unit: "Kg"),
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

  // Màu sắc cho các năm so sánh (Năm 1 màu Cam theo yêu cầu)
  final List<Color> yearColors = const [
    Color(0xFFF97316), // Cam (mặc định năm 1)
    Color(0xFF2563EB), // Xanh dương (năm 2)
    Color(0xFF10B981), // Xanh lá (năm 3)
  ];

  @override
  void initState() {
    super.initState();
    selectedTarget = "machine";
    selectedEntity = "Tất cả";
    selectedMetric = ProductionMetricType.totalPaperTon;

    final curYear = widget.initialYear;
    // Mặc định chỉ chọn 1 năm
    selectedYears = [curYear];

    _trackballBehavior = TrackballBehavior(
      enable: true,
      activationMode: ActivationMode.singleTap,
      tooltipDisplayMode: TrackballDisplayMode.groupAllPoints,
      lineType: TrackballLineType.vertical,
      lineColor: Colors.grey.shade400,
      lineWidth: 1.3,
    );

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

  double _getMetricValue(ProductionReportModel item, ProductionMetricType type) {
    switch (type) {
      case ProductionMetricType.totalPaperTon:
        return item.totalPaperTon;
      case ProductionMetricType.totalLength:
        return item.totalLength;
      case ProductionMetricType.totalScrapKg:
        return item.totalScrapKg;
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

  String _formatMetricValue(double val, MetricOption opt) {
    if (opt.isCurrency) {
      return AppNumberFormatters.currency.format(val);
    }
    if (opt.isPercentage) {
      return "${val.toStringAsFixed(2)}%";
    }
    if (opt.type == ProductionMetricType.totalQcErrors) {
      return val.toInt().toString();
    }
    return AppNumberFormatters.decimal.format(val);
  }

  double _calculateSummaryValue(List<double> values, MetricOption opt) {
    if (values.isEmpty) return 0.0;

    if (opt.isPercentage || opt.type == ProductionMetricType.averageSpeed) {
      // Chỉ tính trung bình trên các tháng ĐÃ CÓ phát sinh sản xuất (> 0)
      final validValues = values.where((v) => v > 0).toList();
      if (validValues.isEmpty) return 0.0;
      return validValues.reduce((a, b) => a + b) / validValues.length;
    }

    // Đối với sản lượng, doanh thu, phế, lỗi: Cộng dồn
    return values.reduce((a, b) => a + b);
  }

  MetricOption get currentMetricOption =>
      metricOptions.firstWhere((m) => m.type == selectedMetric, orElse: () => metricOptions.first);

  List<String> get entityList {
    final list = ["Tất cả"];
    if (selectedTarget == "machine") {
      list.addAll(widget.machineList);
    } else {
      list.addAll(widget.workerList);
    }
    return list.toSet().toList();
  }

  // Danh sách năm hiển thị: Cố định 4 năm gần nhất + các năm đang chọn
  // Khi bỏ chọn năm ngoài danh sách mặc định, năm đó tự động biến mất, không tích tụ rác
  List<int> get displayYears {
    final cur = widget.initialYear;
    final baseYears = [cur - 2, cur - 1, cur, cur + 1];
    return {...baseYears, ...selectedYears}.toList()..sort();
  }

  @override
  Widget build(BuildContext context) {
    final availableMetrics =
        metricOptions.where((m) {
          if (selectedTarget == "worker" && m.onlyMachine) return false;
          return true;
        }).toList();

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
            _buildDialogHeader(isSmallScreen),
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

  Widget _buildDialogHeader(bool isSmallScreen) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: const Color(0xFF2563EB).withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.bar_chart_rounded, color: Color(0xFF2563EB), size: 22),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "BIỂU ĐỒ LịCH SỬ SẢN XUẤT",
                  style: TextStyle(
                    fontSize: isSmallScreen ? 16 : 18,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFF1F2937),
                  ),
                ),
                Text(
                  "So sánh cột số liệu qua 12 tháng giữa các năm (Tối đa chọn 3 năm)",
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
            // 1. Phân biệt Bảng theo Máy hoặc Bảng theo Thợ (Checkmark trắng khi chọn)
            Row(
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
                      ChoiceChip(
                        label: const Text("Theo Máy"),
                        selected: selectedTarget == "machine",
                        onSelected: (val) {
                          if (val && selectedTarget != "machine") {
                            setState(() {
                              selectedTarget = "machine";
                              selectedEntity = "Tất cả";
                            });
                            _fetchComparisonData();
                          }
                        },
                        selectedColor: const Color(0xFF2563EB),
                        checkmarkColor: Colors.white, // Icon checkmark màu trắng
                        labelStyle: TextStyle(
                          color: selectedTarget == "machine" ? Colors.white : Colors.black87,
                          fontWeight: FontWeight.w600,
                          fontSize: 12,
                        ),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                      ),
                      const SizedBox(width: 4),
                      ChoiceChip(
                        label: const Text("Theo Thợ"),
                        selected: selectedTarget == "worker",
                        onSelected: (val) {
                          if (val && selectedTarget != "worker") {
                            setState(() {
                              selectedTarget = "worker";
                              selectedEntity = "Tất cả";
                              if (selectedMetric == ProductionMetricType.fulfillmentRate) {
                                selectedMetric = ProductionMetricType.totalPaperTon;
                              }
                            });
                            _fetchComparisonData();
                          }
                        },
                        selectedColor: const Color(0xFF2563EB),
                        checkmarkColor: Colors.white, // Icon checkmark màu trắng
                        labelStyle: TextStyle(
                          color: selectedTarget == "worker" ? Colors.white : Colors.black87,
                          fontWeight: FontWeight.w600,
                          fontSize: 12,
                        ),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(width: 14),

            // 2. Dropdown Máy / Thợ nhỏ gọn (cao 38px) kèm nhãn ở trước
            Row(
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
                      dropdownColor: Colors.white, // Nền menu xổ ra màu trắng sạch sẽ
                      value:
                          entityList.contains(selectedEntity) ? selectedEntity : entityList.first,
                      items:
                          entityList.map((e) {
                            return DropdownMenuItem<String>(
                              value: e,
                              child: Text(e, style: const TextStyle(fontSize: 13)),
                            );
                          }).toList(),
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
            ),
            const SizedBox(width: 14),

            // 3. Dropdown Cột số liệu so sánh nhỏ gọn (cao 38px) kèm nhãn ở trước
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  "Cột so sánh:",
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                    color: Color(0xFF2563EB),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  height: 38,
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: const Color(0xFF2563EB), width: 1.5),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<ProductionMetricType>(
                      dropdownColor: Colors.white, // Nền menu xổ ra màu trắng sạch sẽ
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
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                    ),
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
                        if (val != null) {
                          setState(() => selectedMetric = val);
                        }
                      },
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(width: 16),

            // 4. Chọn các năm so sánh (tối đa 3 năm + hỗ trợ chọn năm cũ)
            _buildYearSelector(),
          ],
        ),
      ),
    );
  }

  Widget _buildYearSelector() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Text("Năm so sánh:", style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
        const SizedBox(width: 8),

        // Danh sách chip năm (Dùng displayYears động để không tích tụ rác)
        ...displayYears.map((y) {
          final isSelected = selectedYears.contains(y);
          final yearIndex = selectedYears.indexOf(y);
          final chipColor = yearIndex != -1 ? yearColors[yearIndex % yearColors.length] : null;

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
              selectedColor: const Color(0xFF2563EB).withValues(alpha: 0.12),
              checkmarkColor: const Color(0xFF2563EB),
              labelStyle: TextStyle(
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                color: isSelected ? const Color(0xFF2563EB) : Colors.black87,
              ),
              side: BorderSide(color: isSelected ? const Color(0xFF2563EB) : Colors.grey.shade300),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
              onSelected: (selected) {
                if (selected) {
                  // Giới hạn tối đa 3 năm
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

        // Nút mở Dialog chọn khoảng năm chuẩn của dự án
        InkWell(
          onTap: _openYearRangePicker,
          borderRadius: BorderRadius.circular(8),
          child: Container(
            height: 34,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFF2563EB)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: const [
                Icon(Icons.calendar_month_outlined, size: 16, color: Color(0xFF2563EB)),
                SizedBox(width: 6),
                Text(
                  "Chọn khoảng năm",
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF2563EB),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // Mở Dialog chọn năm chuẩn dự án
  Future<void> _openYearRangePicker() async {
    final result = await showYearRangePickerDialog(
      context: context,
      initialFromYear: selectedYears.first,
      initialToYear: selectedYears.last,
      maxYears: 3,
      accentColor: const Color(0xFF2563EB),
    );

    if (result != null) {
      final newYears = <int>[];
      for (int y = result.fromYear; y <= result.toYear; y++) {
        newYears.add(y);
      }

      setState(() {
        selectedYears = newYears;
      });
      _fetchComparisonData();
    }
  }

  Widget _buildChartAndSummary() {
    if (comparisonData == null || comparisonData!.data.isEmpty) {
      return const Center(child: Text("Không có dữ liệu so sánh cho các năm đã chọn"));
    }

    final curOpt = currentMetricOption;
    final seriesList = <CartesianSeries>[];

    // Tạo các Series Cột và Đường Line cho từng năm
    for (int i = 0; i < selectedYears.length; i++) {
      final year = selectedYears[i];
      final monthList = comparisonData!.data[year] ?? [];
      final color = yearColors[i % yearColors.length];

      // 1. Biểu đồ Cột (Column Series)
      seriesList.add(
        ColumnSeries<ProductionReportModel, String>(
          key: ValueKey('col_$year'),
          name: 'Năm $year',
          dataSource: monthList,
          xValueMapper: (item, idx) => 'T${idx + 1}',
          yValueMapper: (item, _) => _getMetricValue(item, selectedMetric),
          color: color.withValues(alpha: 0.85),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
          spacing: 0.15,
        ),
      );

      // 2. Đường line lên xuống thể hiện xu hướng tăng trưởng qua các tháng trong năm
      seriesList.add(
        LineSeries<ProductionReportModel, String>(
          key: ValueKey('line_$year'),
          name: 'Xu hướng $year',
          enableTrackball: false, // TẮT trong Trackball khi hover (chỉ hiện cột năm)
          isVisibleInLegend: true, // HIỆN trên Legend để click ẩn/hiện đường line
          dataSource: monthList,
          xValueMapper: (item, idx) => 'T${idx + 1}',
          yValueMapper: (item, _) => _getMetricValue(item, selectedMetric),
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
      );
    }

    return Column(
      children: [
        // Biểu đồ
        Expanded(
          flex: 6,
          child: SfCartesianChart(
            key: ValueKey('chart_${selectedMetric.name}'),
            title: ChartTitle(
              text: "SO SÁNH ${curOpt.label.toUpperCase()} (${curOpt.unit}) QUA 12 THÁNG",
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
              toggleSeriesVisibility:
                  true, // Cho phép click vào mục chú thích để ẩn/hiện đường line hoặc cột
            ),
            trackballBehavior: _trackballBehavior,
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

        // Bảng tóm tắt số liệu 12 tháng x Năm bên dưới biểu đồ
        Expanded(flex: 4, child: _buildSummaryTable(curOpt)),
      ],
    );
  }

  Widget _buildSummaryTable(MetricOption opt) {
    return Container(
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
                  "Bảng Số Liệu Chi Tiết 12 Tháng - ${opt.label} (${opt.unit})",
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
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: SingleChildScrollView(
                child: DataTable(
                  columnSpacing: 16,
                  headingRowHeight: 32,
                  dataRowMinHeight: 30,
                  dataRowMaxHeight: 32,
                  headingRowColor: WidgetStateProperty.all(const Color(0xFFF9FAFB)),
                  columns: [
                    const DataColumn(
                      label: Text(
                        "Năm",
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5),
                      ),
                    ),
                    ...List.generate(12, (index) {
                      return DataColumn(
                        label: Text(
                          "T${index + 1}",
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5),
                        ),
                      );
                    }),
                    const DataColumn(
                      label: Text(
                        "Tổng",
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 12.5,
                          color: Color(0xFF2563EB),
                        ),
                      ),
                    ),
                  ],
                  rows:
                      selectedYears.map((year) {
                        final monthList = comparisonData?.data[year] ?? [];
                        final values =
                            monthList.map((m) => _getMetricValue(m, selectedMetric)).toList();

                        final summaryVal = _calculateSummaryValue(values, opt);

                        return DataRow(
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
                                  _formatMetricValue(val, opt),
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    color: val > 0 ? const Color(0xFF1F2937) : Colors.grey.shade400,
                                  ),
                                ),
                              );
                            }),
                            DataCell(
                              Text(
                                _formatMetricValue(summaryVal, opt),
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12.5,
                                  color: Color(0xFF2563EB),
                                ),
                              ),
                            ),
                          ],
                        );
                      }).toList(),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

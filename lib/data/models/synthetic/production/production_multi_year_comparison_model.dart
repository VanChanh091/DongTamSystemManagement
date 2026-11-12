import 'package:dongtam/data/models/synthetic/production/production_stage1_report_model.dart';
import 'package:dongtam/utils/helper/helper_model.dart';

class ProductionMultiYearComparisonModel {
  final List<int> years;
  final String target;
  final String dimensionKey;
  final Map<int, List<ProductionReportModel>> data;

  ProductionMultiYearComparisonModel({
    required this.years,
    required this.target,
    required this.dimensionKey,
    required this.data,
  });

  factory ProductionMultiYearComparisonModel.fromJson(Map<String, dynamic> json) {
    final rawYears = json['years'] as List<dynamic>? ?? [];
    final years = rawYears.map((y) => toInt(y)).toList();

    final rawData = json['data'] as Map<String, dynamic>? ?? {};
    final Map<int, List<ProductionReportModel>> mappedData = {};

    rawData.forEach((key, val) {
      final yearKey = int.tryParse(key);
      if (yearKey != null && val is List) {
        mappedData[yearKey] = val
            .map((item) => ProductionReportModel.fromJson(item as Map<String, dynamic>))
            .toList();
      }
    });

    return ProductionMultiYearComparisonModel(
      years: years,
      target: json['target']?.toString() ?? 'machine',
      dimensionKey: json['dimensionKey']?.toString() ?? 'Tất cả',
      data: mappedData,
    );
  }
}

import 'package:dongtam/data/models/synthetic/production/production_stage1_report_model.dart';
import 'package:dongtam/utils/helper/helper_model.dart';

class ProductionEntitySeriesModel {
  final String dimensionKey;
  final List<ProductionReportModel> months;

  ProductionEntitySeriesModel({
    required this.dimensionKey,
    required this.months,
  });

  factory ProductionEntitySeriesModel.fromJson(Map<String, dynamic> json) {
    final rawMonths = json['months'] as List<dynamic>? ?? [];
    return ProductionEntitySeriesModel(
      dimensionKey: json['dimensionKey']?.toString() ?? '',
      months: rawMonths
          .map((item) => ProductionReportModel.fromJson(item as Map<String, dynamic>))
          .toList(),
    );
  }
}

class ProductionEntityComparisonModel {
  final int year;
  final String target;
  final List<ProductionEntitySeriesModel> entities;

  ProductionEntityComparisonModel({
    required this.year,
    required this.target,
    required this.entities,
  });

  factory ProductionEntityComparisonModel.fromJson(Map<String, dynamic> json) {
    final rawEntities = json['entities'] as List<dynamic>? ?? [];
    return ProductionEntityComparisonModel(
      year: toInt(json['year']),
      target: json['target']?.toString() ?? 'machine',
      entities: rawEntities
          .map((item) => ProductionEntitySeriesModel.fromJson(item as Map<String, dynamic>))
          .toList(),
    );
  }
}

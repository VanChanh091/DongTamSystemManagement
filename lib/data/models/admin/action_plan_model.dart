import "package:dongtam/utils/helper/helper_model.dart";

// --- MODEL CHUẨN HÓA ---
class MetricSeries {
  final num? sum;
  final List<num?> months;

  const MetricSeries({this.sum, this.months = const []});

  num? monthAt(int index) => (index >= 0 && index < months.length) ? months[index] : null;

  factory MetricSeries.fromJson(dynamic json) {
    if (json is! Map) return const MetricSeries();
    final rawMonths = json["months"] as List? ?? [];
    return MetricSeries(
      sum: parseNum(json["sum"]),
      months: List.generate(12, (i) => i < rawMonths.length ? parseNum(rawMonths[i]) : null),
    );
  }
}

class ActionPlanModel {
  final int year;
  final Map<String, MetricSeries> sales;
  final Map<String, MetricSeries> debt;
  final Map<String, MetricSeries> planning;
  final Map<String, MetricSeries> prod;

  ActionPlanModel({
    required this.year,
    required this.sales,
    required this.debt,
    required this.planning,
    required this.prod,
  });

  static Map<String, MetricSeries> _parseTable(dynamic raw) {
    if (raw is! Map) return {};
    return raw.map((k, v) => MapEntry(k.toString(), MetricSeries.fromJson(v)));
  }

  factory ActionPlanModel.fromJson(Map<String, dynamic> json) {
    return ActionPlanModel(
      year: toInt(json["year"]),
      sales: _parseTable(json["salesTable"]),
      debt: _parseTable(json["debtTable"]),
      planning: _parseTable(json["planningTable"]),
      prod: _parseTable(json["prodTable"]),
    );
  }
}

class ActionPlanTargetPayload {
  final int month;
  final double targetRevenue;
  final double targetDebtOnTimeRate;
  final double targetOrderOnTimeRate;
  final double targetProductionCompletionRate;

  const ActionPlanTargetPayload({
    required this.month,
    required this.targetRevenue,
    required this.targetDebtOnTimeRate,
    required this.targetOrderOnTimeRate,
    required this.targetProductionCompletionRate,
  });

  Map<String, dynamic> toJson() => {
    "month": month,
    "targetRevenue": targetRevenue,
    "targetDebtOnTimeRate": targetDebtOnTimeRate,
    "targetOrderOnTimeRate": targetOrderOnTimeRate,
    "targetProductionCompletionRate": targetProductionCompletionRate,
  };
}

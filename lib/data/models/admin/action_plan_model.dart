import "package:dongtam/utils/helper/helper_model.dart";

class ActionPlanModel {
  final int year;
  final Map<String, dynamic> salesTable;
  final Map<String, dynamic> debtTable;
  final Map<String, dynamic> planningTable;
  final Map<String, dynamic> prodTable;

  ActionPlanModel({
    required this.year,
    required this.salesTable,
    required this.debtTable,
    required this.planningTable,
    required this.prodTable,
  });

  factory ActionPlanModel.fromJson(Map<String, dynamic> json) {
    return ActionPlanModel(
      year: toInt(json["year"]),
      salesTable: json["salesTable"] as Map<String, dynamic>? ?? {},
      debtTable: json["debtTable"] as Map<String, dynamic>? ?? {},
      planningTable: json["planningTable"] as Map<String, dynamic>? ?? {},
      prodTable: json["prodTable"] as Map<String, dynamic>? ?? {},
    );
  }
}

class ProductionPaperReportPayload {
  final String shiftManagement;
  final String? shiftProduction;
  final bool isPlanningReport;

  const ProductionPaperReportPayload({
    required this.shiftManagement,
    this.shiftProduction,
    required this.isPlanningReport,
  });

  Map<String, dynamic> toJson() => {
    "shiftManagement": shiftManagement,
    "shiftProduction": shiftProduction,
    "isPlanningReport": isPlanningReport,
  };
}

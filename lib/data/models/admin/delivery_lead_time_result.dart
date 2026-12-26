class DeliveryLeadTimeResult {
  final bool requiresPlanConfirm;
  final bool isRollPaper;
  final int layerCount;
  final bool isBox;
  final int paperDays;
  final int boxDays;
  final int minRequiredDays;
  final DateTime? earliestValidDate;

  const DeliveryLeadTimeResult({
    required this.requiresPlanConfirm,
    this.isRollPaper = false,
    required this.layerCount,
    required this.isBox,
    required this.paperDays,
    required this.boxDays,
    required this.minRequiredDays,
    this.earliestValidDate,
  });

  bool get hasRule => minRequiredDays > 0;
}

class DeliveryLeadTimeModel {
  final int? leadTimeId;
  String category; // "PAPER" | "BOX" | "ROLL_PAPER"
  int? layerCount;
  int minDays;
  bool isActive;
  bool isDraft;

  DeliveryLeadTimeModel({
    this.leadTimeId,
    required this.category,
    this.layerCount,
    required this.minDays,
    this.isActive = true,
    this.isDraft = false,
  });

  factory DeliveryLeadTimeModel.fromJson(Map<String, dynamic> json) {
    return DeliveryLeadTimeModel(
      leadTimeId: json["leadTimeId"] as int?,
      category: json["category"]?.toString() ?? "PAPER",
      layerCount: json["layerCount"] != null ? int.tryParse(json["layerCount"].toString()) : null,
      minDays: int.tryParse(json["minDays"]?.toString() ?? "0") ?? 0,
      isActive: json["isActive"] ?? true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      "category": category,
      "layerCount":
          category == "PAPER" ? layerCount : (category == "ROLL_PAPER" ? 2 : null),
      "minDays": minDays,
      "isActive": isActive,
    };
  }
}

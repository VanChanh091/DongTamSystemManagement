class DeliveryLeadTimeModel {
  final int? leadTimeId;
  String category; // "PAPER" | "BOX"
  int? layerCount;
  int minDays;
  bool isActive;
  String? note;
  bool isDraft;

  DeliveryLeadTimeModel({
    this.leadTimeId,
    required this.category,
    this.layerCount,
    required this.minDays,
    this.isActive = true,
    this.note,
    this.isDraft = false,
  });

  factory DeliveryLeadTimeModel.fromJson(Map<String, dynamic> json) {
    return DeliveryLeadTimeModel(
      leadTimeId: json["leadTimeId"] as int?,
      category: json["category"]?.toString() ?? "PAPER",
      layerCount: json["layerCount"] != null ? int.tryParse(json["layerCount"].toString()) : null,
      minDays: int.tryParse(json["minDays"]?.toString() ?? "0") ?? 0,
      isActive: json["isActive"] ?? true,
      note: json["note"]?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      "category": category,
      "layerCount": category == "PAPER" ? layerCount : null,
      "minDays": minDays,
      "isActive": isActive,
      "note": note?.trim(),
    };
  }
}

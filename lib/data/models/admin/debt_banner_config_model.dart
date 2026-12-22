class DebtBannerConfigModel {
  final int? bannerConfigId;
  final String bannerKey;
  String title;
  final String? description;

  DebtBannerConfigModel({
    this.bannerConfigId,
    required this.bannerKey,
    required this.title,
    this.description,
  });

  factory DebtBannerConfigModel.fromJson(Map<String, dynamic> json) {
    return DebtBannerConfigModel(
      bannerConfigId: json["bannerConfigId"] as int?,
      bannerKey: json["bannerKey"]?.toString() ?? "",
      title: json["title"]?.toString() ?? "",
      description: json["description"]?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      "bannerKey": bannerKey,
      "title": title.trim(),
      if (description != null) "description": description,
    };
  }
}

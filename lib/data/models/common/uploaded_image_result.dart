class UploadedImageResult {
  final String imageUrl;
  final String publicId;

  const UploadedImageResult({required this.imageUrl, required this.publicId});

  Map<String, String> toJson() => {
    "imageUrl": imageUrl,
    "publicId": publicId,
  };
}

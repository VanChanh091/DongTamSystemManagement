import 'package:dio/dio.dart';
import 'package:dongtam/data/models/common/uploaded_image_result.dart';
import 'package:dongtam/utils/handleError/dio_client.dart';
import 'package:dongtam/utils/logger/app_logger.dart';
import 'package:dongtam/utils/storage/secure_storage_service.dart';
import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;

Uint8List _compressImageSync(Uint8List bytes) {
  final img.Image? decoded = img.decodeImage(bytes);
  if (decoded == null) return Uint8List(0);

  img.Image resized = decoded.width > 1200 ? img.copyResize(decoded, width: 1200) : decoded;

  return Uint8List.fromList(img.encodeJpg(resized, quality: 85));
}

class UploadCloudinaryService {
  final Dio dioService = DioClient().dio;
  final SecureStorageService secureStorage = SecureStorageService();

  Future<UploadedImageResult?> uploadToCloudinary({
    required String folderName,
    required List<int> imageBytes,
    required Function(double) onProgress,
    String fileName = "order_image.jpg",
  }) async {
    try {
      // --- BƯỚC 1: nén và convert ảnh ---
      AppLogger.i("Dung lượng gốc: ${(imageBytes.length / 1024).toStringAsFixed(2)} KB");

      final Uint8List rawBytes = Uint8List.fromList(imageBytes);
      final Uint8List compressedBytes = await compute(_compressImageSync, rawBytes);

      if (compressedBytes.isEmpty) {
        AppLogger.e("Không thể nén ảnh");
        return null;
      }

      AppLogger.i(
        "Dung lượng sau nén (JPG 80%): ${(compressedBytes.length / 1024).toStringAsFixed(2)} KB",
      );

      // --- BƯỚC 2: lấy signature cloudinary ---
      final token = await SecureStorageService().getToken();
      final sigRes = await dioService.get(
        "/api/order/get-signature",
        queryParameters: {"folder": folderName},
        options: Options(
          headers: {'Authorization': 'Bearer $token', 'Content-Type': 'application/json'},
        ),
      );
      final sigData = sigRes.data;

      // BƯỚC 3: Upload lên Cloudinary (KHÔNG DÙNG JWT)
      final Dio cloudinaryDio = Dio();

      final String cloudName = sigData['cloudName'];
      final String uploadUrl = "https://api.cloudinary.com/v1_1/$cloudName/image/upload";

      FormData formData = FormData.fromMap({
        "file": MultipartFile.fromBytes(compressedBytes, filename: fileName),
        "api_key": sigData['apiKey'],
        "timestamp": sigData['timestamp'],
        "signature": sigData['signature'],
        "folder": sigData['folder'],
      });

      final response = await cloudinaryDio.post(
        uploadUrl,
        data: formData,
        onSendProgress: (sent, total) {
          onProgress(sent / total);
        },
      );

      // print('Cloudinary response: ${response.data}');

      final imageUrl = response.data['secure_url']?.toString() ?? "";
      final publicId = response.data['public_id']?.toString() ?? "";
      if (imageUrl.isEmpty || publicId.isEmpty) return null;

      return UploadedImageResult(imageUrl: imageUrl, publicId: publicId);
    } catch (e) {
      if (e is DioException) {
        AppLogger.e("Lỗi Cloudinary: ${e.response?.data}");
      }
      AppLogger.e("Upload error: $e");
      return null;
    }
  }

  Future<List<UploadedImageResult>?> uploadMultipleToCloudinary({
    required String folderName,
    required List<Uint8List> imageBytesList,
    required Function(double) onProgress,
    String fileNamePrefix = "credit_request_image",
  }) async {
    if (imageBytesList.isEmpty) return [];

    final List<UploadedImageResult> results = [];
    final int total = imageBytesList.length;

    for (int i = 0; i < total; i++) {
      final result = await uploadToCloudinary(
        folderName: folderName,
        imageBytes: imageBytesList[i],
        fileName: "${fileNamePrefix}_${i + 1}.jpg",
        onProgress: (singleProgress) {
          final overall = (i + singleProgress) / total;
          onProgress(overall.clamp(0.0, 1.0));
        },
      );

      if (result == null) {
        return null;
      }

      results.add(result);
    }

    return results;
  }
}

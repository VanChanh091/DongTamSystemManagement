import "dart:io";
import "dart:typed_data";

import "package:dio/dio.dart";
import "package:dongtam/data/controller/user_controller.dart";
import "package:dongtam/utils/handleError/api_exception.dart";
import "package:dongtam/utils/handleError/dio_client.dart";
import "package:dongtam/utils/logger/app_logger.dart";
import "package:dongtam/utils/storage/secure_storage_service.dart";
import "package:file_picker/file_picker.dart";
import "package:get/get.dart" hide FormData, MultipartFile;

class HelperService {
  final Dio dioService = DioClient().dio;

  void handleDioException(DioException e, String defaultMessage) {
    if (e.response != null) {
      final data = e.response?.data;
      final mapData = data is Map ? data : null;
      throw ApiException(
        status: e.response?.statusCode,
        message: mapData?["message"]?.toString() ?? defaultMessage,
        errorCode: mapData?["errorCode"]?.toString(),
      );
    } else {
      throw Exception("Network Error: ${e.message}");
    }
  }

  Never _throwGetError(String endpoint, Object error, StackTrace stackTrace) {
    AppLogger.e("Failed to load data from $endpoint", error: error, stackTrace: stackTrace);

    if (error is ApiException) throw error;

    if (error is DioException) {
      if (error.response?.statusCode == 403) {
        throw ApiException(
          status: 403,
          message: "Bạn không có quyền truy cập trang này",
          errorCode: "NO_PERMISSION",
        );
      }
      handleDioException(error, "Không thể tải dữ liệu");
    }

    throw Exception("Không thể tải dữ liệu");
  }

  //get data pagination
  Future<Map<String, dynamic>> fetchPaginatedData<T>({
    required String endpoint,
    required Map<String, dynamic> queryParameters,
    required T Function(Map<String, dynamic>) fromJson,
    required String dataKey,
    String? totalKey,
    String? listKey,
  }) async {
    try {
      final token = await SecureStorageService().getToken();

      final response = await dioService.get(
        "/api/$endpoint",
        queryParameters: queryParameters,
        options: Options(
          headers: {"Authorization": "Bearer $token", "Content-Type": "application/json"},
        ),
      );

      final data = response.data;
      final rawList = data["data"] as List;

      final items = rawList.map((json) => fromJson(json as Map<String, dynamic>)).toList();

      final result = <String, dynamic>{
        dataKey: items,
        "totalPages": data["totalPages"] ?? 1,
        "currentPage": data["currentPage"] ?? 1,
      };

      // Tự động map tất cả các key trả về từ API (những key như tổng tiền, extra value, v.v)
      data.forEach((key, value) {
        if (key != "data" && key != "totalPages" && key != "currentPage" && key != "message") {
          result[key] = value;
        }
      });

      if (totalKey != null && totalKey.isNotEmpty) {
        result[totalKey] = data[totalKey] ?? 0;
      }

      return result;
    } catch (e, s) {
      _throwGetError(endpoint, e, s);
    }
  }

  //get all data
  Future<List<T>> fetchingData<T>({
    required String endpoint,
    required T Function(Map<String, dynamic>) fromJson,
    Map<String, dynamic> queryParameters = const {},
  }) async {
    try {
      final token = await SecureStorageService().getToken();

      final response = await dioService.get(
        "/api/$endpoint",
        queryParameters: queryParameters,
        options: Options(
          headers: {"Authorization": "Bearer $token", "Content-Type": "application/json"},
        ),
      );

      final data = response.data["data"] as List;

      return data.map((json) => fromJson(json as Map<String, dynamic>)).toList();
    } catch (e, s) {
      _throwGetError(endpoint, e, s);
    }
  }

  //get list data
  Future<T?> fetchingSingleListData<T>({
    required String endpoint,
    required Map<String, dynamic> queryParameters,
    required T Function(Map<String, dynamic>) fromJson,
  }) async {
    try {
      final token = await SecureStorageService().getToken();

      final response = await dioService.get(
        "/api/$endpoint",
        queryParameters: queryParameters,
        options: Options(
          headers: {"Authorization": "Bearer $token", "Content-Type": "application/json"},
        ),
      );

      final data = response.data["data"];
      if (data == null) return null;

      if (data is Map<String, dynamic>) {
        return fromJson(data);
      }

      return null;
    } catch (e, s) {
      _throwGetError(endpoint, e, s);
    }
  }

  //get 1 data
  Future<T?> fetchSingleData<T>({
    required String endpoint,
    required Map<String, dynamic> queryParameters,
    required T Function(dynamic json) parser,
  }) async {
    try {
      final token = await SecureStorageService().getToken();

      final response = await dioService.get(
        "/api/$endpoint",
        queryParameters: queryParameters,
        options: Options(
          headers: {"Authorization": "Bearer $token", "Content-Type": "application/json"},
        ),
      );

      final rawData = response.data;
      if (rawData == null) return null;

      final data = (rawData is Map<String, dynamic> && rawData.containsKey("data"))
          ? rawData["data"]
          : rawData;
      if (data == null) return null;

      return parser(data);
    } catch (e, s) {
      _throwGetError(endpoint, e, s);
    }
  }

  //add item
  Future<bool> addItem({
    required String endpoint,
    Map<String, dynamic>? queryParameters,
    dynamic body, //tự động parse body thành Map<String, dynamic> nếu là object, hỗ trợ cả List
  }) async {
    try {
      final token = await SecureStorageService().getToken();

      await dioService.post(
        "/api/$endpoint",
        queryParameters: queryParameters,
        data: body,
        options: Options(
          headers: {"Authorization": "Bearer $token", "Content-Type": "application/json"},
        ),
      );

      return true;
    } on DioException catch (e) {
      handleDioException(e, "Lỗi khi thêm dữ liệu");
      return false;
    } catch (e, s) {
      AppLogger.e("Failed to add item", error: e, stackTrace: s);
      throw Exception("Failed to add item: $e");
    }
  }

  //update item
  Future<bool> updateItem({
    required String endpoint,
    Map<String, dynamic>? queryParameters,
    dynamic body,
  }) async {
    try {
      final token = await SecureStorageService().getToken();

      await dioService.put(
        "/api/$endpoint",
        queryParameters: queryParameters,
        data: body,
        options: Options(
          headers: {"Authorization": "Bearer $token", "Content-Type": "application/json"},
        ),
      );

      return true;
    } on DioException catch (e) {
      handleDioException(e, "Lỗi khi cập nhật dữ liệu");
      return false;
    } catch (e, s) {
      AppLogger.e("Failed to update item", error: e, stackTrace: s);
      throw Exception("Failed to update item: $e");
    }
  }

  //delete item
  Future<bool> deleteItem({
    required String endpoint,
    required Map<String, dynamic> queryParameters,
  }) async {
    try {
      final token = await SecureStorageService().getToken();
      if (token == null) {
        throw Exception("Token not found");
      }

      await dioService.delete(
        "/api/$endpoint",
        queryParameters: queryParameters,
        options: Options(
          headers: {"Authorization": "Bearer $token", "Content-Type": "application/json"},
        ),
      );
      return true;
    } on DioException catch (e) {
      handleDioException(e, "Lỗi khi xóa dữ liệu");
      return false;
    } catch (e, s) {
      AppLogger.e("Failed to delete item", error: e, stackTrace: s);
      throw Exception("Failed to delete item: $e");
    }
  }

  //helper export
  Future<File?> saveExcelFile({
    required List<int> bytes,
    required String fileNamePrefix,
    DateTime? dateTime,
  }) async {
    if (Get.isRegistered<UserController>() && Get.find<UserController>().isReadOnly) {
      AppLogger.w("Blocked saveExcelFile for read-only role");
      return null;
    }
    try {
      // Cho người dùng chọn thư mục lưu
      final dirPath = await FilePicker.platform.getDirectoryPath();
      if (dirPath == null) return null;

      // Tạo file name
      final now = dateTime ?? DateTime.now();
      final fileName = "${fileNamePrefix}_${now.toIso8601String().split("T")[0]}.xlsx";
      final file = File("$dirPath/$fileName");

      // Ghi dữ liệu
      await file.writeAsBytes(bytes, flush: true);
      AppLogger.i("File saved to: ${file.path}");
      return file;
    } catch (e) {
      AppLogger.e("Error saving file: $e");
      return null;
    }
  }

  /// Lưu dữ liệu byte PDF có sẵn trong RAM xuống ổ cứng máy tính
  Future<File?> savePdfBytesToFile({
    required Uint8List bytes,
    required String defaultFileName,
  }) async {
    if (Get.isRegistered<UserController>() && Get.find<UserController>().isReadOnly) {
      AppLogger.w("Blocked savePdfBytesToFile for read-only role");
      return null;
    }
    try {
      final dirPath = await FilePicker.platform.getDirectoryPath();
      if (dirPath == null) return null;

      final file = File("$dirPath/$defaultFileName");
      await file.writeAsBytes(bytes, flush: true);
      AppLogger.i("Đã lưu file PDF tại: ${file.path}");
      return file;
    } catch (e, s) {
      AppLogger.e("Lỗi lưu file PDF", error: e, stackTrace: s);
      return null;
    }
  }

  //import file
  Future<bool> importFile({required String endpoint, required String filePath}) async {
    if (Get.isRegistered<UserController>() && Get.find<UserController>().isReadOnly) {
      AppLogger.w("Blocked importFile for read-only role");
      return false;
    }
    try {
      FormData formData = FormData.fromMap({
        "file": await MultipartFile.fromFile(filePath, filename: filePath.split("/").last),
      });

      await dioService.post(
        "/api/$endpoint",
        data: formData,
        options: Options(headers: {"Content-Type": "multipart/form-data"}),
      );

      AppLogger.i("File imported successfully: $filePath");

      return true;
    } catch (e) {
      AppLogger.e("Error import file: $e");
      return false;
    }
  }
}

import 'dart:io';
import 'dart:typed_data';
import 'package:dongtam/utils/handleError/dio_client.dart';
import 'package:dongtam/utils/helper/helper_service.dart';
import 'package:dongtam/utils/logger/app_logger.dart';
import 'package:http_parser/http_parser.dart';
import 'package:dio/dio.dart';
import 'package:dongtam/data/models/product/product_model.dart';
import 'package:dongtam/utils/storage/secure_storage_service.dart';
import 'dart:convert';

class ProductService {
  final Dio dioService = DioClient().dio;

  static const Duration _cacheTtl = Duration(minutes: 2);
  static List<ProductModel>? _cachedAllProducts;
  static DateTime? _cacheFetchedAt;
  static Future<List<ProductModel>>? _inFlightAllProducts;

  static void invalidateAllProductsCache() {
    _cachedAllProducts = null;
    _cacheFetchedAt = null;
  }

  /// Lấy toàn bộ sản phẩm có cache in-memory để tránh gọi noPaging lặp lại khi mở dialog.
  Future<List<ProductModel>> getCachedAllProducts({bool forceRefresh = false}) async {
    final now = DateTime.now();
    if (!forceRefresh &&
        _cachedAllProducts != null &&
        _cacheFetchedAt != null &&
        now.difference(_cacheFetchedAt!) < _cacheTtl) {
      return _cachedAllProducts!;
    }

    if (!forceRefresh && _inFlightAllProducts != null) {
      return _inFlightAllProducts!;
    }

    final future = () async {
      try {
        final result = await getProducts(noPaging: true);
        final list = result["products"];
        final products = list is List<ProductModel> ? list : <ProductModel>[];
        _cachedAllProducts = products;
        _cacheFetchedAt = DateTime.now();
        return products;
      } finally {
        _inFlightAllProducts = null;
      }
    }();

    _inFlightAllProducts = future;
    return future;
  }

  // get all and search
  Future<Map<String, dynamic>> getProducts({
    String? field,
    String? keyword,
    bool noPaging = false,
    int? page,
    int? pageSize,
  }) async {
    return HelperService().fetchPaginatedData<ProductModel>(
      endpoint: "product",
      queryParameters: {
        'field': field,
        'keyword': keyword,
        'noPaging': noPaging,
        'page': page,
        'pageSize': pageSize,
      },
      fromJson: (json) => ProductModel.fromJson(json),
      dataKey: 'products',
    );
  }

  //add product
  Future<bool> addProduct({
    required String prefix,
    required Map<String, dynamic> product,
    Uint8List? imageBytes,
  }) async {
    try {
      final token = await SecureStorageService().getToken();
      if (token == null) {
        throw Exception('Token not found');
      }

      final formData = FormData.fromMap({
        'prefix': prefix,
        'product': jsonEncode(product),
        if (imageBytes != null)
          'productImage': MultipartFile.fromBytes(
            imageBytes,
            filename: 'product.webp',
            contentType: MediaType('image', 'webp'),
          ),
      });

      await dioService.post(
        '/api/product/',
        data: formData,
        options: Options(
          headers: {'Authorization': 'Bearer $token', 'Content-Type': 'multipart/form-data'},
        ),
      );

      invalidateAllProductsCache();
      return true;
    } on DioException catch (e) {
      HelperService().handleDioException(e, "Lỗi khi thêm dữ liệu");
      return false;
    } catch (e, s) {
      AppLogger.e("Failed to add product", error: e, stackTrace: s);
      throw Exception('Failed to add product: $e');
    }
  }

  //update product
  Future<bool> updateProductById({
    required String productId,
    required Map<String, dynamic> productUpdated,
    Uint8List? imageBytes,
  }) async {
    try {
      final token = await SecureStorageService().getToken();
      if (token == null) {
        throw Exception('Token not found');
      }

      FormData formData = FormData.fromMap({
        ...productUpdated,
        if (imageBytes != null)
          'productImage': MultipartFile.fromBytes(
            imageBytes,
            filename: 'product.webp',
            contentType: MediaType('image', 'webp'),
          ),
      });

      await dioService.put(
        '/api/product',
        queryParameters: {'productId': productId},
        data: formData,
        options: Options(
          headers: {'Authorization': 'Bearer $token', 'Content-Type': 'multipart/form-data'},
        ),
      );

      invalidateAllProductsCache();
      return true;
    } catch (e, s) {
      AppLogger.e("Failed to update product", error: e, stackTrace: s);
      throw Exception('Failed to update product: $e');
    }
  }

  //delete product
  Future<bool> deleteProduct({required String productId}) async {
    final ok = await HelperService().deleteItem(
      endpoint: "product",
      queryParameters: {'productId': productId},
    );
    if (ok) invalidateAllProductsCache();
    return ok;
  }

  //export product
  Future<File?> exportExcelProduct({String? typeProduct, bool all = false}) async {
    try {
      final token = await SecureStorageService().getToken();

      final Map<String, dynamic> body = {"all": all};

      if (typeProduct != null) {
        body["typeProduct"] = typeProduct;
      }

      final response = await dioService.post(
        "/api/product/export",
        data: body,
        options: Options(
          headers: {'Authorization': 'Bearer $token', 'Content-Type': 'application/json'},
          responseType: ResponseType.bytes,
        ),
      );

      if (response.statusCode == 200) {
        return await HelperService().saveExcelFile(
          bytes: response.data as List<int>,
          fileNamePrefix: "product",
        );
      } else {
        AppLogger.w("Export failed with statusCode: ${response.statusCode}");
        return null;
      }
    } catch (e, s) {
      AppLogger.e("failed to export product", error: e, stackTrace: s);
      return null;
    }
  }
}

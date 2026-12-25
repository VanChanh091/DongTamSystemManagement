import 'dart:convert';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:dongtam/data/models/order/model_helper/paper_classification_item.dart';
import 'package:dongtam/data/models/order/order_model.dart';
import 'package:dongtam/utils/handleError/dio_client.dart';
import 'package:dongtam/utils/helper/helper_service.dart';
import 'package:dongtam/utils/logger/app_logger.dart';
import 'package:dongtam/utils/storage/secure_storage_service.dart';
import 'package:http_parser/http_parser.dart';

class OrderService {
  final Dio dioService = DioClient().dio;

  static const Duration _paperCodeCacheTtl = Duration(minutes: 5);
  static List<PaperClassificationItem>? _cachedPaperCodes;
  static DateTime? _paperCodeFetchedAt;
  static Future<List<PaperClassificationItem>>? _inFlightPaperCodes;

  static void invalidatePaperCodeCache() {
    _cachedPaperCodes = null;
    _paperCodeFetchedAt = null;
  }

  //========================= ORDER AUTOCOMPLETE ==============================
  Future<List<OrderModel>> getOrderIdRaw({required String orderId}) async {
    return HelperService().fetchingData<OrderModel>(
      endpoint: "order/order-id-raw",
      queryParameters: {'orderId': orderId},
      fromJson: (json) => OrderModel.fromJson(json),
    );
  }

  Future<OrderModel?> getOrderDetail({required String orderId}) async {
    return HelperService().fetchSingleData(
      endpoint: "order/order-detail",
      queryParameters: {'orderId': orderId},
      parser: (json) => OrderModel.fromJson(json as Map<String, dynamic>),
    );
  }

  //======================= PAPER CODE FOR STRUCTURE ==========================
  Future<List<PaperClassificationItem>> getPaperCodeForStructure({
    bool forceRefresh = false,
  }) async {
    final now = DateTime.now();
    if (!forceRefresh &&
        _cachedPaperCodes != null &&
        _paperCodeFetchedAt != null &&
        now.difference(_paperCodeFetchedAt!) < _paperCodeCacheTtl) {
      return _cachedPaperCodes!;
    }

    if (!forceRefresh && _inFlightPaperCodes != null) {
      return _inFlightPaperCodes!;
    }

    final future = () async {
      try {
        final items = await HelperService().fetchingData<PaperClassificationItem>(
          endpoint: "order/paper-code",
          fromJson: (json) => PaperClassificationItem.fromJson(json),
        );
        _cachedPaperCodes = items;
        _paperCodeFetchedAt = DateTime.now();
        return items;
      } finally {
        _inFlightPaperCodes = null;
      }
    }();

    _inFlightPaperCodes = future;
    return future;
  }

  //=============================== ORDER ====================================

  //get Order Accept And Planning and search
  Future<Map<String, dynamic>> getOrderAcceptted({
    String? field,
    String? keyword,
    bool ownOnly = false,
  }) async {
    return HelperService().fetchPaginatedData<OrderModel>(
      endpoint: "order/accept",
      queryParameters: {'field': field, 'keyword': keyword, 'ownOnly': ownOnly},
      fromJson: (json) => OrderModel.fromJson(json),
      dataKey: 'orders',
    );
  }

  //get Order Pending And Reject
  Future<List<OrderModel>> getOrderPendingAndReject({bool ownOnly = false}) async {
    return HelperService().fetchingData<OrderModel>(
      endpoint: "order/pending-reject",
      queryParameters: {'ownOnly': ownOnly},
      fromJson: (json) => OrderModel.fromJson(json),
    );
  }

  Future<List<OrderModel>> getPendingOrdersByCustomer({required String customerId}) async {
    return HelperService().fetchingData<OrderModel>(
      endpoint: "order/pending-by-customer",
      queryParameters: {'customerId': customerId},
      fromJson: (json) => OrderModel.fromJson(json),
    );
  }

  //add order
  Future<Map<String, dynamic>> addOrders({
    required Map<String, dynamic> orderData,
    Uint8List? imageBytes,
  }) async {
    try {
      final token = await SecureStorageService().getToken();

      final formData = FormData.fromMap({
        'orderData': jsonEncode(orderData),
        if (imageBytes != null)
          'orderImage': MultipartFile.fromBytes(
            imageBytes,
            filename: 'order.webp',
            contentType: MediaType('image', 'webp'),
          ),
      });

      final response = await dioService.post(
        "/api/order",
        data: formData,
        options: Options(
          headers: {'Authorization': 'Bearer $token', 'Content-Type': 'application/json'},
        ),
      );

      if (response.statusCode == 201) {
        if (response.data is Map<String, dynamic>) {
          return response.data;
        } else {
          throw Exception("Invalid response format from server");
        }
      } else {
        throw Exception(
          'Thêm đơn hàng thất bại: ${response.statusCode} - ${response.statusMessage}',
        );
      }
    } on DioException catch (e) {
      HelperService().handleDioException(e, "Lỗi khi thêm dữ liệu");
      return {'success': false, 'message': 'Lỗi khi thêm dữ liệu: ${e.message}'};
    } catch (e, s) {
      AppLogger.e("Failed to add order", error: e, stackTrace: s);
      throw Exception('Failed to add order: $e');
    }
  }

  //update order
  Future<bool> updateOrder({
    required String orderId,
    required Map<String, dynamic> orderUpdated,
    Uint8List? imageBytes,
  }) async {
    try {
      final token = await SecureStorageService().getToken();

      final formData = FormData.fromMap({
        'orderData': jsonEncode(orderUpdated),
        if (imageBytes != null)
          'orderImage': MultipartFile.fromBytes(
            imageBytes,
            filename: 'order.webp',
            contentType: MediaType('image', 'webp'),
          ),
      });

      await dioService.put(
        "/api/order",
        queryParameters: {'orderId': orderId},
        data: formData,
        options: Options(
          headers: {'Authorization': 'Bearer $token', 'Content-Type': 'multipart/form-data'},
        ),
      );

      return true;
    } catch (e, s) {
      AppLogger.e("Failed to update order", error: e, stackTrace: s);
      throw Exception('Failed to update order: $e');
    }
  }

  //delete order
  Future<bool> deleteOrder({required String orderId}) async {
    return HelperService().deleteItem(endpoint: 'order', queryParameters: {'orderId': orderId});
  }
}

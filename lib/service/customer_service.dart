import 'dart:io';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:dongtam/data/models/customer/customer_model.dart';
import 'package:dongtam/data/models/user/user_user_model.dart';
import 'package:dongtam/utils/handleError/dio_client.dart';
import 'package:dongtam/utils/helper/helper_service.dart';
import 'package:dongtam/utils/logger/app_logger.dart';
import 'package:dongtam/utils/storage/secure_storage_service.dart';

class CustomerService {
  final Dio dioService = DioClient().dio;

  static const Duration _cacheTtl = Duration(minutes: 2);
  static List<CustomerModel>? _cachedAllCustomers;
  static DateTime? _cacheFetchedAt;
  static Future<List<CustomerModel>>? _inFlightAllCustomers;

  static void invalidateAllCustomersCache() {
    _cachedAllCustomers = null;
    _cacheFetchedAt = null;
  }

  /// Lấy toàn bộ khách hàng có cache in-memory để phục vụ gợi ý autocomplete tức thì.
  Future<List<CustomerModel>> getCachedAllCustomers({bool forceRefresh = false}) async {
    final now = DateTime.now();
    if (!forceRefresh &&
        _cachedAllCustomers != null &&
        _cacheFetchedAt != null &&
        now.difference(_cacheFetchedAt!) < _cacheTtl) {
      return _cachedAllCustomers!;
    }

    if (!forceRefresh && _inFlightAllCustomers != null) {
      return _inFlightAllCustomers!;
    }

    final future = () async {
      try {
        final result = await getCustomers(noPaging: true);
        final list = result["customers"];
        final customers = list is List<CustomerModel> ? list : <CustomerModel>[];
        _cachedAllCustomers = customers;
        _cacheFetchedAt = DateTime.now();
        return customers;
      } finally {
        _inFlightAllCustomers = null;
      }
    }();

    _inFlightAllCustomers = future;
    return future;
  }

  /// Lấy chi tiết 1 khách hàng (kèm thông tin công nợ quá hạn / mức cọc tối thiểu).
  Future<CustomerModel?> getCustomerById(String customerId) async {
    final trimmed = customerId.trim();
    if (trimmed.isEmpty) return null;
    final result = await getCustomers(field: "customerId", keyword: trimmed);
    final customers = result["customers"];
    if (customers is List<CustomerModel>) {
      for (final c in customers) {
        if (c.customerId.trim().toUpperCase() == trimmed.toUpperCase()) {
          return c;
        }
      }
    }
    return null;
  }

  // get all and search
  Future<Map<String, dynamic>> getCustomers({
    String? field,
    String? keyword,
    int? page,
    int? pageSize,
    bool noPaging = false,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    return HelperService().fetchPaginatedData<CustomerModel>(
      endpoint: "customer",
      queryParameters: {
        'noPaging': noPaging,
        if (page != null) 'page': page,
        if (pageSize != null) 'pageSize': pageSize,
        if (field != null) 'field': field,
        if (keyword != null) 'keyword': keyword,
        if (startDate != null) 'startDate': startDate.toIso8601String(),
        if (endDate != null) 'endDate': endDate.toIso8601String(),
      },
      fromJson: (json) => CustomerModel.fromJson(json),
      dataKey: 'customers',
    );
  }

  Future<List<UserUserModel>> getUserSales() async {
    return HelperService().fetchingData<UserUserModel>(
      endpoint: "customer/user-sales",
      queryParameters: const {},
      fromJson: (json) => UserUserModel.fromJson(json),
    );
  }

  // add customer
  Future<bool> addCustomer({required Map<String, dynamic> customerData}) async {
    final ok = await HelperService().addItem(endpoint: "customer", body: customerData);
    if (ok) invalidateAllCustomersCache();
    return ok;
  }

  // update customer
  Future<bool> updateCustomer({
    required String customerId,
    required Map<String, dynamic> updateCustomer,
  }) async {
    final ok = await HelperService().updateItem(
      endpoint: "customer",
      queryParameters: {"customerId": customerId},
      body: updateCustomer,
    );
    if (ok) invalidateAllCustomersCache();
    return ok;
  }

  // delete customer
  Future<bool> deleteCustomer({required String customerId}) async {
    final ok = await HelperService().deleteItem(
      endpoint: "customer",
      queryParameters: {"customerId": customerId},
    );
    if (ok) invalidateAllCustomersCache();
    return ok;
  }

  //export customer
  Future<File?> exportExcelCustomer({
    DateTime? fromDate,
    DateTime? toDate,
    bool all = false,
  }) async {
    try {
      final token = await SecureStorageService().getToken();

      final Map<String, dynamic> body = {"all": all};

      if (fromDate != null && toDate != null) {
        body["fromDate"] = fromDate.toIso8601String();
        body["toDate"] = toDate.toIso8601String();
      }

      final response = await dioService.post(
        "/api/customer/export",
        data: body,
        options: Options(
          headers: {'Authorization': 'Bearer $token', 'Content-Type': 'application/json'},
          responseType: ResponseType.bytes,
        ),
      );

      if (response.statusCode == 200) {
        return await HelperService().saveExcelFile(
          bytes: response.data as List<int>,
          fileNamePrefix: "customer",
        );
      } else {
        AppLogger.w("Export failed with statusCode: ${response.statusCode}");
        return null;
      }
    } catch (e, s) {
      AppLogger.e("failed to export customer", error: e, stackTrace: s);
      return null;
    }
  }

  /// Lấy dữ liệu byte PDF phiếu thông tin khách hàng để hiển thị Preview
  Future<Uint8List?> getCustomerPdfBytes({required String customerId}) async {
    try {
      final token = await SecureStorageService().getToken();

      final response = await dioService.post(
        "/api/customer/export-pdf",
        data: {"customerId": customerId},
        options: Options(
          headers: {"Authorization": "Bearer $token", "Content-Type": "application/json"},
          responseType: ResponseType.bytes,
        ),
      );

      if (response.statusCode == 200) {
        return Uint8List.fromList(response.data as List<int>);
      }
      return null;
    } catch (e, s) {
      AppLogger.e("failed to get customer pdf bytes", error: e, stackTrace: s);
      return null;
    }
  }
}

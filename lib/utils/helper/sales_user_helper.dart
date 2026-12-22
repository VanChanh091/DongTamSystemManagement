import "package:dongtam/service/customer_service.dart";
import "package:dongtam/utils/logger/app_logger.dart";

class SalesUserDropdownData {
  final List<String> items;
  final Map<String, String?> userIdMap;

  const SalesUserDropdownData({required this.items, required this.userIdMap});
}

/// Rút gọn họ tên còn 2 từ cuối (nếu tên <= 2 từ thì giữ nguyên)
String getShortName(String fullName) {
  final parts = fullName.trim().split(RegExp(r"\s+"));
  if (parts.length <= 2) {
    return fullName.trim();
  }
  return parts.sublist(parts.length - 2).join(" ");
}

/// Tải danh sách nhân viên sale phục vụ dropdown ("Tất cả" + tên rút gọn)
Future<SalesUserDropdownData?> fetchSalesUserDropdownData() async {
  try {
    final users = await CustomerService().getUserSales();
    final Map<String, String?> newMap = {"Tất cả": null};
    final List<String> newItems = ["Tất cả"];

    for (final user in users) {
      final name = user.fullName?.trim();
      if (name != null && name.isNotEmpty) {
        final shortName = getShortName(name);
        final label = newMap.containsKey(shortName) ? name : shortName;

        if (!newMap.containsKey(label)) {
          newItems.add(label);
          newMap[label] = user.userId.toString();
        }
      }
    }

    return SalesUserDropdownData(items: newItems, userIdMap: newMap);
  } catch (e, s) {
    AppLogger.e("Lỗi tải danh sách nhân viên sale: $e", error: e, stackTrace: s);
    return null;
  }
}

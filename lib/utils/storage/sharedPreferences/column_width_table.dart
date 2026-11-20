import 'package:shared_preferences/shared_preferences.dart';
import 'package:syncfusion_flutter_datagrid/datagrid.dart';

class ColumnWidthTable {
  static const String _prefix = 'columnWidth_';
  static final Map<String, Map<String, double>> _cache = {};

  /// Lưu width của 1 cột cụ thể
  static Future<void> saveWidth({
    required String tableKey,
    required String columnName,
    required double width,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final fullKey = '$_prefix${tableKey}_$columnName';

    // Cập nhật cache
    _cache[tableKey] ??= {};
    _cache[tableKey]![columnName] = width;

    // Lưu xuống disk
    await prefs.setDouble(fullKey, width);
  }

  /// Load width của các cột (nếu có trong SharedPreferences)
  static Future<Map<String, double>> loadWidths({
    required String tableKey,
    required List<GridColumn> columns,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final Map<String, double> result = {};

    _cache[tableKey] ??= {};

    // 1. Quét toàn bộ key đã lưu trong SharedPreferences của tableKey này
    final tablePrefix = '$_prefix${tableKey}_';
    for (final key in prefs.getKeys()) {
      if (key.startsWith(tablePrefix)) {
        final colName = key.substring(tablePrefix.length);
        final savedWidth = prefs.getDouble(key);
        if (savedWidth != null) {
          result[colName] = savedWidth;
          _cache[tableKey]![colName] = savedWidth;
        }
      }
    }

    // 2. Bổ sung các cột truyền vào nếu chưa có trong SharedPreferences
    for (final col in columns) {
      if (!result.containsKey(col.columnName)) {
        final cachedWidth = _cache[tableKey]![col.columnName];
        final finalWidth = cachedWidth ?? col.width;
        result[col.columnName] = finalWidth;
        _cache[tableKey]![col.columnName] = finalWidth;
      }
    }

    return result;
  }

  static List<GridColumn> applySavedWidths({
    required List<GridColumn> columns,
    required Map<String, double> widths,
    required double zoom,
    String? tableKey,
  }) {
    final cached = (tableKey != null) ? _cache[tableKey] : null;
    return columns.map((c) {
      final savedW = widths[c.columnName] ?? cached?[c.columnName] ?? c.width;
      return GridColumn(
        columnName: c.columnName,
        label: c.label,
        width: (!savedW.isNaN) ? savedW * zoom : double.nan,
        visible: c.visible,
      );
    }).toList();
  }

  static void clearCache([String? tableKey]) {
    if (tableKey != null) {
      _cache.remove(tableKey);
    } else {
      _cache.clear();
    }
  }
}

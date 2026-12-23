import "package:dongtam/data/models/admin/delivery_lead_time_model.dart";

class DeliveryLeadTimeResult {
  final bool requiresPlanConfirm;
  final bool isRollPaper;
  final int layerCount;
  final bool isBox;
  final int paperDays;
  final int boxDays;
  final int minRequiredDays;
  final double workingDays;
  final DateTime? earliestValidDate;

  const DeliveryLeadTimeResult({
    required this.requiresPlanConfirm,
    this.isRollPaper = false,
    required this.layerCount,
    required this.isBox,
    required this.paperDays,
    required this.boxDays,
    required this.minRequiredDays,
    required this.workingDays,
    this.earliestValidDate,
  });

  bool get hasRule => minRequiredDays > 0;
}

class DeliveryLeadTimeHelper {
  static const int msPerDay = 24 * 60 * 60 * 1000;
  static const int toleranceMs = 60 * 1000; // 1 phút chống lệch

  /// Tính tổng thời gian làm việc (ms) giữa start -> end, bỏ qua hoàn toàn ngày Chủ Nhật.
  /// Đủ 24 giờ làm việc = 1 ngày.
  static int calculateWorkingMsExcludingSundays(DateTime start, DateTime end) {
    final startLocal = start.toLocal();
    final endLocal = end.toLocal();
    final startMs = startLocal.millisecondsSinceEpoch;
    final endMs = endLocal.millisecondsSinceEpoch;
    if (endMs <= startMs) return 0;

    int totalMs = 0;
    DateTime cursor = DateTime(startLocal.year, startLocal.month, startLocal.day);
    final DateTime endDay = DateTime(endLocal.year, endLocal.month, endLocal.day);

    while (!cursor.isAfter(endDay)) {
      if (cursor.weekday != DateTime.sunday) {
        final dayStartMs = cursor.millisecondsSinceEpoch;
        final nextDay = cursor.add(const Duration(days: 1));
        final dayEndMs = nextDay.millisecondsSinceEpoch;
        final overlapStart = startMs > dayStartMs ? startMs : dayStartMs;
        final overlapEnd = endMs < dayEndMs ? endMs : dayEndMs;
        if (overlapEnd > overlapStart) {
          totalMs += overlapEnd - overlapStart;
        }
      }
      cursor = cursor.add(const Duration(days: 1));
    }

    return totalMs;
  }

  /// Tính thời điểm giao sớm nhất đạt đủ `minRequiredDays * 24h` làm việc (bỏ qua Chủ Nhật).
  static DateTime calculateEarliestValidDate(DateTime start, int minRequiredDays) {
    final startLocal = start.toLocal();
    if (minRequiredDays <= 0) return startLocal;

    int remainingMs = minRequiredDays * msPerDay;
    DateTime cursor = startLocal;

    while (remainingMs > 0) {
      if (cursor.weekday == DateTime.sunday) {
        cursor = DateTime(cursor.year, cursor.month, cursor.day).add(const Duration(days: 1));
        continue;
      }

      final nextMidnight = DateTime(cursor.year, cursor.month, cursor.day)
          .add(const Duration(days: 1));
      final availableMs = nextMidnight.millisecondsSinceEpoch - cursor.millisecondsSinceEpoch;

      if (remainingMs <= availableMs) {
        return cursor.add(Duration(milliseconds: remainingMs));
      }

      remainingMs -= availableMs;
      cursor = nextMidnight;
    }

    return cursor;
  }

  static bool isRollPaperProduct(String? typeProduct) =>
      (typeProduct ?? "").trim().toLowerCase() == "giấy quấn cuồn";

  /// Đánh giá định mức ngày giao hàng theo bảng cấu hình (PAPER theo số lớp / ROLL_PAPER + BOX cộng thêm).
  static DeliveryLeadTimeResult evaluate({
    required int layerCount,
    required bool isBox,
    String? typeProduct,
    required DateTime baseDate,
    required DateTime? shippingDate,
    required List<DeliveryLeadTimeModel> rules,
  }) {
    final isRollPaper = isRollPaperProduct(typeProduct);
    if ((!isRollPaper && layerCount <= 0) || shippingDate == null) {
      return DeliveryLeadTimeResult(
        requiresPlanConfirm: false,
        isRollPaper: isRollPaper,
        layerCount: layerCount,
        isBox: isBox,
        paperDays: 0,
        boxDays: 0,
        minRequiredDays: 0,
        workingDays: 0,
      );
    }

    final activeRules = rules.where((r) => r.isActive).toList();
    DeliveryLeadTimeModel? baseRule;
    DeliveryLeadTimeModel? boxRule;

    for (final rule in activeRules) {
      if (isRollPaper && rule.category == "ROLL_PAPER") {
        baseRule = rule;
      } else if (!isRollPaper && rule.category == "PAPER" && rule.layerCount == layerCount) {
        baseRule = rule;
      } else if (rule.category == "BOX") {
        boxRule = rule;
      }
    }

    if (baseRule == null || baseRule.minDays <= 0) {
      return DeliveryLeadTimeResult(
        requiresPlanConfirm: false,
        isRollPaper: isRollPaper,
        layerCount: layerCount,
        isBox: isBox,
        paperDays: 0,
        boxDays: 0,
        minRequiredDays: 0,
        workingDays: 0,
      );
    }

    final paperDays = baseRule.minDays;
    final boxDays = isBox ? (boxRule?.minDays ?? 0) : 0;
    final minRequiredDays = paperDays + boxDays;

    final workingMs = calculateWorkingMsExcludingSundays(baseDate, shippingDate);
    final workingDays = double.parse((workingMs / msPerDay).toStringAsFixed(2));
    final requiresPlanConfirm = workingMs + toleranceMs < minRequiredDays * msPerDay;
    final earliestValidDate = calculateEarliestValidDate(baseDate, minRequiredDays);

    return DeliveryLeadTimeResult(
      requiresPlanConfirm: requiresPlanConfirm,
      isRollPaper: isRollPaper,
      layerCount: layerCount,
      isBox: isBox,
      paperDays: paperDays,
      boxDays: boxDays,
      minRequiredDays: minRequiredDays,
      workingDays: workingDays,
      earliestValidDate: earliestValidDate,
    );
  }

  /// So sánh 2 ngày theo lịch (bỏ qua giờ phút) -> true nếu `candidate` lớn hơn `reference` ít nhất 1 ngày.
  static bool isLaterCalendarDay(DateTime candidate, DateTime reference) {
    final c = candidate.toLocal();
    final r = reference.toLocal();
    final cDate = DateTime(c.year, c.month, c.day);
    final rDate = DateTime(r.year, r.month, r.day);
    return cDate.isAfter(rDate);
  }
}

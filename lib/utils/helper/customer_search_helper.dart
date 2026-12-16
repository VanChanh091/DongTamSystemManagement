import "package:diacritic/diacritic.dart";
import "package:dongtam/data/models/customer/customer_model.dart";

class CustomerSearchHelper {
  static const int defaultLimit = 25;

  /// Chuẩn hóa chuỗi: bỏ dấu tiếng Việt (kể cả đ/Đ), chuyển chữ thường và gom khoảng trắng.
  static String normalize(String input) {
    return removeDiacritics(input)
        .replaceAll("đ", "d")
        .replaceAll("Đ", "d")
        .toLowerCase()
        .trim()
        .replaceAll(RegExp(r"\s+"), " ");
  }

  /// Tìm kiếm và xếp hạng khách hàng theo độ khớp trên customerId, customerName, companyName.
  static List<CustomerModel> search(
    List<CustomerModel> customers,
    String rawQuery, {
    int limit = defaultLimit,
  }) {
    final query = normalize(rawQuery);
    final queryCompact = query.replaceAll(" ", "");
    if (queryCompact.isEmpty) return const [];

    final queryTokens = query.split(" ").where((t) => t.isNotEmpty).toList();
    final scored = <({CustomerModel customer, int score})>[];

    for (final customer in customers) {
      final score = _scoreCustomer(customer, query, queryCompact, queryTokens);
      if (score > 0) {
        scored.add((customer: customer, score: score));
      }
    }

    scored.sort((a, b) {
      final cmp = b.score.compareTo(a.score);
      if (cmp != 0) return cmp;
      return a.customer.customerId.compareTo(b.customer.customerId);
    });

    if (scored.length <= limit) {
      return scored.map((e) => e.customer).toList();
    }
    return scored.take(limit).map((e) => e.customer).toList();
  }

  static int _scoreCustomer(
    CustomerModel customer,
    String query,
    String queryCompact,
    List<String> queryTokens,
  ) {
    final id = normalize(customer.customerId);
    final name = normalize(customer.customerName);
    final company = normalize(customer.companyName);

    int bestScore = 0;

    final idScore = _scoreField(id, query, queryCompact);
    if (idScore > 0) {
      bestScore = idScore + 30;
    }

    final nameScore = _scoreField(name, query, queryCompact);
    if (nameScore > 0 && nameScore + 20 > bestScore) {
      bestScore = nameScore + 20;
    }

    final companyScore = _scoreField(company, query, queryCompact);
    if (companyScore > 0 && companyScore + 10 > bestScore) {
      bestScore = companyScore + 10;
    }

    // Hỗ trợ gõ nhiều từ tách rời (ví dụ: "hung 01" hoặc "tan ab")
    if (queryTokens.length > 1) {
      final combined = "$id $name $company".trim();
      final tokenScore = _scoreMultiTokens(combined, queryTokens);
      if (tokenScore > bestScore) {
        bestScore = tokenScore;
      }
    }

    return bestScore;
  }

  static int _scoreField(String text, String query, String queryCompact) {
    if (text.isEmpty) return 0;
    final textCompact = text.replaceAll(" ", "");

    // 1. Khớp chính xác
    if (text == query || textCompact == queryCompact) return 1000;

    // 2. Bắt đầu bằng từ khóa (prefix)
    if (text.startsWith(query) || textCompact.startsWith(queryCompact)) return 850;

    // 3. Có từ bắt đầu bằng từ khóa (word prefix)
    final words = text.split(RegExp(r"[\s\-_/]+")).where((w) => w.isNotEmpty).toList();
    for (int i = 0; i < words.length; i++) {
      if (words[i].startsWith(query)) {
        return 750 - i * 5;
      }
    }

    // 4. Chứa nguyên cụm ở giữa hoặc cuối (substring)
    final idx = text.indexOf(query);
    if (idx >= 0) {
      return (650 - idx * 2).clamp(560, 650);
    }
    final compactIdx = textCompact.indexOf(queryCompact);
    if (compactIdx >= 0) {
      return (630 - compactIdx * 2).clamp(550, 630);
    }

    // 5. Khớp chữ cái đầu các từ (ví dụ: "th" -> "tan hung")
    if (queryCompact.length >= 2 && words.length >= 2) {
      final initials = words.map((w) => w[0]).join();
      if (initials.startsWith(queryCompact)) return 520;
      final initIdx = initials.indexOf(queryCompact);
      if (initIdx > 0) return (490 - initIdx * 10).clamp(420, 490);

      final initSubseqGap = _subsequenceGap(initials, queryCompact);
      if (initSubseqGap >= 0) {
        return (440 - initSubseqGap * 10).clamp(380, 440);
      }
    }

    // 6. Khớp chuỗi ký tự theo thứ tự (subsequence, ví dụ "th" -> "t...h...")
    if (queryCompact.length >= 2) {
      final gap = _subsequenceGap(textCompact, queryCompact);
      if (gap >= 0) {
        return (350 - gap * 4).clamp(150, 350);
      }
    }

    return 0;
  }

  static int _scoreMultiTokens(String combined, List<String> tokens) {
    final compact = combined.replaceAll(" ", "");
    int total = 0;
    for (final token in tokens) {
      if (combined.contains(token)) {
        total += 160;
      } else if (token.length >= 2) {
        final gap = _subsequenceGap(compact, token);
        if (gap < 0) return 0;
        total += (90 - gap * 2).clamp(40, 90);
      } else {
        return 0;
      }
    }
    return total.clamp(160, 540);
  }

  /// Trả về tổng khoảng trống giữa các ký tự khớp theo thứ tự, hoặc -1 nếu không khớp.
  static int _subsequenceGap(String target, String pattern) {
    if (pattern.isEmpty || pattern.length > target.length) return -1;

    int tIdx = 0;
    int firstMatch = -1;
    int lastMatch = -1;

    for (int pIdx = 0; pIdx < pattern.length; pIdx++) {
      final ch = pattern[pIdx];
      final found = target.indexOf(ch, tIdx);
      if (found < 0) return -1;
      if (firstMatch < 0) firstMatch = found;
      lastMatch = found;
      tIdx = found + 1;
    }

    return (lastMatch - firstMatch + 1) - pattern.length;
  }
}

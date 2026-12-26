class SyntheticReportResponse<TRow, TSummary> {
  final List<TRow> rows;
  final TSummary? summary;
  final int currentPage;
  final int totalPages;
  final int daysInMonth;
  final List<int> years;

  const SyntheticReportResponse({
    required this.rows,
    this.summary,
    this.currentPage = 1,
    this.totalPages = 1,
    this.daysInMonth = 0,
    this.years = const [],
  });
}

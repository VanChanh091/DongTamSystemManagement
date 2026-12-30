import "package:dongtam/data/models/scrap/scrap_pallet_model.dart";
import "package:dongtam/data/models/scrap/scrap_report_model.dart";
import "package:dongtam/presentation/components/shared/other/dialog_shared.dart";
import "package:dongtam/presentation/components/shared/other/resizable_dialog.dart";
import "package:dongtam/service/quality_control_service.dart";
import "package:dongtam/utils/handleError/api_exception.dart";
import "package:dongtam/utils/handleError/show_snack_bar.dart";
import "package:dongtam/utils/helper/reponsive/reponsive_dialog.dart";
import "package:flutter/material.dart";
import "package:intl/intl.dart";
import "package:syncfusion_flutter_core/theme.dart";
import "package:syncfusion_flutter_datagrid/datagrid.dart";

typedef ScrapPalletPreviewLoader = Future<ScrapPalletPreviewModel?> Function(int palletScrapId);
typedef ScrapPalletAllocateAction = Future<bool> Function(int palletScrapId);

/// Dialog dùng chung cho 2 chế độ:
/// - isPreviewMode = true: QC xem trước bảng chia tỷ lệ theo máy và bấm Xác nhận phân bổ / phân bổ lại.
/// - isPreviewMode = false: Xem chi tiết các dòng phân bổ đã chốt trên phiếu đã allocated.
class ScrapPalletAllocationDialog extends StatefulWidget {
  final ScrapPalletReportModel palletReport;
  final bool isPreviewMode;
  final VoidCallback? onAllocated;
  final ScrapPalletPreviewLoader? previewLoader;
  final ScrapPalletAllocateAction? allocateAction;

  const ScrapPalletAllocationDialog({
    super.key,
    required this.palletReport,
    this.isPreviewMode = true,
    this.onAllocated,
    this.previewLoader,
    this.allocateAction,
  });

  @override
  State<ScrapPalletAllocationDialog> createState() => _ScrapPalletAllocationDialogState();
}

class _ScrapPalletAllocationDialogState extends State<ScrapPalletAllocationDialog> {
  final _numFmt = NumberFormat("#,##0.##");
  final _dateFmt = DateFormat("dd/MM/yyyy");

  bool _isLoading = true;
  bool _isSubmitting = false;
  String? _errorMessage;
  ScrapPalletPreviewModel? _previewData;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    if (!widget.isPreviewMode) {
      setState(() {
        _previewData = ScrapPalletPreviewModel.fromAllocatedReport(widget.palletReport);
        _isLoading = false;
        _errorMessage = null;
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final loader =
          widget.previewLoader ??
          (id) => QualityControlService().previewAllocateScrapPallet(palletScrapId: id);
      final data = await loader(widget.palletReport.palletScrapId);

      if (!mounted) return;
      if (data == null || data.allocations.isEmpty) {
        setState(() {
          _errorMessage =
              "Chưa có dữ liệu sản lượng giấy sử dụng trong ngày để phân bổ phế liệu pallet";
          _isLoading = false;
        });
        return;
      }

      setState(() {
        _previewData = data;
        _isLoading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.message ?? "Không thể tải bảng xem trước phân bổ";
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _errorMessage = "Đã xảy ra lỗi khi tính toán phân bổ phế liệu pallet";
        _isLoading = false;
      });
    }
  }

  Future<void> _confirmAllocate() async {
    if (_isSubmitting || _previewData == null) return;

    setState(() => _isSubmitting = true);
    try {
      final action =
          widget.allocateAction ??
          (id) => QualityControlService().allocateScrapPallet(palletScrapId: id);

      final ok = await runWithLoadingDialog<bool>(
        context: context,
        message: "Đang phân bổ...",
        minDuration: const Duration(seconds: 1),
        task: () => action(widget.palletReport.palletScrapId),
      );

      if (!mounted) return;
      if (ok) {
        showSnackBarSuccess(context, "Phân bổ phế liệu pallet thành công");
        widget.onAllocated?.call();
        Navigator.of(context).pop(true);
      }
    } on ApiException catch (e) {
      if (mounted) {
        showSnackBarError(context, e.message ?? "Phân bổ thất bại, vui lòng thử lại");
      }
    } catch (_) {
      if (mounted) {
        showSnackBarError(context, "Đã xảy ra lỗi khi phân bổ phế liệu pallet");
      }
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  String _formatDate(String raw) {
    final dt = DateTime.tryParse(raw);
    return dt != null ? _dateFmt.format(dt) : raw;
  }

  @override
  Widget build(BuildContext context) {
    final isReallocate = widget.palletReport.isAllocated;
    final titleText =
        widget.isPreviewMode
            ? (isReallocate
                ? "Xem trước phế liệu pallet được phân bổ lại"
                : "Xem trước phế liệu pallet được phân bổ")
            : "Chi tiết phế liệu pallet đã phân bổ";

    final canConfirm =
        widget.isPreviewMode &&
        !_isLoading &&
        !_isSubmitting &&
        _errorMessage == null &&
        _previewData != null &&
        _previewData!.allocations.isNotEmpty;

    return ResizableDialog(
      initialWidth: ResponsiveSize.getWidth(context, ResponsiveType.large),
      minWidth: 700,
      maxWidth: 1200,
      minHeight: 320,
      maxHeight: MediaQuery.of(context).size.height * 0.85,
      title: Center(
        child: Text(titleText, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 20)),
      ),
      actions: [
        TextButton(
          onPressed: _isSubmitting ? null : () => Navigator.of(context).pop(false),
          child: const Text("Đóng", style: TextStyle(fontSize: 16, color: Colors.black87)),
        ),
        if (widget.isPreviewMode)
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF2563EB),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            onPressed: canConfirm ? _confirmAllocate : null,
            icon:
                _isSubmitting
                    ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                    : const Icon(Icons.check_circle_outline, size: 18),
            label: Text(
              isReallocate ? "Xác nhận phân bổ lại" : "Xác nhận phân bổ",
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
            ),
          ),
      ],
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildSummaryHeader(),
          const SizedBox(height: 12),
          Flexible(child: _buildBodyContent()),
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  Widget _buildSummaryHeader() {
    final item = widget.palletReport;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Wrap(
        spacing: 24,
        runSpacing: 8,
        children: [
          _infoChip("Ngày sản xuất", _formatDate(item.dayCompleted)),
          _infoChip("Tổng phế liệu pallet", "${_numFmt.format(item.qtyPalletScrap)} kg"),
          _infoChip("Trạng thái", ScrapReportModel.statusLabel(item.status)),
          _infoChip("Người lập", item.reportedBy),
        ],
      ),
    );
  }

  Widget _infoChip(String label, String value) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text("$label: ", style: TextStyle(color: Colors.grey.shade700, fontSize: 14)),
        Text(value, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
      ],
    );
  }

  Widget _buildBodyContent() {
    if (_isLoading) {
      return const SizedBox(height: 180, child: Center(child: CircularProgressIndicator()));
    }

    if (_errorMessage != null) {
      return Center(
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.red.shade50,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: Colors.red.shade200),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.warning_amber_rounded, color: Colors.red.shade700, size: 40),
              const SizedBox(height: 10),
              Text(
                _errorMessage!,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.red.shade900,
                  fontWeight: FontWeight.w600,
                  fontSize: 15,
                ),
              ),
            ],
          ),
        ),
      );
    }

    final preview = _previewData;
    if (preview == null || preview.allocations.isEmpty) {
      return const Center(
        child: Text(
          "Không có dữ liệu phân bổ cho phiếu này",
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
        ),
      );
    }

    final dataSource = _PreviewAllocationDataSource(preview: preview);
    // Co chiều cao bảng sát theo số dòng máy (6 máy ≈ 312px, tối đa 10 máy trước khi cuộn)
    const double headerHeight = 42;
    const double rowHeight = 40;
    const double summaryHeight = 44;
    final double tableHeight = (headerHeight +
            (preview.allocations.length * rowHeight) +
            summaryHeight +
            2)
        .clamp(160.0, headerHeight + (10 * rowHeight) + summaryHeight + 2);

    return Container(
      height: tableHeight,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: SfDataGridTheme(
          data: const SfDataGridThemeData(gridLineColor: Color(0xFFD1D5DB), gridLineStrokeWidth: 1),
          child: SfDataGrid(
            source: dataSource,
            columnWidthMode: ColumnWidthMode.fill,
            gridLinesVisibility: GridLinesVisibility.both,
            headerGridLinesVisibility: GridLinesVisibility.both,
            headerRowHeight: headerHeight,
            rowHeight: rowHeight,
            columns: [
              _buildColumn("index", "STT", width: 60, alignment: Alignment.center),
              _buildColumn("machine", "Máy Sản Xuất", alignment: Alignment.centerLeft),
              _buildColumn("paperUsedKg", "Giấy SD (Kg)", alignment: Alignment.centerRight),
              _buildColumn("paperUsedTon", "Giấy SD (Tấn)", alignment: Alignment.centerRight),
              _buildColumn("allocationRatio", "Tỷ Lệ (%)", alignment: Alignment.centerRight),
              _buildColumn(
                "allocatedScrapKg",
                "Phế Liệu Pallet (Kg)",
                alignment: Alignment.centerRight,
              ),
            ],
            tableSummaryRows: [
              GridTableSummaryRow(
                showSummaryInRow: false,
                title: "Tổng cộng",
                titleColumnSpan: 2,
                position: GridTableSummaryRowPosition.bottom,
                columns: const [
                  GridSummaryColumn(
                    name: "paperUsedKg",
                    columnName: "paperUsedKg",
                    summaryType: GridSummaryType.sum,
                  ),
                  GridSummaryColumn(
                    name: "paperUsedTon",
                    columnName: "paperUsedTon",
                    summaryType: GridSummaryType.sum,
                  ),
                  GridSummaryColumn(
                    name: "allocationRatio",
                    columnName: "allocationRatio",
                    summaryType: GridSummaryType.sum,
                  ),
                  GridSummaryColumn(
                    name: "allocatedScrapKg",
                    columnName: "allocatedScrapKg",
                    summaryType: GridSummaryType.sum,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  GridColumn _buildColumn(
    String name,
    String label, {
    double? width,
    Alignment alignment = Alignment.center,
  }) {
    return GridColumn(
      columnName: name,
      width: width ?? double.nan,
      label: Container(
        color: const Color(0xFFF3F4F6),
        padding: const EdgeInsets.symmetric(horizontal: 10),
        alignment: alignment,
        child: Text(
          label,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
          overflow: TextOverflow.ellipsis,
        ),
      ),
    );
  }
}

class _PreviewAllocationDataSource extends DataGridSource {
  final ScrapPalletPreviewModel preview;
  final _numFmt = NumberFormat("#,##0.##");
  late final List<DataGridRow> _rows;

  _PreviewAllocationDataSource({required this.preview}) {
    _rows =
        preview.allocations.asMap().entries.map((entry) {
          final item = entry.value;
          return DataGridRow(
            cells: [
              DataGridCell<int>(columnName: "index", value: entry.key + 1),
              DataGridCell<String>(columnName: "machine", value: item.machine),
              DataGridCell<double>(columnName: "paperUsedKg", value: item.paperUsedKg),
              DataGridCell<double>(columnName: "paperUsedTon", value: item.paperUsedTon),
              DataGridCell<double>(columnName: "allocationRatio", value: item.allocationRatio),
              DataGridCell<double>(columnName: "allocatedScrapKg", value: item.allocatedScrapKg),
            ],
          );
        }).toList();
  }

  @override
  List<DataGridRow> get rows => _rows;

  @override
  DataGridRowAdapter buildRow(DataGridRow row) {
    return DataGridRowAdapter(
      cells:
          row.getCells().map<Widget>((cell) {
            final col = cell.columnName;
            final val = cell.value;

            Alignment alignment = Alignment.centerRight;
            String text = "";
            if (col == "index") {
              alignment = Alignment.center;
              text = val.toString();
            } else if (col == "machine") {
              alignment = Alignment.centerLeft;
              text = val.toString();
            } else if (col == "allocationRatio" && val is num) {
              text = "${_numFmt.format(val)}%";
            } else if (val is num) {
              text = _numFmt.format(val);
            }

            return Container(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              alignment: alignment,
              child: Text(
                text,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: col == "allocatedScrapKg" ? FontWeight.bold : FontWeight.w500,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            );
          }).toList(),
    );
  }

  @override
  Widget? buildTableSummaryCellWidget(
    GridTableSummaryRow summaryRow,
    GridSummaryColumn? summaryColumn,
    RowColumnIndex rowColumnIndex,
    String summaryValue,
  ) {
    if (summaryColumn == null) {
      final label =
          summaryValue.isNotEmpty
              ? summaryValue
              : (rowColumnIndex.columnIndex == 0 ? "Tổng cộng" : "");
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10),
        alignment: Alignment.center,
        color: const Color(0xFFF9FAFB),
        child: Text(label, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
      );
    }

    String display;
    switch (summaryColumn.columnName) {
      case "paperUsedKg":
        display = _numFmt.format(preview.totalPaperUsedKg);
        break;
      case "paperUsedTon":
        display = _numFmt.format(preview.totalPaperUsedTon);
        break;
      case "allocationRatio":
        display = "${_numFmt.format(preview.totalAllocationRatio)}%";
        break;
      case "allocatedScrapKg":
        display = _numFmt.format(preview.totalAllocatedScrapKg);
        break;
      default:
        display = "-";
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      alignment: Alignment.centerRight,
      color: const Color(0xFFF9FAFB),
      child: Text(
        display,
        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF1D4ED8)),
      ),
    );
  }
}

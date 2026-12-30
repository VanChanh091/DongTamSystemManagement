import "package:dongtam/data/controller/badges_controller.dart";
import "package:dongtam/data/controller/theme_controller.dart";
import "package:dongtam/data/controller/user_controller.dart";
import "package:dongtam/data/models/scrap/scrap_pallet_model.dart";
import "package:dongtam/data/models/scrap/scrap_report_model.dart";
import "package:dongtam/presentation/components/dialog/other/dialog_preview_scrap_pallet_allocation.dart";
import "package:dongtam/presentation/components/headerTable/other/header_table_scrap_pallet.dart";
import "package:dongtam/presentation/components/headerTable/other/header_table_scrap_report.dart";
import "package:dongtam/presentation/components/shared/animation/animated_button.dart";
import "package:dongtam/presentation/components/shared/other/dialog_shared.dart";
import "package:dongtam/presentation/components/shared/other/pagination_controls.dart";
import "package:dongtam/presentation/components/shared/other/slider_zoom.dart";
import "package:dongtam/presentation/components/shared/planning/handle_request_complete.dart";
import "package:dongtam/presentation/components/shared/planning/widgets_planning.dart";
import "package:dongtam/presentation/components/sources/other/scrap_pallet_data_source.dart";
import "package:dongtam/presentation/components/sources/other/scrap_report_data_source.dart";
import "package:dongtam/service/quality_control_service.dart";
import "package:dongtam/service/scrap_report_service.dart";
import "package:dongtam/utils/handleError/api_exception.dart";
import "package:dongtam/utils/handleError/show_snack_bar.dart";
import "package:dongtam/presentation/components/shared/other/grid_resize_helper.dart";
import "package:dongtam/utils/helper/picker_date_helper.dart";
import "package:dongtam/utils/helper/skeleton/skeleton_loading.dart";
import "package:dongtam/utils/helper/style_table.dart";
import "package:dongtam/utils/logger/app_logger.dart";
import "package:dongtam/utils/storage/sharedPreferences/column_width_table.dart";
import "package:flutter/material.dart";
import "package:flutter/services.dart";
import "package:get/get.dart";
import "package:material_symbols_icons/symbols.dart";
import "package:syncfusion_flutter_core/theme.dart";
import "package:syncfusion_flutter_datagrid/datagrid.dart";

class WaitingCheckScrapReport extends StatefulWidget {
  const WaitingCheckScrapReport({super.key});

  @override
  State<WaitingCheckScrapReport> createState() => _WaitingCheckScrapReportState();
}

class _WaitingCheckScrapReportState extends State<WaitingCheckScrapReport>
    with SingleTickerProviderStateMixin {
  late Future<Map<String, dynamic>> futureScrap;
  ScrapReportDataSource? scrapReportDatasource;
  late List<GridColumn> columns;

  //controller
  final dataGridController = DataGridController();
  final userController = Get.find<UserController>();
  final themeController = Get.find<ThemeController>();
  final badgesController = Get.find<BadgesController>();
  final headerScrollController = ScrollController();

  final _zoomNotifier = ValueNotifier<double>(1.0);
  List<ScrapReportModel>? _cachedScraps;

  List<int> selectedScrapIds = [];
  bool _isSelectionChange = false;
  Map<String, double> columnWidths = {}; //map header table

  //search
  String searchType = "Tất cả";
  final Map<String, String> searchFieldMap = {
    "Người Báo Cáo": "reportedBy",
    "Ngày Báo Cáo": "reportedAt",
  };

  //filter by machine & status
  String machine = "Máy 1350";
  List<String> machineList = [];
  Map<String, int?> rawMachineMap = {};

  String filterType = "pending";
  final Map<String, String> filterOptions = {
    "pending": "Chờ Kiểm Tra",
    "confirmed": "Đã Xác Nhận",
    "allocated": "Đã Phân Bổ",
  };

  //text controller
  final searchController = TextEditingController();
  final reasonController = TextEditingController();

  //date range
  DateTime? startDate;
  DateTime? endDate;

  //flag
  bool isTextFieldEnabled = false;
  bool isSearching = false; //dùng để phân trang cho tìm kiếm

  //paging
  int currentPage = 1;
  int pageSize = 35;
  int pageSizeSearch = 30;

  // ==================== TAB PHẾ LIỆU PALLET ====================
  late final TabController _tabController;
  int _activeTab = 0; // 0: Phế liệu theo Ca, 1: Phế liệu Pallet
  late Future<Map<String, dynamic>> futurePallet;
  final palletGridController = DataGridController();
  late List<GridColumn> palletColumns;
  Map<String, double> palletColumnWidths = {};
  List<ScrapPalletReportModel>? _cachedPallets;
  ScrapPalletDataSource? _cachedPalletDatasource;
  ScrapPalletReportModel? selectedPalletReport;
  DateTime? palletStartDate;
  DateTime? palletEndDate;
  String palletFilterStatus = "pending";
  int palletCurrentPage = 1;
  final int palletPageSize = 35;

  final Map<String, String> palletFilterOptions = {
    "pending": "Chờ Kiểm Tra",
    "allocated": "Đã Phân Bổ",
    "rejected": "Bị Từ Chối",
    "all": "Tất cả",
  };

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);

    _loadRawMachine();
    loadScrapReports();
    _fetchPalletData();

    columns = buildScrapReportColumn(themeController: themeController, zoomNotifier: _zoomNotifier);

    ColumnWidthTable.loadWidths(tableKey: "scrapReport", columns: columns).then((w) {
      if (mounted) {
        setState(() {
          columnWidths = w;
        });
      }
    });

    palletColumns = buildScrapPalletColumns(
      themeController: themeController,
      zoomNotifier: _zoomNotifier,
    );
    ColumnWidthTable.loadWidths(tableKey: "scrapPalletQc", columns: palletColumns).then((w) {
      if (mounted) {
        setState(() {
          palletColumnWidths = w;
        });
      }
    });
  }

  void _fetchPalletData() {
    futurePallet = ensureMinLoading(
      ScrapReportService().getScrapPalletReports(
        page: palletCurrentPage,
        pageSize: palletPageSize,
        status: palletFilterStatus,
        startDate: palletStartDate,
        endDate: palletEndDate,
      ),
    );
    selectedPalletReport = null;
    palletGridController.selectedRows = [];
    palletGridController.selectedRow = null;
    palletGridController.selectedIndex = -1;
  }

  void loadPalletReports() {
    setState(() => _fetchPalletData());
  }

  Future<void> _loadRawMachine() async {
    await loadMachineDropdown(
      context: context,
      currentMachine: machine,
      onUpdate: (map, list, selected) {
        setState(() {
          rawMachineMap = map;
          machineList = list;
          if (selected != null) {
            machine = selected;
          }
        });
      },
    );
  }

  void _fetchData() {
    final String keyword = searchController.text.trim().toLowerCase();
    final String selectedField = searchFieldMap[searchType] ?? "";

    // Điều kiện để xác định có thực hiện search hay load mặc định
    final bool shouldSearch = (searchType != "Tất cả");
    final bool isDateSearch = searchType == "Ngày Báo Cáo";

    futureScrap = ensureMinLoading(
      ScrapReportService().getAllScrapReports(
        page: currentPage,
        pageSize: pageSize,
        field: shouldSearch ? selectedField : null,
        keyword: shouldSearch ? keyword : null,
        startDate: (shouldSearch && isDateSearch) ? startDate : null,
        endDate: (shouldSearch && isDateSearch) ? endDate : null,
        status: filterType,
        machine: machine,
      ),
    );

    selectedScrapIds.clear();
    dataGridController.selectedRows = [];
    dataGridController.selectedRow = null;
    dataGridController.selectedIndex = -1;
  }

  void loadScrapReports() {
    setState(() => _fetchData());
  }

  void searchScrapReports() {
    String keyword = searchController.text.trim().toLowerCase();
    AppLogger.i("searchScrapReports: searchType=$searchType, keyword='$keyword'");

    if (isTextFieldEnabled && keyword.isEmpty) {
      AppLogger.w("searchScrapReports: search bị bỏ qua vì keyword trống");
      return;
    }

    setState(() {
      currentPage = 1;
      isSearching = (searchType != "Tất cả");
      _fetchData();
    });
  }

  void _updateSelectedScrapIdsFromRows(List<DataGridRow> selectedRows) {
    setState(() {
      selectedScrapIds =
          selectedRows
              .map((row) {
                final cell = row.getCells().firstWhere((c) => c.columnName == "scrapId");
                return cell.value as int;
              })
              .toList();

      scrapReportDatasource?.selectedScrapIds = selectedScrapIds;
      scrapReportDatasource?.notifyListeners();
    });
  }

  void _updateZoom(double newZoom) {
    final clamped = newZoom.clamp(0.5, 1.5);
    _zoomNotifier.value = clamped;
    if (scrapReportDatasource != null) {
      scrapReportDatasource!.zoom = clamped;
      scrapReportDatasource!.notifyListeners();
    }
    if (_cachedPalletDatasource != null) {
      _cachedPalletDatasource!.zoom = clamped;
      _cachedPalletDatasource!.notifyListeners();
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
    _zoomNotifier.dispose();
    searchController.dispose();
    reasonController.dispose();
    headerScrollController.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: themeController.backgroundColor.value, // Nền xám nhạt giúp bảng nổi bật
      body: Listener(
        onPointerSignal: (pointerSignal) {
          handleScrollZoom(
            pointerSignal: pointerSignal,
            currentZoom: _zoomNotifier.value,
            onZoomChanged: _updateZoom,
          );
        },
        child: Stack(
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // TabBar chuẩn toàn app (đồng bộ TopTabOrder / TopTabInspectionCheck)
                Container(
                  color: themeController.backgroundColor.value,
                  child: TabBar(
                    controller: _tabController,
                    labelColor: Colors.black,
                    unselectedLabelColor: Colors.grey,
                    indicatorColor: Colors.red,
                    overlayColor: WidgetStateProperty.all(Colors.transparent),
                    onTap: (index) {
                      if (index == _activeTab) return;
                      setState(() => _activeTab = index);
                      if (index == 1) {
                        loadPalletReports();
                      } else {
                        loadScrapReports();
                      }
                    },
                    tabs: const [Tab(text: "Phế Liệu Theo Ca"), Tab(text: "Phế Liệu Pallet")],
                  ),
                ),

                // title & buttons
                Container(padding: const EdgeInsets.all(12), child: _buildHeaderBar()),

                //table & pagination
                Expanded(
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: _activeTab == 0 ? _buildTableSection() : _buildPalletTableSection(),
                  ),
                ),
              ],
            ),
            ValueListenableBuilder<double>(
              valueListenable: _zoomNotifier,
              builder:
                  (context, zoom, _) => SliderZoom(
                    zoomLevel: zoom,
                    onZoomChanged: _updateZoom,
                    initialMargin: const Offset(73, 200),
                    buttonColor: themeController.buttonColor,
                  ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _activeTab == 0 ? loadScrapReports() : loadPalletReports(),
        child: const Icon(Icons.refresh),
      ),
    );
  }

  Widget _buildHeaderBar() {
    return Column(
      children: [
        //title
        Text(
          "BÁO CÁO PHẾ LIỆU CHỜ KIỂM TRA",
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 22,
            color: themeController.currentColor.value,
          ),
        ),
        const SizedBox(height: 8),

        //button
        LayoutBuilder(
          builder: (context, constraints) {
            return Scrollbar(
              controller: headerScrollController,
              child: SingleChildScrollView(
                controller: headerScrollController,
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.only(bottom: 5),
                child: ConstrainedBox(
                  constraints: BoxConstraints(minWidth: constraints.maxWidth),
                  child: Row(
                    mainAxisAlignment:
                        _activeTab == 1 ? MainAxisAlignment.spaceBetween : MainAxisAlignment.end,
                    children: [
                      if (_activeTab == 0)
                        _buildShiftScrapQcActions()
                      else ...[
                        _buildPalletDateFilter(),
                        const SizedBox(width: 16),
                        _buildPalletScrapQcActions(),
                      ],
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildShiftScrapQcActions() {
    if (userController.isReadOnly) return const SizedBox.shrink();
    final hasSelection = selectedScrapIds.isNotEmpty;

    return Row(
      children: [
        // allocate
        AnimatedButton(
          onPressed:
              hasSelection
                  ? () async {
                    try {
                      bool success = await showConfirmDialog(
                        context: context,
                        title: "Phân bổ báo cáo phế liệu",
                        content: "Xác nhận phân bổ các báo cáo phế liệu đã chọn không?",
                        confirmText: "Phân bổ",
                      );

                      if (success) {
                        final scrapReports = await futureScrap;
                        final List<ScrapReportModel> scrapReportList =
                            (scrapReports["scrapReports"] as List? ?? []).cast<ScrapReportModel>();
                        final selectedScrap = scrapReportList.firstWhere(
                          (scrap) => scrap.scrapId == selectedScrapIds.first,
                          orElse: () => throw Exception("Không tìm thấy báo cáo"),
                        );

                        await QualityControlService().handleUpdateScrapReport(
                          scrapIds: selectedScrapIds,
                          machine: machine,
                          dayCompleted: selectedScrap.dayCompleted,
                          shiftProduction: selectedScrap.shiftProduction,
                          action: "ALLOCATE_SCRAP_REPORT",
                        );

                        if (mounted) {
                          showSnackBarSuccess(context, "Phân bổ báo cáo phế liệu thành công");
                          loadScrapReports();
                        }
                      }
                    } on ApiException catch (e) {
                      final errorText = switch (e.errorCode) {
                        "INVALID_SCRAP_REPORT_STATUS" => e.message!,
                        "MISSING_SCRAP_REPORTS_IN_BATCH" => e.message!,
                        "REPORTS_NOT_FOUND" => e.message!,
                        _ => "Có lỗi xảy ra, vui lòng thử lại",
                      };
                      if (mounted) showSnackBarError(context, errorText);
                    } catch (e) {
                      if (mounted) {
                        showSnackBarError(context, "Đã xảy ra lỗi không mong muốn");
                      }
                    }
                  }
                  : null,
          label: "Phân bổ",
          icon: Symbols.account_tree,
          backgroundColor: themeController.buttonColor,
        ),
        const SizedBox(width: 8),

        //confirm
        _buildScrapButton(isConfirm: true),
        const SizedBox(width: 8),

        //reject
        _buildScrapButton(isConfirm: false),
        const SizedBox(width: 8),

        buildDropdownItems(
          width: 160,
          value: machine,
          items: machineList,
          onChanged: (value) {
            if (value == null) return;
            machine = value;
            currentPage = 1;
            loadScrapReports();
          },
        ),
        const SizedBox(width: 8),

        //filter
        buildDropdownItems(
          width: 155,
          value: filterType,
          items: const ["pending", "confirmed", "allocated"],
          onChanged: (value) {
            if (value == null) return;
            filterType = value;
            currentPage = 1;
            loadScrapReports();
          },
          itemLabelBuilder: (value) => filterOptions[value] ?? value,
        ),
        const SizedBox(width: 8),
      ],
    );
  }

  Widget _buildPalletDateFilter() {
    return PickerDateHelper(
      width: 250,
      height: 38,
      startDate: palletStartDate,
      endDate: palletEndDate,
      hintText: "Chọn ngày sản xuất...",
      textStyle: const TextStyle(
        fontSize: 13.5,
        fontWeight: FontWeight.w600,
        color: Color(0xFF1F2937),
      ),
      decoration: InputDecoration(
        filled: true,
        fillColor: Colors.white,
        hintText: "Chọn ngày sản xuất...",
        hintStyle: TextStyle(fontSize: 13.5, color: Colors.grey.shade500),
        prefixIcon: const Icon(Icons.calendar_month_outlined, size: 19, color: Color(0xFF2563EB)),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: Color(0xFF2563EB), width: 1.5),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 0),
      ),
      onDateRangeChanged: (range) {
        palletStartDate = range.start;
        palletEndDate = range.end;
        palletCurrentPage = 1;
        loadPalletReports();
      },
      onClear: () {
        palletStartDate = null;
        palletEndDate = null;
        palletCurrentPage = 1;
        loadPalletReports();
      },
    );
  }

  Widget _buildPalletScrapQcActions() {
    final selected = selectedPalletReport;
    final canAllocate = selected != null && selected.canAllocate;
    final canConfirmOrReject = selected != null && selected.isPending;
    final canViewAllocation = selected != null && selected.isAllocated;

    return Row(
      children: [
        if (!userController.isReadOnly) ...[
          AnimatedButton(
            onPressed:
                canAllocate
                    ? () {
                      showDialog(
                        barrierDismissible: false,
                        context: context,
                        builder:
                            (_) => ScrapPalletAllocationDialog(
                              palletReport: selected,
                              isPreviewMode: true,
                              onAllocated: () {
                                badgesController.fetchScrapReportWaitingCheck();
                                loadPalletReports();
                              },
                            ),
                      );
                    }
                    : null,
            label: (selected?.isAllocated ?? false) ? "Phân bổ lại" : "Phân bổ",
            icon: Symbols.account_tree,
            backgroundColor: themeController.buttonColor,
          ),
          const SizedBox(width: 8),

          AnimatedButton(
            onPressed:
                canViewAllocation
                    ? () {
                      showDialog(
                        context: context,
                        builder:
                            (_) => ScrapPalletAllocationDialog(
                              palletReport: selected,
                              isPreviewMode: false,
                            ),
                      );
                    }
                    : null,
            label: "Xem phân bổ",
            icon: Icons.visibility_outlined,
            backgroundColor: const Color(0xFF0EA5E9),
          ),
          const SizedBox(width: 8),

          AnimatedButton(
            onPressed: canConfirmOrReject ? () => _showRejectPalletDialog(selected) : null,
            label: "Từ chối",
            icon: Icons.close,
            backgroundColor: Colors.red.shade600,
          ),
          const SizedBox(width: 8),
        ] else ...[
          AnimatedButton(
            onPressed:
                canViewAllocation
                    ? () {
                      showDialog(
                        context: context,
                        builder:
                            (_) => ScrapPalletAllocationDialog(
                              palletReport: selected,
                              isPreviewMode: false,
                            ),
                      );
                    }
                    : null,
            label: "Xem phân bổ",
            icon: Icons.visibility_outlined,
            backgroundColor: const Color(0xFF0EA5E9),
          ),
          const SizedBox(width: 8),
        ],

        buildDropdownItems(
          width: 155,
          value: palletFilterStatus,
          items: const ["pending", "allocated", "rejected", "all"],
          onChanged: (value) {
            if (value == null) return;
            palletFilterStatus = value;
            palletCurrentPage = 1;
            loadPalletReports();
          },
          itemLabelBuilder: (value) => palletFilterOptions[value] ?? value,
        ),
        const SizedBox(width: 8),
      ],
    );
  }

  void _showRejectPalletDialog(ScrapPalletReportModel selected) {
    final formKey = GlobalKey<FormState>();
    reasonController.clear();

    showDialog(
      context: context,
      builder:
          (dialogContext) => AlertDialog(
            backgroundColor: Colors.white,
            title: const Text(
              "Nhập lý do từ chối",
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
            ),
            content: SizedBox(
              width: 350,
              height: 80,
              child: Form(
                key: formKey,
                child: TextFormField(
                  controller: reasonController,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    hintText: "Nhập lý do...",
                    border: OutlineInputBorder(),
                  ),
                  validator:
                      (value) =>
                          (value == null || value.trim().isEmpty)
                              ? "Vui lòng nhập lý do từ chối"
                              : null,
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text("Hủy", style: TextStyle(fontSize: 16, color: Colors.black)),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: Colors.red.shade600),
                onPressed: () async {
                  if (!formKey.currentState!.validate()) return;
                  final reason = reasonController.text.trim();
                  Navigator.pop(dialogContext);

                  try {
                    await QualityControlService().rejectScrapPallet(
                      palletScrapId: selected.palletScrapId,
                      rejectReason: reason,
                    );

                    if (mounted) {
                      showSnackBarSuccess(context, "Từ chối phiếu phế liệu pallet thành công");
                      badgesController.fetchScrapReportWaitingCheck();
                      reasonController.clear();
                      loadPalletReports();
                    }
                  } on ApiException catch (e) {
                    if (mounted) {
                      showSnackBarError(context, e.message ?? "Có lỗi xảy ra, vui lòng thử lại");
                    }
                  } catch (_) {
                    if (mounted) {
                      showSnackBarError(context, "Lỗi xảy ra không mong muốn");
                    }
                  }
                },
                child: const Text("Xác nhận", style: TextStyle(color: Colors.white, fontSize: 16)),
              ),
            ],
          ),
    );
  }

  Widget _buildPalletTableSection() {
    return FutureBuilder<Map<String, dynamic>>(
      future: futurePallet,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 4.0),
            child: SizedBox(
              height: 400,
              child: buildShimmerSkeletonTable(context: context, rowCount: 10),
            ),
          );
        } else if (snapshot.hasError) {
          return Center(child: Text("Lỗi: ${snapshot.error}"));
        }

        final data = snapshot.data;
        final pallets = (data?["scrapPallets"] as List<ScrapPalletReportModel>?) ?? [];
        final currentPg = (data?["currentPage"] as int?) ?? 1;
        final totalPgs = (data?["totalPages"] as int?) ?? 1;

        if (pallets.isEmpty) {
          return Container(
            color: themeController.backgroundColor.value,
            child: const Center(
              child: Text(
                "Không có phiếu phế liệu pallet nào",
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 22),
              ),
            ),
          );
        }

        if (_cachedPallets == null ||
            _cachedPallets != pallets ||
            _cachedPalletDatasource == null) {
          _cachedPallets = pallets;
          _cachedPalletDatasource = ScrapPalletDataSource(
            scrapPallets: pallets,
            selectedPalletScrapId: selectedPalletReport?.palletScrapId,
            currentPage: currentPg,
            pageSize: palletPageSize,
            zoom: _zoomNotifier.value,
          );
        }

        return ValueListenableBuilder<double>(
          valueListenable: _zoomNotifier,
          builder: (context, zoom, _) {
            return Column(
              children: [
                Expanded(
                  child: SfDataGridTheme(
                    data: SfDataGridThemeData(selectionColor: Colors.blue.withValues(alpha: 0.3)),
                    child: SfDataGrid(
                      controller: palletGridController,
                      source: _cachedPalletDatasource!,
                      isScrollbarAlwaysShown: true,
                      columnWidthMode: ColumnWidthMode.fill,
                      selectionMode: SelectionMode.single,
                      headerRowHeight: (35 * zoom).clamp(24.0, 60.0),
                      rowHeight: (40 * zoom).clamp(24.0, 60.0),
                      columns: ColumnWidthTable.applySavedWidths(
                        columns: palletColumns,
                        widths: palletColumnWidths,
                        zoom: zoom,
                      ),
                      allowColumnsResizing: true,
                      columnResizeMode: ColumnResizeMode.onResize,
                      onColumnResizeStart: GridResizeHelper.onResizeStart,
                      onColumnResizeUpdate:
                          (details) => GridResizeHelper.onResizeUpdate(
                            details: details,
                            columns: palletColumns,
                            setState: setState,
                          ),
                      onColumnResizeEnd:
                          (details) => GridResizeHelper.onResizeEnd(
                            details: details,
                            tableKey: "scrapPalletQc",
                            columnWidths: palletColumnWidths,
                            setState: setState,
                          ),
                      onSelectionChanged: (addedRows, removedRows) {
                        if (addedRows.isEmpty && removedRows.isEmpty) return;
                        setState(() {
                          final selectedRow = palletGridController.selectedRow;
                          if (selectedRow == null) {
                            selectedPalletReport = null;
                          } else {
                            final id =
                                selectedRow
                                        .getCells()
                                        .firstWhere((c) => c.columnName == "palletScrapId")
                                        .value
                                    as int;
                            selectedPalletReport = pallets.firstWhereOrNull(
                              (p) => p.palletScrapId == id,
                            );
                          }
                          _cachedPalletDatasource?.selectedPalletScrapId =
                              selectedPalletReport?.palletScrapId;
                          _cachedPalletDatasource?.notifyListeners();
                        });
                      },
                    ),
                  ),
                ),
                PaginationControls(
                  currentPage: currentPg,
                  totalPages: totalPgs,
                  onPrevious: () {
                    palletCurrentPage--;
                    loadPalletReports();
                  },
                  onNext: () {
                    palletCurrentPage++;
                    loadPalletReports();
                  },
                  onJumpToPage: (page) {
                    palletCurrentPage = page;
                    loadPalletReports();
                  },
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildTableSection() {
    return FutureBuilder(
      future: futureScrap,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 4.0),
            child: SizedBox(
              height: 400,
              child: buildShimmerSkeletonTable(context: context, rowCount: 10),
            ),
          );
        } else if (snapshot.hasError) {
          return Center(child: Text("Lỗi: ${snapshot.error}"));
        } else if (!snapshot.hasData || snapshot.data!["scrapReports"].isEmpty) {
          return Container(
            color: themeController.backgroundColor.value,
            child: Center(
              child: Text(
                "Không có báo cáo phế liệu chờ kiểm nào",
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 22),
              ),
            ),
          );
        }

        final data = snapshot.data!;
        final scrapReports = data["scrapReports"] as List<ScrapReportModel>;
        final currentPg = data["currentPage"];
        final totalPgs = data["totalPages"];

        if (_cachedScraps == null ||
            _cachedScraps != scrapReports ||
            scrapReportDatasource == null) {
          _cachedScraps = scrapReports;
          scrapReportDatasource = ScrapReportDataSource(
            scrapReports: scrapReports,
            selectedScrapIds: selectedScrapIds,
            currentPage: currentPage,
            pageSize: pageSize,
            zoom: _zoomNotifier.value,
          );
        }

        return ValueListenableBuilder<double>(
          valueListenable: _zoomNotifier,
          builder: (context, zoom, _) {
            return Column(
              children: [
                //table
                Expanded(
                  child: StatefulBuilder(
                    builder: (context, localSetState) {
                      return SfDataGridTheme(
                        data: SfDataGridThemeData(
                          selectionColor: Colors.blue.withValues(alpha: 0.3),
                        ),
                        child: SfDataGrid(
                          controller: dataGridController,
                          source: scrapReportDatasource!,
                          isScrollbarAlwaysShown: true,
                          columnWidthMode: ColumnWidthMode.auto,
                          selectionMode: SelectionMode.multiple,
                          headerRowHeight: (35 * zoom).clamp(24.0, 60.0),
                          rowHeight: (40 * zoom).clamp(24.0, 60.0),
                          columns: ColumnWidthTable.applySavedWidths(
                            columns: columns,
                            widths: columnWidths,
                            zoom: zoom,
                          ),
                          stackedHeaderRows: <StackedHeaderRow>[
                            StackedHeaderRow(
                              cells: [
                                buildStackedHeaderCell(
                                  columnNames: [
                                    "qtyForklift",
                                    "qtyInventory",
                                    "qtyCoreTube",
                                    "qtyProduction",
                                    "qtyOther",
                                  ],
                                  label: "Số Lượng Phế Liệu (Kg)",
                                  themeController: themeController,
                                  zoom: zoom,
                                ),
                              ],
                            ),
                          ],

                          //auto resize
                          allowColumnsResizing: true,
                          columnResizeMode: ColumnResizeMode.onResize,

                          onColumnResizeStart: GridResizeHelper.onResizeStart,
                          onColumnResizeUpdate:
                              (details) => GridResizeHelper.onResizeUpdate(
                                details: details,
                                columns: columns,
                                setState: setState,
                              ),
                          onColumnResizeEnd:
                              (details) => GridResizeHelper.onResizeEnd(
                                details: details,
                                tableKey: "scrapReport",
                                columnWidths: columnWidths,
                                setState: setState,
                              ),

                          onSelectionChanging: (addedRows, removedRows) {
                            if (_isSelectionChange) return true;

                            final keys = HardwareKeyboard.instance.logicalKeysPressed;
                            final isShiftPressed =
                                keys.contains(LogicalKeyboardKey.shiftLeft) ||
                                keys.contains(LogicalKeyboardKey.shiftRight);
                            final isCtrlPressed =
                                keys.contains(LogicalKeyboardKey.controlLeft) ||
                                keys.contains(LogicalKeyboardKey.controlRight);

                            // TH 1: Click bình thường (Không giữ Shift & Ctrl) -> chỉ chọn 1 dòng
                            if (!isShiftPressed && !isCtrlPressed) {
                              if (addedRows.isNotEmpty) {
                                final latestRow = addedRows.last;

                                _isSelectionChange = true;
                                dataGridController.selectedRows = [latestRow];
                                _isSelectionChange = false;

                                _updateSelectedScrapIdsFromRows(dataGridController.selectedRows);
                                return false;
                              } else if (removedRows.isNotEmpty &&
                                  dataGridController.selectedRows.length > 1) {
                                final clickedRow = removedRows.first;

                                _isSelectionChange = true;
                                dataGridController.selectedRows = [clickedRow];
                                _isSelectionChange = false;

                                _updateSelectedScrapIdsFromRows(dataGridController.selectedRows);
                                return false;
                              }
                            }

                            // TH 2: Giữ Shift -> chọn theo cụm liên tiếp
                            if (isShiftPressed &&
                                dataGridController.selectedRows.isNotEmpty &&
                                addedRows.isNotEmpty) {
                              final lastSelected = dataGridController.selectedRows.last;
                              final newlyClicked = addedRows.last;

                              final allRows =
                                  scrapReportDatasource!.effectiveRows.isNotEmpty
                                      ? scrapReportDatasource!.effectiveRows
                                      : scrapReportDatasource!.rows;
                              final startIdx = allRows.indexOf(lastSelected);
                              final endIdx = allRows.indexOf(newlyClicked);

                              if (startIdx != -1 && endIdx != -1) {
                                final minIdx = startIdx < endIdx ? startIdx : endIdx;
                                final maxIdx = startIdx > endIdx ? startIdx : endIdx;

                                final rangeSelection = <DataGridRow>[
                                  for (int i = minIdx; i <= maxIdx; i++) allRows[i],
                                ];

                                _isSelectionChange = true;
                                dataGridController.selectedRows = List.from(rangeSelection);
                                _isSelectionChange = false;

                                _updateSelectedScrapIdsFromRows(rangeSelection);
                                return false;
                              }
                            }

                            // TH 3: Giữ Ctrl -> bật/tắt từng dòng riêng lẻ
                            return true;
                          },

                          onSelectionChanged: (addedRows, removedRows) async {
                            if (_isSelectionChange) return;
                            if (addedRows.isEmpty && removedRows.isEmpty) return;

                            _updateSelectedScrapIdsFromRows(dataGridController.selectedRows);
                          },
                        ),
                      );
                    },
                  ),
                ),

                // Nút chuyển trang
                PaginationControls(
                  currentPage: currentPg,
                  totalPages: totalPgs,
                  onPrevious: () {
                    setState(() {
                      currentPage--;
                      loadScrapReports();
                    });
                  },
                  onNext: () {
                    setState(() {
                      currentPage++;
                      loadScrapReports();
                    });
                  },
                  onJumpToPage: (page) {
                    setState(() {
                      currentPage = page;
                      loadScrapReports();
                    });
                  },
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildScrapButton({required bool isConfirm}) {
    if (userController.isReadOnly) return const SizedBox.shrink();
    final hasSelection = selectedScrapIds.isNotEmpty;
    return AnimatedButton(
      label: isConfirm ? "Xác nhận" : "Từ chối",
      icon: isConfirm ? Icons.fact_check : Icons.close,
      backgroundColor: isConfirm ? themeController.buttonColor : Colors.red.shade600,
      onPressed:
          hasSelection
              ? () async {
        if (isConfirm) {
          // --- LOGIC XÁC NHẬN ---
          try {
            bool success = await showConfirmDialog(
              context: context,
              title: "Xác nhận báo cáo phế liệu",
              content: "Bạn có chắc chắn muốn xác nhận các báo cáo phế liệu đã chọn không?",
              confirmText: "Xác nhận",
            );

            if (success) {
              await QualityControlService().handleUpdateScrapReport(
                scrapIds: selectedScrapIds,
                action: "CONFIRM_OR_REJECT",
                status: "confirmed",
              );

              if (mounted) {
                showSnackBarSuccess(context, "Xác nhận báo cáo phế liệu thành công");

                badgesController.fetchScrapReportWaitingCheck();
                loadScrapReports();
              }
            }
          } on ApiException catch (e) {
            _codeCheckError(e);
          } catch (e) {
            if (mounted) {
              showSnackBarError(context, "Lỗi xảy ra không mong muốn");
            }
          }
        } else {
          // --- LOGIC TỪ CHỐI ---
          final formKey = GlobalKey<FormState>();
          reasonController.clear();

          showDialog(
            context: context,
            builder:
                (context) => AlertDialog(
                  backgroundColor: Colors.white,
                  title: const Text(
                    "Nhập lý do từ chối",
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                  ),
                  content: SizedBox(
                    width: 350,
                    height: 80,
                    child: Form(
                      key: formKey,
                      child: TextFormField(
                        controller: reasonController,
                        maxLines: 3,
                        decoration: const InputDecoration(
                          hintText: "Nhập lý do...",
                          border: OutlineInputBorder(),
                        ),
                        validator:
                            (value) =>
                                (value == null || value.trim().isEmpty)
                                    ? "Vui lòng nhập lý do từ chối"
                                    : null,
                      ),
                    ),
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text("Hủy", style: TextStyle(fontSize: 16, color: Colors.black)),
                    ),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(backgroundColor: Colors.red.shade600),
                      onPressed: () async {
                        try {
                          if (formKey.currentState!.validate()) {
                            Navigator.pop(context);

                            await QualityControlService().handleUpdateScrapReport(
                              scrapIds: [selectedScrapIds.first],
                              action: "CONFIRM_OR_REJECT",
                              status: "rejected",
                              rejectReason: reasonController.text,
                            );

                            if (context.mounted) {
                              showSnackBarSuccess(context, "Từ chối báo cáo phế liệu thành công");

                              badgesController.fetchScrapReportWaitingCheck();
                              loadScrapReports();

                              setState(() {
                                reasonController.clear();
                              });
                            }
                          }
                        } on ApiException catch (e) {
                          _codeCheckError(e);
                        } catch (e) {
                          if (context.mounted) {
                            showSnackBarError(context, "Lỗi xảy ra không mong muốn");
                          }
                        }
                      },
                      child: const Text(
                        "Xác nhận",
                        style: TextStyle(color: Colors.white, fontSize: 16),
                      ),
                    ),
                  ],
                ),
          );
        }
      }
              : null,
    );
  }

  void _codeCheckError(ApiException e) {
    final errorText = switch (e.errorCode) {
      "INVALID_SCRAP_REPORT_STATUS" => e.message!,
      _ => "Có lỗi xảy ra, vui lòng thử lại",
    };
    if (context.mounted) showSnackBarError(context, errorText);
  }
}

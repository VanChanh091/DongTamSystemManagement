import 'package:dongtam/data/controller/badges_controller.dart';
import 'package:dongtam/data/controller/theme_controller.dart';
import 'package:dongtam/data/controller/user_controller.dart';
import 'package:dongtam/data/models/scrap/scrap_pallet_model.dart';
import 'package:dongtam/data/models/scrap/scrap_report_model.dart';
import 'package:dongtam/presentation/components/dialog/add/dialog_add_scrap_pallet.dart';
import 'package:dongtam/presentation/components/dialog/add/dialog_add_scrap_report.dart';
import 'package:dongtam/presentation/components/headerTable/other/header_table_scrap_pallet.dart';
import 'package:dongtam/presentation/components/headerTable/other/header_table_scrap_report.dart';
import 'package:dongtam/presentation/components/shared/other/dialog_shared.dart';
import 'package:dongtam/presentation/components/shared/other/pagination_controls.dart';
import 'package:dongtam/presentation/components/sources/other/scrap_pallet_data_source.dart';
import 'package:dongtam/presentation/components/sources/other/scrap_report_data_source.dart';
import 'package:dongtam/presentation/components/shared/other/slider_zoom.dart';
import 'package:dongtam/presentation/components/shared/animation/animated_button.dart';
import 'package:dongtam/service/scrap_report_service.dart';
import 'package:dongtam/presentation/components/shared/other/grid_resize_helper.dart';
import 'package:dongtam/utils/helper/skeleton/skeleton_loading.dart';
import 'package:dongtam/utils/logger/app_logger.dart';
import 'package:dongtam/utils/storage/sharedPreferences/column_width_table.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:material_symbols_icons/material_symbols_icons.dart';
import 'package:syncfusion_flutter_core/theme.dart';
import 'package:syncfusion_flutter_datagrid/datagrid.dart';

class ScrapReportPaper extends StatefulWidget {
  const ScrapReportPaper({super.key});

  @override
  State<ScrapReportPaper> createState() => _ScrapReportPaperState();
}

class _ScrapReportPaperState extends State<ScrapReportPaper>
    with SingleTickerProviderStateMixin {
  late Future<List<ScrapReportModel>> futureScrap;
  late ScrapReportDataSource scrapReportDatasource;
  late List<GridColumn> columns;

  //controller
  final dataGridController = DataGridController();
  final userController = Get.find<UserController>();
  final themeController = Get.find<ThemeController>();

  List<ScrapReportModel>? _cachedScraps;
  ScrapReportDataSource? _cachedDatasource;
  final _zoomNotifier = ValueNotifier<double>(1.0);

  List<int> selectedScrapIds = [];
  Map<String, double> columnWidths = {}; //map header table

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
  int palletCurrentPage = 1;
  final int palletPageSize = 35;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    loadScrapReports();
    _fetchPalletReports();

    columns = buildScrapReportColumn(themeController: themeController, zoomNotifier: _zoomNotifier);
    ColumnWidthTable.loadWidths(tableKey: 'scrapReport', columns: columns).then((w) {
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
    ColumnWidthTable.loadWidths(tableKey: 'scrapPallet', columns: palletColumns).then((w) {
      if (mounted) {
        setState(() {
          palletColumnWidths = w;
        });
      }
    });
  }

  void loadScrapReports() {
    setState(() {
      futureScrap = ensureMinLoading(ScrapReportService().getScrapReportWaitingCheck());
      selectedScrapIds = [];
      dataGridController.selectedIndex = -1;
    });
  }

  void _fetchPalletReports() {
    // Màn Sản xuất chỉ xem phiếu Chờ Xác Nhận và Bị Từ Chối giống hệt báo cáo phế liệu theo ca
    futurePallet = ensureMinLoading(
      ScrapReportService().getScrapPalletReports(
        page: palletCurrentPage,
        pageSize: palletPageSize,
        status: "pending,rejected",
      ),
    );
    selectedPalletReport = null;
    palletGridController.selectedIndex = -1;
  }

  void loadPalletReports() {
    setState(() => _fetchPalletReports());
  }

  void _updateZoom(double newZoom) {
    final clamped = newZoom.clamp(0.5, 1.5);
    _zoomNotifier.value = clamped;
    if (_cachedDatasource != null) {
      _cachedDatasource!.zoom = clamped;
      _cachedDatasource!.notifyListeners();
    }
    if (_cachedPalletDatasource != null) {
      _cachedPalletDatasource!.zoom = clamped;
      _cachedPalletDatasource!.notifyListeners();
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    _zoomNotifier.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: themeController.backgroundColor.value, // Nền xám nhạt giúp bảng nổi bật
      body: Listener(
        onPointerSignal:
            (pointerSignal) => handleScrollZoom(
              pointerSignal: pointerSignal,
              currentZoom: _zoomNotifier.value,
              onZoomChanged: _updateZoom,
            ),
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
                    tabs: const [
                      Tab(text: "Phế Liệu Theo Ca"),
                      Tab(text: "Phế Liệu Pallet"),
                    ],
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

            //slider zoom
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
        onPressed: () {
          if (Get.isRegistered<BadgesController>()) {
            Get.find<BadgesController>().fetchScrapReportRejected();
          }
          if (_activeTab == 0) {
            loadScrapReports();
          } else {
            loadPalletReports();
          }
        },
        child: const Icon(Icons.refresh),
      ),
    );
  }

  Widget _buildHeaderBar() {
    return Column(
      children: [
        //title
        Text(
          "BÁO CÁO PHẾ LIỆU",
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 22,
            color: themeController.currentColor.value,
          ),
        ),
        const SizedBox(height: 8),

        //button
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            _activeTab == 0 ? _buildShiftScrapActions() : _buildPalletScrapActions(),
          ],
        ),
      ],
    );
  }

  Widget _buildShiftScrapActions() {
    if (userController.isReadOnly) return const SizedBox.shrink();
    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        AnimatedButton(
          onPressed: () {
            showDialog(
              barrierDismissible: false,
              context: context,
              builder: (_) => ScrapReportDialog(onSubmit: loadScrapReports),
            );
          },
          label: "Thêm Báo Cáo",
          icon: Icons.add,
          backgroundColor: const Color(0xFF16A34A),
        ),
        const SizedBox(width: 8),

        // update
        AnimatedButton(
          onPressed:
              selectedScrapIds.isNotEmpty
                  ? () async {
                    try {
                      final data = await futureScrap;
                      final scraps = data;
                      final selectedScrapReport = scraps.firstWhere(
                        (scrap) => selectedScrapIds.contains(scrap.scrapId),
                      );

                      if (mounted) {
                        showDialog(
                          barrierDismissible: false,
                          context: context,
                          builder:
                              (_) => ScrapReportDialog(
                                scrapReport: selectedScrapReport,
                                onSubmit: () => loadScrapReports(),
                              ),
                        );
                      }
                    } catch (e, s) {
                      AppLogger.e(
                        "Lỗi khi mở dialog sửa báo cáo phế liệu",
                        error: e,
                        stackTrace: s,
                      );
                    }
                  }
                  : null,
          label: "Sửa Báo Cáo",
          icon: Symbols.construction,
          backgroundColor: themeController.buttonColor,
        ),
        const SizedBox(width: 8),

        //delete
        AnimatedButton(
          onPressed:
              selectedScrapIds.isNotEmpty
                  ? () async {
                    await showDeleteConfirmHelper(
                      context: context,
                      title: "⚠️ Xác nhận xoá",
                      content: "Bạn có chắc chắn muốn xoá báo cáo này?",
                      onDelete: () async {
                        await ScrapReportService().deleteScrapReport(
                          scrapId: selectedScrapIds.first,
                        );
                      },
                      onSuccess: () {
                        if (Get.isRegistered<BadgesController>()) {
                          Get.find<BadgesController>().fetchScrapReportRejected();
                        }
                        setState(() => selectedScrapIds.clear());
                        loadScrapReports();
                      },
                    );
                  }
                  : null,
          label: "Xóa",
          icon: Icons.delete,
          backgroundColor: const Color(0xffEA4346),
        ),
        const SizedBox(width: 5),
      ],
    );
  }

  Widget _buildPalletScrapActions() {
    if (userController.isReadOnly) return const SizedBox.shrink();
    final selected = selectedPalletReport;
    final canEditOrDelete = selected != null && selected.canEditOrDelete;

    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        AnimatedButton(
          onPressed: () {
            showDialog(
              barrierDismissible: false,
              context: context,
              builder: (_) => DialogAddScrapPallet(onSubmit: loadPalletReports),
            );
          },
          label: "Thêm Phiếu Pallet",
          icon: Icons.add,
          backgroundColor: const Color(0xFF16A34A),
        ),
        const SizedBox(width: 8),

        AnimatedButton(
          onPressed:
              canEditOrDelete
                  ? () {
                    showDialog(
                      barrierDismissible: false,
                      context: context,
                      builder:
                          (_) => DialogAddScrapPallet(
                            palletReport: selected,
                            onSubmit: loadPalletReports,
                          ),
                    );
                  }
                  : null,
          label: "Sửa",
          icon: Symbols.construction,
          backgroundColor: themeController.buttonColor,
        ),
        const SizedBox(width: 8),

        AnimatedButton(
          onPressed:
              canEditOrDelete
                  ? () async {
                    await showDeleteConfirmHelper(
                      context: context,
                      title: "⚠️ Xác nhận xoá",
                      content: "Bạn có chắc chắn muốn xoá phiếu phế liệu pallet này?",
                      onDelete: () async {
                        await ScrapReportService().deleteScrapPalletReport(
                          palletScrapId: selected.palletScrapId,
                        );
                      },
                      onSuccess: () {
                        if (Get.isRegistered<BadgesController>()) {
                          final badges = Get.find<BadgesController>();
                          badges.fetchScrapReportWaitingCheck();
                          badges.fetchScrapReportRejected();
                        }
                        loadPalletReports();
                      },
                    );
                  }
                  : null,
          label: "Xóa",
          icon: Icons.delete,
          backgroundColor: const Color(0xffEA4346),
        ),
        const SizedBox(width: 5),
      ],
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
        } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return Container(
            color: themeController.backgroundColor.value,
            child: const Center(
              child: Text(
                "Không có báo cáo phế liệu nào",
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 22),
              ),
            ),
          );
        }

        final data = snapshot.data!;
        final scrapReports = data;

        if (_cachedScraps == null || _cachedScraps != scrapReports) {
          _cachedScraps = scrapReports;
          scrapReportDatasource = ScrapReportDataSource(
            scrapReports: scrapReports,
            selectedScrapIds: selectedScrapIds,
            currentPage: 1,
            pageSize: 35,
            zoom: _zoomNotifier.value,
          );
          _cachedDatasource = scrapReportDatasource;
        }

        return ValueListenableBuilder<double>(
          valueListenable: _zoomNotifier,
          builder: (context, zoom, _) {
            return SfDataGridTheme(
              data: SfDataGridThemeData(selectionColor: Colors.blue.withValues(alpha: 0.3)),
              child: SfDataGrid(
                controller: dataGridController,
                source: scrapReportDatasource,
                isScrollbarAlwaysShown: true,
                columnWidthMode: ColumnWidthMode.auto,
                selectionMode: SelectionMode.single,
                headerRowHeight: (35 * zoom).clamp(24.0, 60.0),
                rowHeight: (40 * zoom).clamp(24.0, 60.0),
                columns: ColumnWidthTable.applySavedWidths(
                  columns: columns,
                  widths: columnWidths,
                  zoom: zoom,
                ),
                stackedHeaderRows: buildScrapReportSHR(themeController: themeController, zoom: zoom),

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
                      tableKey: 'scrapReport',
                      columnWidths: columnWidths,
                      setState: setState,
                    ),

                onSelectionChanged: (addedRows, removedRows) async {
                  if (addedRows.isEmpty && removedRows.isEmpty) return;

                  setState(() {
                    // Lấy selection thật sự từ controller
                    final selectedRows = dataGridController.selectedRows;

                    selectedScrapIds =
                        selectedRows.map((row) {
                          final cell = row.getCells().firstWhere((c) => c.columnName == 'scrapId');
                          return cell.value as int;
                        }).toList();

                    // cập nhật cho datasource
                    scrapReportDatasource.selectedScrapIds = selectedScrapIds;
                    scrapReportDatasource.notifyListeners();
                  });
                },
              ),
            );
          },
        );
      },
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
                            tableKey: 'scrapPallet',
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
                                    .value as int;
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
}

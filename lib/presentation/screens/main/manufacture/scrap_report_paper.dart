import 'package:dongtam/data/controller/theme_controller.dart';
import 'package:dongtam/data/controller/user_controller.dart';
import 'package:dongtam/data/models/scrap/scrap_report_model.dart';
import 'package:dongtam/presentation/components/dialog/add/dialog_add_scrap_report.dart';
import 'package:dongtam/presentation/components/headerTable/other/header_table_scrap_report.dart';
import 'package:dongtam/presentation/components/shared/other/dialog_shared.dart';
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
import 'package:syncfusion_flutter_datagrid/datagrid.dart';

class ScrapReportPaper extends StatefulWidget {
  const ScrapReportPaper({super.key});

  @override
  State<ScrapReportPaper> createState() => _ScrapReportPaperState();
}

class _ScrapReportPaperState extends State<ScrapReportPaper> {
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

  @override
  void initState() {
    super.initState();
    loadScrapReports();

    columns = buildScrapReportColumn(themeController: themeController, zoomNotifier: _zoomNotifier);
    ColumnWidthTable.loadWidths(tableKey: 'scrapReport', columns: columns).then((w) {
      setState(() {
        columnWidths = w;
      });
    });
  }

  void loadScrapReports() {
    setState(() {
      futureScrap = ensureMinLoading(ScrapReportService().getScrapReportWaitingCheck());
      selectedScrapIds = [];
      dataGridController.selectedRows = [];
      dataGridController.selectedRow = null;
      dataGridController.selectedIndex = -1;
    });
  }

  void _updateZoom(double newZoom) {
    final clamped = newZoom.clamp(0.5, 1.5);
    _zoomNotifier.value = clamped;
    if (_cachedDatasource != null) {
      _cachedDatasource!.zoom = clamped;
      _cachedDatasource!.notifyListeners();
    }
  }

  @override
  void dispose() {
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
                // title & buttons
                Container(padding: const EdgeInsets.all(12), child: _buildHeaderBar()),

                //table & pagination
                Expanded(
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: _buildTableSection(),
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
                    buttonColor: themeController.buttonColor.value,
                  ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => loadScrapReports(),
        backgroundColor: themeController.buttonColor.value,
        child: const Icon(Icons.refresh, color: Colors.white),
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
          children: [
            //left button
            Expanded(flex: 2, child: const SizedBox()),

            //right button
            if (!userController.isReadOnly)
            Expanded(
              flex: 3,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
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
              ),
            ),
          ],
        ),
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
            child: Center(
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
            return SfDataGrid(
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
            );
          },
        );
      },
    );
  }
}

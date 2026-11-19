import "package:dongtam/data/controller/theme_controller.dart";
import "package:dongtam/data/controller/user_controller.dart";
import "package:dongtam/data/models/warehouse/inbound_history_model.dart";
import "package:dongtam/presentation/components/dialog/export/dialog_export_inbound.dart";
import "package:dongtam/presentation/components/headerTable/warehouse/header_report_inbound.dart";
import "package:dongtam/presentation/components/shared/animation/animated_button.dart";
import "package:dongtam/presentation/components/shared/other/grid_resize_helper.dart";
import "package:dongtam/presentation/components/shared/other/left_button_search.dart";
import "package:dongtam/presentation/components/shared/other/pagination_controls.dart";
import "package:dongtam/presentation/components/shared/other/slider_zoom.dart";
import "package:dongtam/presentation/components/sources/warehouse/report_inbound_data_source.dart";
import "package:dongtam/service/warehouse_service.dart";
import "package:dongtam/utils/helper/picker_date_helper.dart";
import "package:dongtam/utils/helper/skeleton/skeleton_loading.dart";
import "package:dongtam/utils/logger/app_logger.dart";
import "package:dongtam/utils/storage/sharedPreferences/column_width_table.dart";
import "package:flutter/material.dart";
import "package:get/get.dart";
import "package:intl/intl.dart";
import "package:material_symbols_icons/material_symbols_icons.dart";
import "package:syncfusion_flutter_datagrid/datagrid.dart";

class ReportInboundHistory extends StatefulWidget {
  const ReportInboundHistory({super.key});

  @override
  State<ReportInboundHistory> createState() => _ReportInboundHistoryState();
}

class _ReportInboundHistoryState extends State<ReportInboundHistory> {
  late Future<Map<String, dynamic>> futureReportInbound;
  late ReportInboundDataSource reportInboundDataSource;
  late List<GridColumn> columns;
  final formatter = DateFormat("dd/MM/yyyy");

  //controller
  final userController = Get.find<UserController>();
  final themeController = Get.find<ThemeController>();
  final dataGridController = DataGridController();
  final headerScrollController = ScrollController();

  String searchType = "Tất cả";
  final Map<String, String> searchFieldMap = {
    "Mã Đơn Hàng": "orderId",
    "Tên Khách Hàng": "customerName",
    "Ngày Nhập Kho": "dateInbound",
    "Người Kiểm": "checkedBy",
  };

  //text controller
  TextEditingController searchController = TextEditingController();
  TextEditingController dateController = TextEditingController();

  //date range
  DateTime? startDate;
  DateTime? endDate;

  List<InboundHistoryModel>? _cachedInbounds;
  final _zoomNotifier = ValueNotifier<double>(1.0);
  ReportInboundDataSource? _cachedDatasource;

  List<int> selectedInboundId = [];
  Map<String, double> columnWidths = {}; //map header table

  //flag
  bool isTextFieldEnabled = false;
  bool isSearching = false;
  late bool isAccountant;

  //paging
  int currentPage = 1;
  int pageSize = 35;
  int pageSizeSearch = 30;

  @override
  void initState() {
    super.initState();

    isAccountant = userController.canAccess(
      departments: ["Accountant"],
      permissions: ["accountant"],
      requireDept: true,
    );
    loadReportInbound();

    columns = buildReportInboundColumn(
      themeController: themeController,
      zoomNotifier: _zoomNotifier,
    );

    ColumnWidthTable.loadWidths(tableKey: "reportInbound", columns: columns).then((w) {
      setState(() {
        columnWidths = w;
      });
    });
  }

  void _fetchData() {
    final String keyword = searchController.text.trim().toLowerCase();
    final String selectedField = searchFieldMap[searchType] ?? "";

    // Điều kiện để xác định có thực hiện search hay load mặc định
    final bool shouldSearch = isSearching && searchType != "Tất cả";
    final bool isDateSearch = searchType == "Ngày Nhập Kho";

    final String? effectiveKeyword =
        shouldSearch
            ? (isDateSearch
                ? (startDate != null && endDate != null
                    ? "${formatter.format(startDate!)} - ${formatter.format(endDate!)}"
                    : "date")
                : keyword)
            : null;

    futureReportInbound = ensureMinLoading(
      WarehouseService().getAllInboundHistory(
        page: currentPage,
        pageSize: pageSize,
        field: shouldSearch ? selectedField : null,
        keyword: effectiveKeyword,
        startDate: (shouldSearch && isDateSearch) ? startDate : null,
        endDate: (shouldSearch && isDateSearch) ? endDate : null,
      ),
    );

    selectedInboundId.clear();
  }

  void loadReportInbound() {
    setState(() => _fetchData());
  }

  void searchReportInbound() {
    String keyword = searchController.text.trim().toLowerCase();
    final bool isDateSearch = searchType == "Ngày Nhập Kho";

    if (isDateSearch) {
      if (startDate == null || endDate == null) {
        AppLogger.w("searchOrders => chưa chọn khoảng thời gian");
        return;
      }
    } else if (isTextFieldEnabled && keyword.isEmpty) {
      AppLogger.w("searchReportInbound => searchType=$searchType nhưng keyword rỗng");
      return;
    }

    setState(() {
      currentPage = 1;
      isSearching = (searchType != "Tất cả");
      _fetchData();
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
    super.dispose();
    _zoomNotifier.dispose();
    searchController.dispose();
    dateController.dispose();
    headerScrollController.dispose();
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
                Container(padding: const EdgeInsets.all(12), child: _buildHeaderBar(isAccountant)),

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
        onPressed: () => loadReportInbound(),
        backgroundColor: themeController.buttonColor.value,
        child: const Icon(Icons.refresh, color: Colors.white),
      ),
    );
  }

  Widget _buildHeaderBar(bool isAccountant) {
    return Column(
      children: [
        //title
        Text(
          "LỊCH SỬ NHẬP KHO",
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
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      //left button
                      LeftButtonSearch(
                        selectedType: searchType,
                        types: const [
                          "Tất cả",
                          "Mã Đơn Hàng",
                          "Tên Khách Hàng",
                          "Ngày Nhập Kho",
                          "Người Kiểm",
                        ],
                        onTypeChanged: (value) {
                          setState(() {
                            searchType = value;
                            isTextFieldEnabled = value != "Tất cả";

                            startDate = null;
                            endDate = null;

                            if (searchType == "Tất cả" && searchController.text.isNotEmpty) {
                              searchController.clear();
                              currentPage = 1;
                              _fetchData();
                            }
                          });
                        },
                        controller: searchController,
                        textFieldEnabled: isTextFieldEnabled,
                        buttonColor: themeController.buttonColor,
                        onSearch: () => searchReportInbound(),
                        customInputBuilder: (inputWidth) {
                          if (searchType != "Ngày Nhập Kho") return null;

                          return PickerDateHelper(
                            width: inputWidth,
                            startDate: startDate,
                            endDate: endDate,
                            onDateRangeChanged: (range) {
                              setState(() {
                                startDate = range.start;
                                endDate = range.end;
                              });
                            },
                          );
                        },
                      ),
                      const SizedBox(width: 20),

                      //right button
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          //export excel
                          isAccountant
                              ? AnimatedButton(
                                onPressed: () async {
                                  showDialog(
                                    context: context,
                                    builder: (_) => DialogExportInbound(),
                                  );
                                },
                                label: "Xuất Excel",
                                icon: Symbols.file_download,
                                backgroundColor: themeController.buttonColor,
                              )
                              : const SizedBox.shrink(),
                          const SizedBox(width: 8),
                        ],
                      ),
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

  Widget _buildTableSection() {
    return FutureBuilder(
      future: futureReportInbound,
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
        } else if (!snapshot.hasData || snapshot.data!["inbounds"].isEmpty) {
          return Container(
            color: themeController.backgroundColor.value,
            child: Center(
              child: Text(
                "Không có đơn hàng nào",
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 22),
              ),
            ),
          );
        }

        final data = snapshot.data!;
        final reportInbounds = data["inbounds"] as List<InboundHistoryModel>;
        final currentPg = data["currentPage"];
        final totalPgs = data["totalPages"];

        if (_cachedInbounds == null || _cachedInbounds != reportInbounds) {
          _cachedInbounds = reportInbounds;
          reportInboundDataSource = ReportInboundDataSource(
            reportInbounds: reportInbounds,
            selectedInboundId: selectedInboundId,
            currentPage: currentPage,
            pageSize: pageSize,
            zoom: _zoomNotifier.value,
          );
          _cachedDatasource = reportInboundDataSource;
        }

        return ValueListenableBuilder<double>(
          valueListenable: _zoomNotifier,
          builder: (context, zoom, _) {
            return Column(
              children: [
                //table
                Expanded(
                  child: SfDataGrid(
                    controller: dataGridController,
                    source: reportInboundDataSource,
                    isScrollbarAlwaysShown: true,
                    allowExpandCollapseGroup: true, // Bật grouping
                    autoExpandGroups: true,
                    columnWidthMode: ColumnWidthMode.auto,
                    navigationMode: GridNavigationMode.row,
                    selectionMode: SelectionMode.multiple,
                    headerRowHeight: (35 * zoom).clamp(24.0, 60.0),
                    rowHeight: (40 * zoom).clamp(24.0, 60.0),
                    columns: ColumnWidthTable.applySavedWidths(
                      columns: columns,
                      widths: columnWidths,
                      zoom: zoom,
                    ),
                    stackedHeaderRows: buildReportInboundSHR(
                      themeController: themeController,
                      zoom: zoom,
                    ),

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
                          tableKey: "reportInbound",
                          columnWidths: columnWidths,
                          setState: setState,
                        ),

                    onSelectionChanged: (addedRows, removedRows) {
                      if (addedRows.isEmpty && removedRows.isEmpty) return;

                      setState(() {
                        final selectedRows = dataGridController.selectedRows;

                        selectedInboundId =
                            selectedRows
                                .map((row) {
                                  final cell = row.getCells().firstWhere(
                                    (c) => c.columnName == "inboundId",
                                    orElse:
                                        () =>
                                            const DataGridCell(columnName: "inboundId", value: ""),
                                  );

                                  return int.tryParse(cell.value.toString());
                                })
                                .where((id) => id != null)
                                .cast<int>()
                                .toList();

                        reportInboundDataSource.selectedInboundId = selectedInboundId;
                        reportInboundDataSource.notifyListeners();
                      });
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
                      loadReportInbound();
                    });
                  },
                  onNext: () {
                    setState(() {
                      currentPage++;
                      loadReportInbound();
                    });
                  },
                  onJumpToPage: (page) {
                    setState(() {
                      currentPage = page;
                      loadReportInbound();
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
}

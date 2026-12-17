import "package:dongtam/data/controller/theme_controller.dart";
import "package:dongtam/data/controller/user_controller.dart";
import "package:dongtam/data/models/order/order_model.dart";
import "package:dongtam/data/models/warehouse/inventory/inventory_wip_sheet_model.dart";
import "package:dongtam/presentation/components/dialog/export/dialog_export_inventory_wip.dart";
import "package:dongtam/presentation/components/headerTable/warehouse/inventory/header_inventory_wip.dart";
import "package:dongtam/presentation/components/shared/animation/animated_button.dart";
import "package:dongtam/presentation/components/shared/other/grid_resize_helper.dart";
import "package:dongtam/presentation/components/shared/other/left_button_search.dart";
import "package:dongtam/presentation/components/shared/other/pagination_controls.dart";
import "package:dongtam/presentation/components/shared/other/slider_zoom.dart";
import "package:dongtam/presentation/components/sources/warehouse/inventory/inventory_wip_data_source.dart";
import "package:dongtam/service/warehouse_service.dart";
import "package:dongtam/utils/helper/skeleton/skeleton_loading.dart";
import "package:dongtam/utils/logger/app_logger.dart";
import "package:dongtam/utils/storage/sharedPreferences/column_width_table.dart";
import "package:flutter/material.dart";
import "package:flutter/services.dart";
import "package:get/get.dart";
import "package:material_symbols_icons/symbols.dart";
import "package:syncfusion_flutter_core/theme.dart";
import "package:syncfusion_flutter_datagrid/datagrid.dart";

class InventoryWip extends StatefulWidget {
  const InventoryWip({super.key});

  @override
  State<InventoryWip> createState() => _InventoryWipState();
}

class _InventoryWipState extends State<InventoryWip> {
  late Future<Map<String, dynamic>> futureInventoryWip;
  late List<GridColumn> columns;

  final userController = Get.find<UserController>();
  final dataGridController = DataGridController();
  final themeController = Get.find<ThemeController>();

  // Search
  String searchType = "Tất cả";
  final Map<String, String> searchFieldMap = {
    "Mã Đơn Hàng": "orderId",
    "Tên Khách Hàng": "customerName",
  };

  // Notifiers
  final _zoomNotifier = ValueNotifier<double>(1.0);
  final _selectedWipSheetIdsNotifier = ValueNotifier<List<int>>([]);

  // Datasource and cache
  List<InventoryWipSheetModel>? _cachedWipSheets;
  InventoryWipDataSource? _cachedDatasource;
  Map<String, double> columnWidths = {};

  double _lastTotalPrice = 0;

  // Controllers
  final headerScrollController = ScrollController();
  final searchController = TextEditingController();

  // Flags
  late bool canEdit;
  bool isTextFieldEnabled = false;
  bool isSearching = false;
  bool _isSelectionChange = false;

  // Pagination
  int currentPage = 1;
  int pageSize = 35;

  @override
  void initState() {
    super.initState();
    canEdit = userController.canAccess(
      departments: ["Plan", "Delivery", "Accountant"],
      requireDept: true,
    );

    loadInventoryWip();

    columns = buildInventoryWipColumn(
      themeController: themeController,
      zoomNotifier: _zoomNotifier,
    );

    ColumnWidthTable.loadWidths(tableKey: "inventory_wip", columns: columns).then((w) {
      setState(() {
        columnWidths = w;
      });
    });
  }

  void _fetchData() {
    final String keyword = searchController.text.trim().toLowerCase();
    final String selectedField = searchFieldMap[searchType] ?? "";
    final bool shouldSearch = isSearching && searchType != "Tất cả";

    futureInventoryWip = ensureMinLoading(
      WarehouseService().getInventoryWipSheets(
        page: currentPage,
        pageSize: pageSize,
        field: shouldSearch ? selectedField : null,
        keyword: shouldSearch ? keyword : null,
      ),
    );

    _selectedWipSheetIdsNotifier.value = [];
    dataGridController.selectedRows = [];
  }

  void loadInventoryWip() {
    setState(() => _fetchData());
  }

  void searchInventoryWip() {
    String keyword = searchController.text.trim().toLowerCase();

    if (isTextFieldEnabled && keyword.isEmpty) {
      AppLogger.w("searchInventoryWip: search bị bỏ qua vì keyword trống");
      return;
    }

    setState(() {
      currentPage = 1;
      isSearching = (searchType != "Tất cả");
      _fetchData();
    });
  }

  void _updateSelectedIdsFromRows(List<DataGridRow> rows) {
    final newIds =
        rows
            .map((row) {
              final cell = row.getCells().firstWhere(
                (c) => c.columnName == "wipSheetId",
                orElse: () => const DataGridCell(columnName: "wipSheetId", value: ""),
              );
              return int.tryParse(cell.value.toString());
            })
            .where((id) => id != null)
            .cast<int>()
            .toList();

    _selectedWipSheetIdsNotifier.value = newIds;
    _cachedDatasource?.selectedWipSheetIds = newIds;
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
    searchController.dispose();
    _zoomNotifier.dispose();
    _selectedWipSheetIdsNotifier.dispose();
    headerScrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: themeController.backgroundColor.value,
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
                // Header Bar
                Container(padding: const EdgeInsets.all(12), child: _buildHeaderBar()),

                // Table Section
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

            // Slider Zoom
            ValueListenableBuilder<double>(
              valueListenable: _zoomNotifier,
              builder: (context, zoom, _) {
                return SliderZoom(
                  zoomLevel: zoom,
                  onZoomChanged: _updateZoom,
                  initialMargin: Offset(75, 200),
                  buttonColor: themeController.buttonColor.value,
                );
              },
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => loadInventoryWip(),
        backgroundColor: themeController.buttonColor.value,
        child: const Icon(Icons.refresh, color: Colors.white),
      ),
    );
  }

  Widget _buildHeaderBar() {
    return Column(
      children: [
        // Title
        Text(
          "TỒN KHO BÁN THÀNH PHẨM",
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 22,
            color: themeController.currentColor.value,
          ),
        ),

        // Controls
        LayoutBuilder(
          builder: (context, constraints) {
            return Scrollbar(
              controller: headerScrollController,
              child: SingleChildScrollView(
                controller: headerScrollController,
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.only(bottom: 5),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    ConstrainedBox(
                      constraints: BoxConstraints(minWidth: constraints.maxWidth),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          // Left Search
                          LeftButtonSearch(
                            selectedType: searchType,
                            types: const ["Tất cả", "Mã Đơn Hàng", "Tên Khách Hàng"],
                            onTypeChanged: (value) {
                              setState(() {
                                searchType = value;
                                isTextFieldEnabled = searchType != "Tất cả";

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
                            onSearch: () => searchInventoryWip(),
                          ),
                          const SizedBox(width: 20),

                          // Right Buttons
                          if (!userController.isReadOnly)
                            Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                              AnimatedButton(
                                onPressed: () {
                                  showDialog(
                                    context: context,
                                    builder: (_) => const DialogExportInventoryWip(),
                                  );
                                },
                                label: "Xuất Excel",
                                icon: Symbols.file_download,
                                backgroundColor: themeController.buttonColor,
                              ),
                              const SizedBox(width: 5),
                            ],
                          ),
                        ],
                      ),
                    ),

                    // Total Price
                    Padding(
                      padding: const EdgeInsets.only(right: 7),
                      child: FutureBuilder(
                        future: futureInventoryWip,
                        builder: (context, snapshot) {
                          final isLoading = snapshot.connectionState == ConnectionState.waiting;

                          if (snapshot.hasData) {
                            final rawValue = snapshot.data?["totalValueInventory"];
                            final double totalValue =
                                double.tryParse(rawValue?.toString() ?? "") ?? 0.0;
                            _lastTotalPrice = totalValue;
                          }

                          return AnimatedOpacity(
                            duration: const Duration(milliseconds: 400),
                            opacity: isLoading ? 0.4 : 1.0,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                const Text(
                                  "Tổng Giá Trị Tồn BTP: ",
                                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                                ),
                                _buildAnimatedCounter(
                                  targetValue: _lastTotalPrice,
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 18,
                                    color: Colors.green.shade500,
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                  ],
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
      future: futureInventoryWip,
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
        } else if (!snapshot.hasData ||
            snapshot.data!["wipSheets"] == null ||
            (snapshot.data!["wipSheets"] as List).isEmpty) {
          return Container(
            color: themeController.backgroundColor.value,
            child: const Center(
              child: Text(
                "Không có đơn bán thành phẩm tồn kho nào",
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 22),
              ),
            ),
          );
        }

        final data = snapshot.data!;
        final wipSheets = data["wipSheets"] as List<InventoryWipSheetModel>;
        final currentPg = data["currentPage"];
        final totalPgs = data["totalPages"];

        if (_cachedWipSheets == null || _cachedWipSheets != wipSheets) {
          _cachedWipSheets = wipSheets;
          _cachedDatasource = InventoryWipDataSource(
            wipSheets: wipSheets,
            selectedWipSheetIds: _selectedWipSheetIdsNotifier.value,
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
                Expanded(
                  child: StatefulBuilder(
                    builder: (context, localSetState) {
                      return SfDataGridTheme(
                        data: SfDataGridThemeData(
                          selectionColor: Colors.blue.withValues(alpha: 0.3),
                          currentCellStyle: const DataGridCurrentCellStyle(
                            borderColor: Colors.transparent,
                            borderWidth: 0,
                          ),
                        ),
                        child: SfDataGrid(
                          controller: dataGridController,
                          source: _cachedDatasource!,
                          isScrollbarAlwaysShown: true,
                          allowExpandCollapseGroup: true,
                          autoExpandGroups: true,
                          columnWidthMode: ColumnWidthMode.auto,
                          selectionMode: SelectionMode.multiple,
                          headerRowHeight: (30 * zoom).clamp(28.0, 50.0),
                          rowHeight: (40 * zoom).clamp(24.0, 60.0),
                          columns: ColumnWidthTable.applySavedWidths(
                            columns: columns,
                            widths: columnWidths,
                            zoom: zoom,
                          ),
                          stackedHeaderRows: buildInventoryWipSHR(
                            themeController: themeController,
                            zoom: zoom,
                          ),
                          allowColumnsResizing: true,
                          columnResizeMode: ColumnResizeMode.onResize,
                          onColumnResizeStart: GridResizeHelper.onResizeStart,
                          onColumnResizeUpdate:
                              (details) => GridResizeHelper.onResizeUpdate(
                                details: details,
                                columns: columns,
                                setState: localSetState,
                              ),
                          onColumnResizeEnd:
                              (details) => GridResizeHelper.onResizeEnd(
                                details: details,
                                tableKey: "inventory_wip",
                                columnWidths: columnWidths,
                                setState: setState,
                              ),
                          onSelectionChanging: (addedRows, removedRows) {
                            if (_isSelectionChange) return true;

                            final keys = HardwareKeyboard.instance.logicalKeysPressed;
                            final isShiftPressed =
                                keys.contains(LogicalKeyboardKey.shiftLeft) ||
                                keys.contains(LogicalKeyboardKey.shiftRight);

                            if (isShiftPressed &&
                                dataGridController.selectedRows.isNotEmpty &&
                                addedRows.isNotEmpty) {
                              final lastSelected = dataGridController.selectedRows.last;
                              final newlyClicked = addedRows.last;

                              final allRows = _cachedDatasource!.rows;
                              final startIdx = allRows.indexOf(lastSelected);
                              final endIdx = allRows.indexOf(newlyClicked);

                              if (startIdx != -1 && endIdx != -1) {
                                final min = startIdx < endIdx ? startIdx : endIdx;
                                final max = startIdx > endIdx ? startIdx : endIdx;

                                final List<DataGridRow> rangeSelection = [];
                                for (int i = min; i <= max; i++) {
                                  rangeSelection.add(allRows[i]);
                                }

                                _isSelectionChange = true;
                                dataGridController.selectedRows = List.from(rangeSelection);
                                _isSelectionChange = false;

                                Future.microtask(() {
                                  _isSelectionChange = true;
                                  dataGridController.selectedRows = List.from(rangeSelection);
                                  _isSelectionChange = false;
                                  _updateSelectedIdsFromRows(rangeSelection);
                                });
                                return false;
                              }
                            }
                            return true;
                          },
                          onSelectionChanged: (addedRows, removedRows) {
                            if (addedRows.isEmpty && removedRows.isEmpty) return;

                            final keys = HardwareKeyboard.instance.logicalKeysPressed;
                            final isCtrlPressed =
                                keys.contains(LogicalKeyboardKey.controlLeft) ||
                                keys.contains(LogicalKeyboardKey.controlRight);
                            final isShiftPressed =
                                keys.contains(LogicalKeyboardKey.shiftLeft) ||
                                keys.contains(LogicalKeyboardKey.shiftRight);

                            if (!isCtrlPressed && !isShiftPressed) {
                              if (addedRows.isNotEmpty) {
                                final latestRow = addedRows.last;
                                _isSelectionChange = true;
                                dataGridController.selectedRows = [latestRow];
                                _isSelectionChange = false;
                              } else if (removedRows.isNotEmpty &&
                                  dataGridController.selectedRows.isNotEmpty) {
                                final clickedRow = removedRows.first;
                                _isSelectionChange = true;
                                dataGridController.selectedRows = [clickedRow];
                                _isSelectionChange = false;
                              }
                            }

                            _updateSelectedIdsFromRows(dataGridController.selectedRows);
                          },
                        ),
                      );
                    },
                  ),
                ),

                // Pagination
                PaginationControls(
                  currentPage: currentPg,
                  totalPages: totalPgs,
                  onPrevious: () {
                    setState(() {
                      currentPage--;
                      loadInventoryWip();
                    });
                  },
                  onNext: () {
                    setState(() {
                      currentPage++;
                      loadInventoryWip();
                    });
                  },
                  onJumpToPage: (page) {
                    setState(() {
                      currentPage = page;
                      loadInventoryWip();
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

  Widget _buildAnimatedCounter({required num targetValue, required TextStyle style}) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(end: targetValue.toDouble()),
      duration: const Duration(milliseconds: 500),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) {
        return Text(OrderModel.formatCurrency(value), style: style);
      },
    );
  }
}

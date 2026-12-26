import "package:dongtam/data/controller/theme_controller.dart";
import "package:dongtam/data/controller/user_controller.dart";
import "package:dongtam/data/models/order/order_model.dart";
import "package:dongtam/data/models/planning/planning_box_model.dart";
import "package:dongtam/presentation/components/dialog/export/dialog_export_orders.dart";
import "package:dongtam/presentation/components/dialog/notification/dialog_order_notification.dart";
import "package:dongtam/presentation/components/headerTable/synthetic/orders/header_synthetic_order_detail.dart";
import "package:dongtam/presentation/components/headerTable/synthetic/orders/header_synthetic_orders.dart";
import "package:dongtam/presentation/components/shared/animation/animated_button.dart";
import "package:dongtam/presentation/components/shared/other/dialog_shared.dart";
import "package:dongtam/presentation/components/shared/other/grid_resize_helper.dart";
import "package:dongtam/presentation/components/shared/other/left_button_search.dart";
import "package:dongtam/presentation/components/shared/other/pagination_controls.dart";
import "package:dongtam/presentation/components/shared/other/slider_zoom.dart";
import "package:dongtam/presentation/components/shared/planning/widgets_planning.dart";
import "package:dongtam/presentation/components/sources/synthetic/order/synthetic_box_detail_data_source.dart";
import "package:dongtam/presentation/components/sources/synthetic/order/synthetic_orders_data_source.dart";
import "package:dongtam/service/synthetic_service.dart";
import "package:dongtam/utils/handleError/api_exception.dart";
import "package:dongtam/utils/handleError/show_snack_bar.dart";
import "package:dongtam/utils/helper/picker_date_helper.dart";
import "package:dongtam/utils/helper/sales_user_helper.dart";
import "package:dongtam/utils/helper/skeleton/skeleton_loading.dart";
import "package:dongtam/utils/logger/app_logger.dart";
import "package:dongtam/utils/storage/sharedPreferences/column_width_table.dart";
import "package:flutter/material.dart";
import "package:flutter/services.dart";
import "package:get/get.dart";
import "package:intl/intl.dart";
import "package:material_symbols_icons/symbols.dart";
import "package:syncfusion_flutter_core/theme.dart";
import "package:syncfusion_flutter_datagrid/datagrid.dart";

class SyntheticOrder extends StatefulWidget {
  const SyntheticOrder({super.key});

  @override
  State<SyntheticOrder> createState() => _SyntheticOrderState();
}

class _SyntheticOrderState extends State<SyntheticOrder> {
  late Future<Map<String, dynamic>> futureOrders;
  late List<GridColumn> columnsOrders;
  late List<GridColumn> columnsBoxes;
  final formatter = DateFormat('dd/MM/yyyy');

  //controllers
  final dataGridController = DataGridController();
  final userController = Get.find<UserController>();
  final themeController = Get.find<ThemeController>();
  final headerScrollController = ScrollController();

  //width column
  Map<String, double> columnWidthOrders = {}; //map header table
  Map<String, double> columnWidthBoxes = {};

  //notifiers
  final _zoomNotifier = ValueNotifier<double>(1.0);
  final _selectedOrderIdsNotifier = ValueNotifier<List<String>>([]);
  // List<String> selectedOrderIds = [];

  //datasource and cache
  List<OrderModel>? _cachedOrders;
  SyntheticOrdersDataSource? _cachedDatasource;
  List<PlanningBoxModel> selectedBoxesDetail = [];

  //search
  String searchType = "Tất cả";
  final Map<String, String> searchFieldMap = {
    "orderId": "Mã Đơn Hàng",
    "customerName": "Tên Khách Hàng",
    "dayReceiveOrder": "Ngày Nhận Đơn",
    "fullName": "Nhân Viên",
  };

  //filter by status
  String filterType = "all";
  final Map<String, String> filterOptions = {
    "all": "Tất cả",
    "accept": "Chờ Lên Kế Hoạch",
    "planning": "Chưa Hoàn Thành",
    "completed": "Hoàn Thành",
  };

  //filter by sales user (dành cho manager trở lên)
  String selectedSalesUser = "Tất cả";
  int? selectedSaleUserId;
  List<String> salesUserItems = ["Tất cả"];
  Map<String, String?> salesUserMap = {"Tất cả": null};

  //text controller
  TextEditingController searchController = TextEditingController();

  //date range
  DateTime? startDate;
  DateTime? endDate;

  //flag
  late bool isPlan;
  late bool isAccountant;
  late bool isSaleManager;
  late bool isRegularSale;
  bool isSearching = false;
  bool isTextFieldEnabled = false;
  bool _isSelectionChange = false;

  //paging
  int currentPage = 1;
  int pageSize = 35;
  int pageSizeSearch = 30;

  @override
  void initState() {
    super.initState();

    // Check permission
    isPlan = userController.canAccess(
      departments: ["Operation"],
      permissions: ["plan"],
      requireDept: true,
    );
    isAccountant = userController.canAccess(
      departments: ["Accountant"],
      permissions: ["accountant"],
      requireDept: true,
    );
    isSaleManager = userController.canView(
      roles: ["manager"],
      departments: ["Sale"],
      requireDept: true,
    );
    isRegularSale = userController.canView(departments: ["Sale"], requireDept: true);

    // final userDept = userController.department.value.toLowerCase();
    // isRegularSale = userController.role.value == "user" && userDept == "sale";
    // final isSaleManager = userController.role.value == "manager" && userDept == "sale";

    if (isSaleManager) {
      final ownId = userController.userId.value;
      final ownName = userController.fullName.value.trim();
      final ownLabel = ownName.isNotEmpty ? getShortName(ownName) : "Của tôi";

      selectedSaleUserId = ownId;
      selectedSalesUser = ownLabel;
      salesUserItems = ["Tất cả", ownLabel];
      salesUserMap = {"Tất cả": null, ownLabel: ownId.toString()};
    }

    if (isSaleManager) {
      _loadSalesUsers();
    }
    loadOrders();

    columnsOrders = buildSyntheticOrderColumn(
      themeController: themeController,
      zoomNotifier: _zoomNotifier,
    );
    columnsBoxes = buildSyntheticBoxesColumn(
      themeController: themeController,
      zoomNotifier: _zoomNotifier,
    );

    ColumnWidthTable.loadWidths(tableKey: "syntheticOrders", columns: columnsOrders).then((w) {
      setState(() {
        columnWidthOrders = w;
      });
    });

    ColumnWidthTable.loadWidths(tableKey: "syntheticBoxes", columns: columnsBoxes).then((w) {
      setState(() {
        columnWidthBoxes = w;
      });
    });
  }

  Future<void> _loadSalesUsers() async {
    final result = await fetchSalesUserDropdownData();
    if (mounted && result != null) {
      setState(() {
        final newItems = List<String>.from(result.items);
        final newMap = Map<String, String?>.from(result.userIdMap);

        if (selectedSaleUserId != null) {
          final targetIdStr = selectedSaleUserId.toString();
          final matchedEntry = newMap.entries.where((e) => e.value == targetIdStr).firstOrNull;

          if (matchedEntry != null) {
            selectedSalesUser = matchedEntry.key;
          } else {
            final ownName = userController.fullName.value.trim();
            final fallbackLabel = ownName.isNotEmpty ? getShortName(ownName) : "Của tôi";
            if (!newMap.containsKey(fallbackLabel)) {
              newItems.add(fallbackLabel);
              newMap[fallbackLabel] = targetIdStr;
            }
            selectedSalesUser = fallbackLabel;
          }
        }

        salesUserMap = newMap;
        salesUserItems = newItems;
      });
    }
  }

  void _fetchData() {
    final String keyword = searchController.text.trim().toLowerCase();
    final String selectedField =
        searchFieldMap.entries
            .firstWhere((e) => e.value == searchType, orElse: () => const MapEntry("", ""))
            .key;

    // Điều kiện để xác định có thực hiện search hay load mặc định
    final bool shouldSearch = (searchType != "Tất cả");
    final bool isDateSearch = searchType == "Ngày Nhận Đơn";

    final String? effectiveKeyword =
        shouldSearch
            ? (isDateSearch
                ? (startDate != null && endDate != null
                    ? "${formatter.format(startDate!)} - ${formatter.format(endDate!)}"
                    : "date")
                : keyword)
            : null;

    futureOrders = ensureMinLoading(
      SyntheticService().getAllSyntheticOrders(
        page: currentPage,
        pageSize: pageSize,
        status: filterType,
        allOrders: filterType,
        saleUserId: isSaleManager ? selectedSaleUserId : null,
        field: shouldSearch ? selectedField : null,
        keyword: effectiveKeyword,
        startDate: (shouldSearch && isDateSearch) ? startDate : null,
        endDate: (shouldSearch && isDateSearch) ? endDate : null,
      ),
    );

    selectedBoxesDetail = [];
    _selectedOrderIdsNotifier.value = [];
    dataGridController.selectedRows = [];
  }

  void loadOrders() {
    setState(() => _fetchData());
  }

  void searchOrders() {
    final bool isDateSearch = searchType == "Ngày Nhận Đơn";
    final String keyword = searchController.text.trim().toLowerCase();

    if (isDateSearch) {
      if (startDate == null || endDate == null) {
        AppLogger.w("searchOrders => chưa chọn khoảng thời gian");
        return;
      }
    } else if (isTextFieldEnabled && keyword.isEmpty) {
      AppLogger.w("searchOrders => searchType=$searchType nhưng keyword rỗng");
      return;
    }

    currentPage = 1;
    setState(() => _fetchData());
  }

  void _updateSelectedIdsFromRows(List<DataGridRow> rows) async {
    final List<String> currentSelectedIds =
        dataGridController.selectedRows.map((row) {
          return row.getCells().firstWhere((cell) => cell.columnName == 'orderId').value.toString();
        }).toList();

    // Cập nhật danh sách ID và tạm thời xóa chi tiết cũ
    setState(() {
      _selectedOrderIdsNotifier.value = currentSelectedIds;
      selectedBoxesDetail = [];
    });

    if (currentSelectedIds.length == 1) {
      try {
        final detail = await SyntheticService().getSyntheticBoxDetail(
          orderId: currentSelectedIds.first,
        );

        setState(() {
          if (detail != null) {
            selectedBoxesDetail = [detail];
          }
        });
      } catch (e) {
        AppLogger.e("Lỗi khi lấy chi tiết làm thùng: $e");
      }
    }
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
    searchController.dispose();
    _zoomNotifier.dispose();
    _selectedOrderIdsNotifier.dispose();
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
              builder: (context, zoom, _) {
                return SliderZoom(
                  zoomLevel: zoom,
                  onZoomChanged: _updateZoom,
                  // initialMargin: Offset(73, 125),
                  initialMargin: Offset(73, 152),
                  buttonColor: themeController.buttonColor.value,
                );
              },
            ),
          ],
        ),
      ),

      floatingActionButton: FloatingActionButton(
        onPressed: () => loadOrders(),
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
          "TỔNG HỢP ĐƠN HÀNG",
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
                        types: [
                          "Tất cả",
                          "Mã Đơn Hàng",
                          "Tên Khách Hàng",
                          "Ngày Nhận Đơn",
                          if (!isRegularSale) "Nhân Viên",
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
                        onSearch: () => searchOrders(),
                        customInputBuilder: (inputWidth) {
                          if (searchType != "Ngày Nhận Đơn") return null;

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
                      ValueListenableBuilder(
                        valueListenable: _selectedOrderIdsNotifier,
                        builder: (context, selectedOrderIds, _) {
                          final bool hasSelection =
                              selectedOrderIds.isNotEmpty && selectedOrderIds.length == 1;

                          return Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              //send request
                              isRegularSale
                                  ? AnimatedButton(
                                    onPressed:
                                        hasSelection
                                            ? () {
                                              showDialog(
                                                context: context,
                                                builder:
                                                    (_) => DialogOrderNotification(
                                                      orderId: selectedOrderIds.first,
                                                      onLoading: () => loadOrders(),
                                                    ),
                                              );
                                            }
                                            : null,
                                    label: "Gửi Yêu Cầu",
                                    icon: Icons.send,
                                    backgroundColor: themeController.buttonColor,
                                  )
                                  : const SizedBox.shrink(),

                              //export excel
                              isAccountant
                                  ? AnimatedButton(
                                    onPressed: () async {
                                      showDialog(
                                        context: context,
                                        builder: (_) => DialogExportOrders(),
                                      );
                                    },
                                    label: "Xuất Excel",
                                    icon: Symbols.file_download,
                                    backgroundColor: themeController.buttonColor,
                                  )
                                  : const SizedBox.shrink(),
                              const SizedBox(width: 8),

                              //complete order
                              isPlan
                                  ? AnimatedButton(
                                    onPressed:
                                        selectedOrderIds.isEmpty
                                            ? null
                                            : () async {
                                              try {
                                                final bool confirm = await showConfirmDialog(
                                                  context: context,
                                                  title: "Xác nhận hoàn thành đơn hàng",
                                                  content:
                                                      "Bạn có chắc chắn muốn hoàn thành đơn hàng này?",
                                                  confirmText: "Xác nhận",
                                                );

                                                if (confirm) {
                                                  final success = await SyntheticService()
                                                      .completeOrders(orderIds: selectedOrderIds);

                                                  if (success) {
                                                    if (context.mounted) {
                                                      showSnackBarSuccess(
                                                        context,
                                                        "Đơn hàng đã được hoàn thành thành công.",
                                                      );

                                                      setState(() {
                                                        selectedOrderIds.clear();
                                                        loadOrders();
                                                      });
                                                    }
                                                  }
                                                  return true;
                                                }
                                                return false;
                                              } on ApiException catch (e) {
                                                final errorText = switch (e.errorCode) {
                                                  "EMPLOYEE_NOT_FOUND" => e.message!,
                                                  "INVALID_ORDER_STATUS" => e.message!,
                                                  "ZERO_QTY_PRODUCED" => e.message!,
                                                  _ => 'Có lỗi xảy ra, vui lòng thử lại',
                                                };

                                                if (context.mounted) {
                                                  showSnackBarError(context, errorText);
                                                }
                                                return false;
                                              } catch (e) {
                                                if (context.mounted) {
                                                  showSnackBarError(
                                                    context,
                                                    "Hoàn thành đơn hàng thất bại",
                                                  );
                                                }
                                                return false;
                                              }
                                            },
                                    label: "Hoàn Thành",
                                    icon: Symbols.export_notes,
                                    backgroundColor: themeController.buttonColor,
                                  )
                                  : const SizedBox.shrink(),
                              const SizedBox(width: 8),

                              //filter by sales user for manager
                              if (isSaleManager) ...[
                                buildDropdownItems(
                                  value:
                                      salesUserItems.contains(selectedSalesUser)
                                          ? selectedSalesUser
                                          : salesUserItems.first,
                                  items: salesUserItems,
                                  width: 160,
                                  itemLabelBuilder:
                                      (item) => item == "Tất cả" ? "NV: Tất cả" : item,
                                  onChanged: (value) {
                                    if (value != null && value != selectedSalesUser) {
                                      setState(() {
                                        selectedSalesUser = value;
                                        final rawId = salesUserMap[value];
                                        selectedSaleUserId =
                                            rawId != null ? int.tryParse(rawId) : null;
                                        selectedOrderIds.clear();
                                        selectedBoxesDetail = [];
                                        currentPage = 1;
                                        _fetchData();
                                      });
                                    }
                                  },
                                ),
                                const SizedBox(width: 8),
                              ],

                              //filter status
                              buildDropdownItems(
                                value: filterType,
                                items: const ["all", "accept", "planning", "completed"],
                                width: 195,
                                itemLabelBuilder: (value) {
                                  final label = filterOptions[value] ?? value;
                                  return label == "Tất cả" ? "Trạng Thái: Tất cả" : label;
                                },
                                onChanged:
                                    (value) => {
                                      setState(() {
                                        filterType = value!;
                                        selectedOrderIds.clear();
                                        selectedBoxesDetail = [];
                                        currentPage = 1;
                                        loadOrders();
                                      }),
                                    },
                              ),
                              const SizedBox(width: 8),
                            ],
                          );
                        },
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
      future: futureOrders,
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
        } else if (!snapshot.hasData || snapshot.data!["orders"].isEmpty) {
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
        final orders = data["orders"] as List<OrderModel>;
        final currentPg = data["currentPage"];
        final totalPgs = data["totalPages"];

        if (_cachedOrders == null || _cachedOrders != orders) {
          _cachedOrders = orders;
          _cachedDatasource = SyntheticOrdersDataSource(
            orders: orders,
            selectedOrderIds: _selectedOrderIdsNotifier.value,
            currentPage: currentPg,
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
                          currentCellStyle: const DataGridCurrentCellStyle(
                            borderColor: Colors.transparent,
                            borderWidth: 0,
                          ),
                        ),
                        child: Column(
                          children: [
                            Expanded(
                              flex: 2,
                              child: SfDataGrid(
                                controller: dataGridController,
                                source: _cachedDatasource!,
                                isScrollbarAlwaysShown: true,
                                columnWidthMode: ColumnWidthMode.auto,
                                selectionMode: SelectionMode.multiple,
                                headerRowHeight: (35 * zoom).clamp(24.0, 60.0),
                                rowHeight: (40 * zoom).clamp(24.0, 60.0),
                                columns: ColumnWidthTable.applySavedWidths(
                                  columns: columnsOrders,
                                  widths: columnWidthOrders,
                                  zoom: zoom,
                                ),
                                stackedHeaderRows: buildSyntheticOrdersSHR(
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
                                      columns: columnsOrders,
                                      setState: localSetState,
                                    ),
                                onColumnResizeEnd:
                                    (details) => GridResizeHelper.onResizeEnd(
                                      details: details,
                                      tableKey: "syntheticOrders",
                                      columnWidths: columnWidthOrders,
                                      setState: setState,
                                    ),

                                onSelectionChanging: (addedRows, removedRows) {
                                  if (_isSelectionChange) return true;

                                  // Kiểm tra trạng thái bấm phím từ bàn phím
                                  final keys = HardwareKeyboard.instance.logicalKeysPressed;
                                  final isShiftPressed =
                                      keys.contains(LogicalKeyboardKey.shiftLeft) ||
                                      keys.contains(LogicalKeyboardKey.shiftRight);
                                  final isCtrlPressed =
                                      keys.contains(LogicalKeyboardKey.controlLeft) ||
                                      keys.contains(LogicalKeyboardKey.controlRight);

                                  // TH 1: Click bình thường (Không nhấn Shift & Ctrl)
                                  if (!isShiftPressed && !isCtrlPressed) {
                                    if (addedRows.isNotEmpty) {
                                      final latestRow = addedRows.last;

                                      _isSelectionChange = true;
                                      dataGridController.selectedRows = [latestRow];
                                      _isSelectionChange = false;

                                      _updateSelectedIdsFromRows(dataGridController.selectedRows);
                                      return false;
                                    } else if (removedRows.isNotEmpty &&
                                        dataGridController.selectedRows.length > 1) {
                                      // Nếu đang chọn nhiều dòng, click vào 1 dòng bất kỳ không giữ phím -> Reset về duy nhất dòng đó
                                      final clickedRow = removedRows.first;

                                      _isSelectionChange = true;
                                      dataGridController.selectedRows = [clickedRow];
                                      _isSelectionChange = false;

                                      _updateSelectedIdsFromRows(dataGridController.selectedRows);
                                      return false;
                                    }
                                  }

                                  // TH 2: Giữ phím Shift (Chọn một dải dòng liên tiếp)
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

                                      _updateSelectedIdsFromRows(rangeSelection);
                                      return false;
                                    }
                                  }

                                  // TH 3: Giữ phím Ctrl
                                  return true;
                                },

                                onSelectionChanged: (addedRows, removedRows) async {
                                  if (_isSelectionChange) return;
                                  _updateSelectedIdsFromRows(dataGridController.selectedRows);
                                },
                              ),
                            ),

                            selectedBoxesDetail.isNotEmpty
                                ? Expanded(
                                  flex: 1,
                                  child: AnimatedSize(
                                    duration: const Duration(milliseconds: 300),
                                    curve: Curves.easeInOut,
                                    child: SfDataGrid(
                                      source: SyntheticBoxDetail(
                                        boxes: selectedBoxesDetail,
                                        zoom: zoom,
                                      ),
                                      isScrollbarAlwaysShown: true,
                                      headerRowHeight: (30 * zoom).clamp(24.0, 60.0),
                                      rowHeight: (35 * zoom).clamp(24.0, 60.0),
                                      columnWidthMode: ColumnWidthMode.fill,
                                      selectionMode: SelectionMode.single,
                                      columns: ColumnWidthTable.applySavedWidths(
                                        columns: columnsBoxes,
                                        widths: columnWidthBoxes,
                                        zoom: zoom,
                                      ),

                                      //auto resize
                                      allowColumnsResizing: true,
                                      columnResizeMode: ColumnResizeMode.onResize,

                                      onColumnResizeStart: GridResizeHelper.onResizeStart,
                                      onColumnResizeUpdate:
                                          (details) => GridResizeHelper.onResizeUpdate(
                                            details: details,
                                            columns: columnsBoxes,
                                            setState: setState,
                                          ),
                                      onColumnResizeEnd:
                                          (details) => GridResizeHelper.onResizeEnd(
                                            details: details,
                                            tableKey: "boxesDetail",
                                            columnWidths: columnWidthBoxes,
                                            setState: setState,
                                          ),
                                    ),
                                  ),
                                )
                                : const SizedBox.shrink(),
                          ],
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
                      loadOrders();
                    });
                  },
                  onNext: () {
                    setState(() {
                      currentPage++;
                      loadOrders();
                    });
                  },
                  onJumpToPage: (page) {
                    setState(() {
                      currentPage = page;
                      loadOrders();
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

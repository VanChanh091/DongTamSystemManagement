import "package:dongtam/data/controller/theme_controller.dart";
import "package:dongtam/data/controller/user_controller.dart";
import "package:dongtam/data/models/warehouse/debt_deduction_request_model.dart";
import "package:dongtam/presentation/components/dialog/export/dialog_export_debt_deduction.dart";
import "package:dongtam/presentation/components/headerTable/debt/header_table_debt_deduction.dart";
import "package:dongtam/presentation/components/shared/animation/animated_button.dart";
import "package:dongtam/presentation/components/shared/other/grid_resize_helper.dart";
import "package:dongtam/presentation/components/shared/other/left_button_search.dart";
import "package:dongtam/presentation/components/shared/other/pagination_controls.dart";
import "package:dongtam/presentation/components/shared/other/slider_zoom.dart";
import "package:dongtam/presentation/components/shared/planning/widgets_planning.dart";
import "package:dongtam/presentation/components/sources/debt/debt_deduction_data_source.dart";
import "package:dongtam/service/debt_service.dart";
import "package:dongtam/utils/helper/picker_date_helper.dart";
import "package:dongtam/utils/helper/skeleton/skeleton_loading.dart";
import "package:dongtam/utils/storage/sharedPreferences/column_width_table.dart";
import "package:flutter/material.dart";
import "package:get/get.dart";
import "package:intl/intl.dart";
import "package:material_symbols_icons/material_symbols_icons.dart";
import "package:syncfusion_flutter_core/theme.dart";
import "package:syncfusion_flutter_datagrid/datagrid.dart";

class ReportDebtDeduction extends StatefulWidget {
  const ReportDebtDeduction({super.key});

  @override
  State<ReportDebtDeduction> createState() => _ReportDebtDeductionState();
}

class _ReportDebtDeductionState extends State<ReportDebtDeduction> {
  late Future<Map<String, dynamic>> futureDebtDeduction;
  late List<GridColumn> columnsDebtDeduction;
  final formatter = DateFormat("dd/MM/yyyy");

  //controller
  final headerScrollController = ScrollController();
  final userController = Get.find<UserController>();
  final themeController = Get.find<ThemeController>();
  final searchController = TextEditingController();

  //field search & filter
  String searchType = "Tất cả";
  final Map<String, String> searchFieldMap = {
    "Tên Khách Hàng": "customerName",
    "Mã Đơn Tổng": "orderGroupCode",
    "Người Yêu Cầu": "requestedBy",
    "Ngày Yêu Cầu": "createdAt",
  };

  String _selectedTypeFilter = "Cấn trừ nợ";
  final Map<String, String> _requestTypeFilterMap = {
    "Cấn trừ nợ": "DEBT_DEDUCTION",
    "Cọc đơn hàng": "ORDER_DEPOSIT",
  };

  List<String> get _currentSearchTypes =>
      _selectedTypeFilter == "Cọc đơn hàng"
          ? const ["Tất cả", "Tên Khách Hàng", "Mã Đơn Tổng", "Người Yêu Cầu", "Ngày Yêu Cầu"]
          : const ["Tất cả", "Tên Khách Hàng", "Người Yêu Cầu", "Ngày Yêu Cầu"];

  DateTime? startDate;
  DateTime? endDate;

  //notifiers
  final _zoomNotifier = ValueNotifier<double>(1.0);
  final _selectedRequestIdNotifier = ValueNotifier<int?>(null);
  Map<String, double> columnWidths = {};

  //datasource and cache
  DebtDeductionRequestModel? selectedDebtDeduction;
  DebtDeductionDataSource? _cachedDatasource;
  List<DebtDeductionRequestModel>? _cachedDebtDeduction;

  //flag
  bool isSearching = false;
  bool isTextFieldEnabled = false;
  late bool canExportExcel;

  //paging
  int currentPage = 1;
  int pageSize = 35;

  @override
  void initState() {
    super.initState();
    canExportExcel = userController.canAccess(
      roles: ["manager"],
      departments: ["Accountant"],
      requireDept: true,
    );
    loadReportDebtDeduction();
    columnsDebtDeduction = buildDebtDeductionColumn(
      themeController: themeController,
      zoomNotifier: _zoomNotifier,
      isReport: true,
    );

    ColumnWidthTable.loadWidths(
      tableKey: "report_debt_deduction",
      columns: columnsDebtDeduction,
    ).then((w) {
      if (mounted) {
        setState(() {
          columnWidths = w;
        });
      }
    });
  }

  void _fetchData() {
    final String keyword = searchController.text.trim();
    final String selectedField = searchFieldMap[searchType] ?? "";
    final String requestTypeFilter = _requestTypeFilterMap[_selectedTypeFilter] ?? "DEBT_DEDUCTION";

    final bool shouldSearch = isSearching && searchType != "Tất cả";
    final bool isDateSearch = searchType == "Ngày Yêu Cầu";

    final String? effectiveKeyword =
        shouldSearch
            ? (isDateSearch
                ? (startDate != null && endDate != null
                    ? "${formatter.format(startDate!)} - ${formatter.format(endDate!)}"
                    : "date")
                : keyword)
            : null;

    futureDebtDeduction = ensureMinLoading(
      DebtService().getDebtDeductionRequests(
        page: currentPage,
        pageSize: pageSize,
        status: const ["approved"],
        requestType: requestTypeFilter,
        field: shouldSearch ? selectedField : null,
        keyword: effectiveKeyword,
        startDate: (shouldSearch && isDateSearch) ? startDate : null,
        endDate: (shouldSearch && isDateSearch) ? endDate : null,
      ),
    );
    _selectedRequestIdNotifier.value = null;
    selectedDebtDeduction = null;
  }

  void loadReportDebtDeduction() {
    setState(() => _fetchData());
  }

  void searchDebtDeduction() {
    final String keyword = searchController.text.trim();
    final bool isDateSearch = searchType == "Ngày Yêu Cầu";

    if (isDateSearch) {
      if (startDate == null || endDate == null) return;
    } else if (isTextFieldEnabled && keyword.isEmpty) {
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
    _selectedRequestIdNotifier.dispose();
    headerScrollController.dispose();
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
                Container(padding: const EdgeInsets.all(12), child: _buildHeaderBar()),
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
              builder: (context, zoom, _) {
                return SliderZoom(
                  zoomLevel: zoom,
                  onZoomChanged: _updateZoom,
                  initialMargin: const Offset(73, 152),
                  buttonColor: themeController.buttonColor.value,
                );
              },
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => loadReportDebtDeduction(),
        backgroundColor: themeController.buttonColor.value,
        child: const Icon(Icons.refresh, color: Colors.white),
      ),
    );
  }

  Widget _buildHeaderBar() {
    return Column(
      children: [
        Text(
          "LỊCH SỬ CẤN TRỪ CÔNG NỢ & CỌC TIỀN ĐƠN HÀNG",
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 22,
            color: themeController.currentColor.value,
          ),
        ),
        const SizedBox(height: 8),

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
                      //search
                      LeftButtonSearch(
                        selectedType: searchType,
                        types: _currentSearchTypes,
                        onTypeChanged: (value) {
                          setState(() {
                            searchType = value;
                            isTextFieldEnabled = value != "Tất cả";
                            startDate = null;
                            endDate = null;

                            if (searchType == "Tất cả" &&
                                (isSearching || searchController.text.isNotEmpty)) {
                              searchController.clear();
                              isSearching = false;
                              currentPage = 1;
                              _fetchData();
                            }
                          });
                        },
                        controller: searchController,
                        textFieldEnabled: isTextFieldEnabled,
                        buttonColor: themeController.buttonColor,
                        onSearch: searchDebtDeduction,
                        customInputBuilder: (inputWidth) {
                          if (searchType != "Ngày Yêu Cầu") return null;

                          return PickerDateHelper(
                            width: inputWidth,
                            height: 45,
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

                      // Cụm nút hành động
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          //export excel (chỉ Admin / Manager Kế toán)
                          if (canExportExcel) ...[
                            AnimatedButton(
                              onPressed: () async {
                                showDialog(
                                  context: context,
                                  builder: (_) => const DialogExportDebtDeduction(),
                                );
                              },
                              label: "Xuất Excel",
                              icon: Symbols.file_download,
                              backgroundColor: themeController.buttonColor,
                            ),
                            const SizedBox(width: 8),
                          ],

                          //dropdown filter loại yêu cầu
                          buildDropdownItems(
                            width: 160,
                            value: _selectedTypeFilter,
                            items: _requestTypeFilterMap.keys.toList(),
                            onChanged: (val) {
                              if (val == null) return;
                              setState(() {
                                _selectedTypeFilter = val;
                                if (!_currentSearchTypes.contains(searchType)) {
                                  searchType = "Tất cả";
                                  isTextFieldEnabled = false;
                                  isSearching = false;
                                  searchController.clear();
                                  startDate = null;
                                  endDate = null;
                                }
                                currentPage = 1;
                                _fetchData();
                              });
                            },
                          ),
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
      future: futureDebtDeduction,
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
        } else if (!snapshot.hasData || (snapshot.data!["debtDeductions"] as List).isEmpty) {
          return Container(
            color: themeController.backgroundColor.value,
            child: const Center(
              child: Text(
                "Không có dữ liệu lịch sử",
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 22),
              ),
            ),
          );
        }

        final data = snapshot.data!;
        final debtDeductions = (data["debtDeductions"] as List).cast<DebtDeductionRequestModel>();
        final currentPg = data["currentPage"] ?? 1;
        final totalPgs = data["totalPages"] ?? 1;

        if (_cachedDebtDeduction != debtDeductions || _cachedDatasource == null) {
          _cachedDebtDeduction = debtDeductions;
          _cachedDatasource = DebtDeductionDataSource(
            debtDeductions: debtDeductions,
            isReport: true,
            currentPage: currentPage,
            pageSize: pageSize,
            selectedRequestId: _selectedRequestIdNotifier.value,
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
                        ),
                        child: SfDataGrid(
                          source: _cachedDatasource!,
                          isScrollbarAlwaysShown: true,
                          columnWidthMode: ColumnWidthMode.auto,
                          selectionMode: SelectionMode.single,
                          headerRowHeight: (30 * zoom).clamp(24.0, 60.0),
                          rowHeight: (40 * zoom).clamp(24.0, 60.0),
                          columns: ColumnWidthTable.applySavedWidths(
                            columns: columnsDebtDeduction,
                            widths: columnWidths,
                            zoom: zoom,
                          ),
                          allowColumnsResizing: true,
                          columnResizeMode: ColumnResizeMode.onResize,
                          onColumnResizeStart: GridResizeHelper.onResizeStart,
                          onColumnResizeUpdate:
                              (details) => GridResizeHelper.onResizeUpdate(
                                details: details,
                                columns: columnsDebtDeduction,
                                setState: localSetState,
                              ),
                          onColumnResizeEnd:
                              (details) => GridResizeHelper.onResizeEnd(
                                details: details,
                                tableKey: "report_debt_deduction",
                                columnWidths: columnWidths,
                                setState: setState,
                              ),
                          onSelectionChanged: (addedRows, removedRows) async {
                            if (addedRows.isNotEmpty) {
                              final selectedRow = addedRows.first;
                              final requestId =
                                  selectedRow
                                          .getCells()
                                          .firstWhere((cell) => cell.columnName == "requestId")
                                          .value
                                      as int?;

                              _selectedRequestIdNotifier.value = requestId;
                              try {
                                selectedDebtDeduction = _cachedDebtDeduction?.firstWhere(
                                  (item) => item.requestId == requestId,
                                );
                              } catch (_) {
                                selectedDebtDeduction = null;
                              }
                            } else {
                              _selectedRequestIdNotifier.value = null;
                              selectedDebtDeduction = null;
                            }
                          },
                        ),
                      );
                    },
                  ),
                ),
                PaginationControls(
                  currentPage: currentPg,
                  totalPages: totalPgs,
                  onPrevious: () {
                    setState(() {
                      currentPage--;
                      _fetchData();
                    });
                  },
                  onNext: () {
                    setState(() {
                      currentPage++;
                      _fetchData();
                    });
                  },
                  onJumpToPage: (page) {
                    setState(() {
                      currentPage = page;
                      _fetchData();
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

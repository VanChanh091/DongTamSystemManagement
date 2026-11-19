import "package:dongtam/data/controller/badges_controller.dart";
import "package:dongtam/data/controller/theme_controller.dart";
import "package:dongtam/data/controller/user_controller.dart";
import "package:dongtam/data/models/planning/planning_box_model.dart";
import "package:dongtam/data/models/planning/planning_stages.dart";
import "package:dongtam/presentation/components/dialog/other/dialog_check_qc.dart";
import "package:dongtam/presentation/components/headerTable/other/header_table_box_waiting.dart";
import "package:dongtam/presentation/components/headerTable/planning/header_table_stages.dart";
import "package:dongtam/presentation/components/shared/other/slider_zoom.dart";
import "package:dongtam/presentation/components/sources/planning/stages_data_source.dart";
import "package:dongtam/presentation/components/sources/waitingCheck/waiting_check_box_data_source.dart";
import "package:dongtam/presentation/components/shared/animation/animated_button.dart";
import "package:dongtam/service/warehouse_service.dart";
import "package:dongtam/utils/handleError/show_snack_bar.dart";
import "package:dongtam/presentation/components/shared/other/grid_resize_helper.dart";
import "package:dongtam/utils/helper/skeleton/skeleton_loading.dart";
import "package:dongtam/utils/storage/sharedPreferences/column_width_table.dart";
import "package:flutter/material.dart";
import "package:get/get.dart";
import "package:material_symbols_icons/material_symbols_icons.dart";
import "package:syncfusion_flutter_core/theme.dart";
import "package:syncfusion_flutter_datagrid/datagrid.dart";

class WaitingCheckBox extends StatefulWidget {
  const WaitingCheckBox({super.key});

  @override
  State<WaitingCheckBox> createState() => _WaitingCheckBoxState();
}

class _WaitingCheckBoxState extends State<WaitingCheckBox> {
  late Future<List<PlanningBoxModel>> futureBoxWaiting;
  late List<GridColumn> columnsBox;
  late List<GridColumn> columnsStages;
  late bool isQc;

  //controllers
  final userController = Get.find<UserController>();
  final themeController = Get.find<ThemeController>();
  final badgesController = Get.find<BadgesController>();

  //notifiers
  final _zoomNotifier = ValueNotifier<double>(1.0);
  final _selectedPlanningBoxIdsNotifier = ValueNotifier<int?>(null);

  //datasource and cache
  List<PlanningBoxModel>? _cachedBoxes;
  WaitingCheckBoxDataSource? _cachedDatasource;

  Map<String, double> columnWidthsPlanning = {};
  Map<String, double> columnWidthsStage = {};

  List<PlanningBoxModel> planningList = [];
  List<PlanningStageModel> selectedStages = [];

  @override
  void initState() {
    super.initState();

    isQc = userController.canAccess(permissions: ["QC"]);
    loadBoxWaiting();

    columnsBox = buildBoxWaitingColumn(
      themeController: themeController,
      zoomNotifier: _zoomNotifier,
    );
    columnsStages = buildStageColumn(themeController: themeController, zoomNotifier: _zoomNotifier);

    ColumnWidthTable.loadWidths(tableKey: "boxWaiting", columns: columnsBox).then((w) {
      setState(() {
        columnWidthsPlanning = w;
      });
    });

    ColumnWidthTable.loadWidths(tableKey: "stage", columns: columnsStages).then((w) {
      setState(() {
        columnWidthsStage = w;
      });
    });
  }

  void loadBoxWaiting() {
    setState(() {
      futureBoxWaiting = ensureMinLoading(
        WarehouseService().getBoxWaitingChecked(isPaper: "false"),
      );
      selectedStages = [];
      _selectedPlanningBoxIdsNotifier.value = null;
    });
  }

  bool canExecuteAction({
    required int? selectedPlanningBoxIds,
    required List<PlanningBoxModel> planningList,
  }) {
    if (selectedPlanningBoxIds == null) return false;

    final selectedPlanning = planningList.firstWhere(
      (p) => p.planningBoxId == selectedPlanningBoxIds,
      orElse: () => throw Exception("Không tìm thấy kế hoạch"),
    );

    // disable nếu đã complete
    if (selectedPlanning.statusRequest == "finalize") return false;

    return true;
  }

  bool canFinalizePlanning({required PlanningBoxModel planning}) {
    return planning.getTotalQtyInbound > 0;
  }

  int get requestQtyProduced {
    if (selectedStages.isEmpty) return 0;

    for (var stage in selectedStages) {
      if (stage.isRequest == true) {
        return stage.qtyProduced ?? 0;
      }
    }
    return 0;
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
    _selectedPlanningBoxIdsNotifier.dispose();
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

                  initialMargin: const Offset(73, 152),
                  buttonColor: themeController.buttonColor.value,
                );
              },
            ),
          ],
        ),
      ),

      floatingActionButton: FloatingActionButton(
        onPressed: () => loadBoxWaiting(),
        backgroundColor: themeController.buttonColor.value,
        child: const Icon(Icons.refresh, color: Colors.white),
      ),
    );
  }

  Widget _buildHeaderBar() {
    return Column(
      children: [
        //title
        Padding(
          padding: const EdgeInsets.only(bottom: 8.0),
          child: Text(
            "DANH SÁCH CÔNG ĐOẠN 2 CHỜ KIỂM",
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 22,
              color: themeController.currentColor.value,
            ),
          ),
        ),
        const SizedBox(height: 10),

        //button
        Row(
          children: [
            //left button
            Expanded(flex: 2, child: const SizedBox()),

            //right button
            Expanded(
              flex: 3,
              child: ValueListenableBuilder(
                valueListenable: _selectedPlanningBoxIdsNotifier,
                builder: (context, selectedPlanningBoxIds, _) {
                  //QC Check
                  final bool qcCheck = canExecuteAction(
                    selectedPlanningBoxIds: _selectedPlanningBoxIdsNotifier.value,
                    planningList: planningList,
                  );

                  final PlanningBoxModel? selectedPlanning =
                      _selectedPlanningBoxIdsNotifier.value != null
                          ? planningList.firstWhereOrNull(
                            (p) => p.planningBoxId == _selectedPlanningBoxIdsNotifier.value,
                          )
                          : null;

                  return Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      //inbound warehouse
                      isQc
                          ? AnimatedButton(
                            onPressed:
                                qcCheck
                                    ? () async {
                                      final int remainQty =
                                          requestQtyProduced - selectedPlanning!.getTotalQtyInbound;

                                      showDialog(
                                        context: context,
                                        builder:
                                            (_) => DialogCheckQC(
                                              planningBoxId: selectedPlanningBoxIds!,
                                              onQcSessionAddOrUpdate: () => loadBoxWaiting(),
                                              valueInbound: remainQty,
                                              type: "box",
                                              quantityCustomer:
                                                  selectedPlanning.order?.quantityCustomer,
                                              totalProduced: requestQtyProduced,
                                              totalInbounded: selectedPlanning.getTotalQtyInbound,
                                            ),
                                      );
                                    }
                                    : null,
                            label: "Nhập Kho",
                            icon: Symbols.input,
                            backgroundColor: themeController.buttonColor,
                          )
                          : const SizedBox.shrink(),
                      const SizedBox(width: 8),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildTableSection() {
    return FutureBuilder(
      future: futureBoxWaiting,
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
                "Không có đơn hàng chờ kiểm nào",
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 22),
              ),
            ),
          );
        }

        final List<PlanningBoxModel> data = snapshot.data!;
        planningList = data;

        if (_cachedBoxes != data || _cachedDatasource == null) {
          _cachedBoxes = data;
          _cachedDatasource = WaitingCheckBoxDataSource(
            planning: data,
            selectedPlanningBoxIds: _selectedPlanningBoxIdsNotifier.value,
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
                      return Column(
                        children: [
                          Expanded(
                            flex: 2,
                            child: SfDataGridTheme(
                              data: SfDataGridThemeData(
                                selectionColor: Colors.blue.withValues(alpha: 0.3),
                              ),
                              child: SfDataGrid(
                                source: _cachedDatasource!,
                                isScrollbarAlwaysShown: true,
                                columnWidthMode: ColumnWidthMode.auto,
                                selectionMode: SelectionMode.single,
                                headerRowHeight: (35 * zoom).clamp(24.0, 60.0),
                                rowHeight: (38 * zoom).clamp(24.0, 60.0),
                                columns: ColumnWidthTable.applySavedWidths(
                                  columns: columnsBox,
                                  widths: columnWidthsPlanning,
                                  zoom: zoom,
                                ),
                                stackedHeaderRows: buildWaitingCheckBoxSHR(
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
                                      columns: columnsBox,
                                      setState: localSetState,
                                    ),
                                onColumnResizeEnd:
                                    (details) => GridResizeHelper.onResizeEnd(
                                      details: details,
                                      tableKey: "boxWaiting",
                                      columnWidths: columnWidthsPlanning,
                                      setState: setState,
                                    ),

                                onSelectionChanged: (addedRows, removedRows) async {
                                  if (addedRows.isNotEmpty) {
                                    final selectedRow = addedRows.first;

                                    final planningBoxId =
                                        selectedRow
                                            .getCells()
                                            .firstWhere(
                                              (cell) => cell.columnName == "planningBoxId",
                                            )
                                            .value;

                                    setState(() {
                                      _selectedPlanningBoxIdsNotifier.value = planningBoxId;
                                      selectedStages = [];
                                    });

                                    try {
                                      final stages = await WarehouseService()
                                          .getBoxWaitingCheckedDetail(planningBoxId: planningBoxId);

                                      setState(() {
                                        selectedStages = stages;
                                        localSetState(() {});
                                      });
                                    } catch (e) {
                                      if (context.mounted) {
                                        showSnackBarError(
                                          context,
                                          "Lỗi khi lấy chi tiết công đoạn",
                                        );
                                      }
                                    }
                                  } else {
                                    setState(() {
                                      _selectedPlanningBoxIdsNotifier.value = null;
                                      selectedStages = [];
                                    });
                                  }
                                },
                              ),
                            ),
                          ),

                          selectedStages.isNotEmpty
                              ? Expanded(
                                flex: 1,
                                child: AnimatedSize(
                                  duration: const Duration(milliseconds: 300),
                                  curve: Curves.easeInOut,
                                  child: SfDataGrid(
                                    source: StagesDataSource(stages: selectedStages, zoom: zoom),
                                    isScrollbarAlwaysShown: true,
                                    headerRowHeight: (30 * zoom).clamp(24.0, 60.0),
                                    rowHeight: (35 * zoom).clamp(24.0, 60.0),
                                    columnWidthMode: ColumnWidthMode.fill,
                                    selectionMode: SelectionMode.single,
                                    columns: ColumnWidthTable.applySavedWidths(
                                      columns: columnsStages,
                                      widths: columnWidthsStage,
                                      zoom: zoom,
                                    ),
                                    stackedHeaderRows: buildWaitingBoxStageSHR(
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
                                          columns: columnsStages,
                                          setState: setState,
                                        ),
                                    onColumnResizeEnd:
                                        (details) => GridResizeHelper.onResizeEnd(
                                          details: details,
                                          tableKey: "stage",
                                          columnWidths: columnWidthsStage,
                                          setState: setState,
                                        ),
                                  ),
                                ),
                              )
                              : const SizedBox.shrink(),
                        ],
                      );
                    },
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }
}

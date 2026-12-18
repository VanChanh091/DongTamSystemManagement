import 'package:dongtam/data/controller/theme_controller.dart';
import 'package:dongtam/data/controller/user_controller.dart';
import 'package:dongtam/data/models/admin/machine/admin_machine_paper_model.dart';
import 'package:dongtam/presentation/components/headerTable/other/header_table_machine_paper.dart';
import 'package:dongtam/presentation/components/shared/animation/animated_button.dart';
import 'package:dongtam/presentation/components/shared/other/slider_zoom.dart';
import 'package:dongtam/presentation/components/sources/admin/machine_paper_data_source.dart';
import 'package:dongtam/service/admin/admin_service.dart';
import 'package:dongtam/utils/handleError/show_snack_bar.dart';
import 'package:dongtam/presentation/components/shared/other/grid_resize_helper.dart';
import 'package:dongtam/utils/helper/machine_helper.dart';
import 'package:dongtam/utils/helper/skeleton/skeleton_loading.dart';
import 'package:dongtam/utils/storage/sharedPreferences/column_width_table.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:material_symbols_icons/material_symbols_icons.dart';
import 'package:syncfusion_flutter_datagrid/datagrid.dart';

class AdminMachinePaper extends StatefulWidget {
  const AdminMachinePaper({super.key});

  @override
  State<AdminMachinePaper> createState() => _AdminMachinePaperState();
}

class _AdminMachinePaperState extends State<AdminMachinePaper> {
  late Future<List<AdminMachinePaperModel>> futureMachinePaper;
  MachinePaperDataSource? machineDatasource;
  late List<GridColumn> columns;

  //controller
  final dataGridController = DataGridController();
  final userController = Get.find<UserController>();
  final themeController = Get.find<ThemeController>();

  List<int> selectedPaperIds = [];
  Map<String, double> columnWidths = {}; //map header table
  final _zoomNotifier = ValueNotifier<double>(1.0);

  @override
  void initState() {
    super.initState();
    loadMachinePaper();

    columns = buildMachinePaperColumn(
      themeController: themeController,
      zoomNotifier: _zoomNotifier,
    );

    ColumnWidthTable.loadWidths(tableKey: 'machinePaper', columns: columns).then((w) {
      setState(() {
        columnWidths = w;
      });
    });
  }

  void loadMachinePaper() {
    MachineHelper.clearCache();
    machineDatasource = null;
    setState(() {
      futureMachinePaper = ensureMinLoading(AdminService().getMachinePapers());
      selectedPaperIds.clear();
    });
  }

  void _updateZoom(double newZoom) {
    final clamped = newZoom.clamp(0.5, 1.5);
    _zoomNotifier.value = clamped;
    if (machineDatasource != null) {
      machineDatasource!.zoom = clamped;
      machineDatasource!.notifyListeners();
    }
  }

  @override
  void dispose() {
    super.dispose();
    _zoomNotifier.dispose();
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
                // title & buttons
                Container(padding: const EdgeInsets.all(12), child: _buildHeaderBar()),

                //table & pagination
                Expanded(
                  child: Container(
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: _buildTableSection(),
                  ),
                ),
              ],
            ),

            // Zoom Control Floating
            ValueListenableBuilder<double>(
              valueListenable: _zoomNotifier,
              builder: (context, zoom, _) {
                return SliderZoom(
                  zoomLevel: zoom,
                  onZoomChanged: _updateZoom,
                  initialMargin: Offset(73, 200),
                  buttonColor: themeController.buttonColor.value,
                );
              },
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => loadMachinePaper(),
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
          "THỜI GIAN VÀ TỐC ĐỘ MÁY SÓNG",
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
            if (!Get.find<UserController>().isReadOnly)
            Expanded(
              flex: 3,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  AnimatedButton(
                    onPressed: () async {
                      FocusManager.instance.primaryFocus?.unfocus();
                      await Future.delayed(const Duration(milliseconds: 100));

                      if (selectedPaperIds.isEmpty) {
                        if (mounted) {
                          showSnackBarError(context, "Chưa chọn thông tin cần cập nhật");
                          return;
                        }
                      }

                      final dataToUpdate =
                          machineDatasource!.machinePapers
                              .where((item) => selectedPaperIds.contains(item.machineId))
                              .toList();

                      for (final item in dataToUpdate) {
                        await AdminService().updateMachinePaper(
                          machineId: item.machineId,
                          machineUpdate: item.toJson(),
                        );
                      }

                      loadMachinePaper();

                      if (mounted) {
                        showSnackBarSuccess(context, 'Đã cập nhật thành công');
                      }
                    },
                    label: "Lưu Thay Đổi",
                    icon: Symbols.save,
                    backgroundColor: themeController.buttonColor,
                  ),
                  const SizedBox(width: 10),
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
      future: futureMachinePaper,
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
          return const Center(
            child: Text(
              "Không có máy nào",
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 22),
            ),
          );
        }

        final data = snapshot.data!;

        if (machineDatasource == null) {
          machineDatasource = MachinePaperDataSource(
            machinePapers: data,
            selectedPaperIds: selectedPaperIds,
            zoom: _zoomNotifier.value,
          );
        } else {
          machineDatasource!.selectedPaperIds = selectedPaperIds;
          machineDatasource!.zoom = _zoomNotifier.value;
        }

        return ValueListenableBuilder<double>(
          valueListenable: _zoomNotifier,
          builder: (context, zoom, _) {
            return SfDataGrid(
              controller: dataGridController,
              source: machineDatasource!,
              allowEditing: true, // Bật tính năng chỉnh sửa
              navigationMode: GridNavigationMode.cell, // chọn cell để edit
              editingGestureType: EditingGestureType.tap, // double tap để edit
              isScrollbarAlwaysShown: true,
              columnWidthMode: ColumnWidthMode.fill,
              selectionMode: SelectionMode.multiple,
              headerRowHeight: (30 * zoom).clamp(28.0, 50),
              rowHeight: (40 * zoom).clamp(24.0, 60.0),
              columns: ColumnWidthTable.applySavedWidths(
                columns: columns,
                widths: columnWidths,
                zoom: zoom,
              ),

              stackedHeaderRows: buildMachinePaperSHR(themeController: themeController, zoom: zoom),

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
                    tableKey: 'machinePaper',
                    columnWidths: columnWidths,
                    setState: setState,
                  ),

              onSelectionChanged: (addedRows, removedRows) {
                if (addedRows.isEmpty && removedRows.isEmpty) return;

                // Lấy selection thật sự từ controller
                final selectedRows = dataGridController.selectedRows;

                selectedPaperIds =
                    selectedRows.map((row) {
                      final cell = row.getCells().firstWhere(
                        (c) => c.columnName == 'machineId',
                        orElse: () => const DataGridCell(columnName: 'machineId', value: 0),
                      );
                      return cell.value as int;
                    }).toList();
              },
            );
          },
        );
      },
    );
  }
}

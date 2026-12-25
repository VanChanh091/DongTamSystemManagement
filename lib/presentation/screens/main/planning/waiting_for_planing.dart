import "package:dongtam/data/controller/badges_controller.dart";
import "package:dongtam/data/controller/sidebar_controller.dart";
import "package:dongtam/data/controller/theme_controller.dart";
import "package:dongtam/data/controller/user_controller.dart";
import "package:dongtam/data/models/order/order_model.dart";
import "package:dongtam/presentation/components/dialog/other/dialog_planning_order.dart";
import "package:dongtam/presentation/components/headerTable/planning/header_table_planning.dart";
import "package:dongtam/presentation/components/shared/other/left_button_search.dart";
import "package:dongtam/presentation/components/shared/planning/widgets_planning.dart";
import "package:dongtam/presentation/components/shared/other/slider_zoom.dart";
import "package:dongtam/presentation/components/sources/planning/planning_data_source.dart";
import "package:dongtam/service/planning_service.dart";
import "package:dongtam/presentation/components/shared/animation/animated_button.dart";
import "package:dongtam/presentation/components/shared/other/dialog_shared.dart";
import "package:dongtam/utils/handleError/api_exception.dart";
import "package:dongtam/utils/handleError/show_snack_bar.dart";
import "package:dongtam/presentation/components/shared/other/grid_resize_helper.dart";
import "package:dongtam/utils/helper/skeleton/skeleton_loading.dart";
import "package:dongtam/utils/logger/app_logger.dart";
import "package:dongtam/utils/storage/sharedPreferences/column_width_table.dart";
import "package:flutter/material.dart";
import "package:intl/intl.dart";
import "package:get/get.dart";
import "package:material_symbols_icons/material_symbols_icons.dart";
import "package:syncfusion_flutter_core/theme.dart";
import "package:syncfusion_flutter_datagrid/datagrid.dart";

class WaitingForPlanning extends StatefulWidget {
  const WaitingForPlanning({super.key});

  @override
  WaitingForPlanningState createState() => WaitingForPlanningState();
}

class WaitingForPlanningState extends State<WaitingForPlanning> {
  late Future<List<OrderModel>> futureOrdersAccept;
  late List<GridColumn> columns;

  //controllers
  final formatter = DateFormat("dd/MM/yyyy");
  final dateTimeFormatter = DateFormat("dd/MM/yyyy HH:mm");
  final userController = Get.find<UserController>();
  final themeController = Get.find<ThemeController>();
  final badgesController = Get.find<BadgesController>();
  final sidebarController = Get.find<SidebarController>();
  final headerScrollController = ScrollController();

  String type = "unplanned";
  final Map<String, String> filterOptions = {
    "unplanned": "Chưa xếp",
    "partial": "Xếp 1 phần",
    "planned": "Đã xếp",
    OrderModel.statusWaitingConfirm: "Chờ xác nhận",
  };
  Worker? _navWorker;

  //search
  TextEditingController searchController = TextEditingController();
  String searchType = "Tất cả";
  final Map<String, String> searchFieldMap = {
    "Mã Đơn Hàng": "orderId",
    "Tên Khách Hàng": "customerName",
    "Theo Quy Cách": "QC_box",
  };

  Map<String, double> columnWidths = {};
  final _zoomNotifier = ValueNotifier<double>(1.0);
  final _selectedOrderIdNotifier = ValueNotifier<String?>(null);

  //datasource and cache
  List<OrderModel>? _cachedPapers;
  PlanningDataSource? _cachedDatasource;

  //flag
  late bool isPlan;
  late bool canViewPlanConfirm;
  late bool canHandlePlanConfirm;
  bool isTextFieldEnabled = false;
  bool get _isPlanConfirmTab => type == OrderModel.statusWaitingConfirm;

  @override
  void initState() {
    super.initState();
    isPlan = userController.canAccess(
      roles: ["manager"],
      departments: ["Operation"],
      requireDept: true,
    );
    canViewPlanConfirm = userController.canViewPlanConfirm;
    canHandlePlanConfirm = userController.canHandlePlanConfirm;

    final pendingFilter = sidebarController.waitingPlanFilter.value;
    if (pendingFilter == OrderModel.statusWaitingConfirm && canViewPlanConfirm) {
      type = OrderModel.statusWaitingConfirm;
      sidebarController.clearWaitingPlanFilter();
    }
    loadOrders();

    _navWorker = ever(sidebarController.waitingPlanNavSeq, (_) {
      final nextFilter = sidebarController.waitingPlanFilter.value;
      if (!mounted || nextFilter == null) return;
      if (nextFilter == OrderModel.statusWaitingConfirm && canViewPlanConfirm) {
        sidebarController.clearWaitingPlanFilter();
        changeFilter(nextFilter);
      }
    });

    columns = buildColumnPlanning(themeController: themeController, zoomNotifier: _zoomNotifier);
    ColumnWidthTable.loadWidths(tableKey: "waitingPlanning", columns: columns).then((w) {
      setState(() {
        columnWidths = w;
      });
    });
  }

  void loadOrders() {
    setState(() {
      futureOrdersAccept = ensureMinLoading(
        _isPlanConfirmTab
            ? PlanningService().getOrdersWaitingPlanConfirm()
            : PlanningService().getOrderAccept(type: type),
      );
      _selectedOrderIdNotifier.value = null;
    });
  }

  void searchOrders() {
    if (_isPlanConfirmTab) return; // API search chỉ hỗ trợ status = accept
    String keyword = searchController.text.trim().toLowerCase();
    AppLogger.i("searchOrder => searchType=$searchType | keyword=$keyword");

    if (isTextFieldEnabled && keyword.isEmpty) {
      AppLogger.w("searchOrder => searchType=$searchType nhưng keyword rỗng");
      return;
    }

    setState(() {
      if (searchType == "Tất cả") {
        futureOrdersAccept = ensureMinLoading(PlanningService().getOrderAccept(type: type));
      } else {
        final selectedField = searchFieldMap[searchType] ?? "";

        futureOrdersAccept = ensureMinLoading(
          PlanningService().getOrderAccept(type: type, field: selectedField, keyword: keyword),
        );
      }
    });
  }

  void changeFilter(String newFilter) {
    setState(() {
      type = newFilter;
      if (newFilter == OrderModel.statusWaitingConfirm) {
        searchType = "Tất cả";
        isTextFieldEnabled = false;
        searchController.clear();
      }
      _selectedOrderIdNotifier.value = null;
      loadOrders();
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
    _navWorker?.dispose();
    searchController.dispose();
    _zoomNotifier.dispose();
    _selectedOrderIdNotifier.dispose();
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
          "ĐƠN HÀNG CHỜ LÊN KẾ HOẠCH",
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
                        types:
                            _isPlanConfirmTab
                                ? const ["Tất cả"]
                                : const [
                                  "Tất cả",
                                  "Mã Đơn Hàng",
                                  "Tên Khách Hàng",
                                  "Theo Quy Cách",
                                ],
                        onTypeChanged: (value) {
                          setState(() {
                            searchType = value;
                            isTextFieldEnabled = searchType != "Tất cả";

                            if (searchType == "Tất cả" && searchController.text.isNotEmpty) {
                              searchController.clear();
                              loadOrders();
                            }
                          });
                        },
                        controller: searchController,
                        textFieldEnabled: isTextFieldEnabled,
                        buttonColor: themeController.buttonColor,

                        onSearch: () => searchOrders(),
                      ),
                      const SizedBox(width: 20),

                      //right button
                      ValueListenableBuilder(
                        valueListenable: _selectedOrderIdNotifier,
                        builder: (context, selectedOrderId, _) {
                          final bool hasSelection =
                              selectedOrderId != null && selectedOrderId.isNotEmpty;

                          return Row(
                            children: [
                              //planning order
                              AnimatedButton(
                                onPressed:
                                    hasSelection && isPlan && !_isPlanConfirmTab
                                        ? () async {
                                          try {
                                            final order = await futureOrdersAccept;
                                            final selectedOrder = order.firstWhere(
                                              (order) => order.orderId == selectedOrderId,
                                            );

                                            if (context.mounted) {
                                              showDialog(
                                                barrierDismissible: false,
                                                context: context,
                                                builder:
                                                    (_) => PLanningDialog(
                                                      order: selectedOrder,
                                                      onPlanningOrder: () => loadOrders(),
                                                    ),
                                              );
                                            }
                                          } catch (e, s) {
                                            AppLogger.e(
                                              "Lỗi không tìm thấy đơn hàng",
                                              error: e,
                                              stackTrace: s,
                                            );
                                          }
                                        }
                                        : null,
                                label: "Lên kế hoạch",
                                icon: Icons.add,
                                backgroundColor: themeController.buttonColor,
                              ),
                              const SizedBox(width: 8),

                              //back order
                              AnimatedButton(
                                onPressed:
                                    hasSelection && isPlan && !_isPlanConfirmTab
                                        ? () async {
                                          await handleBackOrder(
                                            context: context,
                                            orderId: selectedOrderId!,
                                            badgesController: badgesController,
                                            onSuccess: () {
                                              setState(() => selectedOrderId = null);
                                              loadOrders();
                                            },
                                          );
                                        }
                                        : null,
                                label: "Hoàn Đơn",
                                icon: Symbols.keyboard_return,
                                backgroundColor: const Color(0xffEA4346),
                              ),
                              const SizedBox(width: 8),

                              //filter
                              AnimatedButton(
                                onPressed:
                                    hasSelection && _isPlanConfirmTab && canHandlePlanConfirm
                                        ? () => _openPlanConfirmDialog(selectedOrderId!)
                                        : null,
                                label: "Xác nhận ngày giao",
                                icon: Icons.verified_outlined,
                              ),
                              const SizedBox(width: 8),

                              buildDropdownItems(
                                value: type,
                                items: [
                                  "unplanned",
                                  "partial",
                                  "planned",
                                  if (canViewPlanConfirm) OrderModel.statusWaitingConfirm,
                                ],
                                onChanged: (value) => changeFilter(value!),
                                itemLabelBuilder: (value) => filterOptions[value] ?? value,
                                width: 175,
                              ),
                              const SizedBox(width: 5),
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
      future: futureOrdersAccept,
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
          if (snapshot.error.toString().contains("NO_PERMISSION")) {
            return const Center(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.lock_outline, color: Colors.redAccent, size: 35),
                  SizedBox(width: 8),
                  Text(
                    "Bạn không có quyền xem chức năng này",
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 26,
                      color: Colors.redAccent,
                    ),
                  ),
                ],
              ),
            );
          }
          return Center(child: Text("Lỗi: ${snapshot.error}"));
        } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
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

        final List<OrderModel> data = snapshot.data!;

        if (_cachedPapers == null || _cachedPapers != data) {
          _cachedPapers = data;
          _cachedDatasource = PlanningDataSource(
            orders: data,
            selectedOrderId: _selectedOrderIdNotifier.value,
            zoom: _zoomNotifier.value,
          );
        }

        return ValueListenableBuilder<double>(
          valueListenable: _zoomNotifier,
          builder: (context, zoom, _) {
            return StatefulBuilder(
              builder: (context, localSetState) {
                return SfDataGridTheme(
                  data: SfDataGridThemeData(selectionColor: Colors.blue.withValues(alpha: 0.3)),
                  child: SfDataGrid(
                    source: _cachedDatasource!,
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
                    stackedHeaderRows: buildPlanningSHR(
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
                          setState: localSetState,
                        ),
                    onColumnResizeEnd:
                        (details) => GridResizeHelper.onResizeEnd(
                          details: details,
                          tableKey: "waitingPlanning",
                          columnWidths: columnWidths,
                          setState: setState,
                        ),

                    onSelectionChanged: (addedRows, removedRows) {
                      if (addedRows.isNotEmpty) {
                        final selectedRow = addedRows.first;
                        final orderId =
                            selectedRow
                                .getCells()
                                .firstWhere((cell) => cell.columnName == "orderId")
                                .value
                                .toString();

                        _selectedOrderIdNotifier.value = orderId;
                      } else {
                        _selectedOrderIdNotifier.value = null;
                      }
                    },
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  Future<void> _openPlanConfirmDialog(String orderId) async {
    OrderModel target;
    try {
      final orders = await futureOrdersAccept;
      target = orders.firstWhere((o) => o.orderId == orderId);
    } catch (e, s) {
      AppLogger.e("Lỗi không tìm thấy đơn hàng chờ xác nhận ngày giao", error: e, stackTrace: s);
      if (mounted) {
        showSnackBarError(context, "Không tìm thấy đơn hàng, vui lòng tải lại danh sách");
      }
      return;
    }
    if (!mounted) return;

    final action = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _PlanConfirmDialog(order: target, dateTimeFormatter: dateTimeFormatter),
    );
    if (!mounted || action == null) return;

    showSnackBarSuccess(
      context,
      action == "confirm"
          ? "Đã xác nhận ngày giao hàng — đơn đã chuyển sang Chờ Duyệt"
          : "Đã từ chối ngày giao hàng và thông báo cho Sale",
    );
    loadOrders();
    badgesController.fetchPlanDeliveryConfirm();
    if (action == "confirm") {
      badgesController.fetchPendingApprovals();
    }
  }
}

Future<void> handleBackOrder({
  required BuildContext context,
  required String orderId,
  required BadgesController badgesController,
  VoidCallback? onSuccess,
}) async {
  await showDeleteConfirmHelper(
    context: context,
    title: "Xác nhận trả đơn về",
    content: "Bạn có chắc chắn muốn trả đơn không?",
    confirmText: "Xác nhận",
    loadingMessage: "Đang trả đơn...",
    onDelete: () async {
      try {
        await PlanningService().backOrderToReject(orderId: orderId);
      } on ApiException catch (e) {
        String messageErr = "Trả đơn thất bại";
        switch (e.errorCode) {
          case "ORDER_HAS_PRODUCED_ITEMS":
            messageErr = e.message!;
            break;
          case "INVENTORY_VALUE_NOT_ZERO":
            messageErr = e.message!;
            break;
        }

        if (!context.mounted) return;
        showSnackBarError(context, messageErr);
      } catch (e) {
        if (context.mounted) {
          showSnackBarError(context, "Trả đơn thất bại");
        }
      }
    },
    onSuccess: () {
      badgesController.fetchOrderPendingPlanning();

      if (onSuccess != null) {
        onSuccess();
      }
    },
  );
}

class _PlanConfirmDialog extends StatefulWidget {
  final OrderModel order;
  final DateFormat dateTimeFormatter;

  const _PlanConfirmDialog({required this.order, required this.dateTimeFormatter});

  @override
  State<_PlanConfirmDialog> createState() => _PlanConfirmDialogState();
}

class _PlanConfirmDialogState extends State<_PlanConfirmDialog> {
  final _reasonController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _isSubmitting = false;
  bool _showRejectForm = false;

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  Future<void> _submit(String action, {String? rejectReason}) async {
    setState(() => _isSubmitting = true);
    try {
      await PlanningService().handlePlanDeliveryConfirmation(
        orderId: widget.order.orderId,
        action: action,
        rejectReason: rejectReason,
      );
      if (mounted) Navigator.pop(context, action);
    } on ApiException catch (e) {
      if (!mounted) return;
      showSnackBarError(
        context,
        e.message ?? (action == "confirm" ? "Không thể xác nhận ngày giao" : "Từ chối thất bại"),
      );
      setState(() => _isSubmitting = false);
    } catch (_) {
      if (!mounted) return;
      showSnackBarError(context, "Có lỗi xảy ra, vui lòng thử lại");
      setState(() => _isSubmitting = false);
    }
  }

  Widget _buildDateBox({
    required String label,
    required String value,
    required Color bgColor,
    required Color borderColor,
    required Color valueColor,
  }) => Expanded(
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: Colors.grey.shade600,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: valueColor),
          ),
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final conf = widget.order.latestDeliveryConfirmation;
    final minDays = conf?.minRequiredDays ?? 0;
    final receivedAt = widget.order.dayReceiveOrder;
    final requestedAt = widget.order.dateRequestShipping ?? conf?.requestedShippingDate;

    return AlertDialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      titlePadding: const EdgeInsets.fromLTRB(20, 18, 12, 8),
      contentPadding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
      actionsPadding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
      title: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: const Color(0xFFFFFBEB),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFFCD34D)),
            ),
            child: const Icon(Icons.schedule_send_rounded, color: Color(0xFFB45309), size: 18),
          ),
          const SizedBox(width: 10),
          const Expanded(
            child: Text(
              "Xác nhận ngày giao hàng",
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.blueGrey.shade50,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.blueGrey.shade200),
            ),
            child: Text(
              "#${widget.order.orderId}",
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: Colors.blueGrey.shade800,
              ),
            ),
          ),
          const SizedBox(width: 4),
          IconButton(
            onPressed: _isSubmitting ? null : () => Navigator.pop(context),
            icon: const Icon(Icons.close, size: 20),
            tooltip: "Đóng",
          ),
        ],
      ),
      content: ConstrainedBox(
        constraints: BoxConstraints(
          minWidth: 460,
          maxWidth: 500,
          maxHeight: MediaQuery.sizeOf(context).height * 0.65,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (minDays > 0) ...[
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFFBEB),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: const Color(0xFFF59E0B)),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.info_outline_rounded,
                              size: 18,
                              color: Color(0xFFB45309),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                "Định mức tối thiểu: $minDays ngày (không tính CN)",
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF92400E),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],

                    Row(
                      children: [
                        _buildDateBox(
                          label: "Ngày lên đơn",
                          value:
                              receivedAt != null
                                  ? widget.dateTimeFormatter.format(receivedAt)
                                  : "-",
                          bgColor: Colors.grey.shade50,
                          borderColor: Colors.grey.shade300,
                          valueColor: Colors.black87,
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          child: Icon(
                            Icons.arrow_forward_rounded,
                            size: 20,
                            color: Colors.grey.shade500,
                          ),
                        ),
                        _buildDateBox(
                          label: "Ngày yêu cầu giao",
                          value:
                              requestedAt != null
                                  ? widget.dateTimeFormatter.format(requestedAt)
                                  : "-",
                          bgColor: const Color(0xFFFEF2F2),
                          borderColor: const Color(0xFFFCA5A5),
                          valueColor: const Color(0xFFB91C1C),
                        ),
                      ],
                    ),

                    // reason reject form
                    AnimatedSize(
                      duration: const Duration(milliseconds: 180),
                      curve: Curves.easeOutCubic,
                      alignment: Alignment.topCenter,
                      child:
                          _showRejectForm
                              ? Padding(
                                padding: const EdgeInsets.only(top: 14),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.stretch,
                                  children: [
                                    Text(
                                      "Đơn sẽ được trả về cho Sale kèm thông báo để điều chỉnh ngày giao.",
                                      style: TextStyle(fontSize: 12.5, color: Colors.grey.shade700),
                                    ),
                                    const SizedBox(height: 8),

                                    Form(
                                      key: _formKey,
                                      child: TextFormField(
                                        controller: _reasonController,
                                        autofocus: true,
                                        maxLines: 3,
                                        style: const TextStyle(fontSize: 13.5),
                                        decoration: InputDecoration(
                                          labelText: "Lý do từ chối ngày giao",
                                          labelStyle: TextStyle(
                                            fontSize: 13.5,
                                            color: Colors.grey.shade600,
                                          ),
                                          hintStyle: TextStyle(
                                            fontSize: 13,
                                            color: Colors.grey.shade400,
                                          ),
                                          errorStyle: const TextStyle(fontSize: 12),
                                          contentPadding: const EdgeInsets.symmetric(
                                            horizontal: 12,
                                            vertical: 12,
                                          ),
                                          alignLabelWithHint: true,
                                          border: OutlineInputBorder(
                                            borderRadius: BorderRadius.circular(10),
                                          ),
                                        ),
                                        validator: (val) {
                                          if (val == null || val.trim().isEmpty) {
                                            return "Vui lòng nhập lý do từ chối";
                                          }
                                          return null;
                                        },
                                      ),
                                    ),
                                  ],
                                ),
                              )
                              : const SizedBox.shrink(),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Divider(height: 1),
          ],
        ),
      ),
      actions: buildDialogActions(
        context: context,
        isLoading: _isSubmitting,
        cancelText: _showRejectForm ? "Quay lại" : "Đóng",
        onCancel: _showRejectForm ? () => setState(() => _showRejectForm = false) : null,
        middleActions:
            _showRejectForm
                ? null
                : [
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.red.shade600,
                      side: BorderSide(color: Colors.red.shade300),
                      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                    onPressed: _isSubmitting ? null : () => setState(() => _showRejectForm = true),
                    child: const Text(
                      "Từ chối",
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
        confirmText: _showRejectForm ? "Xác nhận từ chối" : "Xác nhận",
        confirmColor: _showRejectForm ? Colors.red.shade600 : Colors.green.shade700,
        fontSize: 15,
        onConfirm:
            _showRejectForm
                ? () {
                  if (!_formKey.currentState!.validate()) return;
                  _submit("reject", rejectReason: _reasonController.text.trim());
                }
                : () => _submit("confirm"),
      ),
    );
  }
}

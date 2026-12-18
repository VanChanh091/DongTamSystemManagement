import "package:dongtam/data/controller/badges_controller.dart";
import "package:dongtam/data/controller/theme_controller.dart";
import "package:dongtam/data/controller/user_controller.dart";
import "package:dongtam/data/models/customer/customer_credit_request_model.dart";
import "package:dongtam/data/models/order/order_model.dart";
import "package:dongtam/presentation/components/dialog/debt/dialog_customer_credit_request.dart";
import "package:dongtam/presentation/components/headerTable/debt/header_table_customer_credit.dart";
import "package:dongtam/presentation/components/shared/animation/animated_button.dart";
import "package:dongtam/presentation/components/shared/other/dialog_shared.dart";
import "package:dongtam/presentation/components/shared/other/grid_resize_helper.dart";
import "package:dongtam/presentation/components/shared/other/pagination_controls.dart";
import "package:dongtam/presentation/components/shared/other/slider_zoom.dart";
import "package:dongtam/presentation/components/shared/planning/widgets_planning.dart";
import "package:dongtam/presentation/components/sources/debt/customer_credit_data_source.dart";
import "package:dongtam/service/debt_service.dart";
import "package:dongtam/utils/extension/extension_helper.dart";
import "package:dongtam/utils/handleError/api_exception.dart";
import "package:dongtam/utils/handleError/show_snack_bar.dart";
import "package:dongtam/utils/helper/helper_model.dart";
import "package:dongtam/utils/helper/skeleton/skeleton_loading.dart";
import "package:dongtam/utils/storage/sharedPreferences/column_width_table.dart";
import "package:flutter/material.dart";
import "package:get/get.dart";
import "package:material_symbols_icons/symbols.dart";
import "package:syncfusion_flutter_core/theme.dart";
import "package:syncfusion_flutter_datagrid/datagrid.dart";

class CustomerCreditRequestScreen extends StatefulWidget {
  final bool approveOnly;

  const CustomerCreditRequestScreen({super.key, this.approveOnly = false});

  @override
  State<CustomerCreditRequestScreen> createState() => _CustomerCreditRequestScreenState();
}

class AdminCustomerCreditRequestScreen extends StatelessWidget {
  const AdminCustomerCreditRequestScreen({super.key});

  @override
  Widget build(BuildContext context) => const CustomerCreditRequestScreen(approveOnly: true);
}

class _CustomerCreditRequestScreenState extends State<CustomerCreditRequestScreen> {
  late Future<Map<String, dynamic>> futureCreditRequests;
  late List<GridColumn> columnsCredit;

  final headerScrollController = ScrollController();
  final userController = Get.find<UserController>();
  final themeController = Get.find<ThemeController>();
  final badgesController = Get.find<BadgesController>();
  final reasonController = TextEditingController();

  final _zoomNotifier = ValueNotifier<double>(1.0);
  final _selectedRequestIdNotifier = ValueNotifier<int?>(null);
  Map<String, double> columnWidths = {};

  CustomerCreditRequestModel? selectedRequest;
  CustomerCreditDataSource? _cachedDatasource;
  List<CustomerCreditRequestModel>? _cachedList;

  String _statusFilterLabel = "Chờ duyệt";
  final Map<String, List<String>> _statusFilterMap = {
    "Chờ duyệt": ["pending"],
    "Chờ admin": ["pending_admin"],
    "Đã duyệt": ["approved"],
    "Bị từ chối": ["rejected"],
    "Tất cả": ["pending", "pending_admin", "approved", "rejected"],
  };

  int currentPage = 1;
  int pageSize = 35;
  double? _managerLimitThreshold;
  int? _managerMaxPaymentTermDays;

  bool get isAdmin => userController.role.value == "admin";
  bool get isSaleManager =>
      userController.canAccess(departments: ["Sale"], roles: ["manager"], requireDept: true);
  bool get isSale => userController.canAccess(departments: ["Sale"], requireDept: true);

  @override
  void initState() {
    super.initState();

    if (widget.approveOnly) {
      _statusFilterLabel = "Chờ admin";
    }
    _fetchData();

    columnsCredit = buildCustomerCreditColumn(
      themeController: themeController,
      zoomNotifier: _zoomNotifier,
    );
    ColumnWidthTable.loadWidths(tableKey: "customer_credit_request", columns: columnsCredit).then((
      w,
    ) {
      if (mounted) setState(() => columnWidths = w);
    });
  }

  void _fetchData() {
    futureCreditRequests = ensureMinLoading(
      DebtService().getCustomerCreditRequests(
        page: currentPage,
        pageSize: pageSize,
        status: _statusFilterMap[_statusFilterLabel] ?? ["pending"],
      ),
    );
    _selectedRequestIdNotifier.value = null;
    selectedRequest = null;

    badgesController.fetchCreditRequests();
  }

  void _reloadData() {
    setState(() => _fetchData());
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
    _selectedRequestIdNotifier.dispose();
    headerScrollController.dispose();
    reasonController.dispose();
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
        onPressed: _reloadData,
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
          "HẠN MỨC KHÁCH HÀNG CHỜ DUYỆT",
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
                      // searching
                      const SizedBox.shrink(),

                      // action buttons
                      ValueListenableBuilder<int?>(
                        valueListenable: _selectedRequestIdNotifier,
                        builder: (context, selectedId, _) {
                          final hasSelection = selectedId != null && selectedRequest != null;
                          final status = selectedRequest?.status ?? "";

                          final canApproveOrReject =
                              hasSelection &&
                              ((isAdmin && (status == "pending" || status == "pending_admin")) ||
                                  (!isAdmin && isSaleManager && status == "pending"));
                          final canEditOrDelete =
                              hasSelection && (status == "pending" || status == "rejected");

                          return Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              if (isAdmin || isSaleManager) ...[
                                // approve
                                AnimatedButton(
                                  onPressed: canApproveOrReject ? _processApprove : null,
                                  label: "Duyệt Hạn Mức",
                                  icon: Icons.check,
                                ),
                                const SizedBox(width: 8),

                                //reject
                                AnimatedButton(
                                  onPressed: canApproveOrReject ? _showRejectDialog : null,
                                  label: "Từ Chối",
                                  icon: Icons.close,
                                  backgroundColor: Colors.red.shade600,
                                ),
                                const SizedBox(width: 8),
                              ],

                              if (!widget.approveOnly && (isSale || isAdmin)) ...[
                                // add request
                                AnimatedButton(
                                  onPressed: () => _showAddOrEditDialog(request: null),
                                  label: "Thêm Mới",
                                  icon: Icons.add,
                                  backgroundColor: themeController.buttonColor,
                                ),
                                const SizedBox(width: 8),

                                // edit request
                                AnimatedButton(
                                  onPressed:
                                      canEditOrDelete
                                          ? () => _showAddOrEditDialog(request: selectedRequest)
                                          : null,
                                  label: "Sửa",
                                  icon: Symbols.construction,
                                  backgroundColor: themeController.buttonColor,
                                ),
                                const SizedBox(width: 8),

                                // delete request
                                AnimatedButton(
                                  onPressed:
                                      canEditOrDelete ? () => _handleDelete(selectedId) : null,
                                  label: "Xóa",
                                  icon: Icons.delete,
                                  backgroundColor: const Color(0xffEA4346),
                                ),
                                const SizedBox(width: 8),
                              ],

                              // status filter dropdown
                              buildDropdownItems(
                                width: 150,
                                value: _statusFilterLabel,
                                items: _statusFilterMap.keys.toList(),
                                onChanged: (val) {
                                  if (val == null) return;
                                  setState(() {
                                    _statusFilterLabel = val;
                                    currentPage = 1;
                                    _fetchData();
                                  });
                                },
                              ),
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
    return FutureBuilder<Map<String, dynamic>>(
      future: futureCreditRequests,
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
        } else if (!snapshot.hasData || (snapshot.data!["creditRequests"] as List).isEmpty) {
          return Container(
            color: themeController.backgroundColor.value,
            child: const Center(
              child: Text(
                "Không có dữ liệu",
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 22),
              ),
            ),
          );
        }

        final data = snapshot.data!;
        if (data["managerLimitThreshold"] != null) {
          _managerLimitThreshold = toDouble(data["managerLimitThreshold"]);
        }
        if (data["managerMaxPaymentTermDays"] != null) {
          _managerMaxPaymentTermDays = int.tryParse(data["managerMaxPaymentTermDays"].toString());
        }
        final requests = (data["creditRequests"] as List).cast<CustomerCreditRequestModel>();
        final currentPg = data["currentPage"] ?? 1;
        final totalPgs = data["totalPages"] ?? 1;

        if (_cachedList != requests || _cachedDatasource == null) {
          _cachedList = requests;
          _cachedDatasource = CustomerCreditDataSource(
            context: context,
            creditRequests: requests,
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
                            columns: columnsCredit,
                            widths: columnWidths,
                            zoom: zoom,
                          ),
                          stackedHeaderRows: buildCustomerCreditSHR(
                            themeController: themeController,
                            zoom: zoom,
                          ),

                          allowColumnsResizing: true,
                          columnResizeMode: ColumnResizeMode.onResize,
                          onColumnResizeStart: GridResizeHelper.onResizeStart,
                          onColumnResizeUpdate:
                              (details) => GridResizeHelper.onResizeUpdate(
                                details: details,
                                columns: columnsCredit,
                                setState: localSetState,
                              ),
                          onColumnResizeEnd:
                              (details) => GridResizeHelper.onResizeEnd(
                                details: details,
                                tableKey: "customer_credit_request",
                                columnWidths: columnWidths,
                                setState: setState,
                              ),

                          onSelectionChanged: (addedRows, _) {
                            if (addedRows.isNotEmpty) {
                              final requestId =
                                  addedRows.first
                                          .getCells()
                                          .firstWhere((c) => c.columnName == "requestId")
                                          .value
                                      as int?;
                              _selectedRequestIdNotifier.value = requestId;
                              selectedRequest =
                                  _cachedList?.where((r) => r.requestId == requestId).firstOrNull;
                            } else {
                              _selectedRequestIdNotifier.value = null;
                              selectedRequest = null;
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

  void _showAddOrEditDialog({CustomerCreditRequestModel? request}) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => DialogCustomerCreditRequest(creditRequest: request, onSuccess: _reloadData),
    );
  }

  String _mapCreditRequestApiError(ApiException e) {
    return switch (e.errorCode) {
      "REQUEST_NOT_FOUND" => "Không tìm thấy yêu cầu duyệt công nợ",
      "ADMIN_APPROVAL_REQUIRED" => "Yêu cầu vượt hạn mức, chỉ Admin mới có quyền phê duyệt cuối cùng",
      "REQUEST_ALREADY_PROCESSED" => "Yêu cầu này không ở trạng thái chờ duyệt",
      "INVALID_STATUS" => "Trạng thái duyệt không hợp lệ",
      "REJECT_REASON_REQUIRED" => "Vui lòng nhập lý do từ chối",
      "FORBIDDEN_ACTION" => "Bạn không có quyền duyệt hoặc từ chối yêu cầu này",
      _ => e.message ?? "Có lỗi xảy ra, vui lòng thử lại",
    };
  }

  Future<void> _processApprove() async {
    if (selectedRequest == null) return;
    final r = selectedRequest!;
    final threshold = _managerLimitThreshold;
    final maxTermDays = _managerMaxPaymentTermDays;
    final exceedsLimit = threshold != null && r.proposedDebtLimit > threshold;
    final exceedsTerm = maxTermDays != null && r.proposedPaymentTermDays > maxTermDays;
    final requiresAdminFollowUp = !isAdmin && (exceedsLimit || exceedsTerm);

    String fmtLimit(double amount) => "${OrderModel.formatCurrency(amount)}đ";
    final customerName = r.customer?.customerName ?? "";
    final exceedReasons = <String>[
      if (exceedsLimit) "hạn mức đề xuất (${fmtLimit(r.proposedDebtLimit)})",
      if (exceedsTerm) "hạn thanh toán (${r.proposedPaymentTermDays} ngày)",
    ].join(" và ");

    final confirm = await showConfirmDialog(
      context: context,
      title: "Xác nhận duyệt công nợ",
      content:
          requiresAdminFollowUp
              ? "Đề xuất có $exceedReasons vượt quá quyền hạn được cấp.\n"
                  "Yêu cầu sẽ được chuyển tiếp lên Admin để tiếp tục phê duyệt."
              : "Áp dụng cấu hình công nợ mới cho khách hàng $customerName?\n"
                  "• Hạn mức: ${fmtLimit(r.oldDebtLimit)} -> ${fmtLimit(r.proposedDebtLimit)}\n"
                  "• Hạn thanh toán: ${r.oldPaymentTermDays} ngày -> ${r.proposedPaymentTermDays} ngày\n"
                  "• Lý do: ${r.reason}",
      confirmText: "Duyệt",
    );

    if (!confirm || !mounted) return;

    try {
      final success = await DebtService().updateCreditRequestStatus(
        requestId: r.requestId,
        status: "approved",
      );
      if (!mounted) return;

      if (success) {
        showSnackBarSuccess(
          context,
          requiresAdminFollowUp
              ? "Đã duyệt bước 1 và chuyển tiếp yêu cầu lên Admin!"
              : "Đã duyệt và cập nhật công nợ cho khách hàng!",
        );
        _reloadData();
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      showSnackBarError(context, _mapCreditRequestApiError(e));
    } catch (e) {
      if (!mounted) return;
      showSnackBarError(context, "Lỗi phê duyệt: $e");
    }
  }

  Future<void> _showRejectDialog() async {
    reasonController.clear();

    await showInputQtyDialog(
      context: context,
      title: "Từ chối yêu cầu công nợ",
      labelText: "Nhập lý do từ chối...",
      controller: reasonController,
      maxLines: 3,
      validator: (val) {
        if (val == null || val.trim().isEmpty) {
          return "Vui lòng nhập lý do từ chối";
        }
        return null;
      },

      onConfirm: () async {
        try {
          final success = await DebtService().updateCreditRequestStatus(
            requestId: selectedRequest!.requestId,
            status: "rejected",
            rejectReason: reasonController.trimmed,
          );

          if (mounted && success) {
            showSnackBarSuccess(context, "Đã từ chối yêu cầu công nợ");
            _reloadData();
            return true;
          }
          return false;
        } on ApiException catch (e) {
          if (mounted) {
            showSnackBarError(context, _mapCreditRequestApiError(e));
          }
          return false;
        } catch (e) {
          if (mounted) {
            showSnackBarError(context, "Lỗi từ chối yêu cầu công nợ: $e");
          }
          return false;
        }
      },
    );
  }

  Future<void> _handleDelete(int requestId) async {
    await showDeleteConfirmHelper(
      context: context,
      title: "⚠️ Xác nhận xóa",
      content: "Bạn có chắc chắn muốn xóa yêu cầu duyệt công nợ này?",
      onDelete: () async {
        await DebtService().deleteCreditRequest(requestId: requestId);
      },
      onSuccess: _reloadData,
    );
  }
}

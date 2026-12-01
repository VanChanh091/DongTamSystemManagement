import "package:dongtam/data/controller/badges_controller.dart";
import "package:dongtam/data/controller/theme_controller.dart";
import "package:dongtam/data/controller/user_controller.dart";
import "package:dongtam/data/models/order/order_model.dart";
import "package:dongtam/data/models/warehouse/debt_deduction_request_model.dart";
import "package:dongtam/presentation/components/dialog/debt/dialog_debt_deduction.dart";
import "package:dongtam/presentation/components/headerTable/debt/header_table_debt_deduction.dart";
import "package:dongtam/presentation/components/shared/animation/animated_button.dart";
import "package:dongtam/presentation/components/shared/other/dialog_shared.dart";
import "package:dongtam/presentation/components/shared/other/grid_resize_helper.dart";
import "package:dongtam/presentation/components/shared/other/pagination_controls.dart";
import "package:dongtam/presentation/components/shared/other/slider_zoom.dart";
import "package:dongtam/presentation/components/sources/debt/debt_deduction_data_source.dart";
import "package:dongtam/service/debt_service.dart";
import "package:dongtam/utils/handleError/api_exception.dart";
import "package:dongtam/utils/handleError/show_snack_bar.dart";
import "package:dongtam/utils/helper/skeleton/skeleton_loading.dart";
import "package:dongtam/utils/storage/sharedPreferences/column_width_table.dart";
import "package:flutter/material.dart";
import "package:get/get.dart";
import "package:intl/intl.dart";
import "package:material_symbols_icons/symbols.dart";
import "package:syncfusion_flutter_core/theme.dart";
import "package:syncfusion_flutter_datagrid/datagrid.dart";

class DebtDeductionRequest extends StatefulWidget {
  const DebtDeductionRequest({super.key});

  @override
  State<DebtDeductionRequest> createState() => _DebtDeductionRequestState();
}

class _DebtDeductionRequestState extends State<DebtDeductionRequest> {
  late Future<Map<String, dynamic>> futureDebtDeduction;
  late List<GridColumn> columnsDebtDeduction;
  final formatter = DateFormat("dd/MM/yyyy");

  //controller
  final headerScrollController = ScrollController();
  final userController = Get.find<UserController>();
  final themeController = Get.find<ThemeController>();
  final searchController = TextEditingController();
  final reasonController = TextEditingController();

  //field search & filter
  String searchType = "Tất cả";
  String _selectedTypeFilter = "Tất cả";
  final Map<String, String?> _requestTypeFilterMap = {
    "Tất cả": null,
    "Cấn trừ nợ": "DEBT_DEDUCTION",
    "Cọc đơn hàng": "ORDER_DEPOSIT",
  };

  String _selectedStatusFilter = "Mặc định";
  final Map<String, List<String>?> _statusFilterMap = {
    "Mặc định": null,
    "Chờ duyệt": ["pending"],
    "Đã duyệt": ["approved"],
    "Bị từ chối": ["rejected"],
    "Đã hủy": ["cancelled"],
    "Tất cả": ["pending", "approved", "rejected", "cancelled"],
  };

  //notifiers
  final _zoomNotifier = ValueNotifier<double>(1.0);
  final _selectedRequestIdNotifier = ValueNotifier<int?>(null);
  Map<String, double> columnWidths = {};

  //datasource and cache
  DebtDeductionRequestModel? selectedDebtDeduction;
  DebtDeductionDataSource? _cachedDatasource;
  List<DebtDeductionRequestModel>? _cachedDebtDeduction;

  //flag
  late bool isSale;
  late bool isAccountant;
  bool isSearching = false;
  bool isTextFieldEnabled = false;

  //paging
  int currentPage = 1;
  int pageSize = 35;

  @override
  void initState() {
    super.initState();

    isSale = userController.canAccess(departments: ["Sale"], requireDept: true);
    isAccountant = userController.canAccess(
      roles: ["manager"],
      departments: ["Accountant"],
      requireDept: true,
    );

    loadDebtDeduction();

    columnsDebtDeduction = buildDebtDeductionColumn(
      zoomNotifier: _zoomNotifier,
      themeController: themeController,
      isReport: false,
    );

    ColumnWidthTable.loadWidths(
      tableKey: "debt_deduction_request",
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
    final List<String> defaultStatus = isAccountant ? ["pending"] : ["pending", "rejected"];
    final List<String> statusFilter = _statusFilterMap[_selectedStatusFilter] ?? defaultStatus;
    final String? requestTypeFilter = _requestTypeFilterMap[_selectedTypeFilter];

    futureDebtDeduction = ensureMinLoading(
      DebtService().getDebtDeductionRequests(
        page: currentPage,
        pageSize: pageSize,
        status: statusFilter,
        requestType: requestTypeFilter,
      ),
    );
    _selectedRequestIdNotifier.value = null;
    selectedDebtDeduction = null;
  }

  void loadDebtDeduction() {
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
    searchController.dispose();
    reasonController.dispose();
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
        onPressed: () => loadDebtDeduction(),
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
          "CẤN TRỪ CÔNG NỢ & CỌC TIỀN ĐƠN HÀNG",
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
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: Colors.grey.shade300),
                            ),
                            child: DropdownButtonHideUnderline(
                              child: DropdownButton<String>(
                                value: _selectedTypeFilter,
                                items:
                                    _requestTypeFilterMap.keys
                                        .map((k) => DropdownMenuItem(value: k, child: Text(k)))
                                        .toList(),
                                onChanged: (val) {
                                  if (val == null) return;
                                  setState(() {
                                    _selectedTypeFilter = val;
                                    currentPage = 1;
                                    _fetchData();
                                  });
                                },
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: Colors.grey.shade300),
                            ),
                            child: DropdownButtonHideUnderline(
                              child: DropdownButton<String>(
                                value: _selectedStatusFilter,
                                items:
                                    _statusFilterMap.keys
                                        .map((k) => DropdownMenuItem(value: k, child: Text(k)))
                                        .toList(),
                                onChanged: (val) {
                                  if (val == null) return;
                                  setState(() {
                                    _selectedStatusFilter = val;
                                    currentPage = 1;
                                    _fetchData();
                                  });
                                },
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(width: 20),

                      // Cụm nút hành động phân quyền: Sale / Manager / Admin trên cùng 1 hàng
                      ValueListenableBuilder(
                        valueListenable: _selectedRequestIdNotifier,
                        builder: (context, selectedRequestId, _) {
                          final bool hasSelection =
                              selectedRequestId != null && selectedDebtDeduction != null;
                          final bool canEditOrDelete =
                              hasSelection &&
                              selectedDebtDeduction!.status != "approved" &&
                              selectedDebtDeduction!.status != "cancelled";
                          final bool isPending =
                              hasSelection && selectedDebtDeduction!.status == "pending";
                          final bool isDeposit =
                              hasSelection && selectedDebtDeduction!.requestType == "ORDER_DEPOSIT";
                          final bool isAdmin = userController.role.value == "admin";
                          final bool canCancelDeposit =
                              isDeposit &&
                              ((selectedDebtDeduction!.status == "pending" &&
                                      (isSale || isAccountant || isAdmin)) ||
                                  (selectedDebtDeduction!.status == "approved" &&
                                      (isAccountant || isAdmin)));

                          return Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              // Duyệt yêu cầu
                              if (isAccountant) ...[
                                AnimatedButton(
                                  onPressed: isPending ? _processApprove : null,
                                  label: "Duyệt Yêu Cầu",
                                  icon: Icons.check,
                                ),
                                const SizedBox(width: 8),

                                // Từ chối
                                AnimatedButton(
                                  onPressed: isPending ? _showRejectDialog : null,
                                  label: "Từ chối",
                                  icon: Icons.close,
                                  backgroundColor: Colors.red.shade600,
                                ),
                                const SizedBox(width: 8),
                              ],

                              // Hủy phiếu cọc
                              if (canCancelDeposit) ...[
                                AnimatedButton(
                                  onPressed: () => _showCancelDepositDialog(selectedDebtDeduction!),
                                  label: "Hủy Cọc",
                                  icon: Icons.cancel_outlined,
                                  backgroundColor: Colors.orange.shade800,
                                ),
                                const SizedBox(width: 8),
                              ],

                              // chức năng của sale
                              if (isSale) ...[
                                // add debt request
                                AnimatedButton(
                                  onPressed: () => _showAddOrEditDialog(debtDeduction: null),
                                  label: "Thêm Mới",
                                  icon: Icons.add,
                                  backgroundColor: themeController.buttonColor,
                                ),
                                const SizedBox(width: 8),

                                //edit debt request
                                AnimatedButton(
                                  onPressed:
                                      canEditOrDelete
                                          ? () => _showAddOrEditDialog(
                                            debtDeduction: selectedDebtDeduction,
                                          )
                                          : null,
                                  label: "Sửa",
                                  icon: Symbols.construction,
                                  backgroundColor: themeController.buttonColor,
                                ),
                                const SizedBox(width: 8),

                                // send request & verify OTP
                                AnimatedButton(
                                  onPressed:
                                      isPending
                                          ? () => _showOtpDialog(selectedDebtDeduction!)
                                          : null,
                                  label: "Duyệt OTP",
                                  icon: Icons.security,
                                  backgroundColor: const Color(0xff1E88E5),
                                ),
                                const SizedBox(width: 8),

                                // cancel debt request (delete)
                                AnimatedButton(
                                  onPressed:
                                      canEditOrDelete
                                          ? () => _handleDelete(selectedRequestId)
                                          : null,
                                  label: "Xóa",
                                  icon: Icons.delete,
                                  backgroundColor: const Color(0xffEA4346),
                                ),
                                const SizedBox(width: 5),
                              ],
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
                "Không có dữ liệu",
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 22),
              ),
            ),
          );
        }

        final data = snapshot.data!;
        final rawDebtDeductions =
            (data["debtDeductions"] as List).cast<DebtDeductionRequestModel>();
        final currentPg = data["currentPage"] ?? 1;
        final totalPgs = data["totalPages"] ?? 1;

        // Ưu tiên đưa các yêu cầu bị từ chối (rejected) lên trên đầu
        final debtDeductions = List<DebtDeductionRequestModel>.from(rawDebtDeductions)
          ..sort((a, b) {
            if (a.status == "rejected" && b.status != "rejected") return -1;
            if (a.status != "rejected" && b.status == "rejected") return 1;
            final dateA = a.createdAt ?? DateTime(0);
            final dateB = b.createdAt ?? DateTime(0);
            return dateB.compareTo(dateA);
          });

        if (_cachedDebtDeduction != debtDeductions || _cachedDatasource == null) {
          _cachedDebtDeduction = debtDeductions;
          _cachedDatasource = DebtDeductionDataSource(
            debtDeductions: debtDeductions,
            isReport: false,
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
                                tableKey: "debt_deduction_request",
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
                      loadDebtDeduction();
                    });
                  },
                  onNext: () {
                    setState(() {
                      currentPage++;
                      loadDebtDeduction();
                    });
                  },
                  onJumpToPage: (page) {
                    setState(() {
                      currentPage = page;
                      loadDebtDeduction();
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

  // ==================== ACTIONS ====================

  Future<void> _processApprove() async {
    if (selectedDebtDeduction == null) return;

    final confirm = await showConfirmDialog(
      context: context,
      title: "Xác nhận phê duyệt",
      content:
          "Xác nhận phê duyệt yêu cầu cấn trừ công nợ "
          "của khách hàng ${selectedDebtDeduction!.Customer?.customerName} "
          "với số tiền ${OrderModel.formatCurrency(selectedDebtDeduction!.amountRequested)} đ?",
      confirmText: "Phê Duyệt",
    );

    if (!confirm) return;

    try {
      final success = await DebtService().updateDebtDeductionStatus(
        requestId: selectedDebtDeduction!.requestId,
        status: "approved",
      );

      if (mounted) {
        if (success) {
          showSnackBarSuccess(context, "Phê duyệt yêu cầu cấn trừ nợ thành công");

          _selectedRequestIdNotifier.value = null;
          selectedDebtDeduction = null;
          loadDebtDeduction();

          if (Get.isRegistered<BadgesController>() && userController.role.value == "manager") {
            Get.find<BadgesController>().fetchDebtDeduction();
          }
        } else {
          showSnackBarError(context, "Phê duyệt không thành công");
        }
      }
    } on ApiException catch (e) {
      final errorText = switch (e.errorCode) {
        "REQUEST_ALREADY_PROCESSED" ||
        "REQUEST_NOT_INVALID" ||
        "NO_OUTBOUND_TO_PAY" ||
        "ORDER_REJECTED_OR_INVALID" ||
        "MISSING_ORDER_ID" ||
        "FORBIDDEN_ACTION" => e.message ?? "Có lỗi xảy ra, vui lòng thử lại",
        _ => e.message ?? "Có lỗi xảy ra, vui lòng thử lại",
      };

      if (mounted) {
        showSnackBarError(context, errorText);
      }
    } catch (e) {
      if (!mounted) return;
      showSnackBarError(context, "Lỗi phê duyệt: $e");
    }
  }

  void _showRejectDialog() {
    if (selectedDebtDeduction == null) return;

    final formKey = GlobalKey<FormState>();
    reasonController.clear();

    showDialog(
      context: context,
      builder: (dialogCtx) {
        return AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          title: const Text(
            "Nhập lý do từ chối",
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
          ),
          content: SizedBox(
            width: 380,
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Yêu cầu: #${selectedDebtDeduction!.requestId} - Khách hàng: ${selectedDebtDeduction!.Customer?.customerName}\n"
                    "Số tiền: ${NumberFormat("#,###", "vi_VN").format(selectedDebtDeduction!.amountRequested)} đ\n\n"
                    "Vui lòng nhập lý do từ chối yêu cầu:",
                    style: const TextStyle(fontSize: 14, color: Colors.black87),
                  ),
                  const SizedBox(height: 12),

                  TextFormField(
                    controller: reasonController,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      hintText: "Nhập lý do từ chối...",
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return "Vui lòng nhập lý do từ chối";
                      }
                      return null;
                    },
                  ),
                ],
              ),
            ),
          ),
          actions: [
            OutlinedButton(
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFF475569),
                side: const BorderSide(color: Color(0xFFCBD5E1)),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
              ),
              onPressed: () => Navigator.pop(dialogCtx),
              child: const Text("Hủy", style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red.shade600,
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              onPressed: () async {
                if (formKey.currentState!.validate()) {
                  final reason = reasonController.text.trim();
                  Navigator.pop(dialogCtx);

                  try {
                    final success = await DebtService().updateDebtDeductionStatus(
                      requestId: selectedDebtDeduction!.requestId,
                      status: "rejected",
                      rejectReason: reason,
                    );

                    if (mounted) {
                      if (success) {
                        showSnackBarSuccess(context, "Từ chối phê duyệt thành công");

                        _selectedRequestIdNotifier.value = null;
                        selectedDebtDeduction = null;
                        loadDebtDeduction();

                        if (Get.isRegistered<BadgesController>() &&
                            userController.role.value == "manager") {
                          Get.find<BadgesController>().fetchDebtDeduction();
                        }
                      } else {
                        showSnackBarError(context, "Từ chối phê duyệt thất bại");
                      }
                    }
                  } catch (e) {
                    if (!mounted) return;
                    showSnackBarError(context, "Lỗi từ chối: $e");
                  }
                }
              },
              child: const Text("Xác nhận", style: TextStyle(color: Colors.white, fontSize: 16)),
            ),
          ],
        );
      },
    );
  }

  void _showAddOrEditDialog({DebtDeductionRequestModel? debtDeduction}) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder:
          (_) => DialogDebtDeduction(
            debtDeduction: debtDeduction,
            onSuccess: () => loadDebtDeduction(),
          ),
    );
  }

  Future<void> _showCancelDepositDialog(DebtDeductionRequestModel request) async {
    final reasonCtrl = TextEditingController();
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) {
        return AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          title: Text(
            "Hủy phiếu cọc #${request.requestId}",
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
          ),
          content: SizedBox(
            width: 380,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Đơn hàng: ${request.orderId ?? '-'}\n"
                  "Số tiền cọc: ${OrderModel.formatCurrency(request.amountRequested)} đ\n"
                  "Trạng thái hiện tại: ${request.status == 'approved' ? 'Đã duyệt' : 'Chờ duyệt'}",
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: reasonCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: "Lý do hủy phiếu cọc (tùy chọn)",
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogCtx, false),
              child: const Text("Đóng", style: TextStyle(color: Colors.black54)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.orange.shade800),
              onPressed: () => Navigator.pop(dialogCtx, true),
              child: const Text("Xác nhận hủy", style: TextStyle(color: Colors.white)),
            ),
          ],
        );
      },
    );

    if (confirm != true || !mounted) {
      reasonCtrl.dispose();
      return;
    }

    final reason = reasonCtrl.text.trim();
    reasonCtrl.dispose();

    try {
      final success = await DebtService().cancelOrderDepositRequest(
        requestId: request.requestId,
        reason: reason.isNotEmpty ? reason : null,
      );
      if (mounted && success) {
        showSnackBarSuccess(context, "Đã hủy phiếu cọc #${request.requestId}");
        loadDebtDeduction();
        if (Get.isRegistered<BadgesController>() && userController.role.value == "manager") {
          Get.find<BadgesController>().fetchDebtDeduction();
        }
      }
    } on ApiException catch (e) {
      if (mounted) {
        showSnackBarError(context, e.message ?? "Không thể hủy phiếu cọc");
      }
    } catch (e) {
      if (mounted) {
        showSnackBarError(context, "Lỗi hủy phiếu cọc: $e");
      }
    }
  }

  Future<void> _handleDelete(int requestId) async {
    await showDeleteConfirmHelper(
      context: context,
      title: "⚠️ Xác nhận hủy",
      content: "Bạn có chắc chắn muốn hủy yêu cầu cấn trừ công nợ này?",
      onDelete: () async {
        await DebtService().deleteDebtDeduction(requestId: requestId);
      },
      onSuccess: () {
        _selectedRequestIdNotifier.value = null;
        selectedDebtDeduction = null;
        loadDebtDeduction();
      },
    );
  }

  void _showOtpDialog(DebtDeductionRequestModel request) {
    showOtpDialog(
      context: context,
      title: "Duyệt khẩn cấp qua OTP",
      primaryColor: const Color(0xff1E88E5),
      cancelText: "Đóng",
      infoText:
          "Khách hàng: ${request.Customer?.customerName ?? request.customerId}\n"
          "Số tiền: ${NumberFormat("#,###", "vi_VN").format(request.amountRequested)} đ\n\n"
          "Nhập mã OTP đã được gửi về Telegram để xác nhận duyệt:",
      onSendOtp: () async {
        try {
          final success = await DebtService().requestOrVerifyUrgentOtp(
            requestId: request.requestId,
          );
          if (mounted) {
            success
                ? showSnackBarSuccess(context, "Đã gửi mã OTP về Telegram của Quản lý!")
                : showSnackBarError(context, "Gửi mã OTP thất bại");
          }
        } catch (e) {
          if (!mounted) return;
          showSnackBarError(context, "Lỗi gửi mã OTP: $e");
        }
      },
      onConfirm: (otp) async {
        try {
          final success = await DebtService().requestOrVerifyUrgentOtp(
            requestId: request.requestId,
            otp: otp,
          );
          if (mounted) {
            if (success) {
              showSnackBarSuccess(context, "Xác nhận duyệt yêu cầu thành công!");
              loadDebtDeduction();
              if (Get.isRegistered<BadgesController>() && userController.role.value == "manager") {
                Get.find<BadgesController>().fetchDebtDeduction();
              }
            } else {
              showSnackBarError(context, "Xác thực OTP không thành công hoặc sai mã");
            }
          }
        } on ApiException catch (e) {
          final errorText = switch (e.errorCode) {
            "REQUEST_NOT_PENDING" ||
            "REQUEST_NOT_INVALID" ||
            "ORDER_REJECTED_OR_INVALID" ||
            "MISSING_ORDER_ID" ||
            "INVALID_OTP" => e.message ?? "Có lỗi xảy ra, vui lòng thử lại",
            _ => e.message ?? "Có lỗi xảy ra, vui lòng thử lại",
          };

          if (mounted) {
            showSnackBarError(context, errorText);
          }
        } catch (e) {
          if (!mounted) return;
          showSnackBarError(context, "Lỗi xác thực: $e");
        }
      },
    );
  }
}

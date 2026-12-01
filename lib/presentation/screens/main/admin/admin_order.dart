import "package:dongtam/data/controller/badges_controller.dart";
import "package:dongtam/data/controller/theme_controller.dart";
import "package:dongtam/presentation/components/dialog/debt/dialog_debt_deduction.dart";
import "package:dongtam/presentation/components/shared/other/dialog_shared.dart";
import "package:dongtam/service/admin/admin_service.dart";
import "package:dongtam/presentation/components/shared/animation/animated_button.dart";
import "package:dongtam/presentation/components/shared/other/debt_warning_banner.dart";
import "package:dongtam/utils/handleError/api_exception.dart";
import "package:dongtam/utils/helper/skeleton/skeleton_loading.dart";
import "package:dongtam/utils/handleError/show_snack_bar.dart";
import "package:flutter/material.dart";
import "package:google_fonts/google_fonts.dart";
import "package:dongtam/data/models/order/order_model.dart";
import "package:intl/intl.dart";
import "package:get/get.dart";
import "package:material_symbols_icons/material_symbols_icons.dart";

class AdminOrder extends StatefulWidget {
  const AdminOrder({super.key});

  @override
  State<AdminOrder> createState() => _ManageOrderState();
}

class _ManageOrderState extends State<AdminOrder> {
  List<OrderModel> orders = [];
  OrderModel? selectedOrder;
  bool isLoading = false;
  int _selectedFilterTab = 0; // 0: Chờ duyệt, 1: Xin duyệt vượt HM

  final badgesController = Get.find<BadgesController>();
  final themeController = Get.find<ThemeController>();
  final formatter = DateFormat("dd/MM/yyyy");

  final TextEditingController reasonController = TextEditingController();
  final TextEditingController otpController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadOrders();
  }

  Future<void> _loadOrders() async {
    setState(() => isLoading = true);

    final fetchedOrders = await ensureMinLoading(AdminService().getOrderByPendingStatus());

    setState(() {
      orders = fetchedOrders;
      isLoading = false;
    });
  }

  Map<String, List<dynamic>> groupOrdersByPrefix(List<dynamic> orders) {
    final Map<String, List<dynamic>> grouped = {};
    for (var order in orders) {
      final prefix = order.orderId.split("/").first; // lấy 3 số đầu
      grouped.putIfAbsent(prefix, () => []);
      grouped[prefix]!.add(order);
    }
    return grouped;
  }

  Future<void> _processApproveOrder({int? confirmationOTP}) async {
    if (selectedOrder == null) return;

    try {
      await AdminService().updateStatusOrder(
        orderId: selectedOrder!.orderId,
        newStatus: "accept",
        confirmationOTP: confirmationOTP,
      );
      if (!mounted) return;

      showSnackBarSuccess(context, "Phê duyệt thành công");
      await _loadOrders();

      badgesController.fetchPendingApprovals();
      badgesController.fetchOrderPendingPlanning();

      setState(() {
        selectedOrder = null;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      final errorMsg = e.message ?? "Có lỗi xảy ra, vui lòng thử lại";

      switch (e.errorCode) {
        case "EXCEED_MANAGER_APPROVAL_LIMIT":
          _showBlockedActionDialog(
            title: "Vượt thẩm quyền Quản lý kinh doanh",
            message: errorMsg,
            icon: Icons.admin_panel_settings,
            color: Colors.orange.shade800,
            showEscalateAction: !selectedOrder!.isEscalated,
            showOtpAction: true,
          );
          break;
        case "ORDER_DEPOSIT_REQUIRED":
          _showBlockedActionDialog(
            title: "Thiếu tiền cọc đơn hàng",
            message: errorMsg,
            icon: Icons.payments_outlined,
            color: Colors.amber.shade800,
            showCreateDepositAction: true,
            showOtpAction: true,
          );
          break;
        case "REQUIRE_OTP_CONFIRMATION":
          _showBlockedActionDialog(
            title: "Yêu cầu xác nhận OTP",
            message: errorMsg,
            icon: Icons.security,
            color: Colors.indigo.shade600,
            showOtpAction: true,
          );
          break;
        case "CUSTOMER_PAYMENT_OVERDUE":
        case "DEBT_LIMIT_EXCEEDED":
        case "MISSING_PAYMENT_TERM":
          _showBlockedActionDialog(
            title: "Chốt chặn công nợ",
            message: errorMsg,
            icon: Icons.warning_amber_rounded,
            color: Colors.red.shade700,
            showOtpAction: true,
          );
          break;
        case "ORDER_NOT_PENDING":
        case "ORDER_NOT_FOUND":
          showSnackBarWarning(context, errorMsg);
          await _loadOrders();
          if (mounted) setState(() => selectedOrder = null);
          break;
        case "INVALID_OTP":
        case "FORBIDDEN_ACTION":
        case "ROLE_NOT_ALLOWED":
          showSnackBarError(context, errorMsg);
          break;
        default:
          showSnackBarError(context, errorMsg);
      }
    } catch (e) {
      if (!mounted) return;
      showSnackBarError(context, "Không thể lưu dữ liệu");
    }
  }

  void _showBlockedActionDialog({
    required String title,
    required String message,
    required IconData icon,
    required Color color,
    bool showEscalateAction = false,
    bool showCreateDepositAction = false,
    bool showOtpAction = false,
  }) {
    showDialog(
      context: context,
      builder: (dialogCtx) {
        return AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          title: Row(
            children: [
              Icon(icon, color: color, size: 26),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: color),
                ),
              ),
            ],
          ),
          content: SizedBox(
            width: 420,
            child: Text(message, style: const TextStyle(fontSize: 15, height: 1.4)),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogCtx),
              child: const Text("Đóng", style: TextStyle(fontSize: 15, color: Colors.black54)),
            ),
            if (showCreateDepositAction && selectedOrder != null)
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(backgroundColor: Colors.teal.shade600),
                icon: const Icon(Icons.payments, color: Colors.white, size: 18),
                label: const Text("Tạo phiếu cọc", style: TextStyle(color: Colors.white)),
                onPressed: () {
                  Navigator.pop(dialogCtx);
                  final order = selectedOrder!;
                  showDialog(
                    context: context,
                    barrierDismissible: false,
                    builder:
                        (_) => DialogDebtDeduction(
                          initialRequestType: "ORDER_DEPOSIT",
                          initialCustomer: order.customer,
                          initialOrder: order,
                          onSuccess: _loadOrders,
                        ),
                  );
                },
              ),
            if (showEscalateAction)
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(backgroundColor: Colors.orange.shade700),
                icon: const Icon(Icons.forward_to_inbox, color: Colors.white, size: 18),
                label: const Text("Xin Admin duyệt", style: TextStyle(color: Colors.white)),
                onPressed: () async {
                  Navigator.pop(dialogCtx);
                  await _confirmAndEscalateOrder();
                },
              ),
            if (showOtpAction)
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(backgroundColor: Colors.indigo.shade600),
                icon: const Icon(Icons.security, color: Colors.white, size: 18),
                label: const Text("Duyệt qua OTP", style: TextStyle(color: Colors.white)),
                onPressed: () {
                  Navigator.pop(dialogCtx);
                  _showOtpApprovalDialog();
                },
              ),
          ],
        );
      },
    );
  }

  Future<void> _confirmAndEscalateOrder() async {
    if (selectedOrder == null) return;

    final confirm = await showConfirmDialog(
      context: context,
      title: "Xin Admin phê duyệt",
      content:
          "Đẩy đơn hàng ${selectedOrder!.orderId} sang danh sách chờ Admin duyệt vượt thẩm quyền?",
      confirmText: "Gửi Admin",
      confirmColor: Colors.orange.shade700,
    );

    if (!confirm || !mounted) return;

    try {
      await AdminService().escalateOrderToAdmin(orderId: selectedOrder!.orderId);
      if (!mounted) return;

      showSnackBarSuccess(context, "Đã gửi yêu cầu duyệt đơn lên Admin");
      await _loadOrders();
      if (mounted) {
        setState(() {
          selectedOrder = null;
        });
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.errorCode == "ORDER_ALREADY_ESCALATED" || e.errorCode == "ORDER_NOT_PENDING") {
        showSnackBarWarning(context, e.message ?? "Trạng thái đơn đã thay đổi");
        await _loadOrders();
      } else {
        showSnackBarError(context, e.message ?? "Không thể gửi yêu cầu lên Admin");
      }
    } catch (e) {
      if (!mounted) return;
      showSnackBarError(context, "Lỗi gửi yêu cầu: $e");
    }
  }

  Future<void> _showConfirmOverLimitDialog() async {
    if (selectedOrder == null) return;
    final confirm = await showConfirmDialog(
      context: context,
      title: "Xác nhận duyệt vượt hạn mức",
      content:
          "Bạn có chắc muốn phê duyệt đơn hàng ${selectedOrder?.orderId} (vượt hạn mức / ngoại lệ)?",
      confirmText: "Xác Nhận",
      confirmColor: Colors.orange.shade700,
    );

    if (confirm) {
      await _processApproveOrder();
    }
  }

  void _showOtpApprovalDialog() {
    showOtpDialog(
      context: context,
      title: "Duyệt đơn qua mã OTP",
      primaryColor: Colors.indigo.shade600,
      infoText:
          "Mã đơn hàng: ${selectedOrder?.orderId}\n"
          "Nhập mã OTP đã được gửi về Telegram để xác nhận duyệt:",
      onSendOtp: () async {
        try {
          if (selectedOrder == null) return;

          await AdminService().requestOtpCode(orderId: selectedOrder!.orderId);
          if (!mounted) return;
          showSnackBarSuccess(context, "Đã gửi mã OTP về Telegram thành công");
        } on ApiException catch (e) {
          if (!mounted) return;
          showSnackBarError(context, e.message ?? "Không thể gửi OTP về Telegram");
        } catch (e) {
          if (!mounted) return;
          showSnackBarError(context, "Không thể gửi OTP về Telegram");
        }
      },
      onConfirm: (otp) {
        _processApproveOrder(confirmationOTP: otp);
      },
    );
  }

  void _showRejectDialog() {
    if (selectedOrder == null) return;

    final formKey = GlobalKey<FormState>();
    reasonController.clear();

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: Colors.white,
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
                    "Mã Đơn: #${selectedOrder?.orderId}\n"
                    "Khách hàng: ${selectedOrder?.customer?.customerName}\n"
                    "Vui lòng nhập lý do từ chối yêu cầu:",
                    style: const TextStyle(fontSize: 14, color: Colors.black87),
                  ),
                  const SizedBox(height: 12),

                  TextFormField(
                    controller: reasonController,
                    decoration: const InputDecoration(
                      hintText: "Nhập lý do...",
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
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("Hủy", style: TextStyle(fontSize: 16, color: Colors.black)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red.shade600),
              onPressed: () async {
                if (formKey.currentState!.validate()) {
                  Navigator.pop(context);

                  await AdminService().updateStatusOrder(
                    orderId: selectedOrder!.orderId,
                    newStatus: "reject",
                    rejectReason: reasonController.text,
                  );

                  if (context.mounted) {
                    showSnackBarSuccess(context, "Từ chối phê duyệt thành công");

                    await _loadOrders();

                    //cập nhật lại badge
                    badgesController.fetchPendingApprovals();

                    setState(() {
                      reasonController.clear();
                      selectedOrder = null;
                    });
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

  @override
  void dispose() {
    super.dispose();
    reasonController.dispose();
    otpController.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final normalOrders = orders.where((o) => !o.isEscalated).toList();
    final escalatedOrders = orders.where((o) => o.isEscalated).toList();
    final displayedOrders = _selectedFilterTab == 0 ? normalOrders : escalatedOrders;
    final groupedOrders = groupOrdersByPrefix(displayedOrders);

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          color: themeController.backgroundColor.value,
          gradient: LinearGradient(
            colors: [Color(0xFFF1F5F9), Colors.white],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            bool isSmallScreen = constraints.maxWidth < 1100;

            return Row(
              children: [
                // order list
                Expanded(
                  flex: isSmallScreen ? 2 : 1, // Laptop: chiếm 2/5, PC: chiếm 1/3
                  child: Container(
                    color: Color(0xFFF8FAFC),
                    child: Column(
                      children: [
                        // 2 Tab phân tách đơn duyệt thường và đơn xin Admin duyệt vượt hạn mức
                        Container(
                          padding: const EdgeInsets.fromLTRB(12, 12, 12, 6),
                          child: Row(
                            children: [
                              Expanded(
                                child: _buildFilterTabButton(
                                  label: "Chờ duyệt",
                                  count: normalOrders.length,
                                  isSelected: _selectedFilterTab == 0,
                                  onTap: () {
                                    setState(() {
                                      _selectedFilterTab = 0;
                                      selectedOrder = null;
                                    });
                                  },
                                ),
                              ),
                              const SizedBox(width: 8),

                              Expanded(
                                child: _buildFilterTabButton(
                                  label: "Xin duyệt vượt HM",
                                  count: escalatedOrders.length,
                                  isSelected: _selectedFilterTab == 1,
                                  onTap: () {
                                    setState(() {
                                      _selectedFilterTab = 1;
                                      selectedOrder = null;
                                    });
                                  },
                                ),
                              ),
                            ],
                          ),
                        ),
                        Expanded(
                          child:
                              isLoading
                                  ? buildShimmerSkeletonTable(context: context)
                                  : displayedOrders.isEmpty
                                  ? Center(
                                    child: Text(
                                      _selectedFilterTab == 0
                                          ? "Không có đơn chờ duyệt"
                                          : "Không có đơn xin duyệt vượt hạn mức",
                                      style: GoogleFonts.inter(
                                        fontSize: 15,
                                        color: Colors.grey.shade600,
                                      ),
                                    ),
                                  )
                                  : ListView(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 8,
                                      horizontal: 12,
                                    ),
                                    children:
                                        groupedOrders.entries.map((entry) {
                                          final prefix = entry.key;
                                          final ordersInGroup = entry.value;

                                          return Container(
                                            margin: const EdgeInsets.symmetric(vertical: 5),
                                            decoration: BoxDecoration(
                                              color: Colors.white.withValues(
                                                alpha: 0.9,
                                              ), // nền mờ mờ
                                              borderRadius: BorderRadius.circular(14),
                                              border: Border.all(
                                                color: Colors.grey.shade300,
                                                width: 1,
                                              ),
                                              boxShadow: [
                                                BoxShadow(
                                                  color: Colors.black.withValues(alpha: 0.05),
                                                  blurRadius: 6,
                                                  offset: const Offset(0, 3),
                                                ),
                                              ],
                                            ),
                                            child: Theme(
                                              data: Theme.of(
                                                context,
                                              ).copyWith(dividerColor: Colors.transparent),
                                              child: Material(
                                                color: Colors.transparent,
                                                child: ExpansionTile(
                                                  tilePadding: const EdgeInsets.symmetric(
                                                    horizontal: 16,
                                                    vertical: 6,
                                                  ),
                                                  collapsedBackgroundColor: Colors.transparent,
                                                  backgroundColor: Colors.transparent,
                                                  childrenPadding: const EdgeInsets.symmetric(
                                                    horizontal: 8,
                                                    vertical: 6,
                                                  ),

                                                  // Header
                                                  title: Builder(
                                                    builder: (context) {
                                                      final customerNames = ordersInGroup
                                                          .map(
                                                            (c) =>
                                                                c.customer?.customerName ??
                                                                "Không rõ",
                                                          )
                                                          .toSet()
                                                          .join(", ");

                                                      return Row(
                                                        children: [
                                                          const Icon(
                                                            Icons.receipt_outlined,
                                                            color: Colors.blueGrey,
                                                            size: 20,
                                                          ),
                                                          const SizedBox(width: 6),
                                                          Expanded(
                                                            child: Text(
                                                              "Đơn $prefix • $customerNames • ${ordersInGroup.length} đơn",
                                                              style: GoogleFonts.inter(
                                                                fontWeight: FontWeight.w600,
                                                                fontSize: 16,
                                                                color: Colors.blueGrey.shade800,
                                                              ),
                                                              overflow: TextOverflow.ellipsis,
                                                              maxLines: 1,
                                                            ),
                                                          ),
                                                        ],
                                                      );
                                                    },
                                                  ),
                                                  trailing: const Icon(
                                                    Icons.keyboard_arrow_down,
                                                    color: Colors.grey,
                                                  ),

                                                  // Children (list các order)
                                                  children:
                                                      ordersInGroup.map((ordersPending) {
                                                        final isSelected =
                                                            selectedOrder == ordersPending;

                                                        return AnimatedContainer(
                                                          duration: const Duration(
                                                            milliseconds: 300,
                                                          ),
                                                          margin: const EdgeInsets.symmetric(
                                                            horizontal: 16,
                                                            vertical: 6,
                                                          ),
                                                          decoration: BoxDecoration(
                                                            color:
                                                                isSelected
                                                                    ? Colors.blue.shade50
                                                                    : Colors.white,
                                                            borderRadius: BorderRadius.circular(12),
                                                            border: Border.all(
                                                              color:
                                                                  isSelected
                                                                      ? Colors.blue.shade400
                                                                      : Colors.grey.shade300,
                                                              width: isSelected ? 1.5 : 1,
                                                            ),
                                                            boxShadow: [
                                                              BoxShadow(
                                                                color: Colors.black.withValues(
                                                                  alpha: 0.08,
                                                                ),
                                                                blurRadius: 10,
                                                                spreadRadius: 1,
                                                                offset: const Offset(0, 4),
                                                              ),
                                                            ],
                                                          ),
                                                          child: Material(
                                                            color: Colors.transparent,
                                                            child: ListTile(
                                                              contentPadding:
                                                                  const EdgeInsets.symmetric(
                                                                    horizontal: 16,
                                                                    vertical: 10,
                                                                  ),
                                                              title: Row(
                                                                mainAxisSize: MainAxisSize.min,
                                                                children: [
                                                                  Flexible(
                                                                    child: Text(
                                                                      "Mã đơn: ${ordersPending.orderId}",
                                                                      style: GoogleFonts.inter(
                                                                        fontWeight: FontWeight.w600,
                                                                        fontSize: 14,
                                                                      ),
                                                                    ),
                                                                  ),
                                                                  const SizedBox(width: 4),

                                                                  Icon(
                                                                    ordersPending.isBox
                                                                        ? Symbols.package_2
                                                                        : Symbols.article,
                                                                    size: 18,
                                                                    color: Colors.orange,
                                                                  ),
                                                                ],
                                                              ),
                                                              subtitle: Padding(
                                                                padding: const EdgeInsets.only(
                                                                  top: 4.0,
                                                                ),
                                                                child: Text(
                                                                  "Sản phẩm: ${ordersPending.product.productName}",
                                                                  style: GoogleFonts.inter(
                                                                    color: Colors.grey.shade700,
                                                                    fontSize: 13,
                                                                  ),
                                                                ),
                                                              ),
                                                              trailing: Column(
                                                                mainAxisAlignment:
                                                                    MainAxisAlignment.center,
                                                                crossAxisAlignment:
                                                                    CrossAxisAlignment.end,
                                                                children: [
                                                                  Text(
                                                                    "Tổng: ${OrderModel.formatCurrency(ordersPending.totalPrice)} đ",
                                                                    style: GoogleFonts.inter(
                                                                      color: Colors.blue.shade600,
                                                                      fontSize: 13,
                                                                      fontWeight: FontWeight.bold,
                                                                    ),
                                                                  ),
                                                                ],
                                                              ),
                                                              selected: isSelected,
                                                              onTap:
                                                                  () => setState(
                                                                    () =>
                                                                        selectedOrder =
                                                                            ordersPending,
                                                                  ),
                                                            ),
                                                          ),
                                                        );
                                                      }).toList(),
                                                ),
                                              ),
                                            ),
                                          );
                                        }).toList(),
                                  ),
                        ),
                      ],
                    ),
                  ),
                ),
                const VerticalDivider(width: 1),

                // order detail
                Expanded(
                  flex: isSmallScreen ? 3 : 2, // Laptop: chiếm 3/5, PC: chiếm 2/3
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 300),
                    child:
                        selectedOrder == null
                            ? Center(
                              key: const ValueKey("no-selection"),
                              child: Text(
                                "Chọn một đơn hàng để xem chi tiết",
                                style: GoogleFonts.inter(fontSize: 16),
                              ),
                            )
                            : Padding(
                              key: const ValueKey("detail"),
                              padding: const EdgeInsets.all(24.0),
                              child: Column(
                                children: [
                                  Expanded(
                                    child: SingleChildScrollView(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.center,
                                        children: [
                                          rowOrder(),
                                          const SizedBox(height: 12),
                                          if (selectedOrder!.box != null) rowBox(),
                                        ],
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 16),

                                  //button
                                  Wrap(
                                    spacing: 10,
                                    runSpacing: 10,
                                    children: [
                                      // Duyệt Đơn
                                      AnimatedButton(
                                        onPressed: () => _processApproveOrder(),
                                        label: "Duyệt Đơn",
                                        icon: Icons.check,
                                        backgroundColor: themeController.buttonColor.value,
                                      ),

                                      // Duyệt vượt hạn mức
                                      AnimatedButton(
                                        onPressed: () async => await _showConfirmOverLimitDialog(),
                                        label: "Duyệt Vượt HM",
                                        icon: Icons.warning_amber_rounded,
                                        backgroundColor: Colors.orange.shade700,
                                      ),

                                      // Đẩy đơn xin Admin duyệt
                                      if (!selectedOrder!.isEscalated)
                                        AnimatedButton(
                                          onPressed: () async => await _confirmAndEscalateOrder(),
                                          label: "Xin Duyệt",
                                          icon: Icons.forward_to_inbox,
                                          backgroundColor: Colors.blue.shade700,
                                        )
                                      else
                                        AnimatedButton(
                                          onPressed: null,
                                          label: "Đã gửi Admin",
                                          icon: Icons.hourglass_top,
                                          backgroundColor: Colors.grey.shade500,
                                        ),

                                      // Duyệt OTP
                                      AnimatedButton(
                                        onPressed: _showOtpApprovalDialog,
                                        label: "Duyệt OTP",
                                        icon: Icons.security,
                                        backgroundColor: Colors.indigo.shade600,
                                      ),

                                      // Từ chối
                                      AnimatedButton(
                                        onPressed: _showRejectDialog,
                                        label: "Từ chối",
                                        icon: Icons.close,
                                        backgroundColor: Colors.red.shade600,
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                  ),
                ),
              ],
            );
          },
        ),
      ),

      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          await _loadOrders();
          setState(() {
            selectedOrder = null;
          });
        },
        backgroundColor: themeController.buttonColor.value,
        child: const Icon(Icons.refresh, color: Colors.white),
      ),
    );
  }

  Widget _buildFilterTabButton({
    required String label,
    required int count,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    final activeColor = themeController.currentColor.value;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
        decoration: BoxDecoration(
          color: isSelected ? activeColor : Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: isSelected ? activeColor : Colors.grey.shade300, width: 1.2),
          boxShadow:
              isSelected
                  ? [
                    BoxShadow(
                      color: activeColor.withValues(alpha: 0.2),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ]
                  : null,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.inter(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: isSelected ? Colors.white : Colors.blueGrey.shade800,
                ),
              ),
            ),
            const SizedBox(width: 6),

            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(
                color: isSelected ? Colors.white.withValues(alpha: 0.25) : Colors.grey.shade200,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                "$count",
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: isSelected ? Colors.white : (Colors.blueGrey.shade700),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _infoRow(
    String label,
    String value, {
    String? unit,
    Color? valueColor,
    String? secondLabel,
    String? secondValue,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Nhãn chính
          Text(label, style: GoogleFonts.inter(fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(width: 8),

          Expanded(
            child: Text.rich(
              TextSpan(
                children: [
                  // Giá trị chính
                  TextSpan(
                    text: unit != null ? "$value $unit" : value,
                    style: GoogleFonts.inter(
                      fontWeight: FontWeight.w500,
                      color: valueColor ?? Colors.black87,
                      fontSize: 16,
                    ),
                  ),

                  // Nếu có dữ liệu thứ 2 thì nối thêm vào
                  if (secondLabel != null) ...[
                    TextSpan(
                      text: " - $secondLabel ",
                      style: GoogleFonts.inter(fontWeight: FontWeight.bold, fontSize: 16),
                    ),
                    TextSpan(
                      text: secondValue ?? "",
                      style: GoogleFonts.inter(
                        fontWeight: FontWeight.w500,
                        fontSize: 16,
                        color: Colors.black87,
                      ),
                    ),
                  ],
                ],
              ),
              softWrap: true,
              overflow: TextOverflow.visible,
            ),
          ),
        ],
      ),
    );
  }

  Widget rowOrder() {
    final order = selectedOrder!;

    // Danh sách các _infoRow
    final infoRows = [
      //left
      _infoRow("🧾 Mã đơn:", order.orderId),
      _infoRow("📅 Ngày nhận:", formatter.format(order.dayReceiveOrder!)),
      _infoRow("🚚 Ngày giao:", formatter.format(order.dateRequestShipping!)),
      _infoRow("👤 Tên khách hàng:", order.customer!.customerName),
      _infoRow("🏢 Tên công ty:", order.customer!.companyName, valueColor: Colors.redAccent),
      _infoRow("📦 Loại sản phẩm:", order.product!.typeProduct),
      _infoRow("🛒 Tên sản phẩm:", order.product!.productName ?? "", valueColor: Colors.redAccent),
      _infoRow("📦 Quy cách thùng:", order.QC_box.toString()),
      _infoRow("🔢 Cấn lằn:", order.canLan.toString()),
      _infoRow(
        "🔪 Dao xả:",
        order.daoXa.toString(),
        secondLabel: "Chống thấm:",
        secondValue: order.chongTham ? "✅" : "",
        valueColor: Colors.redAccent,
      ),
      _infoRow(
        "🔧 Kết cấu:",
        "${order.formatterStructureOrder} - ${order.flute}",
        valueColor: Colors.redAccent,
      ),
      _infoRow(
        "✂️ Dài (Tính Tiền):",
        OrderModel.formatCurrency(order.lengthPaperCustomer),
        unit: "cm",
      ),
      _infoRow(
        "✂️ Dài (Sản Xuất) :",
        OrderModel.formatCurrency(order.lengthPaperManufacture),
        unit: "cm",
      ),
      _infoRow("📝 HD đặc biệt:", order.instructSpecial!),

      //right
      _infoRow(
        "📏 Khổ (Tính Tiền):",
        OrderModel.formatCurrency(order.paperSizeCustomer),
        unit: "cm",
      ),
      _infoRow(
        "📏 Khổ (Sản Xuất):",
        OrderModel.formatCurrency(order.paperSizeManufacture),
        unit: "cm",
      ),
      _infoRow("📐 Đơn vị tính:", order.dvt, valueColor: Colors.redAccent),
      _infoRow("🔢 Số lượng (Khách Hàng):", order.quantityCustomer.toString(), unit: ""),
      _infoRow("🔢 Số lượng (Sản Xuất):", order.quantityManufacture.toString(), unit: ""),
      _infoRow("📜 Số con:", OrderModel.formatCurrency(order.numberChild), unit: "Con"),
      _infoRow("🌍 Diện tích:", OrderModel.formatCurrency(order.acreage ?? 0), unit: "m²"),
      if (!order.isBox)
        _infoRow(
          "💲 Giá:",
          OrderModel.formatCurrency(order.price),
          unit: "VNĐ/${order.dvt == "M2" ? "m²" : order.dvt}",
          valueColor: Colors.redAccent,
        ),
      _infoRow(
        "💵 Đơn Giá:",
        OrderModel.formatCurrency(order.pricePaper ?? 0),
        unit: "VNĐ/${order.dvt == "M2" ? "Tấm" : order.dvt}",
      ),
      _infoRow("💵 Chiết khấu:", OrderModel.formatCurrency(order.discount ?? 0), unit: "VNĐ"),
      _infoRow("💵 Lợi nhuận:", OrderModel.formatCurrency(order.profit), unit: "VNĐ"),
      _infoRow("💡 VAT:", order.vat.toString(), unit: "%"),
      _infoRow(
        "💰 Tổng tiền (VAT):",
        "Trước ${OrderModel.formatCurrency(order.totalPrice ?? 0)} - Sau ${OrderModel.formatCurrency(order.totalPriceVAT ?? 0)}",
        unit: "VNĐ",
      ),
      _infoRow("📝 Ghi Chú:", order.note ?? ""),
    ];

    return Card(
      elevation: 2,
      margin: const EdgeInsets.symmetric(vertical: 8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            DebtWarningBanner(
              payment: selectedOrder!.customer?.payment,
              orderPrice: selectedOrder!.totalPriceVAT,
              approvedDeposit: selectedOrder!.approvedDeposit,
              hasOverdueDebt: selectedOrder!.hasOverdueDebt,
              isForAdmin: true,
              alwaysShow: true,
            ),

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  "📄 Thông tin đơn hàng",
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.redAccent,
                  ),
                ),
                Text(
                  "Nhân Viên: ${order.user!.fullName}",
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.redAccent,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),

            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: infoRows.sublist(0, (infoRows.length / 2).ceil()), // nửa đầu
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: infoRows.sublist((infoRows.length / 2).ceil()), // nửa sau
                  ),
                ),
              ],
            ),

            // Hình ảnh đơn hàng (nếu có)
            if (order.orderImage != null && order.orderImage?.imageUrl.isNotEmpty == true) ...[
              const SizedBox(height: 20),
              const Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  "🖼️ Ảnh đơn hàng",
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.blueGrey,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  width: double.infinity,
                  constraints: const BoxConstraints(maxHeight: 400),
                  child: Image.network(
                    order.orderImage?.imageUrl ?? "",
                    fit: BoxFit.contain,
                    errorBuilder: (context, error, stackTrace) {
                      return Container(
                        height: 200,
                        color: Colors.grey.shade200,
                        child: const Center(
                          child: Text("Lỗi tải ảnh đơn hàng", style: TextStyle(color: Colors.red)),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget rowBox() {
    final box = selectedOrder!.box!;
    final productImage = selectedOrder!.product!.productImage ?? "";

    final boolFields = [
      {"label": "Cán màng", "value": box.canMang},
      {"label": "Xả", "value": box.Xa},
      {"label": "Cắt khe", "value": box.catKhe},
      {"label": "Bế", "value": box.be},
      {"label": "Dán 1 mảnh", "value": box.dan_1_Manh},
      {"label": "Dán 2 mảnh", "value": box.dan_2_Manh},
      {"label": "Chống thấm", "value": box.chongTham},
      {"label": "Đóng ghim 1 mảnh", "value": box.dongGhim1Manh},
      {"label": "Đóng ghim 2 mảnh", "value": box.dongGhim2Manh},
    ];

    return Card(
      elevation: 3,
      margin: const EdgeInsets.symmetric(vertical: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Center(
              child: Text(
                "📦 Thông tin làm thùng",
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Colors.redAccent,
                ),
              ),
            ),
            const SizedBox(height: 20),

            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // LEFT SIDE - INFO
                Expanded(
                  flex: 2,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _infoRow("🧾 In mặt trước:", box.inMatTruoc.toString()),
                        _infoRow("🧾 In mặt sau:", box.inMatSau.toString()),
                        _infoRow("📦 Đóng gói:", box.dongGoi.toString()),
                        _infoRow("🔲 Mã khuôn:", box.maKhuon.toString()),
                        _infoRow("✨ HD đặc biệt:", selectedOrder!.instructSpecial.toString()),
                        const SizedBox(height: 15),

                        const Text(
                          "🛠️ Các yêu cầu tùy chỉnh:",
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                        ),
                        const SizedBox(height: 8),

                        for (int i = 0; i < boolFields.length; i += 3) ...[
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 6),
                            child: Row(
                              children: [
                                for (int j = i; j < i + 3 && j < boolFields.length; j++)
                                  Expanded(
                                    child: Row(
                                      children: [
                                        Icon(
                                          boolFields[j]["value"] as bool
                                              ? Icons.check_circle
                                              : Icons.cancel,
                                          color:
                                              boolFields[j]["value"] as bool
                                                  ? Colors.green
                                                  : Colors.red,
                                        ),
                                        const SizedBox(width: 4),
                                        Expanded(
                                          child: Text(
                                            boolFields[j]["label"] as String,
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w500,
                                              color: Colors.black87,
                                              fontSize: 16,
                                            ),
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 16),

                // RIGHT SIDE - IMAGE
                Expanded(
                  flex: 1,
                  child: SizedBox(
                    height: 300,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child:
                          productImage.isNotEmpty
                              ? Image.network(
                                productImage,
                                fit: BoxFit.contain,
                                errorBuilder: (context, error, stackTrace) {
                                  return Center(
                                    child: Text("Lỗi ảnh", style: TextStyle(fontSize: 16)),
                                  );
                                },
                              )
                              : const Center(
                                child: Text("Không có hình", style: TextStyle(fontSize: 16)),
                              ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

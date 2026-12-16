import "dart:async";

import "package:dongtam/data/controller/badges_controller.dart";
import "package:dongtam/data/controller/theme_controller.dart";
import "package:dongtam/data/models/order/order_model.dart";
import "package:dongtam/presentation/components/shared/other/dialog_shared.dart";
import "package:dongtam/presentation/screens/main/admin/order_widgets/admin_order_detail_panel.dart";
import "package:dongtam/presentation/screens/main/admin/order_widgets/admin_order_list_panel.dart";
import "package:dongtam/service/admin/admin_service.dart";
import "package:dongtam/utils/handleError/api_exception.dart";
import "package:dongtam/utils/handleError/show_snack_bar.dart";
import "package:dongtam/utils/helper/skeleton/skeleton_loading.dart";
import "package:flutter/material.dart";
import "package:get/get.dart";
import "package:intl/intl.dart";

/// Màn hình phê duyệt đơn hàng dành cho Admin / Quản lý Sale.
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
  bool _isOverLimit = false;
  final Map<String, int> _otpRemainingByOrderId = {};
  Timer? _otpCountdownTimer;

  final badgesController = Get.find<BadgesController>();
  final themeController = Get.find<ThemeController>();
  final formatter = DateFormat("dd/MM/yyyy");

  final TextEditingController reasonController = TextEditingController();
  final TextEditingController otpController = TextEditingController();

  /// Tải danh sách đơn hàng ở trạng thái chờ duyệt khi khởi tạo màn hình.
  @override
  void initState() {
    super.initState();
    _loadOrders();
  }

  /// Gọi API lấy danh sách đơn chờ duyệt, đồng bộ TTL OTP và cập nhật trạng thái loading.
  Future<void> _loadOrders({String? keepSelectedOrderId}) async {
    setState(() => isLoading = true);

    final fetchedOrders = await ensureMinLoading(AdminService().getOrderByPendingStatus());
    if (!mounted) return;

    _syncOtpRemainingFromOrders(fetchedOrders);
    OrderModel? nextSelected = selectedOrder;
    if (keepSelectedOrderId != null) {
      nextSelected = fetchedOrders.cast<OrderModel?>().firstWhere(
        (o) => o?.orderId == keepSelectedOrderId,
        orElse: () => null,
      );
    }

    setState(() {
      orders = fetchedOrders;
      if (keepSelectedOrderId != null) {
        selectedOrder = nextSelected;
      }
      isLoading = false;
    });
  }

  /// Đồng bộ bộ đếm thời gian OTP còn lại từ danh sách đơn và khởi chạy timer 1 giây nếu cần.
  void _syncOtpRemainingFromOrders(List<OrderModel> fetchedOrders) {
    final activeIds = <String>{};
    for (final order in fetchedOrders) {
      if (order.isEscalated) {
        activeIds.add(order.orderId);
        _otpRemainingByOrderId[order.orderId] = order.otpRemainingSeconds;
      }
    }
    _otpRemainingByOrderId.removeWhere((key, _) => !activeIds.contains(key));
    _startOtpCountdownIfNeeded();
  }

  /// Khởi động timer đếm ngược từng giây cho các đơn đang có OTP còn hiệu lực.
  void _startOtpCountdownIfNeeded() {
    _otpCountdownTimer?.cancel();
    _otpCountdownTimer = null;

    final hasActiveOtp = _otpRemainingByOrderId.values.any((sec) => sec > 0);
    if (!hasActiveOtp) return;

    _otpCountdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      bool stillHasActive = false;
      setState(() {
        for (final key in _otpRemainingByOrderId.keys.toList()) {
          final current = _otpRemainingByOrderId[key] ?? 0;
          if (current > 0) {
            final next = current - 1;
            _otpRemainingByOrderId[key] = next;
            if (next > 0) stillHasActive = true;
          }
        }
      });
      if (!stillHasActive) {
        timer.cancel();
        _otpCountdownTimer = null;
      }
    });
  }

  /// Xử lý khi nhấn nút "Duyệt Đơn": nếu tick radio vượt HM thì mở dialog xác nhận trước.
  Future<void> _onApprovePressed() async {
    if (_isOverLimit) {
      await _showConfirmOverLimitDialog();
    } else {
      await _processApproveOrder();
    }
  }

  /// Gửi yêu cầu phê duyệt đơn hàng đang chọn (hỗ trợ duyệt vượt hạn mức hoặc kèm mã OTP) và cập nhật badge.
  Future<void> _processApproveOrder({int? confirmationOTP, bool? confirmOverLimit}) async {
    if (selectedOrder == null) return;
    final targetOrderId = selectedOrder!.orderId;

    try {
      await AdminService().updateStatusOrder(
        orderId: targetOrderId,
        newStatus: "accept",
        confirmOverLimit: confirmOverLimit,
        confirmationOTP: confirmationOTP,
      );
      if (!mounted) return;

      showSnackBarSuccess(context, "Phê duyệt thành công");
      _otpRemainingByOrderId.remove(targetOrderId);
      otpController.clear();
      await _loadOrders();

      badgesController.fetchPendingApprovals();
      badgesController.fetchOrderPendingPlanning();

      setState(() {
        selectedOrder = null;
        _isOverLimit = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      final errorText = switch (e.errorCode) {
        "EXCEED_MANAGER_APPROVAL_LIMIT" ||
        "ORDER_DEPOSIT_REQUIRED" ||
        "REQUIRE_OTP_CONFIRMATION" ||
        "CUSTOMER_PAYMENT_OVERDUE" ||
        "DEBT_LIMIT_EXCEEDED" ||
        "MISSING_PAYMENT_TERM" ||
        "ORDER_NOT_PENDING" ||
        "ORDER_NOT_FOUND" ||
        "INVALID_OTP" ||
        "FORBIDDEN_ACTION" ||
        "ROLE_NOT_ALLOWED" => e.message ?? "Có lỗi xảy ra, vui lòng thử lại",
        _ => e.message ?? "Có lỗi xảy ra, vui lòng thử lại",
      };

      if (e.errorCode == "ORDER_NOT_PENDING" || e.errorCode == "ORDER_NOT_FOUND") {
        showSnackBarWarning(context, errorText);
        await _loadOrders();
        if (mounted) {
          setState(() {
            selectedOrder = null;
            _isOverLimit = false;
          });
        }
      } else {
        showSnackBarError(context, errorText);
      }
    } catch (e) {
      if (!mounted) return;
      showSnackBarError(context, "Không thể lưu dữ liệu");
    }
  }

  /// Xác nhận chuyển đơn lên Admin và đồng thời gửi mã OTP về Telegram để chờ duyệt.
  Future<void> _confirmAndEscalateAndSendOtp() async {
    if (selectedOrder == null) return;
    final targetOrderId = selectedOrder!.orderId;

    final confirm = await showConfirmDialog(
      context: context,
      title: "Xin Admin phê duyệt",
      content:
          "Chuyển đơn hàng $targetOrderId sang danh sách chờ Admin duyệt và gửi mã OTP về Telegram?",
      confirmText: "Gửi Admin",
    );

    if (!confirm || !mounted) return;

    try {
      await AdminService().escalateOrderToAdmin(orderId: targetOrderId);
      if (!mounted) return;

      bool otpSent = false;
      try {
        await AdminService().requestOtpCode(orderId: targetOrderId);
        otpSent = true;
      } on ApiException catch (e) {
        if (mounted) {
          showSnackBarWarning(
            context,
            "Đã chuyển đơn lên Admin nhưng chưa gửi được OTP: ${e.message ?? "Vui lòng bấm Cấp lại OTP"}",
          );
        }
      } catch (_) {
        if (mounted) {
          showSnackBarWarning(
            context,
            "Đã chuyển đơn lên Admin nhưng chưa gửi được OTP, vui lòng bấm Cấp lại OTP",
          );
        }
      }

      if (!mounted) return;
      otpController.clear();
      await _loadOrders(keepSelectedOrderId: targetOrderId);
      if (!mounted) return;

      if (otpSent) {
        _otpRemainingByOrderId[targetOrderId] = 1800;
        _startOtpCountdownIfNeeded();
        showSnackBarSuccess(context, "Đã gửi yêu cầu lên Admin và gửi mã OTP về Telegram");
      }

      setState(() {
        _selectedFilterTab = 1;
        _isOverLimit = false;
      });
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

  /// Hiển thị dialog xác nhận trước khi duyệt đơn vượt hạn mức công nợ.
  Future<void> _showConfirmOverLimitDialog() async {
    if (selectedOrder == null) return;
    final confirm = await showConfirmDialog(
      context: context,
      title: "Xác nhận duyệt vượt hạn mức",
      content: "Bạn có chắc muốn duyệt vượt hạn mức cho đơn hàng ${selectedOrder?.orderId}?",
      confirmText: "Xác Nhận",
    );

    if (confirm) {
      await _processApproveOrder(confirmOverLimit: true);
    }
  }

  /// Gửi lại mã OTP mới về Telegram khi mã OTP cũ đã hết hạn.
  Future<void> _reissueOtpCode() async {
    if (selectedOrder == null) return;
    final targetOrderId = selectedOrder!.orderId;

    try {
      await AdminService().requestOtpCode(orderId: targetOrderId);
      if (!mounted) return;

      otpController.clear();
      setState(() {
        _otpRemainingByOrderId[targetOrderId] = 1800;
      });
      _startOtpCountdownIfNeeded();
      showSnackBarSuccess(context, "Đã cấp lại mã OTP về Telegram thành công");
    } on ApiException catch (e) {
      if (!mounted) return;
      showSnackBarError(context, e.message ?? "Không thể gửi OTP về Telegram");
    } catch (e) {
      if (!mounted) return;
      showSnackBarError(context, "Không thể gửi OTP về Telegram");
    }
  }

  /// Kiểm tra mã OTP nhập trực tiếp trên thanh inline và gửi yêu cầu phê duyệt đơn hàng.
  Future<void> _submitInlineOtp() async {
    if (selectedOrder == null) return;
    final rawOtp = otpController.text.trim();
    if (rawOtp.isEmpty) {
      showSnackBarWarning(context, "Vui lòng nhập mã OTP");
      return;
    }
    final parsedOtp = int.tryParse(rawOtp);
    if (parsedOtp == null) {
      showSnackBarWarning(context, "Mã OTP phải là số");
      return;
    }

    await _processApproveOrder(
      confirmationOTP: parsedOtp,
      confirmOverLimit: _isOverLimit ? true : null,
    );
  }

  /// Mở dialog nhập lý do bắt buộc và gửi yêu cầu từ chối đơn hàng.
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

  /// Giải phóng timer và các TextEditingController khi widget bị hủy.
  @override
  void dispose() {
    _otpCountdownTimer?.cancel();
    reasonController.dispose();
    otpController.dispose();
    super.dispose();
  }

  /// Dựng bố cục 2 cột gồm danh sách đơn bên trái, chi tiết đơn bên phải và nút làm mới.
  @override
  Widget build(BuildContext context) {
    final normalOrders = orders.where((o) => !o.isEscalated).toList();
    final escalatedOrders = orders.where((o) => o.isEscalated).toList();

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          color: themeController.backgroundColor.value,
          gradient: const LinearGradient(
            colors: [Color(0xFFF1F5F9), Colors.white],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isSmallScreen = constraints.maxWidth < 1100;

            return Row(
              children: [
                // order list
                Expanded(
                  flex: isSmallScreen ? 2 : 1, // Laptop: chiếm 2/5, PC: chiếm 1/3
                  child: AdminOrderListPanel(
                    normalOrders: normalOrders,
                    escalatedOrders: escalatedOrders,
                    selectedFilterTab: _selectedFilterTab,
                    isLoading: isLoading,
                    selectedOrder: selectedOrder,
                    activeColor: themeController.currentColor.value,
                    onTabChanged: (tab) => setState(() => _selectedFilterTab = tab),
                    onSelectOrder: (order) {
                      otpController.clear();
                      setState(() {
                        selectedOrder = order;
                        _isOverLimit = false;
                      });
                    },
                  ),
                ),
                const VerticalDivider(width: 1),

                // order detail
                Expanded(
                  flex: isSmallScreen ? 3 : 2, // Laptop: chiếm 3/5, PC: chiếm 2/3
                  child: AdminOrderDetailPanel(
                    selectedOrder: selectedOrder,
                    formatter: formatter,
                    accentColor: themeController.currentColor.value,
                    buttonColor: themeController.buttonColor.value,
                    isOverLimit: _isOverLimit,
                    otpRemainingSeconds:
                        selectedOrder == null
                            ? 0
                            : (_otpRemainingByOrderId[selectedOrder!.orderId] ??
                                selectedOrder!.otpRemainingSeconds),
                    otpController: otpController,
                    onToggleOverLimit: (val) => setState(() => _isOverLimit = val),
                    onApprove: _onApprovePressed,
                    onEscalate: _confirmAndEscalateAndSendOtp,
                    onReissueOtp: _reissueOtpCode,
                    onSubmitOtp: _submitInlineOtp,
                    onReject: _showRejectDialog,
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
          otpController.clear();
          setState(() {
            selectedOrder = null;
            _isOverLimit = false;
          });
        },
        backgroundColor: themeController.buttonColor.value,
        child: const Icon(Icons.refresh, color: Colors.white),
      ),
    );
  }
}

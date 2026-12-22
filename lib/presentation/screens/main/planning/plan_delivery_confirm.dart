import "package:dongtam/data/controller/badges_controller.dart";
import "package:dongtam/data/controller/theme_controller.dart";
import "package:dongtam/data/controller/user_controller.dart";
import "package:dongtam/data/models/order/order_model.dart";
import "package:dongtam/presentation/components/shared/other/dialog_shared.dart";
import "package:dongtam/service/planning_service.dart";
import "package:dongtam/utils/handleError/api_exception.dart";
import "package:dongtam/utils/handleError/show_snack_bar.dart";
import "package:dongtam/utils/helper/orderHelper/delivery_lead_time_helper.dart";
import "package:dongtam/utils/helper/skeleton/skeleton_loading.dart";
import "package:flutter/material.dart";
import "package:get/get.dart";
import "package:google_fonts/google_fonts.dart";
import "package:intl/intl.dart";

/// Màn hình Kế hoạch xác nhận ngày giao hàng cho các đơn giao gấp (< định mức).
class PlanDeliveryConfirmScreen extends StatefulWidget {
  const PlanDeliveryConfirmScreen({super.key});

  @override
  State<PlanDeliveryConfirmScreen> createState() => _PlanDeliveryConfirmScreenState();
}

class _PlanDeliveryConfirmScreenState extends State<PlanDeliveryConfirmScreen> {
  final themeController = Get.find<ThemeController>();
  final userController = Get.find<UserController>();
  final badgesController = Get.find<BadgesController>();

  final DateFormat dateFormatter = DateFormat("dd/MM/yyyy");
  final DateFormat dateTimeFormatter = DateFormat("dd/MM/yyyy HH:mm");
  final TextEditingController reasonController = TextEditingController();

  List<OrderModel> orders = [];
  OrderModel? selectedOrder;
  bool isLoading = true;
  bool isSubmitting = false;

  late bool canHandle;

  @override
  void initState() {
    super.initState();
    canHandle = userController.canAccess(
      departments: ["Operation"],
      permissions: ["plan"],
      requireDept: true,
    );
    _loadOrders();
  }

  Future<void> _loadOrders() async {
    setState(() => isLoading = true);
    try {
      final fetched = await ensureMinLoading(PlanningService().getOrdersWaitingPlanConfirm());
      if (!mounted) return;
      setState(() {
        orders = fetched;
        if (selectedOrder != null) {
          selectedOrder = fetched.where((o) => o.orderId == selectedOrder!.orderId).firstOrNull;
        }
        selectedOrder ??= fetched.isNotEmpty ? fetched.first : null;
        isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => isLoading = false);
      showSnackBarError(context, "Không thể tải danh sách đơn chờ xác nhận ngày giao");
    }
  }

  Future<void> _handleConfirm() async {
    if (selectedOrder == null || isSubmitting) return;
    final target = selectedOrder!;

    final confirmed = await showConfirmDialog(
      context: context,
      title: "Xác nhận ngày giao hàng",
      content:
          "Xác nhận đồng ý ngày giao ${target.dateRequestShipping != null ? dateTimeFormatter.format(target.dateRequestShipping!) : '-'} cho đơn hàng ${target.orderId}?\nĐơn hàng sẽ được chuyển sang trạng thái Chờ Duyệt.",
      confirmText: "Xác Nhận",
    );
    if (!confirmed || !mounted) return;

    setState(() => isSubmitting = true);
    try {
      await PlanningService().handlePlanDeliveryConfirmation(
        orderId: target.orderId,
        action: "confirm",
      );
      if (!mounted) return;
      showSnackBarSuccess(context, "Đã xác nhận ngày giao hàng — đơn đã chuyển sang Chờ Duyệt");
      await _loadOrders();
      badgesController.fetchPlanDeliveryConfirm();
      badgesController.fetchPendingApprovals();
    } on ApiException catch (e) {
      if (mounted) showSnackBarError(context, e.message ?? "Không thể xác nhận ngày giao");
    } catch (_) {
      if (mounted) showSnackBarError(context, "Có lỗi xảy ra, vui lòng thử lại");
    } finally {
      if (mounted) setState(() => isSubmitting = false);
    }
  }

  Future<void> _showRejectDialog() async {
    if (selectedOrder == null || isSubmitting) return;
    final target = selectedOrder!;
    final formKey = GlobalKey<FormState>();
    reasonController.clear();

    await showDialog(
      context: context,
      builder: (dialogCtx) {
        return AlertDialog(
          backgroundColor: Colors.white,
          title: const Text(
            "Từ chối ngày giao hàng",
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
          ),
          content: SizedBox(
            width: 400,
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Mã đơn: #${target.orderId}\n"
                    "Khách hàng: ${target.customer?.customerName ?? ''}\n"
                    "Ngày giao yêu cầu: ${target.dateRequestShipping != null ? dateTimeFormatter.format(target.dateRequestShipping!) : '-'}\n\n"
                    "Vui lòng nhập lý do từ chối (có thể ghi rõ ngày giao khả thi để Sale sửa lại):",
                    style: const TextStyle(fontSize: 13.5, color: Colors.black87),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: reasonController,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      hintText: "VD: Lịch máy sóng kín, sớm nhất giao ngày...",
                      border: OutlineInputBorder(),
                    ),
                    validator: (val) {
                      if (val == null || val.trim().isEmpty) {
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
              onPressed: () => Navigator.pop(dialogCtx),
              child: const Text("Hủy", style: TextStyle(color: Colors.black)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red.shade600),
              onPressed: () async {
                if (!formKey.currentState!.validate()) return;
                Navigator.pop(dialogCtx);

                setState(() => isSubmitting = true);
                try {
                  await PlanningService().handlePlanDeliveryConfirmation(
                    orderId: target.orderId,
                    action: "reject",
                    rejectReason: reasonController.text.trim(),
                  );
                  if (!mounted) return;
                  showSnackBarSuccess(context, "Đã từ chối ngày giao hàng và thông báo cho Sale");
                  await _loadOrders();
                  badgesController.fetchPlanDeliveryConfirm();
                } on ApiException catch (e) {
                  if (mounted) showSnackBarError(context, e.message ?? "Từ chối thất bại");
                } catch (_) {
                  if (mounted) showSnackBarError(context, "Có lỗi xảy ra, vui lòng thử lại");
                } finally {
                  if (mounted) setState(() => isSubmitting = false);
                }
              },
              child: const Text("Xác Nhận Từ Chối", style: TextStyle(color: Colors.white)),
            ),
          ],
        );
      },
    );
  }

  double _calcWorkingDays(OrderModel order) {
    final start = order.dayReceiveOrder ?? DateTime.now();
    final end = order.dateRequestShipping;
    if (end == null) return 0;
    final ms = DeliveryLeadTimeHelper.calculateWorkingMsExcludingSundays(start, end);
    return double.parse((ms / DeliveryLeadTimeHelper.msPerDay).toStringAsFixed(2));
  }

  @override
  void dispose() {
    reasonController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final activeColor = themeController.currentColor.value;

    return Scaffold(
      backgroundColor: themeController.backgroundColor.value,
      body: Row(
        children: [
          // Left list
          Expanded(
            flex: 2,
            child: Container(
              color: Colors.white,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      border: Border(bottom: BorderSide(color: Colors.grey.shade200)),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.schedule_send_rounded, color: activeColor),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            "CHỜ XÁC NHẬN NGÀY GIAO (${orders.length})",
                            style: GoogleFonts.inter(
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                              color: activeColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child:
                        isLoading
                            ? const Center(child: CircularProgressIndicator())
                            : orders.isEmpty
                            ? Center(
                              child: Text(
                                "Không có đơn hàng nào chờ xác nhận ngày giao",
                                style: GoogleFonts.inter(color: Colors.grey.shade600, fontSize: 14),
                              ),
                            )
                            : ListView.separated(
                              itemCount: orders.length,
                              separatorBuilder: (_, _) => Divider(height: 1, color: Colors.grey.shade200),
                              itemBuilder: (context, index) {
                                final item = orders[index];
                                final isSelected = selectedOrder?.orderId == item.orderId;
                                final minDays = item.latestDeliveryConfirmation?.minRequiredDays ?? 0;
                                final actualDays = _calcWorkingDays(item);

                                return InkWell(
                                  onTap: () => setState(() => selectedOrder = item),
                                  child: Container(
                                    padding: const EdgeInsets.all(12),
                                    color:
                                        isSelected
                                            ? activeColor.withValues(alpha: 0.1)
                                            : Colors.transparent,
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                item.orderId,
                                                style: GoogleFonts.inter(
                                                  fontWeight: FontWeight.w700,
                                                  fontSize: 14,
                                                  color: Colors.black87,
                                                ),
                                              ),
                                            ),
                                            Container(
                                              padding: const EdgeInsets.symmetric(
                                                horizontal: 8,
                                                vertical: 3,
                                              ),
                                              decoration: BoxDecoration(
                                                color: Colors.orange.shade50,
                                                borderRadius: BorderRadius.circular(12),
                                                border: Border.all(color: Colors.orange.shade300),
                                              ),
                                              child: Text(
                                                "$actualDays / $minDays ngày",
                                                style: GoogleFonts.inter(
                                                  fontSize: 11.5,
                                                  fontWeight: FontWeight.w700,
                                                  color: Colors.orange.shade900,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          item.customer?.customerName ?? "",
                                          style: GoogleFonts.inter(
                                            fontSize: 13,
                                            color: Colors.blueGrey.shade800,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        const SizedBox(height: 4),
                                        Row(
                                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                          children: [
                                            Text(
                                              "Giao: ${item.dateRequestShipping != null ? dateFormatter.format(item.dateRequestShipping!) : '-'}",
                                              style: GoogleFonts.inter(
                                                fontSize: 12,
                                                fontWeight: FontWeight.w600,
                                                color: Colors.red.shade700,
                                              ),
                                            ),
                                            Text(
                                              "${item.flute ?? '-'} ${item.isBox ? '• Làm thùng' : '• Giấy tấm'}",
                                              style: GoogleFonts.inter(
                                                fontSize: 12,
                                                color: Colors.grey.shade700,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                  ),
                ],
              ),
            ),
          ),
          const VerticalDivider(width: 1),

          // Right detail panel
          Expanded(
            flex: 3,
            child:
                selectedOrder == null
                    ? Center(
                      child: Text(
                        "Chọn một đơn hàng để xem chi tiết",
                        style: GoogleFonts.inter(fontSize: 15, color: Colors.grey.shade600),
                      ),
                    )
                    : _buildDetailPanel(selectedOrder!),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _loadOrders,
        backgroundColor: themeController.buttonColor.value,
        child: const Icon(Icons.refresh, color: Colors.white),
      ),
    );
  }

  Widget _buildDetailPanel(OrderModel order) {
    final conf = order.latestDeliveryConfirmation;
    final minDays = conf?.minRequiredDays ?? 0;
    final actualDays = _calcWorkingDays(order);
    final box = order.box;

    final boxProcesses = <String>[
      if (box?.inMatTruoc != null && box!.inMatTruoc! > 0) "In mặt trước (${box.inMatTruoc} màu)",
      if (box?.inMatSau != null && box!.inMatSau! > 0) "In mặt sau (${box.inMatSau} màu)",
      if (box?.canMang == true) "Cán màng",
      if (box?.canLan == true) "Cấn lằn",
      if (box?.Xa == true) "Xả",
      if (box?.catKhe == true) "Cắt khe",
      if (box?.be == true) "Bế",
      if (box?.dan_1_Manh == true) "Dán 1 mảnh",
      if (box?.dan_2_Manh == true) "Dán 2 mảnh",
      if (box?.dongGhim1Manh == true) "Đóng ghim 1 mảnh",
      if (box?.dongGhim2Manh == true) "Đóng ghim 2 mảnh",
      if (box?.chongTham == true) "Chống thấm",
    ];

    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Alert Banner
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFFBEB),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFFF59E0B), width: 1.2),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.warning_amber_rounded, color: Color(0xFF92400E), size: 26),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "ĐƠN HÀNG GIAO GẤP — CHỜ KẾ HOẠCH XÁC NHẬN NGÀY GIAO",
                              style: GoogleFonts.inter(
                                fontWeight: FontWeight.bold,
                                fontSize: 14.5,
                                color: const Color(0xFF92400E),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              "Định mức tối thiểu: $minDays ngày làm việc (không tính CN)  |  "
                              "Thời gian còn lại từ lúc lên đơn: $actualDays ngày  |  "
                              "Yêu cầu giao: ${order.dateRequestShipping != null ? dateTimeFormatter.format(order.dateRequestShipping!) : '-'}",
                              style: GoogleFonts.inter(
                                fontSize: 13,
                                color: const Color(0xFF78350F),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Main Card
                Card(
                  color: Colors.white,
                  elevation: 1,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "Thông tin đơn hàng #${order.orderId}",
                          style: GoogleFonts.inter(fontWeight: FontWeight.bold, fontSize: 17),
                        ),
                        const Divider(height: 20),
                        _infoRow("Khách hàng", "${order.customer?.customerName ?? ''} (${order.customer?.companyName ?? ''})"),
                        _infoRow("Nhân viên Sale", order.user?.fullName ?? "-"),
                        _infoRow(
                          "Ngày lên đơn",
                          order.dayReceiveOrder != null
                              ? dateTimeFormatter.format(order.dayReceiveOrder!)
                              : "-",
                        ),
                        _infoRow(
                          "Ngày yêu cầu giao",
                          order.dateRequestShipping != null
                              ? dateTimeFormatter.format(order.dateRequestShipping!)
                              : "-",
                          highlight: true,
                        ),
                        _infoRow("Sản phẩm", "${order.product?.typeProduct ?? ''} - ${order.product?.productName ?? ''}"),
                        _infoRow("Sóng / Kết cấu", "${order.flute ?? '-'}  |  ${order.formatterStructureOrder}"),
                        _infoRow("Quy cách SX (Khổ x Dài)", "${order.paperSizeManufacture} x ${order.lengthPaperManufacture} cm (Số con: ${order.numberChild})"),
                        _infoRow("Số lượng SX", "${OrderModel.formatCurrency(order.quantityManufacture)} ${order.dvt}"),
                        _infoRow("Diện tích / Khối lượng", "${OrderModel.formatCurrency(order.acreage ?? 0)} m²  |  ${order.volume ?? 0} kg"),
                        _infoRow("Công đoạn 2 (Làm thùng)", order.isBox ? "Có làm thùng" : "Không (Giấy tấm)"),
                        if (order.isBox && boxProcesses.isNotEmpty)
                          _infoRow("Chi tiết công đoạn thùng", boxProcesses.join(", ")),
                        if (order.instructSpecial != null && order.instructSpecial!.trim().isNotEmpty)
                          _infoRow("Hướng dẫn đặc biệt", order.instructSpecial!),
                        if (order.note != null && order.note!.trim().isNotEmpty)
                          _infoRow("Ghi chú", order.note!),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),

        // Bottom Action Bar
        if (canHandle)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border(top: BorderSide(color: Colors.grey.shade300)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red.shade600,
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  ),
                  onPressed: isSubmitting ? null : _showRejectDialog,
                  icon: const Icon(Icons.close, color: Colors.white),
                  label: const Text(
                    "Từ Chối Ngày Giao",
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                  ),
                ),
                const SizedBox(width: 12),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green.shade700,
                    padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
                  ),
                  onPressed: isSubmitting ? null : _handleConfirm,
                  icon: const Icon(Icons.check_circle_outline, color: Colors.white),
                  label: const Text(
                    "Xác Nhận Ngày Giao",
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _infoRow(String label, String value, {bool highlight = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 190,
            child: Text(
              "$label:",
              style: GoogleFonts.inter(
                fontWeight: FontWeight.w600,
                fontSize: 13.5,
                color: Colors.grey.shade700,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: GoogleFonts.inter(
                fontWeight: highlight ? FontWeight.bold : FontWeight.w500,
                fontSize: 13.5,
                color: highlight ? Colors.red.shade700 : Colors.black87,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

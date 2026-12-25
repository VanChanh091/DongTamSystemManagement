import "package:dongtam/constant/notification_type.dart";
import "package:dongtam/constant/request_type.dart";
import "package:dongtam/data/controller/notification_controller.dart";
import "package:dongtam/data/controller/sidebar_controller.dart";
import "package:dongtam/data/controller/user_controller.dart";
import "package:dongtam/data/models/notification/notification_model.dart";
import "package:dongtam/data/models/order/order_model.dart";
import "package:flutter/material.dart";
import "package:get/get.dart";
import "package:intl/intl.dart";

const _kYellow = Color(0xFFFCDC29);
const _kCardBg = Color(0xFF282A36);
const _kGreenBtn = Color(0xFF78D761);

final _kDateFmt = DateFormat("dd/MM/yyyy");
final _kDateTimeFmt = DateFormat("dd/MM/yyyy HH:mm");

typedef _ActionSpec =
    ({
      String action,
      String type,
      Color btnColor,
      String? statusLabel,
      IconData? statusIcon,
      MaterialColor? statusColor,
    });

void showNotificationDialog(NotificationController controller) {
  Get.dialog(
    Builder(
      builder:
          (dialogContext) => AlertDialog(
            backgroundColor: Colors.white,
            title: Row(
              children: [
                const Icon(Icons.hub_outlined, color: _kYellow),
                const SizedBox(width: 10),
                const Text(
                  "Trung Tâm Quản Lý Thông Báo",
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const Spacer(),
                if (!(Get.isRegistered<UserController>() && Get.find<UserController>().isReadOnly))
                  Obx(() {
                    final confirmable = controller.notifications.where(_isQuickConfirmable).toList();
                    final isBusy = controller.isLoading.value || controller.isConfirmingAll.value;
                    final canConfirm = !isBusy && confirmable.isNotEmpty;

                    return IconButton(
                      icon:
                          controller.isConfirmingAll.value
                              ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.green),
                              )
                              : Icon(
                                Icons.done_all,
                                color: canConfirm ? Colors.green.shade700 : Colors.black26,
                                size: 20,
                              ),
                      onPressed:
                          canConfirm
                              ? () => controller.quickConfirmNotifications(
                                context: dialogContext,
                                targets: confirmable,
                              )
                              : null,
                      tooltip:
                          confirmable.isNotEmpty
                              ? "Xác nhận nhanh (${confirmable.length} thông báo)"
                              : "",
                    );
                  }),
                Obx(
                  () => IconButton(
                    icon:
                        controller.isLoading.value
                            ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.black54,
                              ),
                            )
                            : const Icon(Icons.refresh, color: Colors.black87, size: 20),
                    onPressed:
                        (controller.isLoading.value || controller.isConfirmingAll.value)
                            ? null
                            : controller.fetchOldNotifications,
                    tooltip: "Tải lại dữ liệu",
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close, color: Colors.black, size: 20),
                  onPressed: Get.back,
                  tooltip: "Đóng",
                ),
              ],
            ),
            content: SizedBox(
              width: 600,
              height: 750,
              child: Obx(() {
                if (controller.isLoading.value) {
                  return const Center(child: CircularProgressIndicator(color: _kYellow));
                }
                if (controller.notifications.isEmpty) {
                  return const Center(
                    child: Text(
                      "Không có thông báo hoặc tác vụ nào đang chờ",
                      style: TextStyle(color: Colors.black, fontSize: 15),
                    ),
                  );
                }
                return ListView.builder(
                  itemCount: controller.notifications.length,
                  itemBuilder:
                      (context, i) =>
                          _buildNotificationCard(context, controller.notifications[i], controller),
                );
              }),
            ),
          ),
    ),
  );
}

Widget _buildNotificationCard(BuildContext context, dynamic notif, dynamic controller) {
  final Map<String, dynamic> payload = notif.payload ?? const {};
  final bool isRead = notif.isRead == true;

  final createdDt = notif.createdAt != null ? DateTime.tryParse(notif.createdAt.toString()) : null;
  final deliveryDt = DateTime.tryParse(payload["newDeliveryDate"]?.toString() ?? "");
  final requestedShippingDt =
      DateTime.tryParse(payload["requestedShippingDate"]?.toString() ?? "")?.toLocal();
  final minRequiredDays = payload["minRequiredDays"];
  final customer = payload["customerName"] ?? payload["customerId"];
  final rejectReason = payload["rejectReason"]?.toString().trim() ?? "";

  return Container(
    margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 2),
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: _kCardBg,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(
        color: isRead ? Colors.white.withValues(alpha: 0.08) : _kYellow.withValues(alpha: 0.6),
        width: isRead ? 1 : 1.5,
      ),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.25),
          blurRadius: 8,
          offset: const Offset(0, 3),
        ),
      ],
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Header: Người gửi + Thời gian
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                const Text(
                  "Từ:",
                  style: TextStyle(
                    color: Colors.white54,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: Colors.cyanAccent.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: Colors.cyanAccent.withValues(alpha: 0.25)),
                  ),
                  child: Text(
                    "${notif.senderName}",
                    style: TextStyle(
                      color: Colors.cyan.shade300,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            if (createdDt != null)
              Row(
                children: [
                  Icon(
                    Icons.access_time_rounded,
                    size: 13,
                    color: Colors.white.withValues(alpha: 0.6),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    _kDateTimeFmt.format(createdDt),
                    style: TextStyle(color: Colors.white.withValues(alpha: 0.6), fontSize: 13),
                  ),
                ],
              ),
          ],
        ),
        const SizedBox(height: 12),

        // Tiêu đề
        Text.rich(
          TextSpan(
            children: [
              const TextSpan(
                text: "Tiêu đề: ",
                style: TextStyle(
                  color: Colors.white60,
                  fontWeight: FontWeight.w500,
                  fontSize: 12.5,
                ),
              ),
              TextSpan(
                text: "${notif.title}",
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                  height: 1.3,
                ),
              ),
            ],
          ),
        ),

        // Khối 1: Chi tiết đơn hàng / dời ngày giao
        _buildInfoBox(
          badges: [
            if (payload["orderId"] != null)
              (Icons.tag, "Mã Đơn: ${payload["orderId"]}", Colors.white70),
            if (deliveryDt != null)
              (
                Icons.calendar_month_outlined,
                "Ngày giao mới: ${_kDateFmt.format(deliveryDt)}",
                Colors.green.shade300,
              ),
            if (requestedShippingDt != null)
              (
                Icons.schedule_send_outlined,
                "Ngày giao yêu cầu: ${_kDateTimeFmt.format(requestedShippingDt)}",
                Colors.amberAccent.shade100,
              ),
            if (minRequiredDays != null)
              (
                Icons.timer_outlined,
                "Định mức tối thiểu: $minRequiredDays ngày",
                Colors.orange.shade200,
              ),
          ],
          note:
              payload["reason"] != null
                  ? ("Lý do: ", "${payload["reason"]}", Colors.white70, Colors.white70)
                  : null,
        ),

        // Khối 2: Chi tiết công nợ / đặt cọc
        _buildInfoBox(
          badges: [
            if (customer != null)
              (Icons.person_outline, "Khách: $customer", Colors.cyanAccent.shade100),
            if (payload["amountRequested"] != null)
              (
                Icons.monetization_on_outlined,
                "Số tiền: ${OrderModel.formatCurrency(payload["amountRequested"])} đ",
                Colors.amberAccent.shade100,
              ),
            if (payload["proposedDebtLimit"] != null)
              (
                Icons.account_balance_wallet_outlined,
                "Hạn mức mới: ${OrderModel.formatCurrency(payload["proposedDebtLimit"])} đ",
                Colors.amberAccent.shade100,
              ),
            if (payload["proposedPaymentTermDays"] != null)
              (
                Icons.timelapse,
                "Hạn TT: ${payload["proposedPaymentTermDays"]} ngày",
                Colors.lightGreenAccent.shade100,
              ),
          ],
          note:
              rejectReason.isNotEmpty
                  ? ("Lý do từ chối: ", rejectReason, Colors.red.shade300, Colors.red.shade200)
                  : null,
        ),

        if (!(Get.isRegistered<UserController>() && Get.find<UserController>().isReadOnly)) ...[
          const SizedBox(height: 14),
          buildNotificationActionButtons(
            context: context,
            payload: payload,
            notif: notif,
            controller: controller,
          ),
        ],
      ],
    ),
  );
}

Widget _buildInfoBox({
  required List<(IconData, String, Color)> badges,
  (String label, String text, Color labelColor, Color textColor)? note,
}) {
  if (badges.isEmpty && note == null) return const SizedBox.shrink();

  return Container(
    width: double.infinity,
    margin: const EdgeInsets.only(top: 12),
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: Colors.black.withValues(alpha: 0.25),
      borderRadius: BorderRadius.circular(8),
      border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (badges.isNotEmpty)
          Wrap(
            spacing: 16,
            runSpacing: 8,
            children:
                badges
                    .map((b) => _buildMiniBadge(icon: b.$1, text: b.$2, textColor: b.$3))
                    .toList(),
          ),
        if (badges.isNotEmpty && note != null)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Divider(color: Colors.white.withValues(alpha: 0.08), height: 1),
          ),
        if (note != null)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                note.$1,
                style: TextStyle(color: note.$3, fontSize: 12.5, fontWeight: FontWeight.w600),
              ),
              Expanded(
                child: Text(note.$2, style: TextStyle(color: note.$4, fontSize: 12.5, height: 1.3)),
              ),
            ],
          ),
      ],
    ),
  );
}

Widget buildNotificationActionButtons({
  required BuildContext context,
  required Map<String, dynamic> payload,
  required dynamic notif,
  required dynamic controller,
}) {
  void run(String action, String type) =>
      controller.executeAction(context: context, notif: notif, action: action, type: type);

  final rawType = notif.type ?? "";
  final notifType = NotificationType.fromString(rawType);
  final status = RequestStatus.fromString(payload['status']?.toString());

  if (notifType == NotificationType.orderDeliveryConfirmRequest) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        _actionBtn(
          "Xem & Xác nhận",
          const Color(0xFFE2C626),
          () {
            controller.markNotificationAsRead(notif);
            Get.back();
            Get.find<SidebarController>()
                .openWaitingForPlanning(filter: OrderModel.statusWaitingConfirm);
          },
          fg: Colors.black,
        ),
      ],
    );
  }

  // Duyệt kế hoạch (2 nút Từ chối / Chấp nhận)
  if (_resolveActionSpec(rawType, payload) == null && status == RequestStatus.pending) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        OutlinedButton(
          style: OutlinedButton.styleFrom(
            foregroundColor: Colors.redAccent,
            side: BorderSide(color: Colors.redAccent.withValues(alpha: 0.5)),
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 14),
            minimumSize: const Size(0, 36),
            visualDensity: VisualDensity.compact,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
          ),
          onPressed: () => run("rejected", "planning"),
          child: const Text(
            "Từ chối",
            style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
          ),
        ),
        const SizedBox(width: 8),
        _actionBtn(
          "Chấp nhận",
          const Color(0xFFE2C626),
          () => run("approved", "planning"),
          fg: Colors.black,
        ),
      ],
    );
  }

  final spec = _resolveActionSpec(rawType, payload);
  if (spec == null) return const SizedBox.shrink();

  final confirmBtn = _actionBtn("Xác nhận", spec.btnColor, () => run(spec.action, spec.type));

  if (spec.statusLabel == null) {
    return Row(mainAxisAlignment: MainAxisAlignment.end, children: [confirmBtn]);
  }

  return Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      Row(
        children: [
          Icon(spec.statusIcon, size: 16, color: spec.statusColor!.shade400),
          const SizedBox(width: 4),
          Text(
            spec.statusLabel!,
            style: TextStyle(
              color: spec.statusColor!.shade300,
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
      confirmBtn,
    ],
  );
}

_ActionSpec? _resolveActionSpec(String rawType, Map<String, dynamic> payload) {
  final notifType = NotificationType.fromString(rawType);
  final requestType = RequestType.fromString(rawType);
  final status = RequestStatus.fromString(payload['status']?.toString());
  final isResponse = payload['action']?.toString().toUpperCase() == 'RESPONSE';

  _ActionSpec statusSpec(
    String label,
    IconData icon,
    MaterialColor color,
    String type, [
    Color? btn,
  ]) => (
    action: "CONFIRM",
    type: type,
    btnColor: btn ?? Colors.green.shade600,
    statusLabel: label,
    statusIcon: icon,
    statusColor: color,
  );

  _ActionSpec confirmOnly(String action, String type) => (
    action: action,
    type: type,
    btnColor: _kGreenBtn,
    statusLabel: null,
    statusIcon: null,
    statusColor: null,
  );

  if (notifType.isDebtDeduction) {
    return switch (notifType) {
      NotificationType.orderDepositApproved => statusSpec(
        "Đã duyệt tiền cọc",
        Icons.check_circle_outline,
        Colors.green,
        "debt_deduction",
      ),
      NotificationType.debtDeductionApproved => statusSpec(
        "Đã duyệt cấn trừ",
        Icons.check_circle_outline,
        Colors.green,
        "debt_deduction",
      ),
      NotificationType.orderDepositCancelled => statusSpec(
        "Đã hủy phiếu",
        Icons.cancel_outlined,
        Colors.red,
        "debt_deduction",
      ),
      NotificationType.debtDeductionRejected || NotificationType.orderDepositRejected => statusSpec(
        "Bị từ chối",
        Icons.cancel_outlined,
        Colors.red,
        "debt_deduction",
      ),
      _ => confirmOnly("CONFIRM", "debt_deduction"),
    };
  }

  if (notifType.isCreditLimit) {
    return switch (notifType) {
      NotificationType.creditLimitApproved => statusSpec(
        "Đã duyệt công nợ",
        Icons.check_circle_outline,
        Colors.green,
        "credit_limit",
      ),
      NotificationType.creditLimitRejected => statusSpec(
        "Bị từ chối",
        Icons.cancel_outlined,
        Colors.red,
        "credit_limit",
      ),
      NotificationType.creditLimitEscalated when isResponse => statusSpec(
        "Chờ Admin duyệt",
        Icons.admin_panel_settings_outlined,
        Colors.amber,
        "credit_limit",
      ),
      _ => confirmOnly("CONFIRM", "credit_limit"),
    };
  }

  if (notifType == NotificationType.orderEscalateAdmin) {
    return statusSpec(
      "Chờ Admin duyệt vượt HM",
      Icons.admin_panel_settings_outlined,
      Colors.amber,
      "order",
    );
  }

  if (notifType == NotificationType.orderDeliveryConfirmApproved) {
    return statusSpec(
      "Đã xác nhận ngày giao",
      Icons.check_circle_outline,
      Colors.green,
      "order",
    );
  }
  if (notifType == NotificationType.orderDeliveryConfirmRejected) {
    return statusSpec(
      "Bị từ chối ngày giao",
      Icons.cancel_outlined,
      Colors.red,
      "order",
    );
  }

  if (isResponse) {
    if (status == RequestStatus.approved ||
        requestType == RequestType.orderConfirm ||
        requestType == RequestType.orderUpdate) {
      return statusSpec(
        "Đã chấp nhận",
        Icons.check_circle_outline,
        Colors.green,
        "order",
        Colors.green.shade500,
      );
    }
    if (status == RequestStatus.rejected || requestType == RequestType.orderReject) {
      return statusSpec("Bị từ chối", Icons.cancel_outlined, Colors.red, "order");
    }
  }

  if (rawType == "INSPECTION_REQUEST" || rawType == "INSPECTION_REMIND") {
    return confirmOnly("receive", "inspection");
  }

  return null;
}

bool _isQuickConfirmable(NotificationModel notif) =>
    _resolveActionSpec(notif.type, notif.payload) != null;

Widget _actionBtn(String label, Color bg, VoidCallback onPressed, {Color fg = Colors.white}) {
  return ElevatedButton(
    style: ElevatedButton.styleFrom(
      backgroundColor: bg,
      foregroundColor: fg,
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 14),
      minimumSize: const Size(0, 36),
      visualDensity: VisualDensity.compact,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
      elevation: 0,
    ),
    onPressed: onPressed,
    child: Text(label, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold)),
  );
}

Widget _buildMiniBadge({required IconData icon, required String text, required Color textColor}) {
  return Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: 12.5, color: textColor.withValues(alpha: 0.6)),
      const SizedBox(width: 4),
      Text(text, style: TextStyle(color: textColor, fontSize: 12.5, fontWeight: FontWeight.w500)),
    ],
  );
}

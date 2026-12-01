import "package:dongtam/constant/notification_type.dart";
import "package:dongtam/constant/request_type.dart";
import "package:dongtam/data/controller/notification_controller.dart";
import "package:flutter/material.dart";
import "package:get/get.dart";
import "package:intl/intl.dart";

void showNotificationDialog(NotificationController controller) {
  Get.dialog(
    AlertDialog(
      backgroundColor: Colors.white,

      //title
      title: Row(
        children: [
          const Icon(Icons.hub_outlined, color: Color.fromARGB(255, 252, 220, 41)),
          const SizedBox(width: 10),
          const Text(
            "Trung Tâm Quản Lý Thông Báo",
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const Spacer(),

          Obx(
            () => IconButton(
              icon:
                  controller.isLoading.value
                      ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.black54),
                      )
                      : const Icon(Icons.refresh, color: Colors.black87, size: 20),
              onPressed:
                  controller.isLoading.value ? null : () => controller.fetchOldNotifications(),
              tooltip: "Tải lại dữ liệu",
            ),
          ),

          IconButton(
            icon: const Icon(Icons.close, color: Colors.black, size: 20),
            onPressed: () => Get.back(),
          ),
        ],
      ),

      //content
      content: SizedBox(
        width: 600,
        height: 750,
        child: Obx(() {
          if (controller.isLoading.value) {
            return const Center(
              child: CircularProgressIndicator(color: Color.fromARGB(255, 252, 220, 41)),
            );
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
            itemBuilder: (context, index) {
              final notif = controller.notifications[index];
              final payload = notif.payload;

              final formatter = DateFormat("dd/MM/yyyy");
              final parsedDate = DateTime.tryParse(payload["newDeliveryDate"]?.toString() ?? "");

              // Format the created time
              final timeRaw = notif.createdAt;
              final createdDateTime =
                  timeRaw != null ? DateTime.tryParse(timeRaw.toString()) : null;
              final createdTimeStr =
                  createdDateTime != null
                      ? DateFormat("dd/MM/yyyy HH:mm").format(createdDateTime)
                      : "";

              return Container(
                margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 2),
                decoration: BoxDecoration(
                  color: const Color(0xFF282A36),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color:
                        notif.isRead
                            ? Colors.white.withValues(alpha: 0.08)
                            : const Color.fromARGB(255, 252, 220, 41).withValues(alpha: 0.6),
                    width: notif.isRead ? 1 : 1.5,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.25),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      //header
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          // sender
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
                                  border: Border.all(
                                    color: Colors.cyanAccent.withValues(alpha: 0.25),
                                  ),
                                ),
                                child: Text(
                                  notif.senderName,
                                  style: TextStyle(
                                    color: Colors.cyan.shade300,
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ),

                          // created time
                          if (createdTimeStr.isNotEmpty)
                            Row(
                              children: [
                                Icon(
                                  Icons.access_time_rounded,
                                  size: 13,
                                  color: Colors.white.withValues(alpha: 0.6),
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  createdTimeStr,
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.6),
                                    fontSize: 13,
                                    fontWeight: FontWeight.w400,
                                  ),
                                ),
                              ],
                            ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      //title
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Text.rich(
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
                                    text: notif.title,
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
                          ),
                        ],
                      ),

                      //content
                      if (payload["orderId"] != null ||
                          payload["newDeliveryDate"] != null ||
                          payload["reason"] != null) ...[
                        const SizedBox(height: 12),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.25),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Mã đơn & Ngày giao
                              if (payload["orderId"] != null || payload["newDeliveryDate"] != null)
                                Wrap(
                                  spacing: 16,
                                  runSpacing: 8,
                                  children: [
                                    if (payload["orderId"] != null)
                                      _buildMiniBadge(
                                        icon: Icons.tag,
                                        text: "Mã Đơn: ${payload["orderId"]}",
                                        textColor: Colors.white70,
                                      ),
                                    if (payload["newDeliveryDate"] != null && parsedDate != null)
                                      _buildMiniBadge(
                                        icon: Icons.calendar_month_outlined,
                                        text: "Ngày giao mới: ${formatter.format(parsedDate)}",
                                        textColor: Colors.green.shade300,
                                      ),
                                  ],
                                ),

                              // Lý do
                              if (payload["reason"] != null) ...[
                                if (payload["orderId"] != null ||
                                    payload["newDeliveryDate"] != null)
                                  Padding(
                                    padding: const EdgeInsets.symmetric(vertical: 8),
                                    child: Divider(
                                      color: Colors.white.withValues(alpha: 0.08),
                                      height: 1,
                                    ),
                                  ),
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      "Lý do: ",
                                      style: TextStyle(
                                        color: Colors.white70,
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    Expanded(
                                      child: Text(
                                        "${payload["reason"]}",
                                        style: const TextStyle(
                                          color: Colors.white70,
                                          fontSize: 12.5,
                                          height: 1.3,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],

                      //content hiển thị chi tiết cho cấn trừ nợ / công nợ KH
                      if (payload["customerName"] != null ||
                          payload["customerId"] != null ||
                          payload["amountRequested"] != null ||
                          payload["proposedDebtLimit"] != null ||
                          payload["proposedPaymentTermDays"] != null ||
                          payload["rejectReason"] != null) ...[
                        const SizedBox(height: 12),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.25),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Wrap(
                                spacing: 16,
                                runSpacing: 8,
                                children: [
                                  if (payload["customerName"] != null ||
                                      payload["customerId"] != null)
                                    _buildMiniBadge(
                                      icon: Icons.person_outline,
                                      text:
                                          "Khách: ${payload["customerName"] ?? payload["customerId"]}",
                                      textColor: Colors.cyanAccent.shade100,
                                    ),
                                  if (payload["amountRequested"] != null)
                                    _buildMiniBadge(
                                      icon: Icons.monetization_on_outlined,
                                      text:
                                          "Số tiền: ${NumberFormat("#,###", "vi_VN").format(payload["amountRequested"])} đ",
                                      textColor: Colors.amberAccent.shade100,
                                    ),
                                  if (payload["proposedDebtLimit"] != null)
                                    _buildMiniBadge(
                                      icon: Icons.account_balance_wallet_outlined,
                                      text:
                                          "Hạn mức mới: ${NumberFormat("#,###", "vi_VN").format(num.tryParse(payload["proposedDebtLimit"].toString()) ?? 0)} đ",
                                      textColor: Colors.amberAccent.shade100,
                                    ),
                                  if (payload["proposedPaymentTermDays"] != null)
                                    _buildMiniBadge(
                                      icon: Icons.timelapse,
                                      text: "Hạn TT: ${payload["proposedPaymentTermDays"]} ngày",
                                      textColor: Colors.lightGreenAccent.shade100,
                                    ),
                                ],
                              ),
                              if (payload["rejectReason"] != null &&
                                  payload["rejectReason"].toString().trim().isNotEmpty) ...[
                                Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 8),
                                  child: Divider(
                                    color: Colors.white.withValues(alpha: 0.08),
                                    height: 1,
                                  ),
                                ),
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      "Lý do từ chối: ",
                                      style: TextStyle(
                                        color: Colors.red.shade300,
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    Expanded(
                                      child: Text(
                                        "${payload["rejectReason"]}",
                                        style: TextStyle(
                                          color: Colors.red.shade200,
                                          fontSize: 12.5,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                      const SizedBox(height: 14),

                      //button
                      Builder(
                        builder:
                            (context) => buildNotificationActionButtons(
                              context: context,
                              payload: payload,
                              notif: notif,
                              controller: controller,
                            ),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        }),
      ),
    ),
  );
}

Widget buildNotificationActionButtons({
  required BuildContext context,
  required Map<String, dynamic> payload,
  required dynamic notif,
  required dynamic controller,
}) {
  //parse enum from payload
  final notifType = NotificationType.fromString(notif.type ?? "");
  final requestType = RequestType.fromString(notif.type ?? "");
  final status = RequestStatus.fromString(payload['status']?.toString());
  final bool isAction = payload['action']?.toString().toUpperCase() == 'RESPONSE';

  // 1. Xử lý thông báo Cấn trừ công nợ / Đặt cọc đơn hàng
  if (notifType.isDebtDeduction) {
    if (notifType == NotificationType.debtDeductionApproved ||
        notifType == NotificationType.orderDepositApproved) {
      return _buildStatusRow(
        label:
            notifType == NotificationType.orderDepositApproved
                ? "Đã duyệt tiền cọc"
                : "Đã duyệt cấn trừ",
        icon: Icons.check_circle_outline,
        color: Colors.green,
        btnColor: Colors.green.shade600,
        onPressed:
            () => controller.executeAction(
              context: context,
              notif: notif,
              action: "CONFIRM",
              type: "debt_deduction",
            ),
      );
    }

    if (notifType == NotificationType.debtDeductionRejected ||
        notifType == NotificationType.orderDepositRejected ||
        notifType == NotificationType.orderDepositCancelled) {
      return _buildStatusRow(
        label: notifType == NotificationType.orderDepositCancelled ? "Đã hủy phiếu" : "Bị từ chối",
        icon: Icons.cancel_outlined,
        color: Colors.red,
        btnColor: Colors.green.shade600,
        onPressed:
            () => controller.executeAction(
              context: context,
              notif: notif,
              action: "CONFIRM",
              type: "debt_deduction",
            ),
      );
    }

    // Thông báo yêu cầu mới hoặc gửi lại cho Manager/Kế toán
    return _buildConfirmButtonRow(
      onPressed:
          () => controller.executeAction(
            context: context,
            notif: notif,
            action: "CONFIRM",
            type: "debt_deduction",
          ),
    );
  }

  // 2. Xử lý thông báo Duyệt công nợ khách hàng
  if (notifType.isCreditLimit) {
    if (notifType == NotificationType.creditLimitApproved) {
      return _buildStatusRow(
        label: "Đã duyệt công nợ",
        icon: Icons.check_circle_outline,
        color: Colors.green,
        btnColor: Colors.green.shade600,
        onPressed:
            () => controller.executeAction(
              context: context,
              notif: notif,
              action: "CONFIRM",
              type: "credit_limit",
            ),
      );
    }

    if (notifType == NotificationType.creditLimitRejected) {
      return _buildStatusRow(
        label: "Bị từ chối",
        icon: Icons.cancel_outlined,
        color: Colors.red,
        btnColor: Colors.green.shade600,
        onPressed:
            () => controller.executeAction(
              context: context,
              notif: notif,
              action: "CONFIRM",
              type: "credit_limit",
            ),
      );
    }

    if (notifType == NotificationType.creditLimitEscalated && isAction) {
      return _buildStatusRow(
        label: "Chờ Admin duyệt",
        icon: Icons.admin_panel_settings_outlined,
        color: Colors.amber,
        btnColor: Colors.green.shade600,
        onPressed:
            () => controller.executeAction(
              context: context,
              notif: notif,
              action: "CONFIRM",
              type: "credit_limit",
            ),
      );
    }

    return _buildConfirmButtonRow(
      onPressed:
          () => controller.executeAction(
            context: context,
            notif: notif,
            action: "CONFIRM",
            type: "credit_limit",
          ),
    );
  }

  // 3. Thông báo trình Admin duyệt đơn vượt hạn mức
  if (notifType == NotificationType.orderEscalateAdmin) {
    return _buildStatusRow(
      label: "Chờ Admin duyệt vượt HM",
      icon: Icons.admin_panel_settings_outlined,
      color: Colors.amber,
      btnColor: Colors.green.shade600,
      onPressed:
          () => controller.executeAction(
            context: context,
            notif: notif,
            action: "CONFIRM",
            type: "order",
          ),
    );
  }

  // debugPrint("DEBUG: isAction: $isAction, type=$requestType, status=$status");

  if (isAction) {
    if (status == RequestStatus.approved ||
        requestType == RequestType.orderConfirm ||
        requestType == RequestType.orderUpdate) {
      return _buildStatusRow(
        label: "Đã chấp nhận",
        icon: Icons.check_circle_outline,
        color: Colors.green,
        btnColor: Colors.green.shade500,
        onPressed:
            () => controller.executeAction(
              context: context,
              notif: notif,
              action: "CONFIRM",
              type: "order",
            ),
      );
    }

    if (status == RequestStatus.rejected || requestType == RequestType.orderReject) {
      return _buildStatusRow(
        label: "Bị từ chối",
        icon: Icons.cancel_outlined,
        color: Colors.red,
        btnColor: Colors.green.shade600,
        onPressed:
            () => controller.executeAction(
              context: context,
              notif: notif,
              action: "CONFIRM",
              type: "order",
            ),
      );
    }
  }

  // Nếu là thông báo kiểm tra QC (Yêu cầu hoặc Nhắc nhở từ hệ thống): luôn có nút Xác nhận
  final bool isInspectionType =
      notif.type == "INSPECTION_REQUEST" || notif.type == "INSPECTION_REMIND";
  if (isInspectionType) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xff78D761),
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 14),
            minimumSize: const Size(0, 36),
            visualDensity: VisualDensity.compact,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
            elevation: 0,
          ),
          onPressed:
              () => controller.executeAction(
                context: context,
                notif: notif,
                action: "receive",
                type: "inspection",
              ),
          child: const Text(
            "Xác nhận",
            style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold),
          ),
        ),
      ],
    );
  }

  if (status == RequestStatus.pending) {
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
          onPressed:
              () => controller.executeAction(
                context: context,
                notif: notif,
                action: "rejected",
                type: "planning",
              ),
          child: const Text(
            "Từ chối",
            style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
          ),
        ),
        const SizedBox(width: 8),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color.fromARGB(255, 226, 198, 38),
            foregroundColor: Colors.black,
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 14),
            minimumSize: const Size(0, 36),
            visualDensity: VisualDensity.compact,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
            elevation: 0,
          ),
          onPressed:
              () => controller.executeAction(
                context: context,
                notif: notif,
                action: "approved",
                type: "planning",
              ),
          child: const Text(
            "Chấp nhận",
            style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold),
          ),
        ),
      ],
    );
  }

  return const SizedBox.shrink();
}

Widget _buildConfirmButtonRow({required VoidCallback onPressed}) {
  return Row(
    mainAxisAlignment: MainAxisAlignment.end,
    children: [
      ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xff78D761),
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 14),
          minimumSize: const Size(0, 36),
          visualDensity: VisualDensity.compact,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
          elevation: 0,
        ),
        onPressed: onPressed,
        child: const Text(
          "Xác nhận",
          style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold),
        ),
      ),
    ],
  );
}

Widget _buildStatusRow({
  required String label,
  required IconData icon,
  required MaterialColor color,
  required Color btnColor,
  required VoidCallback onPressed,
}) {
  return Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      Row(
        children: [
          Icon(icon, size: 16, color: color.shade600),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(color: color.shade700, fontSize: 12.5, fontWeight: FontWeight.w600),
          ),
        ],
      ),
      ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: btnColor,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 14),
          minimumSize: const Size(0, 36),
          visualDensity: VisualDensity.compact,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
          elevation: 0,
        ),
        onPressed: onPressed,
        child: const Text(
          "Xác nhận",
          style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold),
        ),
      ),
    ],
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

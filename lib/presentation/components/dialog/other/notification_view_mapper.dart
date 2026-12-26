import "package:dongtam/constant/notification_type.dart";
import "package:dongtam/constant/request_type.dart" show RequestStatus;
import "package:dongtam/data/models/notification/notification_model.dart";
import "package:dongtam/data/models/order/order_model.dart";
import "package:flutter/material.dart";
import "package:intl/intl.dart";

const kNotificationGreenBtn = Color(0xFF78D761);
const kNotificationYellow = Color(0xFFFCDC29);
const kNotificationCardBg = Color(0xFF282A36);
const kNotificationAmberBtn = Color(0xFFE2C626);

enum NotificationActionKind {
  confirm,
  approveReject,
  navigateToPlanning, // Điều hướng đến trang lên kế hoạch
  none,
}

class NotificationBadgeData {
  final IconData icon;
  final String text;
  final Color color;

  const NotificationBadgeData({required this.icon, required this.text, required this.color});
}

class NotificationNoteData {
  final String label;
  final String text;
  final Color labelColor;
  final Color textColor;

  const NotificationNoteData({
    required this.label,
    required this.text,
    required this.labelColor,
    required this.textColor,
  });
}

class NotificationInfoBoxData {
  final List<NotificationBadgeData> badges;
  final NotificationNoteData? note;

  const NotificationInfoBoxData({required this.badges, this.note});

  bool get hasContent => badges.isNotEmpty || note != null;
}

class NotificationStatusBadgeData {
  final String label;
  final IconData icon;
  final MaterialColor color;

  const NotificationStatusBadgeData({required this.label, required this.icon, required this.color});
}

class NotificationActionData {
  final NotificationActionKind kind;
  final String action;
  final String type;
  final Color? buttonColor;
  final NotificationStatusBadgeData? status;

  const NotificationActionData({
    required this.kind,
    this.action = "",
    this.type = "",
    this.buttonColor,
    this.status,
  });

  static const NotificationActionData none = NotificationActionData(
    kind: NotificationActionKind.none,
  );
}

class NotificationViewData {
  final String? createdAtText;
  final List<NotificationInfoBoxData> infoBoxes;
  final NotificationActionData action;
  final bool canQuickConfirm;

  const NotificationViewData({
    required this.createdAtText,
    required this.infoBoxes,
    required this.action,
    required this.canQuickConfirm,
  });
}

typedef _ActionResolver =
    NotificationActionData Function({required RequestStatus status, required bool isResponse});

class NotificationViewMapper {
  static final _dateFmt = DateFormat("dd/MM/yyyy");
  static final _dateTimeFmt = DateFormat("dd/MM/yyyy HH:mm");

  /// Tạo một hành động xác nhận với trạng thái cụ thể
  static const _approveRejectPlanning = NotificationActionData(
    kind: NotificationActionKind.approveReject,
    type: "planning",
    buttonColor: kNotificationAmberBtn,
  );

  static const _navigateToPlanning = NotificationActionData(
    kind: NotificationActionKind.navigateToPlanning,
    buttonColor: kNotificationAmberBtn,
  );

  static const _confirmInspection = NotificationActionData(
    kind: NotificationActionKind.confirm,
    action: "receive",
    type: "inspection",
    buttonColor: kNotificationGreenBtn,
  );

  static const _confirmDebtDeduction = NotificationActionData(
    kind: NotificationActionKind.confirm,
    action: "CONFIRM",
    type: "debt_deduction",
    buttonColor: kNotificationGreenBtn,
  );

  static const _confirmCreditLimit = NotificationActionData(
    kind: NotificationActionKind.confirm,
    action: "CONFIRM",
    type: "credit_limit",
    buttonColor: kNotificationGreenBtn,
  );

  /// Tạo một hành động xác nhận với trạng thái cụ thể
  static NotificationActionData _statusConfirm({
    required String label,
    required IconData icon,
    required MaterialColor color,
    required String type,
    Color? buttonColor,
  }) => NotificationActionData(
    kind: NotificationActionKind.confirm,
    action: "CONFIRM",
    type: type,
    buttonColor: buttonColor ?? Colors.green.shade600,
    status: NotificationStatusBadgeData(label: label, icon: icon, color: color),
  );

  static NotificationActionData _resolvePlanningOrResponse({
    required RequestStatus status,
    required bool isResponse,
  }) {
    if (!isResponse && status == RequestStatus.pending) {
      return _approveRejectPlanning;
    }
    return _resolveOrderResponse(status: status, isResponse: isResponse);
  }

  static NotificationActionData _resolveOrderResponse({
    required RequestStatus status,
    required bool isResponse,
  }) {
    if (!isResponse) return NotificationActionData.none;
    if (status == RequestStatus.approved) return _orderApprovedAction;
    if (status == RequestStatus.rejected) return _orderRejectedAction;
    return NotificationActionData.none;
  }

  /// Tạo một hành động xác nhận với trạng thái cụ thể
  static final _orderApprovedAction = _statusConfirm(
    label: "Đã chấp nhận",
    icon: Icons.check_circle_outline,
    color: Colors.green,
    type: "order",
    buttonColor: Colors.green.shade500,
  );

  static final _orderRejectedAction = _statusConfirm(
    label: "Bị từ chối",
    icon: Icons.cancel_outlined,
    color: Colors.red,
    type: "order",
  );

  static final _debtDeductionApprovedAction = _statusConfirm(
    label: "Đã duyệt cấn trừ",
    icon: Icons.check_circle_outline,
    color: Colors.green,
    type: "debt_deduction",
  );

  static final _debtDeductionRejectedAction = _statusConfirm(
    label: "Bị từ chối",
    icon: Icons.cancel_outlined,
    color: Colors.red,
    type: "debt_deduction",
  );

  static final _orderDepositApprovedAction = _statusConfirm(
    label: "Đã duyệt tiền cọc",
    icon: Icons.check_circle_outline,
    color: Colors.green,
    type: "debt_deduction",
  );

  static final _orderDepositCancelledAction = _statusConfirm(
    label: "Đã hủy phiếu",
    icon: Icons.cancel_outlined,
    color: Colors.red,
    type: "debt_deduction",
  );

  static final _creditLimitEscalatedResponseAction = _statusConfirm(
    label: "Chờ Admin duyệt",
    icon: Icons.admin_panel_settings_outlined,
    color: Colors.amber,
    type: "credit_limit",
  );

  static final _creditLimitApprovedAction = _statusConfirm(
    label: "Đã duyệt công nợ",
    icon: Icons.check_circle_outline,
    color: Colors.green,
    type: "credit_limit",
  );

  static final _creditLimitRejectedAction = _statusConfirm(
    label: "Bị từ chối",
    icon: Icons.cancel_outlined,
    color: Colors.red,
    type: "credit_limit",
  );

  static final _orderEscalateAdminAction = _statusConfirm(
    label: "Chờ Admin duyệt vượt HM",
    icon: Icons.admin_panel_settings_outlined,
    color: Colors.amber,
    type: "order",
  );

  static final _orderDeliveryConfirmApprovedAction = _statusConfirm(
    label: "Đã xác nhận ngày giao",
    icon: Icons.check_circle_outline,
    color: Colors.green,
    type: "order",
  );

  static final _orderDeliveryConfirmRejectedAction = _statusConfirm(
    label: "Bị từ chối ngày giao",
    icon: Icons.cancel_outlined,
    color: Colors.red,
    type: "order",
  );

  static _ActionResolver _always(NotificationActionData data) =>
      ({required status, required isResponse}) => data;

  /// Kiểm tra nhanh cho header `Obx` — KHÔNG parse `infoBoxes`, ngày tháng hay tiền tệ.
  static final Map<NotificationType, _ActionResolver> _actionResolvers = {
    NotificationType.orderChangeDate: _resolvePlanningOrResponse,
    NotificationType.orderCancel: _resolvePlanningOrResponse,
    NotificationType.orderConfirm:
        ({required status, required isResponse}) =>
            isResponse ? _orderApprovedAction : NotificationActionData.none,
    NotificationType.orderUpdate:
        ({required status, required isResponse}) =>
            isResponse ? _orderApprovedAction : NotificationActionData.none,
    NotificationType.orderReject: ({required status, required isResponse}) {
      if (!isResponse) return NotificationActionData.none;
      return status == RequestStatus.approved ? _orderApprovedAction : _orderRejectedAction;
    },
    NotificationType.inspectionRequest: _always(_confirmInspection),
    NotificationType.inspectionRemind: _always(_confirmInspection),
    NotificationType.debtDeductionRequest: _always(_confirmDebtDeduction),
    NotificationType.debtDeductionResubmitted: _always(_confirmDebtDeduction),
    NotificationType.debtDeductionApproved: _always(_debtDeductionApprovedAction),
    NotificationType.debtDeductionRejected: _always(_debtDeductionRejectedAction),
    NotificationType.orderDepositRequest: _always(_confirmDebtDeduction),
    NotificationType.orderDepositApproved: _always(_orderDepositApprovedAction),
    NotificationType.orderDepositRejected: _always(_debtDeductionRejectedAction),
    NotificationType.orderDepositCancelled: _always(_orderDepositCancelledAction),
    NotificationType.creditLimitRequest: _always(_confirmCreditLimit),
    NotificationType.creditLimitResubmitted: _always(_confirmCreditLimit),
    NotificationType.creditLimitEscalated:
        ({required status, required isResponse}) =>
            isResponse ? _creditLimitEscalatedResponseAction : _confirmCreditLimit,
    NotificationType.creditLimitApproved: _always(_creditLimitApprovedAction),
    NotificationType.creditLimitRejected: _always(_creditLimitRejectedAction),
    NotificationType.orderEscalateAdmin: _always(_orderEscalateAdminAction),
    NotificationType.orderDeliveryConfirmRequest: _always(_navigateToPlanning),
    NotificationType.orderDeliveryConfirmApproved: _always(_orderDeliveryConfirmApprovedAction),
    NotificationType.orderDeliveryConfirmRejected: _always(_orderDeliveryConfirmRejectedAction),
    NotificationType.unknown: _resolveOrderResponse,
  };

  /// Kiểm tra xem một thông báo có thể xác nhận nhanh không.
  static bool canQuickConfirm(NotificationModel notif) =>
      !notif.isRead && _resolveAction(notif).kind == NotificationActionKind.confirm;

  /// Map đầy đủ dữ liệu hiển thị cho `NotificationCard` (gọi 1 lần mỗi item).
  static NotificationViewData map(NotificationModel notif) {
    final action = _resolveAction(notif);
    return NotificationViewData(
      createdAtText: notif.createdAt != null ? _dateTimeFmt.format(notif.createdAt!) : null,
      infoBoxes: _extractInfoBoxes(notif.payload),
      action: action,
      canQuickConfirm: !notif.isRead && action.kind == NotificationActionKind.confirm,
    );
  }

  /// Giải quyết hành động cho một thông báo cụ thể.
  static NotificationActionData _resolveAction(NotificationModel notif) {
    final payload = notif.payload;
    final notifType = NotificationType.fromString(notif.type);
    final status = RequestStatus.fromString(payload["status"]?.toString());
    final isResponse = payload["action"]?.toString().toUpperCase() == "RESPONSE";

    final resolver = _actionResolvers[notifType] ?? _resolveOrderResponse;
    return resolver(status: status, isResponse: isResponse);
  }

  /// Trích xuất các hộp thông tin từ dữ liệu thông báo.
  static List<NotificationInfoBoxData> _extractInfoBoxes(Map<String, dynamic> payload) {
    final orderId = _formatText(payload["orderId"]);
    final newDeliveryRaw = _formatText(payload["newDeliveryDate"]);
    final deliveryDt = newDeliveryRaw != null ? DateTime.tryParse(newDeliveryRaw) : null;
    final requestedShippingRaw = _formatText(payload["requestedShippingDate"]);
    final requestedShippingDt =
        requestedShippingRaw != null ? DateTime.tryParse(requestedShippingRaw)?.toLocal() : null;
    final minRequiredDays = _formatText(payload["minRequiredDays"]);
    final reason = _formatText(payload["reason"]);

    final orderBox = NotificationInfoBoxData(
      badges: [
        if (orderId != null)
          NotificationBadgeData(icon: Icons.tag, text: "Mã Đơn: $orderId", color: Colors.white70),
        if (deliveryDt != null)
          NotificationBadgeData(
            icon: Icons.calendar_month_outlined,
            text: "Ngày giao mới: ${_dateFmt.format(deliveryDt)}",
            color: Colors.green.shade300,
          ),
        if (requestedShippingDt != null)
          NotificationBadgeData(
            icon: Icons.schedule_send_outlined,
            text: "Ngày giao yêu cầu: ${_dateTimeFmt.format(requestedShippingDt)}",
            color: Colors.amberAccent.shade100,
          ),
        if (minRequiredDays != null)
          NotificationBadgeData(
            icon: Icons.timer_outlined,
            text: "Định mức tối thiểu: $minRequiredDays ngày",
            color: Colors.orange.shade200,
          ),
      ],
      note:
          reason != null
              ? NotificationNoteData(
                label: "Lý do: ",
                text: reason,
                labelColor: Colors.white70,
                textColor: Colors.white70,
              )
              : null,
    );

    final customer = _formatText(payload["customerName"]) ?? _formatText(payload["customerId"]);
    final amountRequested = _parseNum(payload["amountRequested"]);
    final proposedDebtLimit = _parseNum(payload["proposedDebtLimit"]);
    final proposedPaymentTermDays = _formatText(payload["proposedPaymentTermDays"]);
    final rejectReason = _formatText(payload["rejectReason"]);

    final debtBox = NotificationInfoBoxData(
      badges: [
        if (customer != null)
          NotificationBadgeData(
            icon: Icons.person_outline,
            text: "Khách: $customer",
            color: Colors.cyanAccent.shade100,
          ),
        if (amountRequested != null)
          NotificationBadgeData(
            icon: Icons.monetization_on_outlined,
            text: "Số tiền: ${OrderModel.formatCurrency(amountRequested)} đ",
            color: Colors.amberAccent.shade100,
          ),
        if (proposedDebtLimit != null)
          NotificationBadgeData(
            icon: Icons.account_balance_wallet_outlined,
            text: "Hạn mức mới: ${OrderModel.formatCurrency(proposedDebtLimit)} đ",
            color: Colors.amberAccent.shade100,
          ),
        if (proposedPaymentTermDays != null)
          NotificationBadgeData(
            icon: Icons.timelapse,
            text: "Hạn TT: $proposedPaymentTermDays ngày",
            color: Colors.lightGreenAccent.shade100,
          ),
      ],
      note:
          rejectReason != null
              ? NotificationNoteData(
                label: "Lý do từ chối: ",
                text: rejectReason,
                labelColor: Colors.red.shade300,
                textColor: Colors.red.shade200,
              )
              : null,
    );

    return [if (orderBox.hasContent) orderBox, if (debtBox.hasContent) debtBox];
  }

  /// Helper methods
  static String? _formatText(dynamic value) {
    final text = value?.toString().trim() ?? "";
    return text.isEmpty ? null : text;
  }

  static num? _parseNum(dynamic value) {
    if (value == null) return null;
    if (value is num) return value;
    return num.tryParse(value.toString().trim());
  }
}

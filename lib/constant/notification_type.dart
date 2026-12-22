enum NotificationType {
  // 1. Đơn hàng (Order)
  orderChangeDate("ORDER_CHANGE_DATE"),
  orderCancel("ORDER_CANCEL"),
  orderReject("ORDER_REJECT"),
  orderConfirm("ORDER_CONFIRM"),
  orderUpdate("ORDER_UPDATE"),

  // 2. Kiểm tra chất lượng (Inspection)
  inspectionRequest("INSPECTION_REQUEST"),
  inspectionRemind("INSPECTION_REMIND"),

  // 3. Cấn trừ công nợ (Debt Deduction)
  debtDeductionRequest("DEBT_DEDUCTION_REQUEST"),
  debtDeductionResubmitted("DEBT_DEDUCTION_RESUBMITTED"),
  debtDeductionApproved("DEBT_DEDUCTION_APPROVED"),
  debtDeductionRejected("DEBT_DEDUCTION_REJECTED"),

  // 4. Đặt cọc đơn hàng (Order Deposit)
  orderDepositRequest("ORDER_DEPOSIT_REQUEST"),
  orderDepositApproved("ORDER_DEPOSIT_APPROVED"),
  orderDepositRejected("ORDER_DEPOSIT_REJECTED"),
  orderDepositCancelled("ORDER_DEPOSIT_CANCELLED"),

  // 5. Duyệt hạn mức / công nợ khách hàng (Customer Credit Request)
  creditLimitRequest("CREDIT_LIMIT_REQUEST"),
  creditLimitResubmitted("CREDIT_LIMIT_RESUBMITTED"),
  creditLimitEscalated("CREDIT_LIMIT_ESCALATED"),
  creditLimitApproved("CREDIT_LIMIT_APPROVED"),
  creditLimitRejected("CREDIT_LIMIT_REJECTED"),

  // 6. Trình Admin duyệt đơn vượt hạn mức
  orderEscalateAdmin("ORDER_ESCALATE_ADMIN"),

  // 7. Kế hoạch xác nhận ngày giao hàng gấp
  orderDeliveryConfirmRequest("ORDER_DELIVERY_CONFIRM_REQUEST"),
  orderDeliveryConfirmApproved("ORDER_DELIVERY_CONFIRM_APPROVED"),
  orderDeliveryConfirmRejected("ORDER_DELIVERY_CONFIRM_REJECTED"),

  // Mặc định
  unknown("UNKNOWN");

  final String value;
  const NotificationType(this.value);

  static NotificationType fromString(String? type) {
    if (type == null) return NotificationType.unknown;
    return NotificationType.values.firstWhere(
      (e) => e.value.toUpperCase() == type.toUpperCase(),
      orElse: () => NotificationType.unknown,
    );
  }

  /// Kiểm tra có phải loại thông báo cấn trừ công nợ / đặt cọc hay không
  bool get isDebtDeduction =>
      this == debtDeductionRequest ||
      this == debtDeductionResubmitted ||
      this == debtDeductionApproved ||
      this == debtDeductionRejected ||
      this == orderDepositRequest ||
      this == orderDepositApproved ||
      this == orderDepositRejected ||
      this == orderDepositCancelled;

  /// Kiểm tra thông báo duyệt công nợ khách hàng
  bool get isCreditLimit =>
      this == creditLimitRequest ||
      this == creditLimitResubmitted ||
      this == creditLimitEscalated ||
      this == creditLimitApproved ||
      this == creditLimitRejected;

  /// Kiểm tra thông báo xác nhận ngày giao hàng từ Kế hoạch
  bool get isPlanDeliveryConfirm =>
      this == orderDeliveryConfirmRequest ||
      this == orderDeliveryConfirmApproved ||
      this == orderDeliveryConfirmRejected;

  /// Kiểm tra thông báo duyệt
  bool get isApproved =>
      this == debtDeductionApproved ||
      this == orderDepositApproved ||
      this == creditLimitApproved ||
      this == orderDeliveryConfirmApproved ||
      this == orderConfirm;

  /// Kiểm tra thông báo từ chối
  bool get isRejected =>
      this == debtDeductionRejected ||
      this == orderDepositRejected ||
      this == creditLimitRejected ||
      this == orderDeliveryConfirmRejected ||
      this == orderReject;
}

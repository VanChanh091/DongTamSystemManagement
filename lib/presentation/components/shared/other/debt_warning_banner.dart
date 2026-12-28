import "package:dongtam/data/models/customer/customer_payment_model.dart";
import "package:dongtam/data/models/order/order_model.dart";
import "package:flutter/material.dart";
import "package:google_fonts/google_fonts.dart";

class _BannerItem {
  final bool when;
  final bool visible;
  final Color bgColor;
  final Color borderColor;
  final Color textColor;
  final IconData icon;
  final String title;
  final String desc;

  const _BannerItem({
    required this.when,
    this.visible = true,
    required this.bgColor,
    required this.borderColor,
    required this.textColor,
    required this.icon,
    required this.title,
    required this.desc,
  });
}

class DebtWarningBanner extends StatelessWidget {
  final CustomerPaymentModel? payment;
  final double? orderPrice;
  final double? groupTotalPriceVAT;
  final double? approvedDeposit;
  final double? usableDeposit;
  final double minDepositRate;
  final bool hasOverdueDebt;
  final int maxOverdueDays;
  final double totalOverdueAmount;
  final int maxAllowedOverdueDays;
  final double overdueToleranceAmount;
  final bool isForAdmin;
  final bool alwaysShow;
  final EdgeInsetsGeometry margin;

  const DebtWarningBanner({
    super.key,
    required this.payment,
    this.orderPrice,
    this.groupTotalPriceVAT,
    this.approvedDeposit,
    this.usableDeposit,
    this.minDepositRate = 0.3,
    this.hasOverdueDebt = false,
    this.maxOverdueDays = 0,
    this.totalOverdueAmount = 0,
    this.maxAllowedOverdueDays = 5,
    this.overdueToleranceAmount = 50000,
    this.isForAdmin = false,
    this.alwaysShow = false,
    this.margin = const EdgeInsets.only(bottom: 14),
  });

  String fmt(num value, {bool unit = true}) =>
      "${OrderModel.formatCurrency(value)}${unit ? ' đ' : ''}";

  @override
  Widget build(BuildContext context) {
    final isBlockedToSell = payment != null && !payment!.isAllowedToSell;
    final blockReason = (payment?.reason ?? "").trim();
    final isNewCustomer = payment == null || !payment!.hasCredit;
    final currentDeposit = approvedDeposit ?? 0;
    final effectiveGroupTotal = groupTotalPriceVAT ?? orderPrice ?? 0;
    final requiredDeposit = (effectiveGroupTotal * minDepositRate).roundToDouble();
    final depositPercent = (minDepositRate * 100).round();
    final isDepositEnough = currentDeposit > 0 && currentDeposit >= requiredDeposit;

    final debtCurrent = payment?.debtCurrent ?? 0;
    final pendingOutbound = payment?.pendingOutboundDebt ?? 0;
    final debtLimit = payment?.debtLimit ?? 0;
    final effectiveUsableDeposit = usableDeposit ?? currentDeposit;
    final hasOrderPrice = orderPrice != null;
    final safeOrderPrice = orderPrice ?? 0;
    final appliedDepositForCredit =
        !isNewCustomer && hasOrderPrice && isDepositEnough
            ? (effectiveUsableDeposit > safeOrderPrice ? safeOrderPrice : effectiveUsableDeposit)
            : 0.0;
    final netOrderPrice = (safeOrderPrice - appliedDepositForCredit).clamp(0.0, double.infinity);
    final isFullyDepositedForCredit =
        !isNewCustomer &&
        hasOrderPrice &&
        safeOrderPrice > 0 &&
        isDepositEnough &&
        effectiveUsableDeposit >= safeOrderPrice;

    final projectedDebt = debtCurrent + pendingOutbound + netOrderPrice;
    final isExistingDebtOverLimit =
        !isNewCustomer && debtLimit > 0 && (debtCurrent + pendingOutbound) > debtLimit;
    final isExceeded =
        !isNewCustomer && debtLimit > 0 && !isFullyDepositedForCredit && projectedDebt > debtLimit;
    final remainingLimit = debtLimit - projectedDebt;

    final pendingOutboundSuffix =
        pendingOutbound > 0 ? "  |  Đơn đã duyệt chưa xuất: ${fmt(pendingOutbound)}" : "";
    final orderInfo =
        !hasOrderPrice
            ? ""
            : appliedDepositForCredit > 0
            ? " + Đơn này (${fmt(safeOrderPrice)} - Cọc ${fmt(appliedDepositForCredit)} = ${fmt(netOrderPrice)})"
            : " + Đơn này (${fmt(safeOrderPrice)})";
    final depositTooLowNote =
        !isNewCustomer && currentDeposit > 0 && !isDepositEnough
            ? "  |  Cọc đã duyệt: ${fmt(currentDeposit)} (chưa đạt tối thiểu $depositPercent%: ${fmt(requiredDeposit)})"
            : "";

    final effectiveHasOverdue = hasOverdueDebt || maxOverdueDays > 0;
    final isLegacyOverdueFlagOnly =
        hasOverdueDebt && maxOverdueDays <= 0 && totalOverdueAmount <= 0;
    final isOverdueDaysExceeded = maxOverdueDays > maxAllowedOverdueDays;
    final isOverdueAmountExceeded = totalOverdueAmount > overdueToleranceAmount;
    final isBlockingOverdue =
        effectiveHasOverdue &&
        (isOverdueDaysExceeded || isOverdueAmountExceeded || isLegacyOverdueFlagOnly);
    final isToleratedOverdue = effectiveHasOverdue && !isBlockingOverdue;

    final overdueDaysLabel = maxOverdueDays > 0 ? " (Quá hạn: $maxOverdueDays ngày)" : "";
    final blockingOverdueTitle =
        isOverdueDaysExceeded // quá hạn > 5 ngày
            ? "TRỄ HẠN THANH TOÁN$overdueDaysLabel: Quá hạn > $maxAllowedOverdueDays ngày - Cần gửi Admin duyệt"
            : isOverdueAmountExceeded // tổng nợ quá hạn > 50k
            ? "TRỄ HẠN THANH TOÁN$overdueDaysLabel: Tổng nợ quá hạn > ${fmt(overdueToleranceAmount)} - Cần gửi Admin duyệt"
            : "TRỄ HẠN THANH TOÁN$overdueDaysLabel: Không thể duyệt đơn vì đang có PXK quá hạn thanh toán";

    final overdueDesc = [
      // Khách cũ có hạn mức công nợ
      if (debtLimit > 0) "Nợ hiện tại: ${fmt(debtCurrent, unit: false)} / ${fmt(debtLimit)}",

      // Khách cũ không giới hạn hạn mức công nợ
      if (debtLimit == 0 && debtCurrent > 0) "Nợ hiện tại: ${fmt(debtCurrent)}",

      // Khách mới chưa có công nợ
      if (isNewCustomer && orderPrice != null)
        "Cọc đơn này: ${fmt(currentDeposit, unit: false)} / ${fmt(requiredDeposit)} ($depositPercent%)",

      // Khách mới chưa có công nợ và chưa truyền orderPrice
      if (pendingOutbound > 0) "Đơn đã duyệt chưa xuất: ${fmt(pendingOutbound)}",

      // Khách cũ có hạn mức công nợ và dự kiến vượt hạn mức
      if (isExceeded) "Dự kiến vượt HM: ${fmt(projectedDebt - debtLimit)}",
    ].join("  |  ");

    final fullDepositDesc = [
      "Đơn này: ${fmt(safeOrderPrice)} (Đã cọc: ${fmt(effectiveUsableDeposit)})",
      "Nợ hiện tại: ${fmt(debtCurrent)}$pendingOutboundSuffix",
      if (debtLimit > 0) "Hạn mức: ${fmt(debtLimit)}",
      if (isExistingDebtOverLimit) "Đang vượt HM cũ — chỉ cho phép duyệt riêng đơn đã cọc 100% này",
    ].join("  |  ");

    final exceededDesc =
        "Nợ hiện tại: ${fmt(debtCurrent)}$pendingOutboundSuffix$orderInfo  |  "
        "Hạn mức: ${fmt(debtLimit)}$depositTooLowNote";

    final withinLimitOrderSuffix =
        appliedDepositForCredit > 0
            ? "  |  Đơn này: ${fmt(safeOrderPrice)} - Cọc ${fmt(appliedDepositForCredit)} = ${fmt(netOrderPrice)}"
            : "";

    final banners = <_BannerItem>[
      // Khách hàng bị khóa quyền bán hàng (ưu tiên cao nhất)
      _BannerItem(
        when: isBlockedToSell,
        bgColor: const Color(0xFFFEF2F2),
        borderColor: const Color(0xFFEF4444),
        textColor: const Color(0xFF991B1B),
        icon: Icons.block_rounded,
        title: "KHÔNG ĐƯỢC PHÉP BÁN: Khách hàng đang bị tạm ngưng giao dịch",
        desc:
            blockReason.isNotEmpty
                ? "Lý do: $blockReason  |  Vui lòng liên hệ Admin để được hỗ trợ."
                : "Khách hàng chưa được Admin cho phép bán hàng. Vui lòng liên hệ Admin để được hỗ trợ.",
      ),

      // Trễ hạn thanh toán mức chặn (> 5 ngày HOẶC tổng nợ quá hạn > 50k)
      _BannerItem(
        when: isBlockingOverdue,
        bgColor: const Color(0xFFFEF2F2),
        borderColor: const Color(0xFFF87171),
        textColor: const Color(0xFF991B1B),
        icon: Icons.event_busy_rounded,
        title: blockingOverdueTitle,
        desc: overdueDesc,
      ),

      // Khách cũ đã cọc đủ 100% đơn hàng này (được phép duyệt riêng đơn này kể cả khi vượt sẵn HM)
      _BannerItem(
        when: isFullyDepositedForCredit,
        bgColor: const Color(0xFFECFDF5),
        borderColor: const Color(0xFF34D399),
        textColor: const Color(0xFF065F46),
        icon: Icons.verified_outlined,
        title: "ĐÃ CỌC 100% ĐƠN HÀNG: Không phát sinh công nợ mới",
        desc: fullDepositDesc,
      ),

      // Khách cũ vượt hạn mức tiền nợ
      _BannerItem(
        when: isExceeded,
        bgColor: const Color(0xFFFEF2F2),
        borderColor: const Color(0xFFF87171),
        textColor: const Color(0xFF991B1B),
        icon: Icons.warning_amber_rounded,
        title: "VƯỢT HẠN MỨC CÔNG NỢ: Tổng nợ vượt hạn mức được cấp",
        desc: exceededDesc,
      ),

      // Khách mới + chưa đủ tiền cọc tối thiểu
      _BannerItem(
        when: isNewCustomer && orderPrice != null && !isDepositEnough,
        bgColor: const Color(0xFFFFFBEB),
        borderColor: const Color(0xFFF59E0B),
        textColor: const Color(0xFF92400E),
        icon: Icons.payments_outlined,
        title: "KHÁCH HÀNG MỚI: Cần duyệt tiền cọc trước khi duyệt đơn",
        desc:
            "Yêu cầu tối thiểu $depositPercent% (Tổng: ${OrderModel.formatCurrency(effectiveGroupTotal)} đ): "
            "${OrderModel.formatCurrency(requiredDeposit)} đ  |  "
            "Đã duyệt cọc: ${OrderModel.formatCurrency(currentDeposit)} đ",
      ),

      // Trễ hạn thanh toán mức cho phép QLKD duyệt (<= 5 ngày VÀ tổng nợ quá hạn <= 50k)
      _BannerItem(
        when: isToleratedOverdue,
        bgColor: const Color(0xFFFFFBEB),
        borderColor: const Color(0xFFF59E0B),
        textColor: const Color(0xFF92400E),
        icon: Icons.schedule_rounded,
        title:
            "CẢNH BÁO TRỄ HẠN$overdueDaysLabel: Quá hạn ≤ $maxAllowedOverdueDays ngày & sai số ≤ ${fmt(overdueToleranceAmount)}",
        desc: overdueDesc,
      ),

      // Khách mới + đã pass hết chặn & đủ cọc tối thiểu
      _BannerItem(
        when: isNewCustomer && orderPrice != null && isDepositEnough,
        bgColor: const Color(0xFFECFDF5),
        borderColor: const Color(0xFF34D399),
        textColor: const Color(0xFF065F46),
        icon: Icons.verified_outlined,
        title: "KHÁCH HÀNG MỚI: Đã đủ điều kiện cọc $depositPercent%",
        desc:
            "Yêu cầu tối thiểu $depositPercent% (Tổng: ${OrderModel.formatCurrency(effectiveGroupTotal)} đ): "
            "${OrderModel.formatCurrency(requiredDeposit)} đ  |  "
            "Đã duyệt cọc: ${OrderModel.formatCurrency(currentDeposit)} đ",
      ),

      // Khách mới khi chưa truyền orderPrice (vd: form tạo đơn)
      _BannerItem(
        when: isNewCustomer,
        visible: alwaysShow || isForAdmin,
        bgColor: const Color(0xFFF8FAFC),
        borderColor: const Color(0xFFCBD5E1),
        textColor: const Color(0xFF475569),
        icon: Icons.info_outline_rounded,
        title: "KHÁCH HÀNG MỚI: Chưa cấu hình công nợ",
        desc:
            "Khách hàng chưa có công nợ. Đơn hàng cần được xác nhận cọc >= $depositPercent% tổng đơn.",
      ),

      // Khách cũ không giới hạn hạn mức
      _BannerItem(
        when: debtLimit == 0,
        visible: alwaysShow || isForAdmin,
        bgColor: const Color(0xFFEFF6FF),
        borderColor: const Color(0xFF93C5FD),
        textColor: const Color(0xFF1E40AF),
        icon: Icons.info_outline_rounded,
        title: "THÔNG TIN CÔNG NỢ: Không giới hạn hạn mức công nợ",
        desc: "Nợ hiện tại: ${OrderModel.formatCurrency(debtCurrent)} đ$pendingOutboundSuffix",
      ),

      // Khách cũ trong hạn mức cho phép
      _BannerItem(
        when: true,
        visible: alwaysShow || isForAdmin,
        bgColor: const Color(0xFFEFF6FF),
        borderColor: const Color(0xFFBFDBFE),
        textColor: const Color(0xFF1E40AF),
        icon: Icons.info_outline_rounded,
        title: "THÔNG TIN CÔNG NỢ: Trong hạn mức cho phép",
        desc:
            "Nợ hiện tại: ${OrderModel.formatCurrency(debtCurrent)} đ$pendingOutboundSuffix$withinLimitOrderSuffix  |  "
            "Hạn mức: ${OrderModel.formatCurrency(debtLimit)} đ  |  "
            "Còn khả dụng: ${OrderModel.formatCurrency(remainingLimit)} đ",
      ),
    ];

    final matched = banners.firstWhere((item) => item.when);
    return AnimatedSize(
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
      alignment: Alignment.topCenter,
      clipBehavior: Clip.hardEdge,
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 240),
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeInCubic,
        layoutBuilder: (currentChild, previousChildren) {
          return Stack(
            alignment: Alignment.topCenter,
            children: [...previousChildren, if (currentChild != null) currentChild],
          );
        },
        transitionBuilder: (child, animation) {
          return FadeTransition(
            opacity: animation,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, -0.08),
                end: Offset.zero,
              ).animate(animation),
              child: child,
            ),
          );
        },
        child:
            matched.visible
                ? KeyedSubtree(
                  key: ValueKey("${matched.title}|${matched.desc}"),
                  child: _buildContainer(matched),
                )
                : const SizedBox(key: ValueKey("hidden"), width: double.infinity),
      ),
    );
  }

  Widget _buildContainer(_BannerItem item) {
    return Container(
      width: double.infinity,
      margin: margin,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: item.bgColor,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: item.borderColor, width: 1.2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(item.icon, color: item.textColor, size: 26),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.title,
                  style: GoogleFonts.inter(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                    color: item.textColor,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  item.desc,
                  style: GoogleFonts.inter(
                    fontSize: 13.5,
                    color: item.textColor.withValues(alpha: 0.9),
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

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
  final double? approvedDeposit;
  final bool hasOverdueDebt;
  final bool isForAdmin;
  final bool alwaysShow;
  final EdgeInsetsGeometry margin;

  const DebtWarningBanner({
    super.key,
    required this.payment,
    this.orderPrice,
    this.approvedDeposit,
    this.hasOverdueDebt = false,
    this.isForAdmin = false,
    this.alwaysShow = false,
    this.margin = const EdgeInsets.only(bottom: 14),
  });

  static const Map<String, String> _paymentTypeLabels = {
    "daily": "Theo ngày",
    "weekly": "Theo tuần",
    "monthly": "Theo tháng",
    "custom_days": "Tùy chỉnh",
  };

  @override
  Widget build(BuildContext context) {
    final isNewCustomer = payment == null || !payment!.hasCredit;
    final currentDeposit = approvedDeposit ?? 0;
    final remainingDeposit = ((orderPrice ?? 0) - currentDeposit).clamp(0, double.infinity);

    final debtCurrent = payment?.debtCurrent ?? 0;
    final debtLimit = payment?.debtLimit ?? 0;
    final projectedDebt = debtCurrent + (orderPrice ?? 0);
    final isExceeded = debtLimit > 0 && projectedDebt > debtLimit;
    final remainingLimit = debtLimit - projectedDebt;

    final typeLabel =
        _paymentTypeLabels[payment?.paymentType ?? ""] ?? (payment?.paymentType ?? "-");
    final termInfo = "Kiểu TT: $typeLabel  |  Hạn TT: ${payment?.paymentTermDays ?? 0} ngày";
    final limitSuffix =
        debtLimit > 0
            ? "  |  Nợ hiện tại: ${OrderModel.formatCurrency(debtCurrent)} / ${OrderModel.formatCurrency(debtLimit)} đ"
            : "";
    final orderInfo =
        orderPrice != null ? " + Đơn này (${OrderModel.formatCurrency(orderPrice!)})" : "";
    final adminNote = isForAdmin ? " Cần Admin duyệt hoặc OTP Telegram!" : "";

    final banners = <_BannerItem>[
      // Khách mới + đã có tiền cọc duyệt
      _BannerItem(
        when: isNewCustomer && orderPrice != null && currentDeposit > 0,
        bgColor: const Color(0xFFECFDF5),
        borderColor: const Color(0xFF34D399),
        textColor: const Color(0xFF065F46),
        icon: Icons.verified_outlined,
        title: "KHÁCH HÀNG MỚI: Đã có tiền cọc được duyệt",
        desc:
            "Đã duyệt cọc: ${OrderModel.formatCurrency(currentDeposit)} đ  |  "
            "Còn lại: ${OrderModel.formatCurrency(remainingDeposit)} đ",
      ),

      // Khách mới + chưa có tiền cọc duyệt
      _BannerItem(
        when: isNewCustomer && orderPrice != null,
        bgColor: const Color(0xFFFFFBEB),
        borderColor: const Color(0xFFF59E0B),
        textColor: const Color(0xFF92400E),
        icon: Icons.payments_outlined,
        title: "KHÁCH HÀNG MỚI: Chưa có tiền cọc được duyệt",
        desc: "Khách hàng chưa có công nợ và chưa có tiền cọc để duyệt cho đơn hàng này.",
      ),

      // Khách mới + không gắn đơn cụ thể
      _BannerItem(
        when: isNewCustomer,
        visible: alwaysShow || isForAdmin,
        bgColor: const Color(0xFFF8FAFC),
        borderColor: const Color(0xFFCBD5E1),
        textColor: const Color(0xFF475569),
        icon: Icons.info_outline_rounded,
        title: "KHÁCH HÀNG MỚI: Chưa cấu hình công nợ",
        desc: "Khách hàng chưa có công nợ. Đơn hàng cần được có tiền cọc trước khi duyệt.",
      ),

      // Có công nợ quá hạn (ưu tiên cao nhất với khách có công nợ)
      _BannerItem(
        when: hasOverdueDebt,
        bgColor: const Color(0xFFFEF2F2),
        borderColor: const Color(0xFFF87171),
        textColor: const Color(0xFF991B1B),
        icon: Icons.event_busy_rounded,
        title: "CẢNH BÁO: Khách hàng có công nợ quá hạn thanh toán",
        desc: "Có phiếu xuất kho quá hạn chưa tất toán. $termInfo$limitSuffix",
      ),

      // Vượt hạn mức công nợ
      _BannerItem(
        when: isExceeded,
        bgColor: const Color(0xFFFEF2F2),
        borderColor: const Color(0xFFF87171),
        textColor: const Color(0xFF991B1B),
        icon: Icons.warning_amber_rounded,
        title: "CẢNH BÁO: Vượt hạn mức công nợ",
        desc:
            "Nợ hiện tại: ${OrderModel.formatCurrency(debtCurrent)}$orderInfo đ  |  "
            "Hạn mức: ${OrderModel.formatCurrency(debtLimit)} đ  |  $termInfo.$adminNote",
      ),

      // Trong hạn mức cho phép
      _BannerItem(
        when: true,
        visible: alwaysShow || isForAdmin,
        bgColor: const Color(0xFFEFF6FF),
        borderColor: const Color(0xFFBFDBFE),
        textColor: const Color(0xFF1E40AF),
        icon: Icons.info_outline_rounded,
        title: "THÔNG TIN CÔNG NỢ: Trong hạn mức cho phép",
        desc:
            "Nợ hiện tại: ${OrderModel.formatCurrency(debtCurrent)} đ  |  "
            "Hạn mức: ${OrderModel.formatCurrency(debtLimit)} đ  |  "
            "Còn khả dụng: ${OrderModel.formatCurrency(remainingLimit)} đ  |  $termInfo",
      ),

      // Không giới hạn hạn mức
      _BannerItem(
        when: debtLimit == 0,
        visible: alwaysShow || isForAdmin,
        bgColor: const Color(0xFFEFF6FF),
        borderColor: const Color(0xFF93C5FD),
        textColor: const Color(0xFF1E40AF),
        icon: Icons.info_outline_rounded,
        title: "THÔNG TIN CÔNG NỢ: Không giới hạn hạn mức công nợ",
        desc: "Nợ hiện tại: ${OrderModel.formatCurrency(debtCurrent)} đ  |  $termInfo",
      ),
    ];

    final matched = banners.firstWhere((item) => item.when);
    if (!matched.visible) return const SizedBox.shrink();

    return _buildContainer(matched);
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

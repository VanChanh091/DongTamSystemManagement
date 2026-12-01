import "package:dongtam/data/models/customer/customer_payment_model.dart";
import "package:dongtam/data/models/order/order_model.dart";
import "package:flutter/material.dart";
import "package:google_fonts/google_fonts.dart";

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
    // Case 4c: Khách hàng mới chưa có cấu hình công nợ (payment == null hoặc hasCredit == false)
    if (payment == null || !payment!.hasCredit) {
      if (orderPrice != null) {
        final requiredDeposit = (orderPrice! * 0.3).roundToDouble();
        final currentDeposit = approvedDeposit ?? 0;
        final isEnough = currentDeposit > 0 && currentDeposit >= requiredDeposit;

        if (isEnough) {
          return _buildContainer(
            bgColor: const Color(0xFFECFDF5),
            borderColor: const Color(0xFF34D399),
            textColor: const Color(0xFF065F46),
            icon: Icons.verified_outlined,
            title: "KHÁCH HÀNG MỚI: Đã đủ điều kiện cọc 30%",
            desc:
                "Đã duyệt cọc: ${OrderModel.formatCurrency(currentDeposit)} đ  |  "
                "Yêu cầu tối thiểu 30%: ${OrderModel.formatCurrency(requiredDeposit)} đ",
          );
        }

        return _buildContainer(
          bgColor: const Color(0xFFFFFBEB),
          borderColor: const Color(0xFFF59E0B),
          textColor: const Color(0xFF92400E),
          icon: Icons.payments_outlined,
          title: "KHÁCH HÀNG MỚI: Cần Kế toán duyệt cọc tối thiểu 30%",
          desc:
              "Yêu cầu 30%: ${OrderModel.formatCurrency(requiredDeposit)} đ  |  "
              "Đã duyệt cọc: ${OrderModel.formatCurrency(currentDeposit)} đ",
        );
      }

      if (alwaysShow || isForAdmin) {
        return _buildContainer(
          bgColor: const Color(0xFFF8FAFC),
          borderColor: const Color(0xFFCBD5E1),
          textColor: const Color(0xFF475569),
          icon: Icons.info_outline_rounded,
          title: "KHÁCH HÀNG MỚI: Chưa cấu hình công nợ",
          desc: "Khách hàng chưa có công nợ. Đơn hàng cần được xác nhận tiền cọc (>= 30%) trước khi duyệt.",
        );
      }
      return const SizedBox.shrink();
    }

    final paymentTypeLabel = _paymentTypeLabels[payment!.paymentType ?? ""] ?? (payment!.paymentType ?? "-");
    final termInfo = "Kiểu TT: $paymentTypeLabel  |  Hạn TT: ${payment!.paymentTermDays} ngày";
    final debtCurrent = payment!.debtCurrent ?? 0;
    final debtLimit = payment!.debtLimit ?? 0;

    // Quá hạn thanh toán -> Cảnh báo đỏ ưu tiên cao nhất (Case 4a & 4b)
    if (hasOverdueDebt) {
      return _buildContainer(
        bgColor: const Color(0xFFFEF2F2),
        borderColor: const Color(0xFFF87171),
        textColor: const Color(0xFF991B1B),
        icon: Icons.event_busy_rounded,
        title: "CẢNH BÁO: Khách hàng có công nợ quá hạn thanh toán",
        desc:
            "Có phiếu xuất kho quá hạn chưa tất toán. $termInfo"
            "${debtLimit > 0 ? "  |  Nợ hiện tại: ${OrderModel.formatCurrency(debtCurrent)} / ${OrderModel.formatCurrency(debtLimit)} đ" : ""}",
      );
    }

    // Case 4a: Không giới hạn hạn mức nhưng có hạn thanh toán
    if (debtLimit == 0) {
      if (!alwaysShow && !isForAdmin) return const SizedBox.shrink();

      return _buildContainer(
        bgColor: const Color(0xFFEFF6FF),
        borderColor: const Color(0xFF93C5FD),
        textColor: const Color(0xFF1E40AF),
        icon: Icons.info_outline_rounded,
        title: "THÔNG TIN CÔNG NỢ: Không giới hạn hạn mức",
        desc: "Nợ hiện tại: ${OrderModel.formatCurrency(debtCurrent)} đ  |  $termInfo",
      );
    }

    // Case 4b: Có hạn mức cụ thể
    final projectedDebt = debtCurrent + (orderPrice ?? 0);
    final isExceeded = projectedDebt > debtLimit;

    if (!isExceeded && !alwaysShow && !isForAdmin) {
      return const SizedBox.shrink();
    }

    if (isExceeded) {
      final isShowText =
          isForAdmin ? " Cần Admin duyệt hoặc OTP Telegram!" : "";
      final orderInfo =
          orderPrice != null ? " + Đơn này (${OrderModel.formatCurrency(orderPrice!)})" : "";
      return _buildContainer(
        bgColor: const Color(0xFFFEF2F2),
        borderColor: const Color(0xFFF87171),
        textColor: const Color(0xFF991B1B),
        icon: Icons.warning_amber_rounded,
        title: "CẢNH BÁO: Vượt hạn mức công nợ",
        desc:
            "Nợ hiện tại: ${OrderModel.formatCurrency(debtCurrent)}$orderInfo đ  |  "
            "Hạn mức: ${OrderModel.formatCurrency(debtLimit)} đ  |  $termInfo.$isShowText",
      );
    } else {
      final remaining = debtLimit - projectedDebt;
      return _buildContainer(
        bgColor: const Color(0xFFEFF6FF),
        borderColor: const Color(0xFFBFDBFE),
        textColor: const Color(0xFF1E40AF),
        icon: Icons.info_outline_rounded,
        title: "THÔNG TIN CÔNG NỢ: Trong hạn mức cho phép",
        desc:
            "Nợ hiện tại: ${OrderModel.formatCurrency(debtCurrent)} đ  |  "
            "Hạn mức: ${OrderModel.formatCurrency(debtLimit)} đ  |  "
            "Còn khả dụng: ${OrderModel.formatCurrency(remaining)} đ  |  $termInfo",
      );
    }
  }

  Widget _buildContainer({
    required Color bgColor,
    required Color borderColor,
    required Color textColor,
    required IconData icon,
    required String title,
    required String desc,
  }) {
    return Container(
      width: double.infinity,
      margin: margin,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: borderColor, width: 1.2),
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
          Icon(icon, color: textColor, size: 26),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: GoogleFonts.inter(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                    color: textColor,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  desc,
                  style: GoogleFonts.inter(
                    fontSize: 13.5,
                    color: textColor.withValues(alpha: 0.9),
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

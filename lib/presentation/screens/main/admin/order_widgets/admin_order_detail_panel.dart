import "package:dongtam/data/models/order/box_model.dart";
import "package:dongtam/data/models/order/order_model.dart";
import "package:dongtam/presentation/components/shared/animation/animated_button.dart";
import "package:dongtam/presentation/components/shared/other/debt_warning_banner.dart";
import "package:flutter/material.dart";
import "package:flutter/services.dart";
import "package:google_fonts/google_fonts.dart";
import "package:intl/intl.dart";
import "package:material_symbols_icons/material_symbols_icons.dart";

/// Mô hình dữ liệu cho một ô thông số
class _SpecItem {
  final IconData icon;
  final String label;
  final String value;
  final Color? iconColor;
  final Color? valueColor;

  const _SpecItem({
    required this.icon,
    required this.label,
    required this.value,
    this.iconColor,
    this.valueColor,
  });
}

class AdminOrderDetailPanel extends StatelessWidget {
  final OrderModel? selectedOrder;
  final DateFormat formatter;
  final Color accentColor;
  final Color buttonColor;
  final bool isOverLimit;
  final int otpRemainingSeconds;
  final TextEditingController otpController;
  final ValueChanged<bool> onToggleOverLimit;
  final VoidCallback onApprove;
  final VoidCallback onEscalate;
  final VoidCallback onReissueOtp;
  final VoidCallback onSubmitOtp;
  final VoidCallback onReject;

  const AdminOrderDetailPanel({
    super.key,
    required this.selectedOrder,
    required this.formatter,
    required this.accentColor,
    required this.buttonColor,
    required this.isOverLimit,
    required this.otpRemainingSeconds,
    required this.otpController,
    required this.onToggleOverLimit,
    required this.onApprove,
    required this.onEscalate,
    required this.onReissueOtp,
    required this.onSubmitOtp,
    required this.onReject,
  });

  /// Chuẩn hóa chuỗi hiển thị
  String _safeText(String? value, {String fallback = "--"}) {
    final trimmed = (value ?? "").trim();
    return trimmed.isNotEmpty ? trimmed : fallback;
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 250),
      child:
          selectedOrder == null
              ? Center(
                key: const ValueKey("no-selection"),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: Colors.blueGrey.shade50,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.receipt_long_outlined,
                        size: 40,
                        color: Colors.blueGrey.shade400,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      "Chọn một đơn hàng để xem chi tiết",
                      style: GoogleFonts.inter(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                        color: Colors.blueGrey.shade600,
                      ),
                    ),
                  ],
                ),
              )
              : Column(
                key: ValueKey("detail-${selectedOrder!.orderId}"),
                children: [
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _buildOrderSection(selectedOrder!),
                          if (selectedOrder!.box != null) ...[
                            const SizedBox(height: 10),
                            _buildBoxSection(selectedOrder!, selectedOrder!.box!),
                          ],
                        ],
                      ),
                    ),
                  ),
                  _buildFooter(selectedOrder!),
                ],
              ),
    );
  }

  /// Dựng vùng footer cố định ở đáy gồm thẻ nhập OTP (nếu đã xin duyệt) và thanh nút thao tác.
  Widget _buildFooter(OrderModel order) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Colors.grey.shade200, width: 1)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [if (order.isEscalated) _buildInlineOtpBar(), _buildActionBar(order)],
      ),
    );
  }

  /// Format the countdown timer in "MM:SS" format
  String _formatCountdown(int seconds) {
    final safeSeconds = seconds < 0 ? 0 : seconds;
    final mins = (safeSeconds ~/ 60).toString().padLeft(2, "0");
    final secs = (safeSeconds % 60).toString().padLeft(2, "0");
    return "$mins:$secs";
  }

  /// Dựng thẻ nhập mã OTP inline (khi còn hạn) hoặc thông báo hết hạn ngay phía trên thanh thao tác.
  Widget _buildInlineOtpBar() {
    final hasActiveOtp = otpRemainingSeconds > 0;

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(20, 12, 20, 0),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: hasActiveOtp ? const Color(0xFFF5F7FF) : const Color(0xFFFFFBEB),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: hasActiveOtp ? Colors.indigo.shade100 : Colors.amber.shade200,
          width: 1,
        ),
      ),
      child:
          hasActiveOtp
              ? Wrap(
                spacing: 16,
                runSpacing: 10,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(7),
                        decoration: BoxDecoration(
                          color: Colors.indigo.shade100.withValues(alpha: 0.7),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Icon(Icons.lock_outline, size: 17, color: Colors.indigo.shade700),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        "Mã OTP Telegram",
                        style: GoogleFonts.inter(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: Colors.indigo.shade900,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: Colors.indigo.shade200),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.timer_outlined, size: 13, color: Colors.indigo.shade600),
                            const SizedBox(width: 4),
                            Text(
                              _formatCountdown(otpRemainingSeconds),
                              style: GoogleFonts.inter(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: Colors.indigo.shade700,
                                fontFeatures: const [FontFeature.tabularFigures()],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 175,
                        height: 42,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(10),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.indigo.withValues(alpha: 0.06),
                              blurRadius: 6,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: TextField(
                          controller: otpController,
                          keyboardType: TextInputType.number,
                          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                          maxLength: 6,
                          textAlignVertical: TextAlignVertical.center,
                          onSubmitted: (_) => onSubmitOtp(),
                          style: GoogleFonts.inter(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 2.5,
                            color: Colors.indigo.shade900,
                          ),
                          decoration: InputDecoration(
                            isDense: true,
                            hintText: "Nhập OTP...",
                            hintStyle: GoogleFonts.inter(
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                              letterSpacing: 0,
                              color: Colors.grey.shade400,
                            ),
                            counterText: "",
                            prefixIcon: Icon(
                              Icons.pin_outlined,
                              size: 18,
                              color: Colors.indigo.shade400,
                            ),
                            prefixIconConstraints: const BoxConstraints(
                              minWidth: 38,
                              minHeight: 42,
                            ),
                            contentPadding: const EdgeInsets.only(right: 12),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: BorderSide(color: Colors.indigo.shade200),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: BorderSide(color: Colors.indigo.shade200),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: BorderSide(color: Colors.indigo.shade600, width: 1.5),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      ElevatedButton.icon(
                        onPressed: onSubmitOtp,
                        icon: const Icon(Icons.verified_user_outlined, size: 17),
                        label: Text(
                          "Xác nhận OTP",
                          style: GoogleFonts.inter(fontSize: 13.5, fontWeight: FontWeight.w600),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.indigo.shade600,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          minimumSize: const Size(0, 42),
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                      ),
                    ],
                  ),
                ],
              )
              : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.warning_amber_rounded, size: 18, color: Colors.amber.shade800),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      "Mã OTP đã hết hạn. Vui lòng bấm nút Cấp lại OTP bên dưới để nhận mã mới qua Telegram.",
                      style: GoogleFonts.inter(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Colors.amber.shade900,
                      ),
                    ),
                  ),
                ],
              ),
    );
  }

  /// Build the action bar at the bottom of the order detail panel
  Widget _buildActionBar(OrderModel order) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      child: Center(
        child: Wrap(
          spacing: 10,
          runSpacing: 10,
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            RadioGroup<bool>(
              groupValue: isOverLimit ? true : null,
              onChanged: (val) => onToggleOverLimit(val == true),
              child: InkWell(
                onTap: () => onToggleOverLimit(!isOverLimit),
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Radio<bool>(
                        value: true,
                        toggleable: true,
                        activeColor: Colors.orange.shade700,
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        visualDensity: VisualDensity.compact,
                      ),
                      Text(
                        "Duyệt vượt HM",
                        style: GoogleFonts.inter(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: isOverLimit ? Colors.orange.shade800 : Colors.blueGrey.shade800,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            AnimatedButton(
              onPressed: onApprove,
              label: "Duyệt Đơn",
              icon: Icons.check_circle_outline,
              backgroundColor: buttonColor,
            ),

            if (!order.isEscalated)
              AnimatedButton(
                onPressed: onEscalate,
                label: "Xin Duyệt",
                icon: Icons.forward_to_inbox_outlined,
                backgroundColor: Colors.blue.shade700,
              )
            else if (otpRemainingSeconds > 0)
              AnimatedButton(
                onPressed: null,
                label: "Đã gửi Admin",
                icon: Icons.hourglass_top_rounded,
                backgroundColor: Colors.grey.shade500,
              )
            else
              AnimatedButton(
                onPressed: onReissueOtp,
                label: "Cấp Lại OTP",
                icon: Icons.refresh_rounded,
                backgroundColor: Colors.indigo.shade600,
              ),

            AnimatedButton(
              onPressed: onReject,
              label: "Từ chối",
              icon: Icons.cancel_outlined,
              backgroundColor: Colors.red.shade600,
            ),
          ],
        ),
      ),
    );
  }

  /// Build the main order information cards
  Widget _buildOrderSection(OrderModel order) {
    final dayReceive =
        order.dayReceiveOrder != null ? formatter.format(order.dayReceiveOrder!) : "--";
    final dayShip =
        order.dateRequestShipping != null ? formatter.format(order.dateRequestShipping!) : "--";
    final customerName = _safeText(order.customer?.customerName, fallback: "Không rõ");
    final companyName = _safeText(order.customer?.companyName);
    final typeProduct = _safeText(order.product?.typeProduct);
    final productName = _safeText(order.product?.productName);
    final staffName = _safeText(order.user?.fullName);

    final isSizeDiff = order.paperSizeCustomer != order.paperSizeManufacture;
    final isLengthDiff = order.lengthPaperCustomer != order.lengthPaperManufacture;

    final specItems = <_SpecItem>[
      _SpecItem(icon: Icons.category_outlined, label: "Loại sản phẩm", value: typeProduct),
      _SpecItem(
        icon: Icons.inventory_2_outlined,
        label: "Tên sản phẩm",
        value: productName,
        iconColor: Colors.redAccent,
        valueColor: Colors.redAccent,
      ),
      _SpecItem(
        icon: Icons.layers_outlined,
        label: "Kết cấu",
        value: "${order.formatterStructureOrder} - ${_safeText(order.flute)}",
        iconColor: Colors.redAccent,
        valueColor: Colors.redAccent,
      ),
      _SpecItem(
        icon: Symbols.package_2,
        label: "Quy cách thùng • Cấn lằn",
        value: "${_safeText(order.QC_box)} • ${_safeText(order.canLan)}",
      ),
      _SpecItem(
        icon: Icons.straighten_outlined,
        label: "Khổ (TT / SX)",
        value:
            "${OrderModel.formatCurrency(order.paperSizeCustomer)} / ${OrderModel.formatCurrency(order.paperSizeManufacture)} cm",
        iconColor: isSizeDiff ? Colors.orange.shade700 : null,
        valueColor: isSizeDiff ? Colors.orange.shade800 : null,
      ),
      _SpecItem(
        icon: Icons.swap_horiz_rounded,
        label: "Dài (TT / SX)",
        value:
            "${OrderModel.formatCurrency(order.lengthPaperCustomer)} / ${OrderModel.formatCurrency(order.lengthPaperManufacture)} cm",
        iconColor: isLengthDiff ? Colors.orange.shade700 : null,
        valueColor: isLengthDiff ? Colors.orange.shade800 : null,
      ),
      _SpecItem(
        icon: Icons.grid_view_rounded,
        label: "Số con • Diện tích",
        value:
            "${OrderModel.formatCurrency(order.numberChild)} Con • ${OrderModel.formatCurrency(order.acreage ?? 0)} m²",
      ),
      _SpecItem(
        icon: Icons.content_cut_rounded,
        label: "Dao xả",
        value: _safeText(order.daoXa),
        iconColor: Colors.redAccent,
        valueColor: Colors.redAccent,
      ),
      _SpecItem(
        icon: Icons.sticky_note_2_outlined,
        label: "HD đặc biệt",
        value: _safeText(order.instructSpecial, fallback: "Không có"),
      ),
      _SpecItem(
        icon: Icons.notes_rounded,
        label: "Ghi Chú",
        value: _safeText(order.note, fallback: "Không có"),
      ),
    ];

    final pricePart =
        !order.isBox
            ? "${OrderModel.formatCurrency(order.price)} VNĐ/${order.dvt == "M2" ? "m²" : order.dvt} • ĐG: "
            : "";

    final financeItems = <_SpecItem>[
      _SpecItem(
        icon: Icons.payments_outlined,
        label: !order.isBox ? "Giá • Đơn giá" : "Đơn giá",
        value:
            "$pricePart${OrderModel.formatCurrency(order.pricePaper ?? 0)} VNĐ/${order.dvt == "M2" ? "Tấm" : order.dvt}",
        iconColor: Colors.redAccent,
        valueColor: Colors.redAccent,
      ),
      _SpecItem(
        icon: Icons.scale_outlined,
        label: "ĐVT • VAT",
        value: "${order.dvt} • ${order.vat ?? 0}%",
        iconColor: Colors.redAccent,
        valueColor: Colors.redAccent,
      ),
      _SpecItem(
        icon: Icons.trending_up_rounded,
        label: "Chiết khấu • Lợi nhuận",
        value:
            "${OrderModel.formatCurrency(order.discount ?? 0)} đ • ${OrderModel.formatCurrency(order.profit)} đ",
        iconColor: Colors.green.shade700,
        valueColor: Colors.green.shade800,
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildDetailCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // debt warning banner
              DebtWarningBanner(
                payment: order.customer?.payment,
                orderPrice: order.totalPriceVAT,
                groupTotalPriceVAT: order.groupTotalPriceVAT,
                approvedDeposit: order.approvedDeposit,
                minDepositRate: order.minDepositRate ?? 0.3,
                hasOverdueDebt: order.hasOverdueDebt,
                isForAdmin: true,
                alwaysShow: true,
              ),

              // Order overview / KPI
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: accentColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(Icons.receipt_long_rounded, size: 22, color: accentColor),
                  ),
                  const SizedBox(width: 12),

                  // Order ID, badges, company name
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Order ID and badges
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              order.orderId,
                              style: GoogleFonts.inter(
                                fontSize: 19,
                                fontWeight: FontWeight.w800,
                                color: Colors.blueGrey.shade900,
                              ),
                            ),
                            if (order.isFSC)
                              _buildBadgeChip(
                                label: "FSC",
                                icon: Icons.eco_outlined,
                                bgColor: Colors.green.shade50,
                                textColor: Colors.green.shade700,
                              ),
                            if (order.chongTham)
                              _buildBadgeChip(
                                label: "Chống thấm",
                                icon: Icons.water_drop_outlined,
                                bgColor: Colors.teal.shade50,
                                textColor: Colors.teal.shade700,
                              ),
                          ],
                        ),
                        const SizedBox(height: 4),

                        // Company name
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Padding(
                              padding: EdgeInsets.only(top: 2),
                              child: Icon(
                                Icons.business_outlined,
                                size: 14,
                                color: Colors.redAccent,
                              ),
                            ),
                            const SizedBox(width: 5),
                            Expanded(
                              child: Text(
                                companyName,
                                style: GoogleFonts.inter(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.redAccent,
                                ),
                                softWrap: true,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),

                  // Staff name badge
                  _buildBadgeChip(
                    label: staffName,
                    icon: Icons.badge_outlined,
                    bgColor: Colors.blueGrey.shade50,
                    textColor: Colors.blueGrey.shade800,
                    borderColor: Colors.blueGrey.shade200,
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // KPI tiles
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: _buildKpiTile(
                        icon: Icons.person_outline,
                        accentColor: Colors.blueGrey.shade700,
                        label: "Tên khách hàng",
                        value: customerName,
                      ),
                    ),
                    const SizedBox(width: 8),

                    Expanded(
                      child: _buildKpiTile(
                        icon: Icons.calendar_today_outlined,
                        accentColor: Colors.indigo.shade600,
                        label: "Ngày nhận → giao",
                        value: "$dayReceive → $dayShip",
                      ),
                    ),
                    const SizedBox(width: 8),

                    Expanded(
                      child: _buildKpiTile(
                        icon: Icons.production_quantity_limits_outlined,
                        accentColor:
                            order.quantityCustomer != order.quantityManufacture
                                ? Colors.orange.shade700
                                : Colors.teal.shade700,
                        label: "Số lượng (KH → SX)",
                        value:
                            "${OrderModel.formatCurrency(order.quantityCustomer)} → ${OrderModel.formatCurrency(order.quantityManufacture)}",
                      ),
                    ),
                    const SizedBox(width: 8),

                    Expanded(
                      child: _buildKpiTile(
                        icon: Icons.account_balance_wallet_outlined,
                        accentColor: Colors.blue.shade700,
                        label: "Tổng tiền (Trước → Sau VAT)",
                        value:
                            "${OrderModel.formatCurrency(order.totalPrice ?? 0)} → ${OrderModel.formatCurrency(order.totalPriceVAT ?? 0)} đ",
                        tinted: true,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),

        // Thông số sản xuất
        _buildDetailCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildSectionHeader(
                icon: Icons.straighten_rounded,
                iconColor: Colors.blue.shade700,
                title: "Thông tin sản xuất",
              ),
              _buildSpecGrid(specItems, columns: 2),
            ],
          ),
        ),
        const SizedBox(height: 10),

        // Thông tin tài chính
        _buildDetailCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildSectionHeader(
                icon: Icons.payments_outlined,
                iconColor: Colors.green.shade700,
                title: "Thông tin tài chính",
              ),
              _buildSpecGrid(financeItems, columns: 2),
            ],
          ),
        ),

        // Ảnh đơn hàng
        if (order.orderImage != null && order.orderImage?.imageUrl.isNotEmpty == true) ...[
          const SizedBox(height: 10),
          _buildDetailCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildSectionHeader(
                  icon: Icons.image_outlined,
                  iconColor: Colors.blueGrey.shade700,
                  title: "Ảnh đơn hàng",
                ),
                Container(
                  width: double.infinity,
                  constraints: const BoxConstraints(maxHeight: 400),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.grey.shade200),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.network(
                      order.orderImage?.imageUrl ?? "",
                      fit: BoxFit.contain,
                      errorBuilder: (context, error, stackTrace) {
                        return SizedBox(
                          height: 180,
                          child: Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.broken_image_outlined,
                                  color: Colors.red.shade400,
                                  size: 32,
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  "Lỗi tải ảnh đơn hàng",
                                  style: TextStyle(color: Colors.red.shade600),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  /// Build the box information card, (including spec info & image)
  Widget _buildBoxSection(OrderModel order, BoxModel box) {
    final productImage = order.product?.productImage ?? "";

    final boxItems = <_SpecItem>[
      _SpecItem(
        icon: Icons.print_outlined,
        label: "In (Trước / Sau)",
        value: "${box.inMatTruoc ?? 0} / ${box.inMatSau ?? 0}",
      ),
      _SpecItem(
        icon: Icons.inventory_outlined,
        label: "Đóng gói • Mã khuôn",
        value: "${_safeText(box.dongGoi)} • ${_safeText(box.maKhuon)}",
      ),
      _SpecItem(
        icon: Icons.sticky_note_2_outlined,
        label: "HD đặc biệt",
        value: _safeText(order.instructSpecial, fallback: "Không có"),
      ),
    ];

    final boolFields = [
      {"label": "Cán màng", "value": box.canMang == true},
      {"label": "Xả", "value": box.Xa == true},
      {"label": "Cắt khe", "value": box.catKhe == true},
      {"label": "Bế", "value": box.be == true},
      {"label": "Dán 1 mảnh", "value": box.dan_1_Manh == true},
      {"label": "Dán 2 mảnh", "value": box.dan_2_Manh == true},
      {"label": "Chống thấm", "value": box.chongTham == true},
      {"label": "Đóng ghim 1 mảnh", "value": box.dongGhim1Manh == true},
      {"label": "Đóng ghim 2 mảnh", "value": box.dongGhim2Manh == true},
    ];

    return _buildDetailCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionHeader(
            icon: Symbols.package_2,
            iconColor: Colors.orange.shade700,
            title: "Thông tin làm thùng",
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // LEFT SIDE - INFO
              Expanded(
                flex: 2,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildSpecGrid(boxItems, columns: 2),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Icon(Icons.tune_rounded, size: 16, color: Colors.blueGrey.shade700),
                        const SizedBox(width: 6),
                        Text(
                          "Các yêu cầu tùy chỉnh",
                          style: GoogleFonts.inter(
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                            color: Colors.blueGrey.shade800,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children:
                          boolFields.map((field) {
                            final enabled = field["value"] as bool;
                            final label = field["label"] as String;
                            return Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                              decoration: BoxDecoration(
                                color: enabled ? Colors.green.shade50 : Colors.grey.shade100,
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: enabled ? Colors.green.shade200 : Colors.grey.shade300,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    enabled
                                        ? Icons.check_circle_rounded
                                        : Icons.remove_circle_outline,
                                    size: 15,
                                    color: enabled ? Colors.green.shade700 : Colors.grey.shade500,
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    label,
                                    style: GoogleFonts.inter(
                                      fontSize: 13,
                                      fontWeight: enabled ? FontWeight.w600 : FontWeight.w500,
                                      color: enabled ? Colors.green.shade900 : Colors.grey.shade600,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }).toList(),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 16),

              // RIGHT SIDE - IMAGE
              Expanded(
                flex: 1,
                child: Container(
                  height: 240,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.grey.shade200),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child:
                        productImage.isNotEmpty
                            ? Image.network(
                              productImage,
                              fit: BoxFit.contain,
                              errorBuilder: (context, error, stackTrace) {
                                return Center(
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.broken_image_outlined,
                                        size: 30,
                                        color: Colors.grey.shade400,
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        "Lỗi ảnh",
                                        style: GoogleFonts.inter(
                                          fontSize: 14,
                                          color: Colors.grey.shade600,
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              },
                            )
                            : Center(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.inventory_2_outlined,
                                    size: 32,
                                    color: Colors.grey.shade400,
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    "Không có hình",
                                    style: GoogleFonts.inter(
                                      fontSize: 14,
                                      color: Colors.grey.shade600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Build a card container with padding, border, and shadow for displaying detailed information.
  Widget _buildDetailCard({required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.shade200, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: child,
    );
  }

  /// Build the header for each section of information, including an icon and a badge.
  Widget _buildSectionHeader({
    required IconData icon,
    required Color iconColor,
    required String title,
    Widget? trailing,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(5),
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, size: 16, color: iconColor),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              title,
              style: GoogleFonts.inter(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: Colors.blueGrey.shade900,
              ),
            ),
          ),
          if (trailing != null) trailing,
        ],
      ),
    );
  }

  /// Build a circular badge chip to display status or additional information (FSC, Water-resistant, Staff).
  Widget _buildBadgeChip({
    required String label,
    IconData? icon,
    required Color bgColor,
    required Color textColor,
    Color? borderColor,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: borderColor ?? textColor.withValues(alpha: 0.25)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[Icon(icon, size: 14, color: textColor), const SizedBox(width: 4)],
          Text(
            label,
            style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w600, color: textColor),
          ),
        ],
      ),
    );
  }

  /// Build the KPI tile to display 4 key metrics at the top of the order.
  Widget _buildKpiTile({
    required IconData icon,
    required Color accentColor,
    required String label,
    required String value,
    String? subValue,
    bool tinted = false,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: tinted ? accentColor.withValues(alpha: 0.08) : const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: tinted ? accentColor.withValues(alpha: 0.25) : Colors.grey.shade200,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 14, color: accentColor),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w500,
                    color: Colors.blueGrey.shade600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 3),
          Text(
            value,
            softWrap: true,
            style: GoogleFonts.inter(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: tinted ? accentColor : Colors.blueGrey.shade900,
            ),
          ),
          if (subValue != null && subValue.isNotEmpty) ...[
            const SizedBox(height: 1),
            Text(
              subValue,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.inter(fontSize: 11.5, color: Colors.blueGrey.shade500),
            ),
          ],
        ],
      ),
    );
  }

  /// Build a compact specification tile
  Widget _buildSpecTile(_SpecItem item) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Icon(item.icon, size: 15, color: item.iconColor ?? Colors.blueGrey.shade500),
          ),
          const SizedBox(width: 7),
          Expanded(
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: "${item.label}: ",
                    style: GoogleFonts.inter(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: Colors.blueGrey.shade600,
                    ),
                  ),
                  TextSpan(
                    text: item.value,
                    style: GoogleFonts.inter(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: item.valueColor ?? Colors.blueGrey.shade900,
                    ),
                  ),
                ],
              ),
              softWrap: true,
            ),
          ),
        ],
      ),
    );
  }

  /// Build a grid layout for displaying specification items in rows and columns.
  Widget _buildSpecGrid(List<_SpecItem> items, {int columns = 2}) {
    final rows = <Widget>[];
    for (int i = 0; i < items.length; i += columns) {
      final rowChildren = <Widget>[];
      for (int c = 0; c < columns; c++) {
        final idx = i + c;
        if (c > 0) rowChildren.add(const SizedBox(width: 8));
        rowChildren.add(
          Expanded(
            child: idx < items.length ? _buildSpecTile(items[idx]) : const SizedBox.shrink(),
          ),
        );
      }
      rows.add(
        Padding(
          padding: EdgeInsets.only(bottom: i + columns < items.length ? 7 : 0),
          child: IntrinsicHeight(
            child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: rowChildren),
          ),
        ),
      );
    }
    return Column(children: rows);
  }
}

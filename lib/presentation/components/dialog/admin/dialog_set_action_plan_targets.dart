import "package:dongtam/data/controller/theme_controller.dart";
import "package:dongtam/data/models/admin/action_plan_model.dart";
import "package:dongtam/data/models/order/order_model.dart";
import "package:dongtam/presentation/components/shared/other/dialog_shared.dart";
import "package:dongtam/presentation/components/shared/other/resizable_dialog.dart";
import "package:dongtam/service/admin/admin_service.dart";
import "package:dongtam/utils/handleError/show_snack_bar.dart";
import "package:dongtam/utils/helper/reponsive/reponsive_dialog.dart";
import "package:flutter/material.dart";
import "package:flutter/services.dart";
import "package:get/get.dart";
import "package:google_fonts/google_fonts.dart";

class _CurrencyInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    final rawDigits = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (rawDigits.isEmpty) {
      return const TextEditingValue(text: '');
    }

    final number = int.tryParse(rawDigits);
    if (number == null) return oldValue;

    final formatted = OrderModel.formatCurrency(number);

    // Giữ đúng vị trí con trỏ theo số lượng chữ số đứng trước con trỏ
    final digitsBeforeCursor =
        newValue.text
            .substring(0, newValue.selection.end.clamp(0, newValue.text.length))
            .replaceAll(RegExp(r'[^0-9]'), '')
            .length;

    int cursorIndex = 0;
    int seenDigits = 0;
    while (cursorIndex < formatted.length && seenDigits < digitsBeforeCursor) {
      if (formatted[cursorIndex] != ',') {
        seenDigits++;
      }
      cursorIndex++;
    }

    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: cursorIndex),
    );
  }
}

class _TargetGroup {
  final String apiKey;
  final String title;
  final IconData icon;
  final Color iconColor;
  final bool isCurrency;
  final List<TextEditingController> controllers;

  _TargetGroup({
    required this.apiKey,
    required this.title,
    required this.icon,
    required this.iconColor,
    required MetricSeries? series,
    required String fallback,
    this.isCurrency = false,
  }) : controllers = List.generate(12, (i) {
         final val = series?.monthAt(i);
         final text =
             (val != null && val > 0)
                 ? (isCurrency
                     ? OrderModel.formatCurrency(val)
                     : (val % 1 == 0 ? val.toInt().toString() : val.toString()))
                 : fallback;
         return TextEditingController(text: text);
       });

  void copyMonth1ToAll() {
    final m1 = controllers[0].text;
    for (int i = 1; i < 12; i++) {
      controllers[i].text = m1;
    }
  }

  double valueAt(int monthIndex) =>
      double.tryParse(controllers[monthIndex].text.replaceAll(',', '').trim()) ?? 0;

  double get yearlyTotal => List.generate(12, valueAt).fold(0.0, (a, b) => a + b);

  double get yearlyAverage => yearlyTotal / 12;

  void dispose() {
    for (final c in controllers) {
      c.dispose();
    }
  }
}

class DialogSetActionPlanTargets extends StatefulWidget {
  final int year;
  final ActionPlanModel? existingModel;
  final VoidCallback onSaved;

  const DialogSetActionPlanTargets({
    super.key,
    required this.year,
    required this.existingModel,
    required this.onSaved,
  });

  @override
  State<DialogSetActionPlanTargets> createState() => _DialogSetActionPlanTargetsState();
}

class _DialogSetActionPlanTargetsState extends State<DialogSetActionPlanTargets> {
  final themeController = Get.find<ThemeController>();
  final _adminService = AdminService();
  late final List<_TargetGroup> _groups;
  bool isSaving = false;

  @override
  void initState() {
    super.initState();
    final m = widget.existingModel;

    _groups = [
      _TargetGroup(
        apiKey: "targetRevenue",
        title: "1. Bán Hàng: Mục tiêu Doanh thu (VNĐ)",
        icon: Icons.monetization_on_outlined,
        iconColor: Colors.green.shade700,
        series: m?.sales["targetRevenue"],
        fallback: "",
        isCurrency: true,
      ),
      _TargetGroup(
        apiKey: "targetDebtOnTimeRate",
        title: "2. Thu Nợ: Mục tiêu Tỷ lệ quá hạn (≤ %)",
        icon: Icons.account_balance_wallet_outlined,
        iconColor: Colors.orange.shade800,
        series: m?.debt["targetRate"],
        fallback: "5",
      ),
      _TargetGroup(
        apiKey: "targetOrderOnTimeRate",
        title: "3. Kế Hoạch: Mục tiêu Tỷ lệ đúng hạn (%)",
        icon: Icons.assignment_turned_in_outlined,
        iconColor: Colors.blue.shade700,
        series: m?.planning["targetRate"],
        fallback: "98",
      ),
      _TargetGroup(
        apiKey: "targetProductionCompletionRate",
        title: "4. Sản Xuất: Mục tiêu Tỷ lệ hoàn thành (%)",
        icon: Icons.precision_manufacturing_outlined,
        iconColor: Colors.purple.shade700,
        series: m?.prod["targetRate"],
        fallback: "90",
      ),
    ];
  }

  @override
  void dispose() {
    for (final group in _groups) {
      group.dispose();
    }
    super.dispose();
  }

  void _applyMonth1ToAll([_TargetGroup? singleGroup]) {
    if (singleGroup != null) {
      singleGroup.copyMonth1ToAll();
      showSnackBarSuccess(context, "Áp dụng mục tiêu tháng 1 cho cả năm thành công");
      return;
    }
    for (final group in _groups) {
      group.copyMonth1ToAll();
    }
    showSnackBarSuccess(context, "Đã sao chép mục tiêu Tháng 1 sang cả năm");
  }

  Future<void> _save() async {
    for (final group in _groups.where((g) => !g.isCurrency)) {
      for (int i = 0; i < 12; i++) {
        if (group.valueAt(i) > 100) {
          showSnackBarError(context, "${group.title} (T${i + 1}) không được vượt quá 100%");
          return;
        }
      }
    }

    setState(() => isSaving = true);
    final targets = List.generate(12, (i) {
      final byKey = {for (final group in _groups) group.apiKey: group.valueAt(i)};
      return ActionPlanTargetPayload(
        month: i + 1,
        targetRevenue: byKey["targetRevenue"] ?? 0,
        targetDebtOnTimeRate: byKey["targetDebtOnTimeRate"] ?? 0,
        targetOrderOnTimeRate: byKey["targetOrderOnTimeRate"] ?? 0,
        targetProductionCompletionRate: byKey["targetProductionCompletionRate"] ?? 0,
      );
    });

    try {
      final success = await runWithLoadingDialog<bool>(
        context: context,
        message: "Đang lưu mục tiêu...",
        task: () => _adminService.saveYearlyTargets(year: widget.year, targets: targets),
      );
      if (!mounted) return;

      if (success) {
        widget.onSaved();
      } else {
        setState(() => isSaving = false);
        showSnackBarError(context, "Lỗi khi lưu mục tiêu");
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => isSaving = false);
      showSnackBarError(context, "Lỗi kết nối khi lưu mục tiêu");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final themeColor = themeController.currentColor.value;

      return ResizableDialog(
        initialWidth: ResponsiveSize.getWidth(context, ResponsiveType.large),
        minWidth: 1100,
        maxWidth: 1500,
        minHeight: 600,
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: themeColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(Icons.tune, color: themeColor, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Thiết Lập Mục Tiêu Kế Hoạch Năm ${widget.year}",
                    style: GoogleFonts.inter(
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                      color: Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    "Nhập chỉ tiêu cho từng tháng",
                    style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
                  ),
                ],
              ),
            ),
            OutlinedButton.icon(
              icon: const Icon(Icons.copy_all, size: 16),
              label: const Text("Áp dụng T1 cho cả năm"),
              style: OutlinedButton.styleFrom(
                foregroundColor: themeColor,
                side: BorderSide(color: themeColor.withValues(alpha: 0.5)),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              ),
              onPressed: isSaving ? null : () => _applyMonth1ToAll(),
            ),
          ],
        ),

        actions: buildDialogActions(
          context: context,
          confirmText: "Lưu Mục Tiêu",
          isLoading: isSaving,
          onConfirm: isSaving ? null : _save,
          fontSize: 15.5,
        ),

        child: SingleChildScrollView(
          padding: const EdgeInsets.only(right: 4),
          child: Column(
            children: [
              for (int i = 0; i < _groups.length; i++) ...[
                if (i > 0) const SizedBox(height: 12),
                _buildTargetSection(_groups[i]),
              ],
            ],
          ),
        ),
      );
    });
  }

  Widget _buildTargetSection(_TargetGroup group) {
    final formatters = <TextInputFormatter>[
      if (group.isCurrency)
        _CurrencyInputFormatter()
      else
        FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
    ];

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header từng nhóm + Tổng/TB năm live + nút Copy T1 riêng
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            decoration: BoxDecoration(
              color: group.iconColor.withValues(alpha: 0.08),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(9)),
              border: Border(bottom: BorderSide(color: Colors.grey.shade200)),
            ),
            child: Row(
              children: [
                Icon(group.icon, size: 17, color: group.iconColor),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    group.title,
                    style: GoogleFonts.inter(
                      fontWeight: FontWeight.bold,
                      fontSize: 13.5,
                      color: Colors.black87,
                    ),
                  ),
                ),
                AnimatedBuilder(
                  animation: Listenable.merge(group.controllers),
                  builder: (_, _) {
                    final summaryText =
                        group.isCurrency
                            ? "Tổng năm: ${OrderModel.formatCurrency(group.yearlyTotal)} đ"
                            : "TB năm: ${group.yearlyAverage.toStringAsFixed(1)}%";
                    return Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: group.iconColor.withValues(alpha: 0.3)),
                      ),
                      child: Text(
                        summaryText,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: group.iconColor,
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(width: 8),
                InkWell(
                  onTap: isSaving ? null : () => _applyMonth1ToAll(group),
                  borderRadius: BorderRadius.circular(6),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    child: Row(
                      children: [
                        Icon(Icons.content_copy, size: 13, color: group.iconColor),
                        const SizedBox(width: 4),
                        Text(
                          "Copy T1",
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: group.iconColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Thân nhập liệu: Tiền chia 2 hàng x 6 tháng; % chia 1 hàng x 12 tháng
          Padding(
            padding: const EdgeInsets.all(10),
            child:
                group.isCurrency
                    ? Column(
                      children: [
                        _buildMonthRow(group, start: 0, count: 6, formatters: formatters),
                        const SizedBox(height: 8),
                        _buildMonthRow(group, start: 6, count: 6, formatters: formatters),
                      ],
                    )
                    : _buildMonthRow(group, start: 0, count: 12, formatters: formatters),
          ),
        ],
      ),
    );
  }

  Widget _buildMonthRow(
    _TargetGroup group, {
    required int start,
    required int count,
    required List<TextInputFormatter> formatters,
  }) {
    return Row(
      children: [
        for (int offset = 0; offset < count; offset++) ...[
          if (offset > 0) const SizedBox(width: 8),
          Expanded(
            child: _buildMonthInput(
              group: group,
              monthIndex: start + offset,
              formatters: formatters,
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildMonthInput({
    required _TargetGroup group,
    required int monthIndex,
    required List<TextInputFormatter> formatters,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          "T${monthIndex + 1}",
          textAlign: TextAlign.center,
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Colors.grey.shade700),
        ),
        const SizedBox(height: 4),
        TextField(
          controller: group.controllers[monthIndex],
          inputFormatters: formatters,
          keyboardType: TextInputType.numberWithOptions(decimal: !group.isCurrency),
          textAlign: group.isCurrency ? TextAlign.right : TextAlign.center,
          style: const TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w500,
            fontFeatures: [FontFeature.tabularFigures()],
          ),
          decoration: InputDecoration(
            isDense: true,
            fillColor: Colors.grey.shade50,
            filled: true,
            suffixText: group.isCurrency ? "đ" : "%",
            suffixStyle: TextStyle(fontSize: 11, color: Colors.grey.shade500),
            contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(6),
              borderSide: BorderSide(color: Colors.grey.shade300),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(6),
              borderSide: BorderSide(color: group.iconColor, width: 1.5),
            ),
          ),
        ),
      ],
    );
  }
}

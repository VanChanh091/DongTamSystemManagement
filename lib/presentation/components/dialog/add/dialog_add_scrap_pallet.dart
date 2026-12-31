import "package:dongtam/data/controller/badges_controller.dart";
import "package:dongtam/data/controller/theme_controller.dart";
import "package:dongtam/data/models/scrap/scrap_pallet_model.dart";
import "package:dongtam/presentation/components/shared/other/dialog_shared.dart";
import "package:dongtam/service/scrap_report_service.dart";
import "package:dongtam/utils/handleError/api_exception.dart";
import "package:dongtam/utils/handleError/show_snack_bar.dart";
import "package:dongtam/utils/logger/app_logger.dart";
import "package:dongtam/utils/validation/validation_helper.dart";
import "package:flutter/material.dart";
import "package:flutter/services.dart";
import "package:get/get.dart";
import "package:intl/intl.dart";

class DialogAddScrapPallet extends StatefulWidget {
  final ScrapPalletReportModel? palletReport;
  final VoidCallback onSubmit;

  const DialogAddScrapPallet({super.key, this.palletReport, required this.onSubmit});

  @override
  State<DialogAddScrapPallet> createState() => _DialogAddScrapPalletState();
}

class _DialogAddScrapPalletState extends State<DialogAddScrapPallet> {
  final _formKey = GlobalKey<FormState>();
  final _qtyPalletController = TextEditingController();
  final _noteController = TextEditingController();
  final _dateFmt = DateFormat("dd/MM/yyyy");

  late DateTime _dayCompleted;

  bool get _isEdit => widget.palletReport != null;

  @override
  void initState() {
    super.initState();
    if (_isEdit) {
      final item = widget.palletReport!;
      _dayCompleted = item.dayCompletedDate ?? DateTime.now();
      final qty = item.qtyPalletScrap;
      _qtyPalletController.text =
          qty == qty.truncateToDouble() ? qty.toInt().toString() : qty.toString();
      _noteController.text = item.note ?? "";
    } else {
      _dayCompleted = DateTime.now();
    }
  }

  @override
  void dispose() {
    _qtyPalletController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Color get _accentColor =>
      Get.isRegistered<ThemeController>()
          ? Get.find<ThemeController>().buttonColor.value
          : const Color(0xFF2563EB);

  Color get _accentForeground => ThemeController.contrastForeground(_accentColor);

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _dayCompleted,
      firstDate: DateTime(2025),
      lastDate: DateTime(2100),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: Color(0xFF2563EB),
              onPrimary: Colors.white,
              onSurface: Color(0xFF1F2937),
            ),
            dialogTheme: const DialogThemeData(backgroundColor: Colors.white),
          ),
          child: child!,
        );
      },
    );

    if (picked != null && mounted) {
      setState(() => _dayCompleted = picked);
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final qty = double.parse(_qtyPalletController.text.trim());
    final note = _noteController.text.trim();

    try {
      final success = await runWithLoadingDialog<bool>(
        context: context,
        message: _isEdit ? "Đang cập nhật..." : "Đang tạo phiếu...",
        minDuration: const Duration(milliseconds: 400),
        task: () async {
          if (_isEdit) {
            return ScrapReportService().updateScrapPalletReport(
              palletScrapId: widget.palletReport!.palletScrapId,
              dayCompleted: _dayCompleted,
              qtyPalletScrap: qty,
              note: note,
            );
          }
          return ScrapReportService().createScrapPalletReport(
            dayCompleted: _dayCompleted,
            qtyPalletScrap: qty,
            note: note,
          );
        },
      );

      if (success && mounted) {
        if (Get.isRegistered<BadgesController>()) {
          final badges = Get.find<BadgesController>();
          badges.fetchScrapReportWaitingCheck();
          if (_isEdit) {
            badges.fetchScrapReportRejected();
          }
        }
        showSnackBarSuccess(
          context,
          _isEdit
              ? "Cập nhật phiếu phế liệu pallet thành công"
              : "Tạo phiếu phế liệu pallet thành công",
        );
        widget.onSubmit();
        Navigator.of(context).pop();
      }
    } on ApiException catch (e) {
      if (mounted) {
        showSnackBarError(context, e.message ?? "Có lỗi xảy ra, vui lòng thử lại");
      }
    } catch (e, s) {
      AppLogger.e("Lỗi lưu phiếu phế liệu pallet", error: e, stackTrace: s);
      if (mounted) {
        showSnackBarError(context, "Lỗi: Không thể lưu dữ liệu");
      }
    }
  }

  InputDecoration _fieldDecoration({
    required String hintText,
    Widget? prefixIcon,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      hintText: hintText,
      hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 14),
      prefixIcon: prefixIcon,
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: Colors.white,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: Colors.grey.shade300),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: Colors.grey.shade300),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: Color(0xFF2563EB), width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: Color(0xFFDC2626)),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: Color(0xFFDC2626), width: 1.5),
      ),
    );
  }

  Widget _buildLabel(String text, {bool required = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: RichText(
        text: TextSpan(
          text: text,
          style: const TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
            color: Color(0xFF374151),
          ),
          children:
              required
                  ? const [
                    TextSpan(
                      text: " *",
                      style: TextStyle(color: Color(0xFFDC2626), fontWeight: FontWeight.bold),
                    ),
                  ]
                  : const [],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      elevation: 10,
      insetPadding: const EdgeInsets.all(20),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // ==================== HEADER ====================
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 18, 12, 14),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(9),
                      decoration: BoxDecoration(
                        color: const Color(0xFF2563EB).withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.inventory_2_outlined,
                        color: Color(0xFF2563EB),
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _isEdit
                                ? "Cập Nhật Phiếu Phế Liệu Pallet"
                                : "Thêm Phiếu Phế Liệu Pallet",
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF111827),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            "Ghi nhận tổng khối lượng phế liệu pallet trong ngày",
                            style: TextStyle(fontSize: 12.5, color: Colors.grey.shade600),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: Icon(Icons.close, size: 20, color: Colors.grey.shade600),
                      tooltip: "Đóng",
                    ),
                  ],
                ),
              ),
              Divider(height: 1, color: Colors.grey.shade200),

              // ==================== BODY ====================
              Padding(
                padding: const EdgeInsets.all(20),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Ngày sản xuất (nền trắng sạch, bấm vào mở chọn ngày)
                      _buildLabel("Ngày sản xuất", required: true),
                      Material(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(10),
                        child: InkWell(
                          onTap: _pickDate,
                          borderRadius: BorderRadius.circular(10),
                          child: Container(
                            height: 46,
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: Colors.grey.shade300),
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.calendar_month_outlined,
                                  size: 20,
                                  color: Color(0xFF2563EB),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    _dateFmt.format(_dayCompleted),
                                    style: const TextStyle(
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.w600,
                                      color: Color(0xFF1F2937),
                                    ),
                                  ),
                                ),
                                Icon(Icons.arrow_drop_down, color: Colors.grey.shade600),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Khối lượng phế liệu pallet
                      _buildLabel("Khối lượng phế liệu pallet", required: true),
                      TextFormField(
                        controller: _qtyPalletController,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(RegExp(r"^\d*\.?\d{0,2}")),
                        ],
                        validator: ValidationHelper.validatePalletScrapQty,
                        style: const TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF111827),
                        ),
                        decoration: _fieldDecoration(
                          hintText: "Nhập số kg (VD: 125.5)",
                          prefixIcon: Icon(
                            Icons.monitor_weight_outlined,
                            size: 20,
                            color: Colors.grey.shade600,
                          ),
                          suffixIcon: Container(
                            width: 44,
                            alignment: Alignment.center,
                            margin: const EdgeInsets.only(right: 6),
                            child: Text(
                              "kg",
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.bold,
                                color: Colors.grey.shade600,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Ghi chú
                      _buildLabel("Ghi chú (không bắt buộc)"),
                      TextFormField(
                        controller: _noteController,
                        maxLines: 3,
                        style: const TextStyle(fontSize: 14, color: Color(0xFF1F2937)),
                        decoration: _fieldDecoration(
                          hintText: "Nhập ghi chú đợt cân phế liệu pallet...",
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // ==================== FOOTER ====================
              Divider(height: 1, color: Colors.grey.shade200),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                decoration: BoxDecoration(
                  color: Colors.grey.shade50,
                  borderRadius: const BorderRadius.vertical(bottom: Radius.circular(16)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFF374151),
                        side: BorderSide(color: Colors.grey.shade300),
                        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                      child: const Text(
                        "Hủy",
                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                      ),
                    ),
                    const SizedBox(width: 10),
                    ElevatedButton.icon(
                      onPressed: _submit,
                      icon: Icon(_isEdit ? Icons.save_outlined : Icons.check, size: 18),
                      label: Text(
                        _isEdit ? "Cập nhật" : "Lưu phiếu",
                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _accentColor,
                        foregroundColor: _accentForeground,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 11),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

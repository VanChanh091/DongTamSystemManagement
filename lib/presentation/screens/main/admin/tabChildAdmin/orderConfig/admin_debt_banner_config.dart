import "package:dongtam/data/controller/system_config_controller.dart";
import "package:dongtam/data/controller/theme_controller.dart";
import "package:dongtam/data/controller/user_controller.dart";
import "package:dongtam/data/models/admin/debt_banner_config_model.dart";
import "package:dongtam/presentation/components/shared/animation/animated_button.dart";
import "package:dongtam/service/admin/admin_service.dart";
import "package:dongtam/utils/handleError/api_exception.dart";
import "package:dongtam/utils/handleError/show_snack_bar.dart";
import "package:flutter/material.dart";
import "package:get/get.dart";
import "package:google_fonts/google_fonts.dart";

class _BannerStyleMeta {
  final Color bgColor;
  final Color borderColor;
  final Color textColor;
  final IconData icon;
  final String defaultTitle;

  const _BannerStyleMeta({
    required this.bgColor,
    required this.borderColor,
    required this.textColor,
    required this.icon,
    required this.defaultTitle,
  });
}

const Map<String, _BannerStyleMeta> _bannerStyleMap = {
  "BLOCKED_TO_SELL": _BannerStyleMeta(
    bgColor: Color(0xFFFEF2F2),
    borderColor: Color(0xFFEF4444),
    textColor: Color(0xFF991B1B),
    icon: Icons.block_rounded,
    defaultTitle: "KHÔNG ĐƯỢC PHÉP BÁN: Khách hàng đang bị tạm ngưng giao dịch",
  ),
  "OVERDUE_DEBT": _BannerStyleMeta(
    bgColor: Color(0xFFFEF2F2),
    borderColor: Color(0xFFF87171),
    textColor: Color(0xFF991B1B),
    icon: Icons.event_busy_rounded,
    defaultTitle: "TRỄ HẠN THANH TOÁN: Không thể duyệt đơn vì đang có PXK quá hạn thanh toán",
  ),
  "EXCEEDED_LIMIT": _BannerStyleMeta(
    bgColor: Color(0xFFFEF2F2),
    borderColor: Color(0xFFF87171),
    textColor: Color(0xFF991B1B),
    icon: Icons.warning_amber_rounded,
    defaultTitle: "VƯỢT HẠN MỨC CÔNG NỢ: Tổng nợ vượt hạn mức được cấp",
  ),
  "NEW_CUSTOMER_NEED_DEPOSIT": _BannerStyleMeta(
    bgColor: Color(0xFFFFFBEB),
    borderColor: Color(0xFFF59E0B),
    textColor: Color(0xFF92400E),
    icon: Icons.payments_outlined,
    defaultTitle: "KHÁCH HÀNG MỚI: Cần duyệt tiền cọc trước khi duyệt đơn",
  ),
  "NEW_CUSTOMER_ENOUGH_DEPOSIT": _BannerStyleMeta(
    bgColor: Color(0xFFECFDF5),
    borderColor: Color(0xFF34D399),
    textColor: Color(0xFF065F46),
    icon: Icons.verified_outlined,
    defaultTitle: "KHÁCH HÀNG MỚI: Đã đủ điều kiện cọc",
  ),
  "NEW_CUSTOMER_NO_CONFIG": _BannerStyleMeta(
    bgColor: Color(0xFFF8FAFC),
    borderColor: Color(0xFFCBD5E1),
    textColor: Color(0xFF475569),
    icon: Icons.info_outline_rounded,
    defaultTitle: "KHÁCH HÀNG MỚI: Chưa cấu hình công nợ",
  ),
  "OLD_CUSTOMER_UNLIMITED": _BannerStyleMeta(
    bgColor: Color(0xFFEFF6FF),
    borderColor: Color(0xFF93C5FD),
    textColor: Color(0xFF1E40AF),
    icon: Icons.info_outline_rounded,
    defaultTitle: "THÔNG TIN CÔNG NỢ: Không giới hạn hạn mức công nợ",
  ),
  "OLD_CUSTOMER_WITHIN_LIMIT": _BannerStyleMeta(
    bgColor: Color(0xFFEFF6FF),
    borderColor: Color(0xFFBFDBFE),
    textColor: Color(0xFF1E40AF),
    icon: Icons.info_outline_rounded,
    defaultTitle: "THÔNG TIN CÔNG NỢ: Trong hạn mức cho phép",
  ),
};

class AdminDebtBannerConfig extends StatefulWidget {
  const AdminDebtBannerConfig({super.key});

  @override
  State<AdminDebtBannerConfig> createState() => _AdminDebtBannerConfigState();
}

class _AdminDebtBannerConfigState extends State<AdminDebtBannerConfig> {
  final themeController = Get.find<ThemeController>();
  final userController = Get.find<UserController>();

  List<DebtBannerConfigModel> _configs = [];
  final Map<String, TextEditingController> _controllers = {};
  bool _isLoading = true;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _loadConfigs();
  }

  Future<void> _loadConfigs() async {
    setState(() => _isLoading = true);
    try {
      final list = await AdminService().getDebtBannerConfigs();
      if (!mounted) return;

      for (final c in _controllers.values) {
        c.dispose();
      }
      _controllers.clear();

      for (final item in list) {
        _controllers[item.bannerKey] = TextEditingController(text: item.title);
      }

      setState(() {
        _configs = list;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      showSnackBarError(context, "Không thể tải cấu hình tiêu đề cảnh báo công nợ");
    }
  }

  Future<void> _handleSave() async {
    for (final item in _configs) {
      final text = _controllers[item.bannerKey]?.text.trim() ?? "";
      if (text.isEmpty) {
        showSnackBarWarning(context, "Tiêu đề không được để trống (${item.bannerKey})");
        return;
      }
      item.title = text;
    }

    setState(() => _isSaving = true);
    try {
      final ok = await AdminService().updateDebtBannerConfigs(configs: _configs);
      if (!mounted) return;
      if (ok) {
        if (Get.isRegistered<SystemConfigController>()) {
          await Get.find<SystemConfigController>().refreshDebtBannerTitles();
        }
        if (!mounted) return;
        showSnackBarSuccess(context, "Đã lưu tiêu đề cảnh báo công nợ thành công");
      }
    } on ApiException catch (e) {
      if (mounted) showSnackBarError(context, e.message ?? "Lỗi cập nhật cấu hình");
    } catch (_) {
      if (mounted) showSnackBarError(context, "Không thể lưu cấu hình");
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  void _restoreDefaults() {
    setState(() {
      for (final item in _configs) {
        final meta = _bannerStyleMap[item.bannerKey];
        if (meta != null) {
          _controllers[item.bannerKey]?.text = meta.defaultTitle;
        }
      }
    });
    showSnackBarWarning(context, "Đã điền lại tiêu đề mặc định — bấm 'Lưu Thay Đổi' để áp dụng");
  }

  @override
  void dispose() {
    for (final c in _controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isAdmin = userController.hasAnyRole(roles: ["admin"]);

    return Scaffold(
      backgroundColor: themeController.backgroundColor.value,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            child: Column(
              children: [
                Text(
                  "CẤU HÌNH TIÊU ĐỀ CẢNH BÁO CÔNG NỢ",
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 22,
                    color: themeController.currentColor.value,
                  ),
                ),
                const SizedBox(height: 8),
                if (isAdmin)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      AnimatedButton(
                        onPressed: _isSaving ? null : _restoreDefaults,
                        label: "Khôi Phục Mặc Định",
                        icon: Icons.restore,
                        backgroundColor: Colors.grey.shade600,
                      ),
                      const SizedBox(width: 10),
                      AnimatedButton(
                        onPressed: _isSaving ? null : _handleSave,
                        label: _isSaving ? "Đang Lưu..." : "Lưu Thay Đổi",
                        icon: Icons.save,
                        backgroundColor: themeController.buttonColor,
                      ),
                    ],
                  ),
              ],
            ),
          ),
          Expanded(
            child: Container(
              margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10),
              ),
              child:
                  _isLoading
                      ? const Center(child: CircularProgressIndicator())
                      : ListView.separated(
                        itemCount: _configs.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 12),
                        itemBuilder: (context, index) {
                          final item = _configs[index];
                          final meta =
                              _bannerStyleMap[item.bannerKey] ??
                              const _BannerStyleMeta(
                                bgColor: Color(0xFFF8FAFC),
                                borderColor: Color(0xFFCBD5E1),
                                textColor: Color(0xFF334155),
                                icon: Icons.info_outline_rounded,
                                defaultTitle: "",
                              );

                          return Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: meta.bgColor,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: meta.borderColor, width: 1.2),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Icon(meta.icon, color: meta.textColor, size: 22),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        item.description ?? item.bannerKey,
                                        style: GoogleFonts.inter(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 14,
                                          color: meta.textColor,
                                        ),
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 3,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Colors.white.withValues(alpha: 0.75),
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Text(
                                        item.bannerKey,
                                        style: GoogleFonts.inter(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600,
                                          color: meta.textColor,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                TextFormField(
                                  controller: _controllers[item.bannerKey],
                                  readOnly: !isAdmin,
                                  style: GoogleFonts.inter(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.black87,
                                  ),
                                  decoration: InputDecoration(
                                    labelText: "Tiêu đề hiển thị",
                                    filled: true,
                                    fillColor: Colors.white,
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 10,
                                    ),
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _loadConfigs,
        backgroundColor: themeController.buttonColor.value,
        child: const Icon(Icons.refresh, color: Colors.white),
      ),
    );
  }
}

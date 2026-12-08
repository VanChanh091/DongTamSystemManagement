import "package:dongtam/data/controller/theme_controller.dart";
import "package:dongtam/data/controller/user_controller.dart";
import "package:dongtam/data/models/admin/action_plan_model.dart";
import "package:dongtam/presentation/components/dialog/admin/dialog_set_action_plan_targets.dart";
import "package:dongtam/presentation/components/dialog/date/dialog_picker_year.dart";
import "package:dongtam/presentation/components/headerTable/admin/header_table_action_plan.dart";
import "package:dongtam/presentation/components/shared/animation/animated_button.dart";
import "package:dongtam/presentation/components/shared/other/dialog_shared.dart";
import "package:dongtam/presentation/components/shared/other/slider_zoom.dart";
import "package:dongtam/presentation/components/sources/admin/action_plan_data_source.dart";
import "package:dongtam/service/admin/admin_service.dart";
import "package:dongtam/utils/handleError/show_snack_bar.dart";
import "package:dongtam/utils/logger/app_logger.dart";
import "package:flutter/material.dart";
import "package:get/get.dart";
import "package:google_fonts/google_fonts.dart";
import "package:dongtam/data/models/order/order_model.dart";
import "package:syncfusion_flutter_core/theme.dart";
import "package:syncfusion_flutter_datagrid/datagrid.dart";

class RateBadge extends StatelessWidget {
  final double? rate;
  final double? target;
  final bool lowerIsBetter;
  final String emptyText;
  final double fontSize;
  final EdgeInsetsGeometry padding;

  const RateBadge({
    super.key,
    required this.rate,
    this.target,
    this.lowerIsBetter = false,
    this.emptyText = "N/A",
    this.fontSize = 13,
    this.padding = const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
  });

  static (Color, Color) _resolveHigherIsBetterColors(double rate, double? target) {
    final effectiveScore = (target != null && target > 0) ? (rate / target) * 100 : rate;
    return switch (effectiveScore) {
      >= 100 => (const Color(0xFFE8F5E9), const Color(0xFF2E7D32)),
      >= 80 => (const Color(0xFFE3F2FD), const Color(0xFF1565C0)),
      >= 50 => (const Color(0xFFFFF3E0), const Color(0xFFE65100)),
      _ => (const Color(0xFFFFEBEE), const Color(0xFFC62828)),
    };
  }

  static (Color, Color) _resolveLowerIsBetterColors(double rate, double? target) {
    if (target != null && target > 0) {
      if (rate <= target) return (const Color(0xFFE8F5E9), const Color(0xFF2E7D32));
      if (rate <= target * 1.25) return (const Color(0xFFE3F2FD), const Color(0xFF1565C0));
      if (rate <= target * 1.5) return (const Color(0xFFFFF3E0), const Color(0xFFE65100));
      return (const Color(0xFFFFEBEE), const Color(0xFFC62828));
    }
    if (rate <= 0) return (const Color(0xFFE8F5E9), const Color(0xFF2E7D32));
    if (rate <= 5) return (const Color(0xFFE3F2FD), const Color(0xFF1565C0));
    if (rate <= 15) return (const Color(0xFFFFF3E0), const Color(0xFFE65100));
    return (const Color(0xFFFFEBEE), const Color(0xFFC62828));
  }

  @override
  Widget build(BuildContext context) {
    if (rate == null) {
      return Container(
        padding: padding,
        decoration: BoxDecoration(
          color: Colors.grey.shade100,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          emptyText,
          style: TextStyle(
            fontSize: fontSize,
            fontWeight: FontWeight.bold,
            color: Colors.grey.shade600,
          ),
        ),
      );
    }

    final (bg, fg) =
        lowerIsBetter
            ? _resolveLowerIsBetterColors(rate!, target)
            : _resolveHigherIsBetterColors(rate!, target);

    return Container(
      padding: padding,
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(12)),
      child: Text(
        "${rate!.toStringAsFixed(1)}%",
        style: TextStyle(fontSize: fontSize, fontWeight: FontWeight.bold, color: fg),
      ),
    );
  }
}

class _SectionConfig {
  final String title;
  final String subtitle;
  final IconData icon;
  final String? badgeText;
  final ActionPlanDataGridSource source;

  const _SectionConfig({
    required this.title,
    required this.subtitle,
    required this.icon,
    this.badgeText,
    required this.source,
  });
}

class AdminActionPlanPage extends StatefulWidget {
  const AdminActionPlanPage({super.key});

  @override
  State<AdminActionPlanPage> createState() => _AdminActionPlanPageState();
}

class _AdminActionPlanPageState extends State<AdminActionPlanPage> {
  final userController = Get.find<UserController>();
  final themeController = Get.find<ThemeController>();
  final adminService = AdminService();

  int selectedYear = DateTime.now().year;
  ActionPlanModel? actionPlanModel;
  List<_SectionConfig> _sections = [];

  final Map<String, double> columnWidths = {};
  final _zoomNotifier = ValueNotifier<double>(1.0);

  //flag
  late final bool isAdmin;
  bool isLoading = false;
  bool isTriggeringSnapshot = false;

  @override
  void initState() {
    super.initState();
    isAdmin = userController.hasAnyRole(roles: ["admin"]);
    loadActionPlan();
  }

  Future<void> loadActionPlan() async {
    setState(() => isLoading = true);
    try {
      final rawData = await adminService.getYearlyActionPlan(year: selectedYear);
      if (!mounted) return;
      final model = rawData != null ? ActionPlanModel.fromJson(rawData) : null;
      setState(() {
        actionPlanModel = model;
        _sections = model != null ? _createSections(model) : [];
        isLoading = false;
      });
    } catch (e) {
      AppLogger.e("Failed to load action plan for year $selectedYear: $e");
      if (!mounted) return;
      setState(() => isLoading = false);
      showSnackBarError(context, "Không thể tải dữ liệu kế hoạch năm $selectedYear");
    }
  }

  List<_SectionConfig> _createSections(ActionPlanModel m) {
    final zoom = _zoomNotifier.value;
    String? badge(String prefix, num? val) =>
        val != null ? "$prefix ${val.toStringAsFixed(1)}%" : null;

    return [
      //sales
      _SectionConfig(
        title: "1. KẾ HOẠCH BÁN HÀNG",
        subtitle: "Theo dõi chỉ tiêu doanh thu và mức độ hoàn thành",
        icon: Icons.monetization_on_outlined,
        badgeText: badge("Đạt", m.sales["achievementRate"]?.sum),
        source: ActionPlanDataGridSource(
          zoom: zoom,
          rowConfigs: [
            ActionPlanRowConfig.currency("Doanh số mục tiêu", m.sales["targetRevenue"]),
            ActionPlanRowConfig.currency("Kết quả thực tế", m.sales["actualRevenue"]),
            ActionPlanRowConfig.percent(
              "% Đạt kế hoạch",
              m.sales["achievementRate"],
              highlight: true,
            ),
          ],
        ),
      ),

      //debt
      _SectionConfig(
        title: "2. HOẠT ĐỘNG THU NỢ",
        subtitle: "Chốt định kỳ 2 lần/tháng vào ngày 1 và ngày 15",
        icon: Icons.account_balance_wallet_outlined,
        badgeText: badge("Quá hạn", m.debt["actualRate"]?.sum),
        source: ActionPlanDataGridSource(
          zoom: zoom,
          rowConfigs: [
            ActionPlanRowConfig.currency("Tổng nợ", m.debt["totalDebt"]),
            ActionPlanRowConfig.currency("Nợ quá hạn", m.debt["overdueDebt"]),
            ActionPlanRowConfig.percent("Mục tiêu quá hạn (≤ %)", m.debt["targetRate"]),
            ActionPlanRowConfig.percent(
              "Tỷ lệ quá hạn (%)",
              m.debt["actualRate"],
              highlight: true,
              targetSeries: m.debt["targetRate"],
              lowerIsBetter: true,
            ),
          ],
        ),
      ),

      //planning
      _SectionConfig(
        title: "3. HOẠT ĐỘNG KẾ HOẠCH",
        subtitle: "Đơn trễ: Ngày hoàn thành ≥ Ngày yêu cầu giao",
        icon: Icons.assignment_turned_in_outlined,
        badgeText: badge("Đúng hạn", m.planning["actualRate"]?.sum),
        source: ActionPlanDataGridSource(
          zoom: zoom,
          rowConfigs: [
            ActionPlanRowConfig.number("Số lượng đơn hàng", m.planning["totalOrders"]),
            ActionPlanRowConfig.number("Số đơn trễ KH", m.planning["lateOrders"]),
            ActionPlanRowConfig.percent("Tỷ lệ trễ KH (%)", m.planning["lateRate"]),
            ActionPlanRowConfig.percent("Mục tiêu đúng lịch (%)", m.planning["targetRate"]),
            ActionPlanRowConfig.percent(
              "Kết quả đúng lịch (%)",
              m.planning["actualRate"],
              highlight: true,
            ),
          ],
        ),
      ),

      //production
      _SectionConfig(
        title: "4. HOẠT ĐỘNG SẢN XUẤT",
        subtitle: "Theo dõi lệnh sản xuất, giờ sản xuất và giờ trễ máy",
        icon: Icons.precision_manufacturing_outlined,
        badgeText: badge("Hoàn thành", m.prod["actualRate"]?.sum),
        source: ActionPlanDataGridSource(
          zoom: zoom,
          rowConfigs: [
            ActionPlanRowConfig.number("Tổng số giờ SX", m.prod["totalProdHours"], suffix: "h"),
            ActionPlanRowConfig.number("Tổng số giờ trễ máy", m.prod["lateProdHours"], suffix: "h"),
            ActionPlanRowConfig.number("Tổng số lệnh SX", m.prod["totalPlans"]),
            ActionPlanRowConfig.number("Số lệnh trễ SX", m.prod["latePlans"]),
            ActionPlanRowConfig.percent("Mục tiêu hoàn thành (%)", m.prod["targetRate"]),
            ActionPlanRowConfig.percent(
              "Kết quả hoàn thành (%)",
              m.prod["actualRate"],
              highlight: true,
            ),
          ],
        ),
      ),
    ];
  }

  Future<void> _onPickYear() async {
    final result = await showYearRangePickerDialog(
      context: context,
      initialFromYear: selectedYear,
      initialToYear: selectedYear,
      maxYears: 1,
      accentColor: themeController.currentColor.value,
    );
    if (result != null && result.fromYear != selectedYear) {
      setState(() => selectedYear = result.fromYear);
      loadActionPlan();
    }
  }

  Future<void> _onTriggerDebtSnapshot() async {
    final confirm = await showConfirmDialog(
      context: context,
      title: "Chốt Công Nợ Kỳ Này",
      content: "Xác nhận chốt công nợ kỳ hiện tại cho kế hoạch năm $selectedYear không?",
      confirmText: "Xác nhận",
      confirmColor: const Color(0xFF1E88E5),
    );
    if (!confirm || !mounted) return;

    setState(() => isTriggeringSnapshot = true);
    try {
      final success = await adminService.triggerDebtSnapshot(year: selectedYear);
      if (!mounted) return;
      setState(() => isTriggeringSnapshot = false);
      if (success) {
        showSnackBarSuccess(context, "Đã lưu snapshot công nợ thành công");
        loadActionPlan();
      } else {
        showSnackBarError(context, "Không thể chốt công nợ kỳ này");
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => isTriggeringSnapshot = false);
      showSnackBarError(context, "Lỗi khi chốt công nợ");
    }
  }

  void _updateZoom(double newZoom) {
    final clamped = newZoom.clamp(0.5, 1.5);
    _zoomNotifier.value = clamped;
    for (final s in _sections) {
      s.source.updateZoom(clamped);
    }
  }

  @override
  void dispose() {
    _zoomNotifier.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: themeController.backgroundColor.value,
      body: Listener(
        onPointerSignal:
            (signal) => handleScrollZoom(
              pointerSignal: signal,
              currentZoom: _zoomNotifier.value,
              onZoomChanged: _updateZoom,
            ),
        child: Stack(
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // title & buttons
                Container(padding: const EdgeInsets.all(12), child: _buildHeaderBar()),

                //table
                Expanded(
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: _buildBody(),
                  ),
                ),
              ],
            ),

            //slider zoom
            ValueListenableBuilder<double>(
              valueListenable: _zoomNotifier,
              builder:
                  (_, zoom, _) => SliderZoom(
                    zoomLevel: zoom,
                    onZoomChanged: _updateZoom,
                    initialMargin: const Offset(73, 152),
                    buttonColor: themeController.buttonColor.value,
                  ),
            ),
          ],
        ),
      ),

      floatingActionButton: Obx(
        () => FloatingActionButton(
          onPressed: loadActionPlan,
          backgroundColor: themeController.buttonColor.value,
          child: const Icon(Icons.refresh, color: Colors.white),
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (isLoading) return const Center(child: CircularProgressIndicator());
    if (actionPlanModel == null) return const Center(child: Text("Không có dữ liệu kế hoạch"));

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildTopKpiCards(actionPlanModel!),
          const SizedBox(height: 16),
          ValueListenableBuilder<double>(
            valueListenable: _zoomNotifier,
            builder: (_, zoom, _) {
              return Obx(() {
                final themeColor = themeController.currentColor.value;
                return Column(
                  children: [
                    for (final sec in _sections) ...[
                      _buildSectionCard(sec, zoom, themeColor),
                      const SizedBox(height: 16),
                    ],
                  ],
                );
              });
            },
          ),
        ],
      ),
    );
  }

  // --- HEADER SECTION ---
  Widget _buildHeaderBar() {
    final themeColor = themeController.currentColor.value;
    return Column(
      children: [
        Text(
          "KẾ HOẠCH HÀNH ĐỘNG NĂM $selectedYear",
          style: GoogleFonts.inter(fontSize: 22, fontWeight: FontWeight.bold, color: themeColor),
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            InkWell(
              onTap: _onPickYear,
              borderRadius: BorderRadius.circular(10),
              child: Container(
                width: 175,
                height: 42,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.grey.shade300),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.04),
                      blurRadius: 4,
                      offset: const Offset(0, 1),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Icon(Icons.calendar_today, size: 16, color: themeColor),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        "Năm $selectedYear",
                        style: GoogleFonts.inter(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                          color: Colors.black87,
                        ),
                      ),
                    ),
                    const Icon(Icons.arrow_drop_down, color: Colors.black54),
                  ],
                ),
              ),
            ),
            if (isAdmin)
              Row(
                children: [
                  // Trigger Debt Snapshot
                  AnimatedButton(
                    label: isTriggeringSnapshot ? "Đang chốt..." : "Chốt Công Nợ Kỳ Này",
                    icon: Icons.camera_alt_outlined,
                    backgroundColor: themeController.buttonColor,
                    onPressed: isTriggeringSnapshot ? () {} : _onTriggerDebtSnapshot,
                  ),
                  const SizedBox(width: 10),

                  // Set Action Plan Targets
                  AnimatedButton(
                    label: "Thiết Lập Mục Tiêu",
                    icon: Icons.tune,
                    backgroundColor: themeController.buttonColor,
                    onPressed:
                        () => showDialog(
                          context: context,
                          barrierDismissible: false,
                          builder:
                              (ctx) => DialogSetActionPlanTargets(
                                year: selectedYear,
                                existingModel: actionPlanModel,
                                onSaved: () {
                                  Navigator.pop(ctx);
                                  loadActionPlan();
                                  showSnackBarSuccess(
                                    context,
                                    "Đã lưu mục tiêu kế hoạch năm $selectedYear",
                                  );
                                },
                              ),
                        ),
                  ),
                ],
              ),
          ],
        ),
      ],
    );
  }

  // --- 4 Card đầu trang ---
  Widget _buildTopKpiCards(ActionPlanModel m) {
    // Bán hàng
    final actualRev = m.sales["actualRevenue"]?.sum?.toDouble() ?? 0;
    final targetRev = m.sales["targetRevenue"]?.sum?.toDouble() ?? 0;
    final salesRate = m.sales["achievementRate"]?.sum?.toDouble() ?? 0;

    // Thu nợ
    final totalDebt = m.debt["totalDebt"]?.sum?.toDouble() ?? 0;
    final overdueDebt = m.debt["overdueDebt"]?.sum?.toDouble() ?? 0;
    final debtRate = totalDebt > 0 ? m.debt["actualRate"]?.sum?.toDouble() : null;
    final debtTarget = m.debt["targetRate"]?.sum?.toDouble() ?? 0;

    // Kế hoạch
    final totalOrders = m.planning["totalOrders"]?.sum?.toInt() ?? 0;
    final lateOrders = m.planning["lateOrders"]?.sum?.toInt() ?? 0;
    final onTimeOrders = (totalOrders - lateOrders).clamp(0, totalOrders);
    final planRate = m.planning["actualRate"]?.sum?.toDouble() ?? 0;
    final planTarget = m.planning["targetRate"]?.sum?.toDouble() ?? 0;

    // Sản xuất
    final totalPlans = m.prod["totalPlans"]?.sum?.toInt() ?? 0;
    final latePlans = m.prod["latePlans"]?.sum?.toInt() ?? 0;
    final onTimePlans = (totalPlans - latePlans).clamp(0, totalPlans);
    final lateHours = m.prod["lateProdHours"]?.sum?.toDouble() ?? 0;
    final prodRate = m.prod["actualRate"]?.sum?.toDouble() ?? 0;
    final prodTarget = m.prod["targetRate"]?.sum?.toDouble() ?? 0;

    final cards = [
      _buildKpiCard(
        title: "Doanh Thu Năm",
        valueText: "${OrderModel.formatCurrency(actualRev)} đ",
        subText: "Mục tiêu: ${OrderModel.formatCurrency(targetRev)} đ",
        rate: salesRate,
        icon: Icons.monetization_on,
        iconColor: Colors.green.shade700,
      ),
      _buildKpiCard(
        title: "Nợ Quá Hạn",
        valueText:
            totalDebt > 0 ? "${OrderModel.formatCurrency(overdueDebt)} đ" : "Chưa chốt kỳ nợ",
        subText:
            totalDebt > 0
                ? "Tổng nợ: ${OrderModel.formatCurrency(totalDebt)} đ • Mục tiêu: ≤ ${debtTarget.toStringAsFixed(0)}%"
                : "Mục tiêu quá hạn: ≤ ${debtTarget.toStringAsFixed(0)}%",
        rate: debtRate,
        target: debtTarget,
        lowerIsBetter: true,
        emptyBadgeText: "Chưa chốt",
        icon: Icons.account_balance_wallet,
        iconColor: Colors.orange.shade700,
      ),
      _buildKpiCard(
        title: "Đơn Hàng Đúng Hạn",
        valueText: "${_formatNumber(onTimeOrders)} / ${_formatNumber(totalOrders)} đơn",
        subText:
            "Trễ ${_formatNumber(lateOrders)} đơn • Mục tiêu: ${planTarget.toStringAsFixed(0)}%",
        rate: planRate,
        target: planTarget,
        icon: Icons.assignment_turned_in,
        iconColor: Colors.blue.shade600,
      ),
      _buildKpiCard(
        title: "Sản Xuất Hoàn Thành",
        valueText: "${_formatNumber(onTimePlans)} / ${_formatNumber(totalPlans)} lệnh",
        subText:
            "Trễ ${_formatNumber(latePlans)} lệnh (${_formatNumber(lateHours, decimals: 1)}h) • Mục tiêu: ${prodTarget.toStringAsFixed(0)}%",
        rate: prodRate,
        target: prodTarget,
        icon: Icons.precision_manufacturing,
        iconColor: Colors.purple.shade600,
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= 1150) {
          return Row(
            children: [
              for (int i = 0; i < cards.length; i++) ...[
                if (i > 0) const SizedBox(width: 12),
                Expanded(child: cards[i]),
              ],
            ],
          );
        }

        return Column(
          children: [
            Row(
              children: [
                Expanded(child: cards[0]),
                const SizedBox(width: 12),
                Expanded(child: cards[1]),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(child: cards[2]),
                const SizedBox(width: 12),
                Expanded(child: cards[3]),
              ],
            ),
          ],
        );
      },
    );
  }

  Widget _buildKpiCard({
    required String title,
    required String valueText,
    required String subText,
    required double? rate,
    required IconData icon,
    required Color iconColor,
    double? target,
    bool lowerIsBetter = false,
    String emptyBadgeText = "N/A",
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withValues(alpha: 0.08),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              // Icon
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: iconColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, size: 18, color: iconColor),
              ),
              const SizedBox(width: 8),

              // Title & Rate Badge
              Expanded(
                child: Text(
                  title,
                  style: GoogleFonts.inter(
                    fontWeight: FontWeight.w600,
                    fontSize: 13.5,
                    color: Colors.grey.shade700,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              RateBadge(
                rate: rate,
                target: target,
                lowerIsBetter: lowerIsBetter,
                emptyText: emptyBadgeText,
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Value
          Text(
            valueText,
            style: GoogleFonts.inter(
              fontWeight: FontWeight.bold,
              fontSize: 16,
              color: Colors.black87,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 4),

          // Subtext
          Text(
            subText,
            style: TextStyle(fontSize: 12.5, color: Colors.grey.shade700),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _buildSectionCard(_SectionConfig sec, double zoom, Color themeColor) {
    final rowHeight = (37 * zoom).clamp(24.0, 60.0);
    final headerHeight = (31 * zoom).clamp(24.0, 60.0);
    final stackedHeight = (30.0 * zoom).clamp(22.0, 50.0);
    final rowCount = sec.source.rowConfigs.length;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: themeColor.withValues(alpha: 0.06),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
              border: Border(bottom: BorderSide(color: Colors.grey.shade200)),
            ),
            child: Row(
              children: [
                // Icon
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: themeColor.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Icon(sec.icon, size: 18, color: themeColor),
                ),
                const SizedBox(width: 10),

                // Title & Subtitle
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        sec.title,
                        style: GoogleFonts.inter(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                          color: themeColor,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        sec.subtitle,
                        style: TextStyle(fontSize: 12.5, color: Colors.grey.shade700),
                      ),
                    ],
                  ),
                ),

                // Badge
                if (sec.badgeText != null)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: themeColor,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      sec.badgeText!,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ),
              ],
            ),
          ),

          // DataGrid
          SizedBox(
            height: (rowCount * rowHeight) + headerHeight + stackedHeight + 18.0,
            child: SfDataGridTheme(
              data: SfDataGridThemeData(headerColor: themeColor),
              child: SfDataGrid(
                source: sec.source,
                isScrollbarAlwaysShown: true,
                columns: buildActionPlanColumns(
                  themeController: themeController,
                  zoom: zoom,
                  columnWidths: columnWidths,
                ),
                stackedHeaderRows: buildActionPlanSHR(
                  themeController: themeController,
                  selectedYear: selectedYear,
                  zoom: zoom,
                ),
                frozenColumnsCount: 1,
                columnWidthMode: ColumnWidthMode.fill,
                allowColumnsResizing: true,
                columnResizeMode: ColumnResizeMode.onResize,
                onColumnResizeStart: (_) => true,
                onColumnResizeUpdate: (details) {
                  setState(() => columnWidths[details.column.columnName] = details.width);
                  return true;
                },
                gridLinesVisibility: GridLinesVisibility.both,
                headerGridLinesVisibility: GridLinesVisibility.both,
                headerRowHeight: headerHeight,
                rowHeight: rowHeight,
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _formatNumber(num value, {int decimals = 0}) {
    final fixed = value.toStringAsFixed(decimals);
    final parts = fixed.split('.');
    final intPart = parts[0].replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (m) => '${m[1]},',
    );
    return parts.length > 1 ? '$intPart.${parts[1]}' : intPart;
  }
}

import "package:dongtam/data/controller/theme_controller.dart";
import "package:dongtam/data/controller/user_controller.dart";
import "package:dongtam/data/models/admin/action_plan_model.dart";
import "package:dongtam/presentation/components/shared/animation/animated_button.dart";
import "package:dongtam/presentation/components/dialog/date/dialog_picker_year.dart";
import "package:dongtam/presentation/components/shared/other/dialog_shared.dart";
import "package:dongtam/service/admin/admin_service.dart";
import "package:dongtam/utils/handleError/show_snack_bar.dart";
import "package:dongtam/utils/helper/style_table.dart";
import "package:flutter/material.dart";
import "package:get/get.dart";
import "package:google_fonts/google_fonts.dart";
import "package:intl/intl.dart";
import "package:syncfusion_flutter_core/theme.dart";
import "package:syncfusion_flutter_datagrid/datagrid.dart";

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
  bool isLoading = false;
  bool isTriggeringSnapshot = false;
  ActionPlanModel? planModel;
  Map<String, double> columnWidths = {};

  final currencyFormatter = NumberFormat("#,##0", "vi_VN");

  @override
  void initState() {
    super.initState();
    if (userController.hasAnyRole(roles: ["admin"])) {
      loadData();
    }
  }

  Future<void> loadData() async {
    setState(() => isLoading = true);
    try {
      final rawData = await adminService.getYearlyActionPlan(year: selectedYear);
      if (mounted) {
        setState(() {
          planModel = rawData != null ? ActionPlanModel.fromJson(rawData) : null;
          isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => isLoading = false);
        showSnackBarError(context, "Không thể tải dữ liệu kế hoạch năm $selectedYear");
      }
    }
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
      loadData();
    }
  }

  Future<void> _onTriggerDebtSnapshot() async {
    final confirm = await showConfirmDialog(
      context: context,
      title: "Chốt Công Nợ Kỳ Này",
      content:
          "Bạn có chắc chắn muốn chốt số liệu công nợ kỳ hiện tại cho kế hoạch năm $selectedYear không?",
      confirmText: "Chốt Ngay",
      confirmColor: const Color(0xFF1E88E5),
    );

    if (!confirm || !mounted) return;

    setState(() => isTriggeringSnapshot = true);
    try {
      final success = await adminService.triggerDebtSnapshot(year: selectedYear);
      if (mounted) {
        setState(() => isTriggeringSnapshot = false);
        if (success) {
          showSnackBarSuccess(context, "Đã lưu snapshot công nợ thành công");
          loadData();
        } else {
          showSnackBarError(context, "Không thể chốt công nợ kỳ này");
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() => isTriggeringSnapshot = false);
        showSnackBarError(context, "Lỗi khi chốt công nợ");
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool isAdmin = userController.hasAnyRole(roles: ["admin"]);
    if (!isAdmin) {
      return Scaffold(
        backgroundColor: themeController.backgroundColor.value,
        body: const Center(
          child: Text(
            "Bạn không có quyền truy cập chức năng này",
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.red),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: themeController.backgroundColor.value,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header Bar chuẩn hệ thống
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: _buildHeaderBar(),
          ),

          // Nội dung chính
          Expanded(
            child:
                isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : planModel == null
                    ? const Center(child: Text("Không có dữ liệu kế hoạch"))
                    : SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // 4 Thẻ KPI Tổng quan
                          _buildTopKpiCards(),
                          const SizedBox(height: 16),

                          // 1. Kế hoạch bán hàng
                          _buildSectionCard(
                            title: "1. KẾ HOẠCH BÁN HÀNG",
                            subtitle: "Theo dõi chỉ tiêu doanh thu và mức độ hoàn thành",
                            icon: Icons.monetization_on_outlined,
                            badgeText:
                                planModel!.salesTable["achievementRate"]?["sum"] != null
                                    ? "Đạt ${(planModel!.salesTable["achievementRate"]?["sum"] as num).toStringAsFixed(1)}%"
                                    : null,
                            badgeColor: Colors.green,
                            child: _buildSalesGrid(),
                          ),
                          const SizedBox(height: 16),

                          // 2. Hoạt động thu nợ
                          _buildSectionCard(
                            title: "2. HOẠT ĐỘNG THU NỢ",
                            subtitle: "Chốt định kỳ 2 lần/tháng vào ngày 1 và ngày 15",
                            icon: Icons.account_balance_wallet_outlined,
                            badgeText:
                                planModel!.debtTable["onTimeRate"]?["sum"] != null
                                    ? "Đúng hạn ${(planModel!.debtTable["onTimeRate"]?["sum"] as num).toStringAsFixed(1)}%"
                                    : null,
                            badgeColor: Colors.orange,
                            child: _buildDebtGrid(),
                          ),
                          const SizedBox(height: 16),

                          // 3. Hoạt động kế hoạch
                          _buildSectionCard(
                            title: "3. HOẠT ĐỘNG KẾ HOẠCH",
                            subtitle: "Đơn trễ: Ngày hoàn thành ≥ Ngày yêu cầu giao",
                            icon: Icons.assignment_turned_in_outlined,
                            badgeText:
                                planModel!.planningTable["actualRate"]?["sum"] != null
                                    ? "Đúng hạn ${(planModel!.planningTable["actualRate"]?["sum"] as num).toStringAsFixed(1)}%"
                                    : null,
                            badgeColor: Colors.blue,
                            child: _buildPlanningGrid(),
                          ),
                          const SizedBox(height: 16),

                          // 4. Hoạt động sản xuất
                          _buildSectionCard(
                            title: "4. HOẠT ĐỘNG SẢN XUẤT",
                            subtitle: "Theo dõi tổng số giờ sản xuất và giờ trễ máy",
                            icon: Icons.precision_manufacturing_outlined,
                            badgeText:
                                planModel!.prodTable["actualRate"]?["sum"] != null
                                    ? "Hoàn thành ${(planModel!.prodTable["actualRate"]?["sum"] as num).toStringAsFixed(1)}%"
                                    : null,
                            badgeColor: Colors.purple,
                            child: _buildProductionGrid(),
                          ),
                          const SizedBox(height: 32),
                        ],
                      ),
                    ),
          ),
        ],
      ),
      floatingActionButton: Obx(
        () => FloatingActionButton(
          onPressed: loadData,
          backgroundColor: themeController.buttonColor.value,
          tooltip: "Làm mới dữ liệu",
          child: const Icon(Icons.refresh, color: Colors.white),
        ),
      ),
    );
  }

  // --- HEADER SECTION ---
  Widget _buildHeaderBar() {
    return Column(
      children: [
        // Tiêu đề in hoa chuẩn hệ thống
        Text(
          "KẾ HOẠCH HÀNH ĐỘNG NĂM $selectedYear",
          style: GoogleFonts.inter(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: themeController.currentColor.value,
          ),
        ),
        const SizedBox(height: 12),

        // Thanh công cụ điều khiển
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            // Bộ chọn năm dùng Dialog Picker chuẩn dự án
            SizedBox(
              width: 175,
              height: 42,
              child: InkWell(
                onTap: _onPickYear,
                borderRadius: BorderRadius.circular(10),
                child: Container(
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
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.calendar_today,
                            size: 16,
                            color: themeController.currentColor.value,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            "Năm $selectedYear",
                            style: GoogleFonts.inter(
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                              color: Colors.black87,
                            ),
                          ),
                        ],
                      ),
                      const Icon(Icons.arrow_drop_down, color: Colors.black54),
                    ],
                  ),
                ),
              ),
            ),

            // Các nút thao tác
            Row(
              children: [
                // Nút chốt công nợ nhanh
                AnimatedButton(
                  label: isTriggeringSnapshot ? "Đang chốt..." : "Chốt Công Nợ Kỳ Này",
                  icon: Icons.camera_alt_outlined,
                  backgroundColor: themeController.buttonColor,
                  onPressed: isTriggeringSnapshot ? () {} : _onTriggerDebtSnapshot,
                ),
                const SizedBox(width: 10),

                // Nút thiết lập mục tiêu
                AnimatedButton(
                  label: "Thiết Lập Mục Tiêu",
                  icon: Icons.tune,
                  backgroundColor: themeController.buttonColor,
                  onPressed: _showSetTargetDialog,
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }

  // --- 4 THẺ KPI TỔNG QUAN Ở ĐẦU TRANG ---
  Widget _buildTopKpiCards() {
    final s = planModel?.salesTable ?? {};
    final d = planModel?.debtTable ?? {};
    final p = planModel?.planningTable ?? {};
    final pr = planModel?.prodTable ?? {};

    final actualRev = (s["actualRevenue"]?["sum"] as num?)?.toDouble() ?? 0;
    final targetRev = (s["targetRevenue"]?["sum"] as num?)?.toDouble() ?? 0;
    final salesRate = (s["achievementRate"]?["sum"] as num?)?.toDouble() ?? 0;

    final debtOnTimeRate = (d["onTimeRate"]?["sum"] as num?)?.toDouble() ?? 0;
    final debtTargetRate = (d["targetRate"]?["sum"] as num?)?.toDouble() ?? 0;

    final planOnTimeRate = (p["actualRate"]?["sum"] as num?)?.toDouble() ?? 0;
    final totalOrders = (p["totalOrders"]?["sum"] as num?)?.toInt() ?? 0;
    final lateOrders = (p["lateOrders"]?["sum"] as num?)?.toInt() ?? 0;

    final prodCompRate = (pr["actualRate"]?["sum"] as num?)?.toDouble() ?? 0;
    final totalProdHours = (pr["totalProdHours"]?["sum"] as num?)?.toDouble() ?? 0;
    final lateProdHours = (pr["lateProdHours"]?["sum"] as num?)?.toDouble() ?? 0;

    return Row(
      children: [
        Expanded(
          child: _buildKpiCard(
            title: "Doanh Thu Năm",
            valueText: "${currencyFormatter.format(actualRev)} đ",
            subText: "Mục tiêu: ${currencyFormatter.format(targetRev)} đ",
            rateText: "${salesRate.toStringAsFixed(1)}%",
            rateValue: salesRate,
            icon: Icons.monetization_on,
            iconColor: Colors.green.shade700,
            bgColor: Colors.white,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildKpiCard(
            title: "Thu Nợ Đúng Hạn",
            valueText: "${debtOnTimeRate.toStringAsFixed(1)}%",
            subText: "Mục tiêu: ${debtTargetRate.toStringAsFixed(1)}%",
            rateText: "${debtOnTimeRate.toStringAsFixed(1)}%",
            rateValue: debtOnTimeRate,
            icon: Icons.account_balance_wallet,
            iconColor: Colors.orange.shade700,
            bgColor: Colors.white,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildKpiCard(
            title: "Đơn Hàng Đúng Hạn",
            valueText: "${planOnTimeRate.toStringAsFixed(1)}%",
            subText: "Tổng $totalOrders đơn (Trễ $lateOrders)",
            rateText: "${planOnTimeRate.toStringAsFixed(1)}%",
            rateValue: planOnTimeRate,
            icon: Icons.assignment_turned_in,
            iconColor: Colors.blue.shade600,
            bgColor: Colors.white,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildKpiCard(
            title: "Sản Xuất Hoàn Thành",
            valueText: "${prodCompRate.toStringAsFixed(1)}%",
            subText:
                "Tổng ${totalProdHours.toStringAsFixed(1)}h (Trễ ${lateProdHours.toStringAsFixed(1)}h)",
            rateText: "${prodCompRate.toStringAsFixed(1)}%",
            rateValue: prodCompRate,
            icon: Icons.precision_manufacturing,
            iconColor: Colors.purple.shade600,
            bgColor: Colors.white,
          ),
        ),
      ],
    );
  }

  Widget _buildKpiCard({
    required String title,
    required String valueText,
    required String subText,
    required String rateText,
    required double rateValue,
    required IconData icon,
    required Color iconColor,
    required Color bgColor,
  }) {
    Color badgeBg;
    Color badgeTextColor;
    if (rateValue >= 100) {
      badgeBg = const Color(0xFFE8F5E9);
      badgeTextColor = const Color(0xFF2E7D32);
    } else if (rateValue >= 80) {
      badgeBg = const Color(0xFFFFF3E0);
      badgeTextColor = const Color(0xFFE65100);
    } else {
      badgeBg = const Color(0xFFFFEBEE);
      badgeTextColor = const Color(0xFFC62828);
    }

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: bgColor,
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
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: iconColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, size: 18, color: iconColor),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: GoogleFonts.inter(
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                    color: Colors.grey.shade700,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(color: badgeBg, borderRadius: BorderRadius.circular(10)),
                child: Text(
                  rateText,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.bold,
                    color: badgeTextColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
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
          Text(
            subText,
            style: TextStyle(fontSize: 11.5, color: Colors.grey.shade600),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  // --- CARD CHỨA TỪNG BẢNG CHI TIẾT ---
  Widget _buildSectionCard({
    required String title,
    required String subtitle,
    required IconData icon,
    String? badgeText,
    Color badgeColor = Colors.blue,
    required Widget child,
  }) {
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
          // Header Card
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: themeController.currentColor.value.withValues(alpha: 0.06),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
              border: Border(bottom: BorderSide(color: Colors.grey.shade200)),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: themeController.currentColor.value.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Icon(icon, size: 18, color: themeController.currentColor.value),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: GoogleFonts.inter(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                          color: themeController.currentColor.value,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(subtitle, style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
                    ],
                  ),
                ),
                if (badgeText != null)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: themeController.currentColor.value,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      badgeText,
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
          // Bảng SfDataGrid
          child,
        ],
      ),
    );
  }

  // --- BUILD COLUMNS CHO SFDATAGRID ---
  List<GridColumn> _buildGridColumns() {
    return [
      GridColumn(
        columnName: "label",
        width: columnWidths["label"] ?? 220,
        minimumWidth: 190,
        label: formatColumn(label: "Chỉ tiêu", themeController: themeController),
      ),
      GridColumn(
        columnName: "sum",
        width: columnWidths["sum"] ?? 135,
        minimumWidth: 110,
        label: formatColumn(label: "Σ (Cả năm)", themeController: themeController),
      ),
      for (int i = 1; i <= 12; i++)
        GridColumn(
          columnName: "m$i",
          width: columnWidths["m$i"] ?? double.nan,
          minimumWidth: 80,
          label: formatColumn(label: "T$i", themeController: themeController),
        ),
    ];
  }

  // --- BẢNG 1: BÁN HÀNG ---
  Widget _buildSalesGrid() {
    final s = planModel!.salesTable;
    final rows = [
      _ActionPlanRowData(
        label: "Doanh số mục tiêu",
        sum: s["targetRevenue"]?["sum"],
        months: s["targetRevenue"]?["months"] ?? [],
        isCurrency: true,
      ),
      _ActionPlanRowData(
        label: "Kết quả thực tế",
        sum: s["actualRevenue"]?["sum"],
        months: s["actualRevenue"]?["months"] ?? [],
        isCurrency: true,
      ),
      _ActionPlanRowData(
        label: "% Đạt kế hoạch",
        sum: s["achievementRate"]?["sum"],
        months: s["achievementRate"]?["months"] ?? [],
        isPercent: true,
        isHighlight: true,
      ),
    ];

    return _buildSfDataGrid(rowConfigs: rows, rowCount: 3);
  }

  // --- BẢNG 2: THU NỢ ---
  Widget _buildDebtGrid() {
    final d = planModel!.debtTable;
    final rows = [
      _ActionPlanRowData(
        label: "Tổng nợ",
        sum: d["totalDebt"]?["sum"],
        months: d["totalDebt"]?["months"] ?? [],
        isCurrency: true,
      ),
      _ActionPlanRowData(
        label: "Nợ quá hạn",
        sum: d["overdueDebt"]?["sum"],
        months: d["overdueDebt"]?["months"] ?? [],
        isCurrency: true,
      ),
      _ActionPlanRowData(
        label: "Tỷ lệ đúng hạn (%)",
        sum: d["onTimeRate"]?["sum"],
        months: d["onTimeRate"]?["months"] ?? [],
        isPercent: true,
      ),
      _ActionPlanRowData(
        label: "Mục tiêu đúng hạn (%)",
        sum: d["targetRate"]?["sum"],
        months: d["targetRate"]?["months"] ?? [],
        isPercent: true,
      ),
      _ActionPlanRowData(
        label: "Kết quả (%)",
        sum: d["actualRate"]?["sum"],
        months: d["actualRate"]?["months"] ?? [],
        isPercent: true,
        isHighlight: true,
      ),
    ];

    return _buildSfDataGrid(rowConfigs: rows, rowCount: 5);
  }

  // --- BẢNG 3: KẾ HOẠCH ---
  Widget _buildPlanningGrid() {
    final p = planModel!.planningTable;
    final rows = [
      _ActionPlanRowData(
        label: "Số lượng đơn hàng",
        sum: p["totalOrders"]?["sum"],
        months: p["totalOrders"]?["months"] ?? [],
      ),
      _ActionPlanRowData(
        label: "Số đơn trễ KH",
        sum: p["lateOrders"]?["sum"],
        months: p["lateOrders"]?["months"] ?? [],
      ),
      _ActionPlanRowData(
        label: "Tỷ lệ trễ KH (%)",
        sum: p["lateRate"]?["sum"],
        months: p["lateRate"]?["months"] ?? [],
        isPercent: true,
      ),
      _ActionPlanRowData(
        label: "Mục tiêu đúng hạn (%)",
        sum: p["targetRate"]?["sum"],
        months: p["targetRate"]?["months"] ?? [],
        isPercent: true,
      ),
      _ActionPlanRowData(
        label: "Kết quả đúng hạn (%)",
        sum: p["actualRate"]?["sum"],
        months: p["actualRate"]?["months"] ?? [],
        isPercent: true,
        isHighlight: true,
      ),
    ];

    return _buildSfDataGrid(rowConfigs: rows, rowCount: 5);
  }

  // --- BẢNG 4: SẢN XUẤT ---
  Widget _buildProductionGrid() {
    final pr = planModel!.prodTable;
    final rows = [
      _ActionPlanRowData(
        label: "Tổng số giờ SX",
        sum: pr["totalProdHours"]?["sum"],
        months: pr["totalProdHours"]?["months"] ?? [],
        suffix: "h",
      ),
      _ActionPlanRowData(
        label: "Tổng số giờ trễ máy",
        sum: pr["lateProdHours"]?["sum"],
        months: pr["lateProdHours"]?["months"] ?? [],
        suffix: "h",
      ),
      _ActionPlanRowData(
        label: "Mục tiêu hoàn thành (%)",
        sum: pr["targetRate"]?["sum"],
        months: pr["targetRate"]?["months"] ?? [],
        isPercent: true,
      ),
      _ActionPlanRowData(
        label: "Kết quả hoàn thành (%)",
        sum: pr["actualRate"]?["sum"],
        months: pr["actualRate"]?["months"] ?? [],
        isPercent: true,
        isHighlight: true,
      ),
    ];

    return _buildSfDataGrid(rowConfigs: rows, rowCount: 4);
  }

  Widget _buildSfDataGrid({required List<_ActionPlanRowData> rowConfigs, required int rowCount}) {
    final dataSource = _ActionPlanDataGridSource(
      rowConfigs: rowConfigs,
      currencyFormatter: currencyFormatter,
    );

    return SizedBox(
      height: (rowCount * 38.0) + 42.0,
      child: SfDataGridTheme(
        data: SfDataGridThemeData(headerColor: themeController.currentColor.value),
        child: SfDataGrid(
          source: dataSource,
          columns: _buildGridColumns(),
          frozenColumnsCount: 1, // Cố định cột Chỉ tiêu
          columnWidthMode: ColumnWidthMode.fill,
          allowColumnsResizing: true,
          columnResizeMode: ColumnResizeMode.onResize,
          onColumnResizeStart: (details) => true,
          onColumnResizeUpdate: (details) {
            setState(() {
              columnWidths[details.column.columnName] = details.width;
            });
            return true;
          },
          gridLinesVisibility: GridLinesVisibility.both,
          headerGridLinesVisibility: GridLinesVisibility.both,
          rowHeight: 38,
          headerRowHeight: 40,
        ),
      ),
    );
  }

  void _showSetTargetDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder:
          (ctx) => _DialogSetTargets(
            year: selectedYear,
            existingModel: planModel,
            onSaved: () {
              Navigator.pop(ctx);
              loadData();
              showSnackBarSuccess(context, "Đã lưu mục tiêu kế hoạch năm $selectedYear");
            },
          ),
    );
  }
}

// --- DỮ LIỆU TỪNG DÒNG VÀ DATAGRID SOURCE ---
class _ActionPlanRowData {
  final String label;
  final dynamic sum;
  final List<dynamic> months;
  final bool isCurrency;
  final bool isPercent;
  final bool isHighlight;
  final String? suffix;

  _ActionPlanRowData({
    required this.label,
    required this.sum,
    required this.months,
    this.isCurrency = false,
    this.isPercent = false,
    this.isHighlight = false,
    this.suffix,
  });
}

class _ActionPlanDataGridSource extends DataGridSource {
  final List<_ActionPlanRowData> rowConfigs;
  final NumberFormat currencyFormatter;
  List<DataGridRow> _dataGridRows = [];

  _ActionPlanDataGridSource({required this.rowConfigs, required this.currencyFormatter}) {
    _dataGridRows =
        rowConfigs.map<DataGridRow>((r) {
          return DataGridRow(
            cells: [
              DataGridCell<String>(columnName: "label", value: r.label),
              DataGridCell<dynamic>(columnName: "sum", value: r.sum),
              for (int i = 0; i < 12; i++)
                DataGridCell<dynamic>(
                  columnName: "m${i + 1}",
                  value: i < r.months.length ? r.months[i] : null,
                ),
            ],
          );
        }).toList();
  }

  @override
  List<DataGridRow> get rows => _dataGridRows;

  @override
  DataGridRowAdapter buildRow(DataGridRow row) {
    final index = _dataGridRows.indexOf(row);
    final rowConfig = rowConfigs[index];

    return DataGridRowAdapter(
      color: rowConfig.isHighlight ? Colors.blue.withValues(alpha: 0.04) : Colors.white,
      cells:
          row.getCells().map<Widget>((cell) {
            final isLabel = cell.columnName == "label";
            final isSum = cell.columnName == "sum";

            if (isLabel) {
              return formatDataTable(
                label: cell.value?.toString() ?? "",
                alignment: Alignment.centerLeft,
                textStyle: TextStyle(
                  fontWeight: rowConfig.isHighlight ? FontWeight.bold : FontWeight.w500,
                  fontSize: 13,
                  color: rowConfig.isHighlight ? Colors.blue.shade900 : Colors.black87,
                ),
              );
            }

            final val = cell.value;
            if (val == null) {
              return Container(
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: isSum ? const Color(0xFFF8FAFC) : Colors.transparent,
                  border: Border(right: BorderSide(color: Colors.grey.shade300, width: 1)),
                ),
                child: Text("-", style: TextStyle(color: Colors.grey.shade400, fontSize: 13)),
              );
            }

            // Dòng % có highlight: bọc Badge/Pill màu sắc nhã nhặn
            if (rowConfig.isHighlight && rowConfig.isPercent) {
              final numVal = (val as num).toDouble();
              Color badgeBg;
              Color badgeTextColor;
              if (numVal >= 100) {
                badgeBg = const Color(0xFFE8F5E9);
                badgeTextColor = const Color(0xFF2E7D32);
              } else if (numVal >= 80) {
                badgeBg = const Color(0xFFFFF3E0);
                badgeTextColor = const Color(0xFFE65100);
              } else {
                badgeBg = const Color(0xFFFFEBEE);
                badgeTextColor = const Color(0xFFC62828);
              }

              return Container(
                alignment: Alignment.centerRight,
                decoration: BoxDecoration(
                  color: isSum ? const Color(0xFFF8FAFC) : Colors.transparent,
                  border: Border(right: BorderSide(color: Colors.grey.shade300, width: 1)),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: badgeBg,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    "${numVal.toStringAsFixed(1)}%",
                    style: TextStyle(
                      color: badgeTextColor,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ),
              );
            }

            // Định dạng chuỗi
            String formatted = "";
            if (rowConfig.isCurrency) {
              formatted = currencyFormatter.format(val);
            } else if (rowConfig.isPercent) {
              formatted = "${(val as num).toStringAsFixed(1)}%";
            } else {
              formatted = "$val${rowConfig.suffix ?? ''}";
            }

            return Container(
              alignment: Alignment.centerRight,
              decoration: BoxDecoration(
                color: isSum ? const Color(0xFFF8FAFC) : Colors.transparent,
                border: Border(right: BorderSide(color: Colors.grey.shade300, width: 1)),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerRight,
                child: Text(
                  formatted,
                  maxLines: 1,
                  style: TextStyle(
                    fontWeight: isSum ? FontWeight.bold : FontWeight.normal,
                    fontSize: 13,
                    color: Colors.black87,
                  ),
                ),
              ),
            );
          }).toList(),
    );
  }
}

// --- DIALOG THIẾT LẬP MỤC TIÊU HIỆN ĐẠI ---
class _DialogSetTargets extends StatefulWidget {
  final int year;
  final ActionPlanModel? existingModel;
  final VoidCallback onSaved;

  const _DialogSetTargets({required this.year, required this.existingModel, required this.onSaved});

  @override
  State<_DialogSetTargets> createState() => _DialogSetTargetsState();
}

class _DialogSetTargetsState extends State<_DialogSetTargets> {
  final themeController = Get.find<ThemeController>();
  final List<TextEditingController> revControllers = [];
  final List<TextEditingController> debtControllers = [];
  final List<TextEditingController> planControllers = [];
  final List<TextEditingController> prodControllers = [];

  bool isSaving = false;

  @override
  void initState() {
    super.initState();
    final salesTgt =
        widget.existingModel?.salesTable["targetRevenue"]?["months"] as List<dynamic>? ?? [];
    final debtTgt =
        widget.existingModel?.debtTable["targetRate"]?["months"] as List<dynamic>? ?? [];
    final planTgt =
        widget.existingModel?.planningTable["targetRate"]?["months"] as List<dynamic>? ?? [];
    final prodTgt =
        widget.existingModel?.prodTable["targetRate"]?["months"] as List<dynamic>? ?? [];

    for (int i = 0; i < 12; i++) {
      revControllers.add(
        TextEditingController(
          text: (i < salesTgt.length && salesTgt[i] > 0) ? salesTgt[i].toString() : "",
        ),
      );
      debtControllers.add(
        TextEditingController(
          text: (i < debtTgt.length && debtTgt[i] > 0) ? debtTgt[i].toString() : "95",
        ),
      );
      planControllers.add(
        TextEditingController(
          text: (i < planTgt.length && planTgt[i] > 0) ? planTgt[i].toString() : "98",
        ),
      );
      prodControllers.add(
        TextEditingController(
          text: (i < prodTgt.length && prodTgt[i] > 0) ? prodTgt[i].toString() : "90",
        ),
      );
    }
  }

  @override
  void dispose() {
    for (var c in revControllers) {
      c.dispose();
    }
    for (var c in debtControllers) {
      c.dispose();
    }
    for (var c in planControllers) {
      c.dispose();
    }
    for (var c in prodControllers) {
      c.dispose();
    }
    super.dispose();
  }

  void _applyMonth1ToAll() {
    final rev = revControllers[0].text;
    final debt = debtControllers[0].text;
    final plan = planControllers[0].text;
    final prod = prodControllers[0].text;

    for (int i = 1; i < 12; i++) {
      revControllers[i].text = rev;
      debtControllers[i].text = debt;
      planControllers[i].text = plan;
      prodControllers[i].text = prod;
    }
    setState(() {});
    showSnackBarSuccess(context, "Đã sao chép mục tiêu Tháng 1 sang cả năm");
  }

  Future<void> _save() async {
    setState(() => isSaving = true);
    final targets = <Map<String, dynamic>>[];
    for (int i = 0; i < 12; i++) {
      targets.add({
        "month": i + 1,
        "targetRevenue": double.tryParse(revControllers[i].text) ?? 0,
        "targetDebtOnTimeRate": double.tryParse(debtControllers[i].text) ?? 0,
        "targetOrderOnTimeRate": double.tryParse(planControllers[i].text) ?? 0,
        "targetProductionCompletionRate": double.tryParse(prodControllers[i].text) ?? 0,
      });
    }

    try {
      final success = await AdminService().saveYearlyTargets(year: widget.year, targets: targets);
      if (success) {
        widget.onSaved();
      } else {
        setState(() => isSaving = false);
        if (mounted) {
          showSnackBarError(context, "Lỗi khi lưu mục tiêu");
        }
      }
    } catch (e) {
      setState(() => isSaving = false);
      if (mounted) {
        showSnackBarError(context, "Lỗi kết nối khi lưu mục tiêu");
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      elevation: 12,
      child: Container(
        width: 1100,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header Dialog
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: themeController.currentColor.value.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(Icons.tune, color: themeController.currentColor.value, size: 22),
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
                        "Nhập chỉ tiêu cho từng tháng (Tháng 1 đến Tháng 12)",
                        style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
                      ),
                    ],
                  ),
                ),
                OutlinedButton.icon(
                  icon: const Icon(Icons.copy_all, size: 16),
                  label: const Text("Áp dụng T1 cho cả năm"),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: themeController.currentColor.value,
                    side: BorderSide(
                      color: themeController.currentColor.value.withValues(alpha: 0.5),
                    ),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  ),
                  onPressed: _applyMonth1ToAll,
                ),
              ],
            ),
            const Divider(height: 28),

            // Danh sách các bảng nhập mục tiêu
            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    _buildTargetSection(
                      title: "1. Bán Hàng: Mục tiêu Doanh thu (VNĐ)",
                      icon: Icons.monetization_on_outlined,
                      iconColor: Colors.green.shade700,
                      controllers: revControllers,
                      isCurrency: true,
                    ),
                    const SizedBox(height: 12),
                    _buildTargetSection(
                      title: "2. Thu Nợ: Mục tiêu Tỷ lệ đúng hạn (%)",
                      icon: Icons.account_balance_wallet_outlined,
                      iconColor: Colors.orange.shade800,
                      controllers: debtControllers,
                    ),
                    const SizedBox(height: 12),
                    _buildTargetSection(
                      title: "3. Kế Hoạch: Mục tiêu Tỷ lệ đúng hạn (%)",
                      icon: Icons.assignment_turned_in_outlined,
                      iconColor: Colors.blue.shade700,
                      controllers: planControllers,
                    ),
                    const SizedBox(height: 12),
                    _buildTargetSection(
                      title: "4. Sản Xuất: Mục tiêu Tỷ lệ hoàn thành (%)",
                      icon: Icons.precision_manufacturing_outlined,
                      iconColor: Colors.purple.shade700,
                      controllers: prodControllers,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),

            // Nút bấm hành động
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: isSaving ? null : () => Navigator.pop(context),
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                  ),
                  child: const Text(
                    "Hủy",
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: Colors.black54,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: themeController.buttonColor.value,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
                  ),
                  onPressed: isSaving ? null : _save,
                  child:
                      isSaving
                          ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                          )
                          : const Text(
                            "Lưu Mục Tiêu",
                            style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                          ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTargetSection({
    required String title,
    required IconData icon,
    required Color iconColor,
    required List<TextEditingController> controllers,
    bool isCurrency = false,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: 0.08),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(9)),
            ),
            child: Row(
              children: [
                Icon(icon, size: 16, color: iconColor),
                const SizedBox(width: 6),
                Text(
                  title,
                  style: GoogleFonts.inter(
                    fontWeight: FontWeight.bold,
                    fontSize: 13.5,
                    color: Colors.black87,
                  ),
                ),
              ],
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.all(10),
            child: Row(
              children: List.generate(12, (i) {
                return Container(
                  width: isCurrency ? 90 : 70,
                  margin: const EdgeInsets.only(right: 6),
                  child: Column(
                    children: [
                      Text(
                        "T${i + 1}",
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                      ),
                      const SizedBox(height: 4),
                      TextField(
                        controller: controllers[i],
                        keyboardType: TextInputType.number,
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 12.5),
                        decoration: InputDecoration(
                          isDense: true,
                          fillColor: Colors.grey.shade50,
                          filled: true,
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(6)),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ),
          ),
        ],
      ),
    );
  }
}

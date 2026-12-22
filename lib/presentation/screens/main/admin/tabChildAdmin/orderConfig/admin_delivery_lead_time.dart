import "package:dongtam/data/controller/system_config_controller.dart";
import "package:dongtam/data/controller/theme_controller.dart";
import "package:dongtam/data/controller/user_controller.dart";
import "package:dongtam/data/models/admin/delivery_lead_time_model.dart";
import "package:dongtam/presentation/components/shared/animation/animated_button.dart";
import "package:dongtam/presentation/components/shared/other/dialog_shared.dart";
import "package:dongtam/service/admin/admin_service.dart";
import "package:dongtam/utils/handleError/api_exception.dart";
import "package:dongtam/utils/handleError/show_snack_bar.dart";
import "package:flutter/material.dart";
import "package:get/get.dart";
import "package:google_fonts/google_fonts.dart";

class AdminDeliveryLeadTime extends StatefulWidget {
  const AdminDeliveryLeadTime({super.key});

  @override
  State<AdminDeliveryLeadTime> createState() => _AdminDeliveryLeadTimeState();
}

class _AdminDeliveryLeadTimeState extends State<AdminDeliveryLeadTime> {
  final themeController = Get.find<ThemeController>();
  final userController = Get.find<UserController>();

  List<DeliveryLeadTimeModel> _items = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final list = await AdminService().getDeliveryLeadTimes();
      if (!mounted) return;
      setState(() {
        _items = list;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      showSnackBarError(context, "Không thể tải bảng định mức ngày giao hàng");
    }
  }

  Future<void> _syncController() async {
    if (Get.isRegistered<SystemConfigController>()) {
      await Get.find<SystemConfigController>().refreshDeliveryLeadTimes();
    }
  }

  Future<void> _showUpsertDialog({DeliveryLeadTimeModel? existing}) async {
    final isEdit = existing != null;
    String category = existing?.category ?? "PAPER";
    final layerController = TextEditingController(
      text: existing?.layerCount?.toString() ?? "",
    );
    final minDaysController = TextEditingController(
      text: existing?.minDays.toString() ?? "",
    );
    final noteController = TextEditingController(text: existing?.note ?? "");
    bool isActive = existing?.isActive ?? true;
    final formKey = GlobalKey<FormState>();

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogCtx) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            return AlertDialog(
              backgroundColor: Colors.white,
              title: Text(
                isEdit ? "Cập Nhật Định Mức Giao Hàng" : "Thêm Định Mức Giao Hàng",
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
              ),
              content: SizedBox(
                width: 440,
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      DropdownButtonFormField<String>(
                        initialValue: category,
                        decoration: const InputDecoration(
                          labelText: "Loại định mức",
                          border: OutlineInputBorder(),
                        ),
                        items: const [
                          DropdownMenuItem(value: "PAPER", child: Text("Giấy tấm (theo số lớp)")),
                          DropdownMenuItem(value: "BOX", child: Text("Làm thùng (cộng thêm)")),
                        ],
                        onChanged:
                            isEdit
                                ? null
                                : (val) {
                                  if (val != null) {
                                    setDialogState(() {
                                      category = val;
                                      if (category == "BOX") layerController.clear();
                                    });
                                  }
                                },
                      ),
                      const SizedBox(height: 12),
                      if (category == "PAPER") ...[
                        TextFormField(
                          controller: layerController,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: "Số lớp giấy (VD: 2, 3, 5, 7)",
                            border: OutlineInputBorder(),
                          ),
                          validator: (v) {
                            final parsed = int.tryParse((v ?? "").trim());
                            if (parsed == null || parsed <= 0) {
                              return "Vui lòng nhập số lớp > 0";
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 12),
                      ],
                      TextFormField(
                        controller: minDaysController,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText:
                              category == "BOX"
                                  ? "Số ngày cộng thêm khi làm thùng"
                                  : "Số ngày giao hàng tối thiểu",
                          border: const OutlineInputBorder(),
                        ),
                        validator: (v) {
                          final parsed = int.tryParse((v ?? "").trim());
                          if (parsed == null || parsed < 0) {
                            return "Vui lòng nhập số ngày nguyên >= 0";
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: noteController,
                        decoration: const InputDecoration(
                          labelText: "Ghi chú (tùy chọn)",
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 8),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text("Đang áp dụng"),
                        value: isActive,
                        onChanged: (val) => setDialogState(() => isActive = val),
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogCtx),
                  child: const Text("Hủy", style: TextStyle(color: Colors.black)),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: themeController.buttonColor.value,
                  ),
                  onPressed: () async {
                    if (!formKey.currentState!.validate()) return;

                    final payload = {
                      "category": category,
                      "layerCount":
                          category == "PAPER" ? int.parse(layerController.text.trim()) : null,
                      "minDays": int.parse(minDaysController.text.trim()),
                      "isActive": isActive,
                      "note": noteController.text.trim(),
                    };

                    try {
                      if (isEdit) {
                        await AdminService().updateDeliveryLeadTime(
                          leadTimeId: existing.leadTimeId!,
                          data: payload,
                        );
                      } else {
                        await AdminService().createDeliveryLeadTime(data: payload);
                      }

                      if (!dialogCtx.mounted) return;
                      Navigator.pop(dialogCtx);
                      await _loadData();
                      await _syncController();
                      if (!mounted) return;
                      showSnackBarSuccess(
                        context,
                        isEdit
                            ? "Cập nhật định mức ngày giao hàng thành công"
                            : "Thêm định mức ngày giao hàng thành công",
                      );
                    } on ApiException catch (e) {
                      if (mounted) {
                        showSnackBarError(context, e.message ?? "Lưu định mức thất bại");
                      }
                    } catch (_) {
                      if (mounted) showSnackBarError(context, "Không thể lưu định mức");
                    }
                  },
                  child: const Text("Lưu", style: TextStyle(color: Colors.white)),
                ),
              ],
            );
          },
        );
      },
    );

    layerController.dispose();
    minDaysController.dispose();
    noteController.dispose();
  }

  Future<void> _handleDelete(DeliveryLeadTimeModel item) async {
    if (item.leadTimeId == null) return;
    await showDeleteConfirmHelper(
      context: context,
      title: "⚠️ Xác nhận xóa",
      content:
          item.category == "BOX"
              ? "Bạn có chắc chắn muốn xóa định mức thời gian làm thùng?"
              : "Bạn có chắc chắn muốn xóa định mức giấy ${item.layerCount} lớp?",
      onDelete: () async {
        await AdminService().deleteDeliveryLeadTime(leadTimeId: item.leadTimeId!);
      },
      onSuccess: () async {
        await _loadData();
        await _syncController();
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isAdmin = userController.hasAnyRole(roles: ["admin"]);
    final paperItems = _items.where((e) => e.category == "PAPER").toList();
    final boxItem = _items.where((e) => e.category == "BOX").firstOrNull;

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
                  "ĐỊNH MỨC SỐ NGÀY GIAO HÀNG TỐI THIỂU",
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 22,
                    color: themeController.currentColor.value,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  "Tính đủ 24 giờ/ngày làm việc (không tính Chủ Nhật). Đơn có làm thùng (isBox) sẽ cộng thêm thời gian làm thùng vào định mức giấy tấm.",
                  style: GoogleFonts.inter(fontSize: 13, color: Colors.blueGrey.shade700),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                if (isAdmin)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      AnimatedButton(
                        onPressed: () => _showUpsertDialog(),
                        label: "Thêm Định Mức",
                        icon: Icons.add,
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
                      : _items.isEmpty
                      ? const Center(
                        child: Text(
                          "Chưa có cấu hình định mức ngày giao hàng nào",
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                        ),
                      )
                      : SingleChildScrollView(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // Box summary banner
                            Container(
                              padding: const EdgeInsets.all(14),
                              margin: const EdgeInsets.only(bottom: 16),
                              decoration: BoxDecoration(
                                color: const Color(0xFFEFF6FF),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: const Color(0xFF93C5FD)),
                              ),
                              child: Row(
                                children: [
                                  const Icon(Icons.inventory_2_outlined, color: Color(0xFF1D4ED8)),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          "Thời gian cộng thêm cho đơn Làm Thùng (isBox)",
                                          style: GoogleFonts.inter(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 15,
                                            color: const Color(0xFF1E3A8A),
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          boxItem == null
                                              ? "Chưa cấu hình (mặc định +0 ngày)"
                                              : "+${boxItem.minDays} ngày (${boxItem.isActive ? 'Đang áp dụng' : 'Tạm tắt'})${boxItem.note != null && boxItem.note!.isNotEmpty ? ' • ${boxItem.note}' : ''}",
                                          style: GoogleFonts.inter(
                                            fontSize: 13.5,
                                            color: const Color(0xFF1E40AF),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  if (isAdmin && boxItem != null) ...[
                                    IconButton(
                                      tooltip: "Chỉnh sửa",
                                      icon: const Icon(Icons.edit, color: Colors.blue),
                                      onPressed: () => _showUpsertDialog(existing: boxItem),
                                    ),
                                    IconButton(
                                      tooltip: "Xóa",
                                      icon: const Icon(Icons.delete, color: Colors.red),
                                      onPressed: () => _handleDelete(boxItem),
                                    ),
                                  ],
                                ],
                              ),
                            ),

                            // Paper lead times table
                            DataTable(
                              headingRowColor: WidgetStateProperty.all(Colors.grey.shade100),
                              border: TableBorder.all(color: Colors.grey.shade300),
                              columns: [
                                const DataColumn(
                                  label: Text(
                                    "Số Lớp Giấy",
                                    style: TextStyle(fontWeight: FontWeight.bold),
                                  ),
                                ),
                                const DataColumn(
                                  label: Text(
                                    "Tối Thiểu Giấy Tấm (Ngày)",
                                    style: TextStyle(fontWeight: FontWeight.bold),
                                  ),
                                ),
                                const DataColumn(
                                  label: Text(
                                    "Tổng Nếu Làm Thùng (Ngày)",
                                    style: TextStyle(fontWeight: FontWeight.bold),
                                  ),
                                ),
                                const DataColumn(
                                  label: Text(
                                    "Trạng Thái",
                                    style: TextStyle(fontWeight: FontWeight.bold),
                                  ),
                                ),
                                const DataColumn(
                                  label: Text(
                                    "Ghi Chú",
                                    style: TextStyle(fontWeight: FontWeight.bold),
                                  ),
                                ),
                                if (isAdmin)
                                  const DataColumn(
                                    label: Text(
                                      "Thao Tác",
                                      style: TextStyle(fontWeight: FontWeight.bold),
                                    ),
                                  ),
                              ],
                              rows:
                                  paperItems.map((item) {
                                    final extraBox =
                                        (boxItem != null && boxItem.isActive) ? boxItem.minDays : 0;
                                    final totalWithBox = item.minDays + extraBox;

                                    return DataRow(
                                      cells: [
                                        DataCell(Text("${item.layerCount ?? '-'} lớp")),
                                        DataCell(Text("${item.minDays} ngày")),
                                        DataCell(
                                          Text(
                                            "$totalWithBox ngày${extraBox > 0 ? ' (${item.minDays} + $extraBox)' : ''}",
                                          ),
                                        ),
                                        DataCell(
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 8,
                                              vertical: 4,
                                            ),
                                            decoration: BoxDecoration(
                                              color:
                                                  item.isActive
                                                      ? Colors.green.shade50
                                                      : Colors.grey.shade200,
                                              borderRadius: BorderRadius.circular(12),
                                            ),
                                            child: Text(
                                              item.isActive ? "Đang áp dụng" : "Tạm tắt",
                                              style: TextStyle(
                                                color:
                                                    item.isActive
                                                        ? Colors.green.shade800
                                                        : Colors.grey.shade700,
                                                fontWeight: FontWeight.w600,
                                                fontSize: 12,
                                              ),
                                            ),
                                          ),
                                        ),
                                        DataCell(Text(item.note ?? "")),
                                        if (isAdmin)
                                          DataCell(
                                            Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                IconButton(
                                                  tooltip: "Chỉnh sửa",
                                                  icon: const Icon(
                                                    Icons.edit,
                                                    color: Colors.blue,
                                                    size: 20,
                                                  ),
                                                  onPressed:
                                                      () => _showUpsertDialog(existing: item),
                                                ),
                                                IconButton(
                                                  tooltip: "Xóa",
                                                  icon: const Icon(
                                                    Icons.delete,
                                                    color: Colors.red,
                                                    size: 20,
                                                  ),
                                                  onPressed: () => _handleDelete(item),
                                                ),
                                              ],
                                            ),
                                          ),
                                      ],
                                    );
                                  }).toList(),
                            ),
                          ],
                        ),
                      ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _loadData,
        backgroundColor: themeController.buttonColor.value,
        child: const Icon(Icons.refresh, color: Colors.white),
      ),
    );
  }
}

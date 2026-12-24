import 'package:dongtam/data/controller/system_config_controller.dart';
import 'package:dongtam/data/controller/theme_controller.dart';
import 'package:dongtam/data/controller/user_controller.dart';
import 'package:dongtam/data/models/admin/delivery_lead_time_model.dart';
import 'package:dongtam/presentation/components/shared/animation/animated_button.dart';
import 'package:dongtam/service/admin/admin_service.dart';
import 'package:dongtam/utils/handleError/api_exception.dart';
import 'package:dongtam/utils/handleError/show_snack_bar.dart';
import 'package:dongtam/utils/helper/style_table.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:material_symbols_icons/material_symbols_icons.dart';

class AdminDeliveryLeadTime extends StatefulWidget {
  const AdminDeliveryLeadTime({super.key});

  @override
  State<AdminDeliveryLeadTime> createState() => _AdminDeliveryLeadTimeState();
}

class _AdminDeliveryLeadTimeState extends State<AdminDeliveryLeadTime> {
  late Future<List<DeliveryLeadTimeModel>> futureLeadTime;

  final userController = Get.find<UserController>();
  final themeController = Get.find<ThemeController>();

  bool selectedAll = false;
  List<int> isSelected = [];
  List<DeliveryLeadTimeModel> tableData = [];
  List<DeliveryLeadTimeModel> draftLeadTimes = [];

  @override
  void initState() {
    super.initState();

    if (userController.canViewAll) {
      loadLeadTimes();
    } else {
      futureLeadTime = Future.error("NO_PERMISSION");
    }
  }

  void loadLeadTimes() {
    setState(() {
      tableData.clear();
      draftLeadTimes.clear();
      isSelected.clear();
      selectedAll = false;
      futureLeadTime = AdminService().getDeliveryLeadTimes();
    });
  }

  Future<void> _syncSystemConfig() async {
    if (Get.isRegistered<SystemConfigController>()) {
      await Get.find<SystemConfigController>().refreshDeliveryLeadTimes();
    }
  }

  String _categoryLabel(String category) {
    switch (category) {
      case "BOX":
        return "Thùng/Hộp";
      case "ROLL_PAPER":
        return "Giấy Quấn Cuồn";
      default:
        return "Giấy tấm";
    }
  }

  CheckboxThemeData _buildCheckboxTheme() {
    return CheckboxThemeData(
      fillColor: WidgetStateProperty.resolveWith<Color>((states) {
        if (states.contains(WidgetState.selected)) {
          return Colors.red;
        }
        return Colors.white;
      }),
      checkColor: WidgetStateProperty.all<Color>(Colors.white),
      side: const BorderSide(color: Colors.black, width: 1),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool isAccept = userController.hasAnyRole(roles: ["admin"]);

    return Scaffold(
      backgroundColor: themeController.backgroundColor.value,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // title & buttons
          Container(padding: const EdgeInsets.all(12), child: _buildHeaderBar(isAccept)),

          // table
          Expanded(
            child: Container(
              width: double.infinity,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
              ),
              child: _buildTableSection(isAccept),
            ),
          ),
        ],
      ),
      floatingActionButton: Obx(
        () =>
            userController.canViewAll
                ? FloatingActionButton(
                  onPressed: loadLeadTimes,
                  backgroundColor: themeController.buttonColor.value,
                  child: const Icon(Icons.refresh, color: Colors.white),
                )
                : const SizedBox.shrink(),
      ),
    );
  }

  Widget _buildHeaderBar(bool isAccept) {
    return Column(
      children: [
        Text(
          "ĐỊNH MỨC NGÀY GIAO HÀNG",
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 22,
            color: themeController.currentColor.value,
          ),
        ),
        const SizedBox(height: 8),

        if (isAccept)
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const SizedBox(),

              Row(
                children: [
                  // add
                  AnimatedButton(
                    onPressed: () {
                      setState(() {
                        final newRow = DeliveryLeadTimeModel(
                          leadTimeId: null,
                          category: "PAPER",
                          layerCount: null,
                          minDays: 0,
                          isActive: true,
                          isDraft: true,
                        );

                        tableData.insert(0, newRow);
                        draftLeadTimes.add(newRow);
                      });
                    },
                    label: "Thêm dòng",
                    icon: Icons.add,
                    backgroundColor: themeController.buttonColor,
                  ),
                  const SizedBox(width: 10),

                  // save
                  AnimatedButton(
                    onPressed: _handleSaveChanges,
                    label: "Lưu Thay Đổi",
                    icon: Symbols.save,
                    backgroundColor: themeController.buttonColor,
                  ),
                  const SizedBox(width: 10),

                  // delete
                  AnimatedButton(
                    onPressed: isSelected.isNotEmpty ? _showDeleteDialog : null,
                    label: "Xóa",
                    icon: Icons.delete,
                    backgroundColor: const Color(0xffEA4346),
                  ),
                ],
              ),
            ],
          ),
      ],
    );
  }

  Future<void> _handleSaveChanges() async {
    final draftRows = tableData.where((e) => e.isDraft && e.leadTimeId == null).toList();
    final rowsToUpdate =
        tableData.where((e) => e.leadTimeId != null && isSelected.contains(e.leadTimeId)).toList();

    for (final e in draftRows) {
      if (e.category == "PAPER" && (e.layerCount == null || e.layerCount! <= 0)) {
        showSnackBarError(context, "Vui lòng nhập số lớp giấy (> 0) cho dòng Giấy tấm");
        return;
      }
      if (e.minDays < 0) {
        showSnackBarError(context, "Số ngày tối thiểu phải >= 0");
        return;
      }
    }

    for (final e in rowsToUpdate) {
      if (e.category == "PAPER" && (e.layerCount == null || e.layerCount! <= 0)) {
        showSnackBarError(context, "Số lớp giấy phải > 0");
        return;
      }
      if (e.minDays < 0) {
        showSnackBarError(context, "Số ngày tối thiểu phải >= 0");
        return;
      }
    }

    if (draftRows.isEmpty && rowsToUpdate.isEmpty) {
      showSnackBarError(context, "Chưa chọn dòng cần cập nhật");
      return;
    }

    try {
      for (final e in draftRows) {
        await AdminService().createDeliveryLeadTime(data: e.toJson());
      }

      for (final e in rowsToUpdate) {
        await AdminService().updateDeliveryLeadTime(leadTimeId: e.leadTimeId!, data: e.toJson());
      }

      loadLeadTimes();
      await _syncSystemConfig();

      if (mounted) {
        showSnackBarSuccess(context, "Đã lưu thay đổi thành công");
      }
    } on ApiException catch (e) {
      if (mounted) {
        showSnackBarError(context, e.message ?? "Lưu thay đổi thất bại");
      }
    } catch (_) {
      if (mounted) {
        showSnackBarError(context, "Có lỗi xảy ra, vui lòng thử lại");
      }
    }
  }

  void _showDeleteDialog() {
    showDialog(
      context: context,
      builder: (dialogContext) {
        bool isDeleting = false;

        return StatefulBuilder(
          builder: (ctx, setStateDialog) {
            return AlertDialog(
              backgroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              title: const Row(
                children: [
                  Icon(Icons.warning_amber_rounded, color: Colors.red, size: 30),
                  SizedBox(width: 8),
                  Text("Xác nhận xoá", style: TextStyle(fontWeight: FontWeight.bold)),
                ],
              ),
              content:
                  isDeleting
                      ? const Row(
                        children: [
                          CircularProgressIndicator(strokeWidth: 2),
                          SizedBox(width: 12),
                          Text("Đang xoá..."),
                        ],
                      )
                      : const Text('Bạn có chắc chắn muốn xoá?', style: TextStyle(fontSize: 16)),
              actions:
                  isDeleting
                      ? []
                      : [
                        TextButton(
                          onPressed: () => Navigator.pop(dialogContext),
                          child: const Text(
                            "Huỷ",
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Colors.black54,
                            ),
                          ),
                        ),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xffEA4346),
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          ),
                          onPressed: () async {
                            setStateDialog(() => isDeleting = true);

                            try {
                              for (int id in List<int>.from(isSelected)) {
                                await AdminService().deleteDeliveryLeadTime(leadTimeId: id);
                              }

                              if (dialogContext.mounted) {
                                Navigator.pop(dialogContext);
                              }
                              loadLeadTimes();
                              await _syncSystemConfig();

                              if (mounted) {
                                showSnackBarSuccess(context, 'Xoá thành công');
                              }
                            } on ApiException catch (e) {
                              if (dialogContext.mounted) {
                                Navigator.pop(dialogContext);
                              }
                              if (mounted) {
                                showSnackBarError(context, e.message ?? "Xoá thất bại");
                              }
                            } catch (_) {
                              if (dialogContext.mounted) {
                                Navigator.pop(dialogContext);
                              }
                              if (mounted) {
                                showSnackBarError(context, "Có lỗi xảy ra khi xoá");
                              }
                            }
                          },
                          child: const Text(
                            "Xoá",
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                          ),
                        ),
                      ],
            );
          },
        );
      },
    );
  }

  Widget _buildTableSection(bool isAccept) {
    return FutureBuilder<List<DeliveryLeadTimeModel>>(
      future: futureLeadTime,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        } else if (snapshot.hasError) {
          if (snapshot.error.toString().contains("NO_PERMISSION")) {
            return const Center(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.lock_outline, color: Colors.redAccent, size: 35),
                  SizedBox(width: 8),
                  Text(
                    "Bạn không có quyền xem chức năng này",
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 26,
                      color: Colors.redAccent,
                    ),
                  ),
                ],
              ),
            );
          }
          return Center(child: Text("Lỗi: ${snapshot.error}"));
        }

        if (snapshot.hasData && tableData.isEmpty) {
          tableData =
              snapshot.data!
                  .map(
                    (e) => DeliveryLeadTimeModel(
                      leadTimeId: e.leadTimeId,
                      category: e.category,
                      layerCount: e.layerCount,
                      minDays: e.minDays,
                      isActive: e.isActive,
                      isDraft: false,
                    ),
                  )
                  .toList();
        }

        if (tableData.isEmpty) {
          return const Center(
            child: Text(
              "Chưa có định mức nào",
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 22),
            ),
          );
        }

        final existingCount = tableData.where((e) => e.leadTimeId != null).length;

        return SingleChildScrollView(
          scrollDirection: Axis.vertical,
          child: DataTable(
            columnSpacing: 25,
            headingRowColor: WidgetStatePropertyAll(themeController.currentColor.value),
            columns: [
              DataColumn(
                label: Theme(
                  data: Theme.of(context).copyWith(checkboxTheme: _buildCheckboxTheme()),
                  child: Checkbox(
                    value: selectedAll,
                    onChanged: (value) {
                      setState(() {
                        selectedAll = value ?? false;
                        if (selectedAll) {
                          isSelected = tableData.map((e) => e.leadTimeId).whereType<int>().toList();
                        } else {
                          isSelected.clear();
                        }
                      });
                    },
                  ),
                ),
              ),
              DataColumn(label: styleText("Loại Định Mức")),
              DataColumn(label: styleText("Số Lớp Giấy")),
              DataColumn(label: styleText("Số Ngày Tối Thiểu")),
              DataColumn(label: styleText("Áp Dụng")),
            ],
            rows: List<DataRow>.generate(tableData.length, (index) {
              final item = tableData[index];
              final isPaper = item.category == "PAPER";

              return DataRow(
                key: ValueKey(item.leadTimeId ?? item.hashCode),
                color:
                    item.leadTimeId == null
                        ? WidgetStateProperty.all(Colors.yellow.withValues(alpha: 0.2))
                        : null,
                cells: [
                  DataCell(
                    Theme(
                      data: Theme.of(context).copyWith(checkboxTheme: _buildCheckboxTheme()),
                      child: Checkbox(
                        value: item.leadTimeId != null && isSelected.contains(item.leadTimeId),
                        onChanged:
                            item.leadTimeId == null
                                ? null
                                : (val) {
                                  setState(() {
                                    if (val == true) {
                                      isSelected.add(item.leadTimeId!);
                                    } else {
                                      isSelected.remove(item.leadTimeId);
                                    }
                                    selectedAll =
                                        existingCount > 0 && isSelected.length == existingCount;
                                  });
                                },
                      ),
                    ),
                  ),
                  DataCell(
                    item.isDraft
                        ? DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            value: item.category,
                            items: const [
                              DropdownMenuItem(value: "PAPER", child: Text("Giấy tấm")),
                              DropdownMenuItem(value: "BOX", child: Text("Thùng/Hộp")),
                              DropdownMenuItem(value: "ROLL_PAPER", child: Text("Giấy Quấn Cuồn")),
                            ],
                            onChanged:
                                isAccept
                                    ? (val) {
                                      if (val == null) return;
                                      setState(() {
                                        item.category = val;
                                        if (val == "ROLL_PAPER") {
                                          item.layerCount = 2;
                                        } else if (val == "BOX") {
                                          item.layerCount = null;
                                        }
                                      });
                                    }
                                    : null,
                          ),
                        )
                        : Text(
                          _categoryLabel(item.category),
                          style: const TextStyle(fontSize: 15),
                        ),
                  ),
                  DataCell(
                    !isPaper
                        ? Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                          child: Text(
                            item.category == "ROLL_PAPER" ? "2" : "-",
                            style: const TextStyle(fontSize: 15),
                          ),
                        )
                        : styleCellAdmin(
                          text: item.layerCount?.toString() ?? "",
                          onChanged:
                              isAccept
                                  ? (value) {
                                    setState(() {
                                      item.layerCount = int.tryParse(value.trim());
                                    });
                                  }
                                  : null,
                        ),
                  ),
                  DataCell(
                    styleCellAdmin(
                      text: item.minDays.toString(),
                      onChanged:
                          isAccept
                              ? (value) {
                                setState(() {
                                  item.minDays = int.tryParse(value.trim()) ?? 0;
                                });
                              }
                              : null,
                    ),
                  ),
                  DataCell(
                    Checkbox(
                      value: item.isActive,
                      onChanged:
                          isAccept
                              ? (val) {
                                setState(() {
                                  item.isActive = val ?? true;
                                });
                              }
                              : null,
                    ),
                  ),
                ],
              );
            }),
          ),
        );
      },
    );
  }
}

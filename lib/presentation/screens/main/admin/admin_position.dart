import 'package:dongtam/data/controller/theme_controller.dart';
import 'package:dongtam/data/controller/user_controller.dart';
import 'package:dongtam/data/models/admin/admin_position_model.dart';
import 'package:dongtam/presentation/components/shared/animation/animated_button.dart';
import 'package:dongtam/presentation/components/shared/other/dialog_shared.dart';
import 'package:dongtam/service/admin/admin_service.dart';
import 'package:dongtam/utils/handleError/api_exception.dart';
import 'package:dongtam/utils/handleError/show_snack_bar.dart';
import 'package:dongtam/utils/helper/style_table.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:material_symbols_icons/material_symbols_icons.dart';

class AdminPosition extends StatefulWidget {
  const AdminPosition({super.key});

  @override
  State<AdminPosition> createState() => _AdminPositionState();
}

class _AdminPositionState extends State<AdminPosition> {
  late Future<List<AdminPositionModel>> futurePositions;

  final userController = Get.find<UserController>();
  final themeController = Get.find<ThemeController>();

  bool selectedAll = false;
  List<int> isSelected = [];
  List<AdminPositionModel> tableData = [];

  @override
  void initState() {
    super.initState();

    if (userController.hasAnyRole(roles: ["admin"])) {
      loadPositions();
    } else {
      futurePositions = Future.error("NO_PERMISSION");
    }
  }

  void loadPositions() {
    setState(() {
      tableData.clear();
      isSelected.clear();
      selectedAll = false;
      futurePositions = AdminService().getCompanyPositions();
    });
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
    final bool isAdmin = userController.hasAnyRole(roles: ["admin"]);

    return Scaffold(
      backgroundColor: themeController.backgroundColor.value,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(padding: const EdgeInsets.all(12), child: _buildHeaderBar(isAdmin)),
          Expanded(
            child: Container(
              width: double.infinity,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
              ),
              child: _buildTableSection(isAdmin),
            ),
          ),
        ],
      ),
      floatingActionButton: Obx(
        () =>
            isAdmin
                ? FloatingActionButton(
                  onPressed: loadPositions,
                  backgroundColor: themeController.buttonColor.value,
                  child: const Icon(Icons.refresh, color: Colors.white),
                )
                : const SizedBox.shrink(),
      ),
    );
  }

  Widget _buildHeaderBar(bool isAdmin) {
    return Column(
      children: [
        Text(
          "QUẢN LÝ CHỨC VỤ CÔNG TY",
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
                onPressed: () {
                  setState(() {
                    tableData.insert(
                      0,
                      AdminPositionModel(
                        positionId: null,
                        positionName: "",
                        department: "",
                        isMachineLeader: false,
                        isActive: true,
                        isDraft: true,
                      ),
                    );
                  });
                },
                label: "Thêm dòng",
                icon: Icons.add,
                backgroundColor: themeController.buttonColor,
              ),
              const SizedBox(width: 10),
              AnimatedButton(
                onPressed: _handleSaveChanges,
                label: "Lưu Thay Đổi",
                icon: Symbols.save,
                backgroundColor: themeController.buttonColor,
              ),
              const SizedBox(width: 10),
              AnimatedButton(
                onPressed:
                    isSelected.isNotEmpty
                        ? () async {
                          await showDeleteConfirmHelper(
                            context: context,
                            title: "⚠️ Xác nhận xoá",
                            content: "Bạn có chắc chắn muốn xoá ${isSelected.length} chức vụ đã chọn?",
                            onDelete: () async {
                              await AdminService().deleteCompanyPositions(
                                positionIds: List<int>.from(isSelected),
                              );
                            },
                            onSuccess: loadPositions,
                          );
                        }
                        : null,
                label: "Xóa",
                icon: Icons.delete,
                backgroundColor: const Color(0xffEA4346),
              ),
            ],
          ),
      ],
    );
  }

  Future<void> _handleSaveChanges() async {
    final draftRows = tableData.where((e) => e.isDraft && e.positionId == null).toList();
    final rowsToUpdate =
        tableData.where((e) => e.positionId != null && isSelected.contains(e.positionId)).toList();

    if (draftRows.isEmpty && rowsToUpdate.isEmpty) {
      showSnackBarError(context, "Chưa có dòng mới hoặc dòng được chọn để lưu");
      return;
    }

    for (final row in [...draftRows, ...rowsToUpdate]) {
      if (row.positionName.trim().isEmpty || row.department.trim().isEmpty) {
        showSnackBarError(context, "Vui lòng nhập đầy đủ Tên Chức Vụ và Bộ Phận");
        return;
      }
    }

    try {
      for (final row in draftRows) {
        await AdminService().createCompanyPosition(data: row.toJson());
      }

      for (final row in rowsToUpdate) {
        await AdminService().updateCompanyPosition(
          positionId: row.positionId!,
          data: row.toJson(),
        );
      }

      loadPositions();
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

  Widget _buildTableSection(bool isAdmin) {
    return FutureBuilder<List<AdminPositionModel>>(
      future: futurePositions,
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
                    (e) => AdminPositionModel(
                      positionId: e.positionId,
                      positionName: e.positionName,
                      department: e.department,
                      isMachineLeader: e.isMachineLeader,
                      isActive: e.isActive,
                      isDraft: false,
                    ),
                  )
                  .toList();
        }

        if (tableData.isEmpty) {
          return const Center(
            child: Text(
              "Chưa có chức vụ nào",
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 22),
            ),
          );
        }

        final existingCount = tableData.where((e) => e.positionId != null).length;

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
                          isSelected = tableData.map((e) => e.positionId).whereType<int>().toList();
                        } else {
                          isSelected.clear();
                        }
                      });
                    },
                  ),
                ),
              ),
              DataColumn(label: styleText("Tên Chức Vụ")),
              DataColumn(label: styleText("Bộ Phận")),
              DataColumn(label: styleText("Trưởng Máy")),
            ],
            rows: List<DataRow>.generate(tableData.length, (index) {
              final item = tableData[index];

              return DataRow(
                key: ValueKey(item.positionId ?? item.hashCode),
                color:
                    item.positionId == null
                        ? WidgetStateProperty.all(Colors.yellow.withValues(alpha: 0.2))
                        : null,
                cells: [
                  DataCell(
                    Theme(
                      data: Theme.of(context).copyWith(checkboxTheme: _buildCheckboxTheme()),
                      child: Checkbox(
                        value: item.positionId != null && isSelected.contains(item.positionId),
                        onChanged:
                            item.positionId == null
                                ? null
                                : (val) {
                                  setState(() {
                                    if (val == true) {
                                      isSelected.add(item.positionId!);
                                    } else {
                                      isSelected.remove(item.positionId);
                                    }
                                    selectedAll =
                                        existingCount > 0 && isSelected.length == existingCount;
                                  });
                                },
                      ),
                    ),
                  ),
                  DataCell(
                    styleCellAdmin(
                      text: item.positionName,
                      keyboardType: TextInputType.text,
                      onChanged:
                          isAdmin
                              ? (value) {
                                setState(() {
                                  item.positionName = value;
                                });
                              }
                              : null,
                    ),
                  ),
                  DataCell(
                    styleCellAdmin(
                      text: item.department,
                      keyboardType: TextInputType.text,
                      onChanged:
                          isAdmin
                              ? (value) {
                                setState(() {
                                  item.department = value;
                                });
                              }
                              : null,
                    ),
                  ),
                  DataCell(
                    Checkbox(
                      value: item.isMachineLeader,
                      activeColor: Colors.green,
                      checkColor: Colors.white,
                      onChanged:
                          isAdmin
                              ? (val) {
                                setState(() {
                                  item.isMachineLeader = val ?? false;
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

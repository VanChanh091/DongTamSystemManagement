import "dart:io";

import "package:dongtam/data/models/employee/employee_company_info.dart";
import "package:dongtam/presentation/components/shared/other/dialog_shared.dart";
import "package:dongtam/service/employee_service.dart";
import "package:dongtam/utils/handleError/show_snack_bar.dart";
import "package:dongtam/utils/logger/app_logger.dart";
import "package:dongtam/utils/validation/validation_helper.dart";
import "package:flutter/material.dart";
import "package:intl/intl.dart";

class DialogExportEmployee extends StatefulWidget {
  final VoidCallback onEmployee;

  const DialogExportEmployee({super.key, required this.onEmployee});

  @override
  State<DialogExportEmployee> createState() => _DialogExportEmployeeState();
}

class _DialogExportEmployeeState extends State<DialogExportEmployee> {
  final joinDateController = TextEditingController();
  String selectedStatus = EmployeeCompanyInfoModel.statusWorking;

  DateTime? selectedDate;
  ValueNotifier<String?> selectedOption = ValueNotifier<String?>(null);

  Future<void> pickedDate(BuildContext context) async {
    final DateTime? date = await showDatePicker(
      context: context,
      initialDate: selectedDate ?? DateTime.now(),
      firstDate: DateTime(2019),
      lastDate: DateTime(2100),
      builder: (BuildContext context, Widget? child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: Colors.blue,
              onPrimary: Colors.white,
              onSurface: Colors.black,
            ),
            dialogTheme: const DialogThemeData(backgroundColor: Colors.white),
          ),
          child: child!,
        );
      },
    );

    if (date != null && mounted) {
      setState(() {
        selectedDate = date;
        joinDateController.text = DateFormat("dd/MM/yyyy").format(date);
      });
    }
  }

  void submit() async {
    if (selectedOption.value == null) {
      showSnackBarError(context, "Vui lòng chọn điều kiện xuất file");
      return;
    }

    if (selectedOption.value == "joinDate") {
      if (selectedDate == null) {
        showSnackBarError(context, "Vui lòng chọn thời gian");
        return;
      }
    }

    try {
      final File? file = await runWithLoadingDialog<File?>(
        context: context,
        message: "Đang xuất file...",
        task:
            () => EmployeeService().exportExcelEmployee(
              status: selectedOption.value == "status" ? selectedStatus : null,
              joinDate: selectedOption.value == "joinDate" ? selectedDate : null,
              all: selectedOption.value == "all" ? true : false,
            ),
      );

      if (!mounted) return;
      if (file != null) {
        showSnackBarSuccess(context, "Xuất thành công");
      } else {
        showSnackBarError(context, "Xuất file thất bại");
      }

      widget.onEmployee();
      Navigator.of(context).pop();
    } catch (e, s) {
      if (!mounted) return; // check context
      AppLogger.e("Lỗi khi xuất báo cáo", error: e, stackTrace: s);
      showSnackBarError(context, "Lỗi: Không thể xuất dữ liệu");
    }
  }

  @override
  void dispose() {
    super.dispose();
    selectedOption.dispose();
    joinDateController.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: const Text("Xuất File Excel"),
      content: ValueListenableBuilder<String?>(
        valueListenable: selectedOption,
        builder: (context, value, _) {
          return RadioGroup(
            groupValue: value,
            onChanged: (val) {
              if (val != null) selectedOption.value = val;
            },
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                RadioListTile<String>(
                  title: const Text("Tất cả", style: TextStyle(fontSize: 17)),
                  value: "all",
                ),

                RadioListTile<String>(
                  title: const Text("Tình Trạng", style: TextStyle(fontSize: 17)),
                  value: "status",
                ),
                const SizedBox(height: 5),

                if (value == "status") ...[
                  SizedBox(
                    width: 250,
                    child: ValidationHelper.dropdownForTypes<String>(
                      items: EmployeeCompanyInfoModel.statusValues,
                      type: selectedStatus,
                      itemLabelBuilder: EmployeeCompanyInfoModel.statusLabel,
                      onChanged: (val) {
                        if (val == null) return;
                        setState(() {
                          selectedStatus = val;
                        });
                      },
                    ),
                  ),
                ],

                RadioListTile<String>(
                  title: const Text("Ngày vào làm", style: TextStyle(fontSize: 17)),
                  value: "joinDate",
                ),
                const SizedBox(height: 5),

                if (value == "joinDate") ...[
                  Column(
                    children: [
                      SizedBox(
                        width: 250,
                        height: 40,
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                            side: BorderSide(color: Colors.blue.shade400, width: 1.5),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          onPressed: () => pickedDate(context),
                          icon: Icon(Icons.date_range, color: Colors.blue.shade400),
                          label: Text(
                            selectedDate == null
                                ? "Chọn ngày"
                                : DateFormat("dd/MM/yyyy").format(selectedDate!),
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                              color: Colors.blue.shade700,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 5),
                      if (selectedDate == null)
                        const Text(
                          "Chưa chọn thời gian",
                          style: TextStyle(color: Colors.red, fontSize: 13),
                        ),
                    ],
                  ),
                ],
              ],
            ),
          );
        },
      ),

      actions: buildDialogActions(context: context, onConfirm: submit),
    );
  }
}

import "dart:io";
import "package:dongtam/presentation/components/shared/other/dialog_shared.dart";
import "package:dongtam/service/warehouse_service.dart";
import "package:dongtam/utils/handleError/show_snack_bar.dart";
import "package:dongtam/utils/logger/app_logger.dart";
import "package:flutter/material.dart";
import "package:intl/intl.dart";

class DialogExportInventoryWip extends StatefulWidget {
  const DialogExportInventoryWip({super.key});

  @override
  State<DialogExportInventoryWip> createState() => _DialogExportInventoryWipState();
}

class _DialogExportInventoryWipState extends State<DialogExportInventoryWip> {
  ValueNotifier<String?> selectedOption = ValueNotifier<String?>("all");
  DateTime? selectedDate;

  Future<void> pickDate(BuildContext context) async {
    final DateTime? result = await showClosingDateTimePicker(context, initialDate: selectedDate);

    if (result != null) {
      setState(() {
        selectedDate = result;
      });
    }
  }

  void submit() async {
    if (selectedOption.value == "targetDate" && selectedDate == null) {
      showSnackBarError(context, "Vui lòng chọn ngày xuất dữ liệu");
      return;
    }

    try {
      final File? file = await runWithLoadingDialog<File?>(
        context: context,
        message: "Đang xuất file...",
        task: () {
          if (selectedOption.value == "targetDate") {
            return WarehouseService().exportExcelInventoryWip(targetDate: selectedDate);
          } else {
            return WarehouseService().exportExcelInventoryWip();
          }
        },
      );

      if (!mounted) return;
      if (file != null) {
        showSnackBarSuccess(context, "Xuất dữ liệu tồn kho BTP thành công");
      } else {
        showSnackBarError(context, "Xuất file thất bại");
      }

      Navigator.of(context).pop(); // Đóng dialog
    } catch (e, s) {
      if (!mounted) return;
      AppLogger.e("Lỗi khi xuất excel tồn BTP", error: e, stackTrace: s);
      showSnackBarError(context, "Lỗi: Không thể xuất dữ liệu");
    }
  }

  @override
  void dispose() {
    selectedOption.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: const Text("Xuất Dữ Liệu Tồn Kho BTP", style: TextStyle(fontWeight: FontWeight.bold)),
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
                  title: const Text("Toàn bộ tồn kho BTP hiện tại", style: TextStyle(fontSize: 16)),
                  value: "all",
                ),
                RadioListTile<String>(
                  title: const Text("Chốt Tồn Kho BTP", style: TextStyle(fontSize: 16)),
                  value: "targetDate",
                ),
                const SizedBox(height: 10),
                if (value == "targetDate") ...[
                  SizedBox(
                    width: 250,
                    height: 50,
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        side: BorderSide(color: Colors.blue.shade400, width: 1.5),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: () => pickDate(context),
                      icon: Icon(Icons.date_range, color: Colors.blue.shade400),
                      label: Text(
                        selectedDate == null
                            ? "Chọn ngày"
                            : DateFormat("dd/MM/yyyy HH:mm").format(selectedDate!),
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
                      "Chưa chọn ngày chốt tồn BTP",
                      style: TextStyle(color: Colors.red, fontSize: 13),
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

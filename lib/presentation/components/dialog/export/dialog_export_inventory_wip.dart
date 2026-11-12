import "dart:io";
import "package:dongtam/presentation/components/shared/other/dialog_shared.dart";
import "package:dongtam/service/warehouse_service.dart";
import "package:dongtam/utils/handleError/show_snack_bar.dart";
import "package:dongtam/utils/helper/picker_date_helper.dart";
import "package:dongtam/utils/logger/app_logger.dart";
import "package:flutter/material.dart";

class DialogExportInventoryWip extends StatefulWidget {
  const DialogExportInventoryWip({super.key});

  @override
  State<DialogExportInventoryWip> createState() => _DialogExportInventoryWipState();
}

class _DialogExportInventoryWipState extends State<DialogExportInventoryWip> {
  ValueNotifier<String?> selectedOption = ValueNotifier<String?>("all");
  DateTimeRange? selectedRange;

  void submit() async {
    try {
      if (selectedOption.value == "dateRange" && selectedRange == null) {
        showSnackBarError(context, "Vui lòng chọn khoảng thời gian");
        return;
      }

      showLoadingDialog(context);

      File? file;
      if (selectedOption.value == "dateRange") {
        file = await WarehouseService().exportExcelInventoryWip(
          fromDate: selectedRange?.start,
          toDate: selectedRange?.end,
        );
      } else {
        file = await WarehouseService().exportExcelInventoryWip();
      }

      if (!mounted) return;
      Navigator.of(context).pop(); // Đóng loading

      if (file != null) {
        showSnackBarSuccess(context, "Xuất dữ liệu tồn kho BTP thành công");
      } else {
        showSnackBarError(context, "Xuất file thất bại");
      }

      if (!mounted) return;
      Navigator.of(context).pop(); // Đóng dialog
    } catch (e, s) {
      if (!mounted) return;
      Navigator.of(context).pop(); // Đóng loading nếu còn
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
                  title: const Text("Lọc theo thời gian", style: TextStyle(fontSize: 16)),
                  value: "dateRange",
                ),
                const SizedBox(height: 10),
                if (value == "dateRange") ...[
                  PickerDateHelper(
                    width: 260,
                    height: 48,
                    startDate: selectedRange?.start,
                    endDate: selectedRange?.end,
                    hintText: "Chọn khoảng thời gian",
                    onDateRangeChanged: (range) {
                      setState(() {
                        selectedRange = range;
                      });
                    },
                  ),
                  const SizedBox(height: 5),
                  if (selectedRange == null)
                    const Text(
                      "Chưa chọn khoảng thời gian",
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

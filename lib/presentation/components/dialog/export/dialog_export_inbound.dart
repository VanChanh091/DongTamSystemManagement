import "dart:io";

import "package:dongtam/presentation/components/shared/other/dialog_shared.dart";
import "package:dongtam/service/warehouse_service.dart";
import "package:dongtam/utils/handleError/show_snack_bar.dart";
import "package:dongtam/utils/helper/picker_date_helper.dart";
import "package:dongtam/utils/logger/app_logger.dart";
import "package:flutter/material.dart";

class DialogExportInbound extends StatefulWidget {
  const DialogExportInbound({super.key});

  @override
  State<DialogExportInbound> createState() => _DialogExportInboundState();
}

class _DialogExportInboundState extends State<DialogExportInbound> {
  ValueNotifier<String?> selectedOption = ValueNotifier<String?>(null);
  DateTimeRange? selectedRange;

  void submit() async {
    if (selectedOption.value == "dateInbound") {
      if (selectedRange == null) {
        showSnackBarError(context, "Vui lòng chọn khoảng thời gian");
        return;
      }
    }

    try {
      final File? file = await runWithLoadingDialog<File?>(
        context: context,
        message: "Đang xuất file...",
        task:
            () => WarehouseService().exportExcelInbounds(
              fromDate: selectedRange?.start,
              toDate: selectedRange?.end,
            ),
      );

      if (!mounted) return;

      if (file != null) {
        showSnackBarSuccess(context, "Xuất dữ liệu thành công");
      } else {
        showSnackBarError(context, "Xuất file thất bại");
      }

      if (!mounted) return; // check context
      Navigator.of(context).pop();
    } catch (e, s) {
      if (!mounted) return; // check context
      AppLogger.e("Lỗi khi xuất excel", error: e, stackTrace: s);
      showSnackBarError(context, "Lỗi: Không thể xuất dữ liệu");
    }
  }

  @override
  void dispose() {
    super.dispose();
    selectedOption.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: const Text("Xuất Lịch Sử Nhập Kho"),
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
                // Option 2: Theo thời gian
                RadioListTile<String>(
                  title: const Text("Ngày Nhập Kho", style: TextStyle(fontSize: 16)),
                  value: "dateInbound",
                ),

                const SizedBox(height: 10),
                if (value == "dateInbound") ...[
                  Column(
                    children: [
                      PickerDateHelper(
                        width: 260,
                        height: 48,
                        startDate: selectedRange?.start,
                        endDate: selectedRange?.end,
                        firstDate: DateTime(2025),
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

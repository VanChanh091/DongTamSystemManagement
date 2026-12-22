import "dart:io";

import "package:dongtam/presentation/components/dialog/qc/dialog_summary_inspec_err.dart";
import "package:dongtam/presentation/components/shared/other/dialog_shared.dart";
import "package:dongtam/service/report_service.dart";
import "package:dongtam/utils/handleError/show_snack_bar.dart";
import "package:dongtam/utils/helper/picker_date_helper.dart";
import "package:dongtam/utils/logger/app_logger.dart";
import "package:dongtam/utils/validation/validation_helper.dart";
import "package:flutter/material.dart";

class DialogExportInspection extends StatefulWidget {
  final InspectionType type;
  final String machine;
  final List<String> machineList;

  const DialogExportInspection({
    super.key,
    required this.type,
    required this.machine,
    required this.machineList,
  });

  @override
  State<DialogExportInspection> createState() => _DialogExportInspectionState();
}

class _DialogExportInspectionState extends State<DialogExportInspection> {
  final ValueNotifier<String?> selectedOption = ValueNotifier<String?>("dateHasMachine");
  late String selectedMachine;
  DateTimeRange? selectedRange;
  bool isExporting = false;

  @override
  void initState() {
    super.initState();
    selectedMachine = widget.machine;
  }

  Future<void> _submit() async {
    final currentOption = selectedOption.value;
    if (currentOption == null) {
      showSnackBarError(context, "Vui lòng chọn phương thức xuất báo cáo");
      return;
    }

    if (selectedRange == null) {
      showSnackBarError(context, "Vui lòng chọn khoảng thời gian");
      return;
    }

    setState(() => isExporting = true);
    try {
      final String? machineParam = currentOption == "dateHasMachine" ? selectedMachine : null;

      final File? file = await runWithLoadingDialog<File?>(
        context: context,
        message: "Đang xuất file...",
        task: () {
          return widget.type == InspectionType.box
              ? ReportService().exportExcelInspectionBox(
                fromDate: selectedRange!.start,
                toDate: selectedRange!.end,
                machine: machineParam,
              )
              : ReportService().exportExcelInspectionPaper(
                fromDate: selectedRange!.start,
                toDate: selectedRange!.end,
                machine: machineParam,
              );
        },
      );

      if (!mounted) return;

      if (file != null) {
        showSnackBarSuccess(context, "Xuất dữ liệu thành công");
        Navigator.of(context).pop();
      } else {
        showSnackBarError(context, "Xuất file thất bại hoặc đã hủy");
      }
    } catch (e, s) {
      if (!mounted) return;
      AppLogger.e("Lỗi khi xuất excel kiểm hàng", error: e, stackTrace: s);
      showSnackBarError(context, "Lỗi: Không thể xuất dữ liệu");
    } finally {
      if (mounted) {
        setState(() => isExporting = false);
      }
    }
  }

  @override
  void dispose() {
    selectedOption.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final machines = widget.machineList.isNotEmpty ? widget.machineList : [selectedMachine];

    return AlertDialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: const Text(
        "Xuất Excel Đợt Kiểm Hàng",
        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
      ),
      content: SizedBox(
        width: 340,
        child: ValueListenableBuilder<String?>(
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
                    title: const Text("Theo Ngày (Từng Máy)", style: TextStyle(fontSize: 16)),
                    value: "dateHasMachine",
                  ),
                  RadioListTile<String>(
                    title: const Text("Theo Ngày (Tất Cả Máy)", style: TextStyle(fontSize: 16)),
                    value: "dateNoMachine",
                  ),
                  const SizedBox(height: 10),

                  if (value == "dateHasMachine") ...[
                    ValidationHelper.dropdownForTypes(
                      items: machines,
                      type: selectedMachine,
                      onChanged: (val) {
                        if (val != null) {
                          setState(() => selectedMachine = val);
                        }
                      },
                    ),
                    const SizedBox(height: 12),
                  ],

                  PickerDateHelper(
                    width: double.infinity,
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
            );
          },
        ),
      ),
      actions: buildDialogActions(
        context: context,
        isLoading: isExporting,
        onConfirm: _submit,
      ),
    );
  }
}

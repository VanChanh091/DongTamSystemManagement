import "package:dongtam/presentation/components/shared/other/dialog_shared.dart";
import "package:dongtam/utils/handleError/api_exception.dart";
import "package:dongtam/utils/handleError/show_snack_bar.dart";
import "package:dongtam/utils/helper/machine_helper.dart";
import "package:dongtam/utils/logger/app_logger.dart";
import "package:flutter/widgets.dart";

Future<void> handlePlanningTask({
  required BuildContext context,
  required List selectedPlanningIds,
  required Future<bool> Function(List<int> ids) onExecute,
  required VoidCallback onLoadPlanning,
  required String content,
  String? title,
}) async {
  try {
    if (selectedPlanningIds.isEmpty) {
      showSnackBarError(context, "Vui lòng chọn kế hoạch cần thao tác");
      return;
    }

    final bool confirm = await showConfirmDialog(
      context: context,
      title: title ?? "⚠️ Xác nhận",
      content: content,
      confirmText: "Ok",
      confirmColor: const Color(0xffEA4346),
    );

    if (!confirm) return;

    if (!context.mounted) return;
    showLoadingDialog(context);

    // Xử lý IDs
    final ids =
        selectedPlanningIds.map((e) => int.tryParse(e.toString())).whereType<int>().toList();

    // Thực thi API
    final success = await onExecute(ids);

    if (success) {
      onLoadPlanning();
    }

    // Đóng loading và thông báo thành công
    if (context.mounted) {
      Navigator.of(context).pop(); // Tắt loading
      showSnackBarSuccess(context, "Yêu cầu thành công");
    }
  } on ApiException catch (e) {
    if (context.mounted) {
      if (Navigator.canPop(context)) Navigator.of(context).pop();
      final errorText = switch (e.errorCode) {
        "PLANNING_ALREADY_REQUESTED" => e.message!,
        "PLANNING_NO_PRODUCED_QUANTITY" => e.message!,
        "PLANNING_NOT_FAILED" => e.message!,
        "INSPECTION_REQUEST_EXISTS" => e.message!,
        "ACCESS_DENIED" => e.message ?? "Bạn không có quyền thao tác trên máy này",
        _ => "Có lỗi xảy ra, vui lòng thử lại",
      };
      showSnackBarError(context, errorText);
    }
  } catch (e, s) {
    if (context.mounted) Navigator.of(context).pop();
    AppLogger.e("Error in planning task: $e", stackTrace: s);

    if (context.mounted) {
      showSnackBarError(context, "Có lỗi xảy ra, vui lòng thử lại sau");
    }
  }
}

Future<void> loadMachineDropdown({
  required BuildContext context,
  required String currentMachine,
  required void Function(Map<String, int?> map, List<String> list, String? selected) onUpdate,
}) async {
  try {
    final result = await MachineHelper.getRawMachinePapers();

    // Widget bị unmount thì dừng
    if (!context.mounted) return;

    // Ép kiểu từ dynamic sang Map<String, int?>
    final Map<String, int?> map =
        (result.nameToIdMap as Map?)?.map(
          (key, value) => MapEntry(key.toString(), value as int?),
        ) ??
        {};

    final List<String> list = List<String>.from(result.machineNames);

    String? selected = currentMachine;
    // Nếu danh sách có dữ liệu và giá trị hiện tại bị rỗng hoặc không nằm trong danh sách
    if (list.isNotEmpty && (!list.contains(currentMachine))) {
      selected = list.first;
    }

    // Truyền 3 giá trị qua callback
    onUpdate(map, list, selected);
  } catch (e, s) {
    AppLogger.e("Error loading dropdown data: $e", stackTrace: s);
  }
}

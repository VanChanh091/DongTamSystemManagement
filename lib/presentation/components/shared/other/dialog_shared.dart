import 'dart:async';

import 'package:dongtam/utils/handleError/api_exception.dart';
import 'package:dongtam/utils/handleError/show_snack_bar.dart';
import 'package:dongtam/utils/logger/app_logger.dart';
import 'package:flutter/material.dart';

Future<bool> showConfirmDialog({
  required BuildContext context,
  required String title,
  required String content,
  required String confirmText,
  String cancelText = "Hủy",
  Color confirmColor = const Color(0xffEA4346),
}) async {
  final result = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder:
        (_) => AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 22)),
          content: Text(content, style: const TextStyle(fontWeight: FontWeight.w400, fontSize: 16)),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(
                cancelText,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.black54,
                ),
              ),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: confirmColor,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              onPressed: () => Navigator.pop(context, true),
              child: Text(
                confirmText,
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
  );

  return result ?? false;
}

Future<void> showLoadingDialog(BuildContext context, {String message = "Đang xử lý..."}) async {
  await showGeneralDialog(
    context: context,
    barrierDismissible: false,
    barrierLabel: "Loading",
    transitionDuration: const Duration(milliseconds: 300),
    pageBuilder: (context, _, _) {
      return Center(
        child: AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          content: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircularProgressIndicator(strokeWidth: 2),
              const SizedBox(width: 12),
              Flexible(child: Text(message, style: const TextStyle(fontSize: 16))),
            ],
          ),
        ),
      );
    },

    // 💫 Animation: fade + scale
    transitionBuilder: (_, animation, _, child) {
      return Transform.scale(
        scale: Curves.easeOutBack.transform(animation.value),
        child: Opacity(opacity: animation.value, child: child),
      );
    },
  );
}

Future<void> showDeleteConfirmHelper({
  required BuildContext context,
  required String title,
  required String content,
  required Future<void> Function() onDelete,
  required VoidCallback onSuccess,
  String loadingMessage = "Đang xoá...",
  String successMessage = "Xoá thành công",
  String errorMessage = "Lỗi khi xoá",
  String? confirmText = "Xoá",
}) async {
  final confirm = await showConfirmDialog(
    context: context,
    title: title,
    content: content,
    confirmText: confirmText ?? "Xoá",
    confirmColor: const Color(0xffEA4346),
  );

  if (!confirm) return;

  //show deleteing dialog
  if (!context.mounted) return;
  showLoadingDialog(context, message: loadingMessage);

  try {
    await onDelete();
    await Future.delayed(const Duration(milliseconds: 600));

    if (!context.mounted) return;
    Navigator.pop(context);

    showSnackBarSuccess(context, successMessage);

    onSuccess();
  } on ApiException catch (e) {
    final errorText = switch (e.errorCode) {
      "EMPTY_ORDER_LIST" => e.message!,
      "CUSTOMER_MISMATCH" => e.message!,
      "FEE_ORDER_NOT_INCLUDED" => e.message!,
      "INVENTORY_NOT_FOUND" => e.message!,
      "DELIVERY_ITEM_NOT_FOUND" => e.message!,
      "OUTBOUND_ALREADY_PAID" => e.message!,
      "CANNOT_DELETE_PROCESSED_REQUEST" => e.message!,
      "CANNOT_DELETE_OTHERS_REQUEST" => e.message!,
      "REQUEST_NOT_FOUND" => e.message ?? "Không tìm thấy yêu cầu",
      _ => "Có lỗi xảy ra, vui lòng thử lại",
    };

    Navigator.pop(context);
    showSnackBarError(context, errorText);
  } catch (e, s) {
    Navigator.pop(context);
    AppLogger.e(errorMessage, error: e, stackTrace: s);
    showSnackBarError(context, errorMessage);
  }
}

Future<bool?> showInputQtyDialog({
  required BuildContext context,
  required String title,
  required String labelText,
  required TextEditingController controller,
  required Future<bool> Function() onConfirm,
  int? maxLines = 1,
  String? prefixText,
  String? Function(String?)? validator,
  TextInputType keyboardType = TextInputType.text,

  // Cấu hình cho Field 2 (Optional)
  String? labelText2,
  TextEditingController? controller2,
}) async {
  final formKey = GlobalKey<FormState>();
  bool isLoading = false;

  return showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (context) {
      return StatefulBuilder(
        builder: (context, setState) {
          return AlertDialog(
            backgroundColor: Colors.white,
            surfaceTintColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 20)),
            content: SizedBox(
              width: 350,
              child: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextFormField(
                      controller: controller,
                      keyboardType: keyboardType,
                      maxLines: maxLines,
                      decoration: InputDecoration(
                        labelText: labelText,
                        labelStyle: TextStyle(fontSize: 15),
                        prefixText: prefixText,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.all(Radius.circular(10)),
                        ),
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) return "Không được để trống";

                        if (validator != null) {
                          return validator(value);
                        }
                        return null;
                      },
                    ),

                    if (controller2 != null) ...[
                      const SizedBox(height: 10),
                      TextFormField(
                        controller: controller2,
                        maxLines: 3,
                        decoration: InputDecoration(
                          labelText: labelText2,
                          labelStyle: TextStyle(fontSize: 15),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.all(Radius.circular(10)),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: isLoading ? null : () => Navigator.pop(context),
                child: const Text(
                  "Hủy",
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
                onPressed:
                    isLoading
                        ? null
                        : () async {
                          if (formKey.currentState!.validate()) {
                            setState(() {
                              isLoading = true;
                            });
                            final success = await onConfirm();
                            if (context.mounted) {
                              if (success) {
                                Navigator.pop(context, true);
                              } else {
                                setState(() {
                                  isLoading = false;
                                });
                              }
                            }
                          }
                        },
                child:
                    isLoading
                        ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                        )
                        : const Text(
                          'Xác nhận',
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

List<Widget> buildDialogActions({
  required BuildContext context,
  VoidCallback? onConfirm,
  VoidCallback? onCancel,
  bool isLoading = false,
  Color confirmColor = Colors.red,
  Widget? customConfirmButton,
  List<Widget>? leadingActions, // Trước nút Hủy
  List<Widget>? middleActions, // Giữa Hủy và Xác nhận
  List<Widget>? trailingActions, // Sau nút Xác nhận
  String cancelText = "Hủy",
  String confirmText = "Xác nhận",
  bool showCancel = true,
  bool showConfirm = true,
  double fontSize = 17,
}) {
  return [
    // Các nút nằm trước nút Hủy
    if (leadingActions != null) ...leadingActions,

    if (showCancel)
      OutlinedButton(
        style: OutlinedButton.styleFrom(
          foregroundColor: const Color(0xFF475569),
          side: const BorderSide(color: Color(0xFFCBD5E1)),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        ),
        onPressed: isLoading ? null : (onCancel ?? () => Navigator.pop(context)),
        child: Text(cancelText, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
      ),

    // Các nút nằm giữa nút Hủy và Xác nhận
    if (middleActions != null) ...middleActions,

    if (showConfirm)
      if (customConfirmButton != null)
        customConfirmButton
      else
        ElevatedButton(
          onPressed: isLoading ? null : onConfirm,
          style: ElevatedButton.styleFrom(
            backgroundColor: confirmColor,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          ),
          child:
              isLoading
                  ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                  )
                  : Text(
                    confirmText,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: fontSize,
                      color: Colors.white,
                    ),
                  ),
        ),

    // Các nút nằm sau nút Xác nhận
    if (trailingActions != null) ...trailingActions,
  ];
}

Future<void> showOtpDialog({
  required BuildContext context,
  String title = "Duyệt qua mã OTP",
  Color primaryColor = const Color(0xFF1E88E5),
  String? infoText,
  Widget? customInfoWidget,
  int otpLength = 6,
  String cancelText = "Hủy",
  String confirmText = "Xác nhận duyệt",
  Future<void> Function()? onSendOtp,
  required FutureOr<void> Function(int otp) onConfirm,
}) {
  final formKey = GlobalKey<FormState>();
  final otpController = TextEditingController();
  bool isSendingOtp = false;

  return showDialog<void>(
    context: context,
    builder: (dialogCtx) {
      return StatefulBuilder(
        builder: (sbContext, setDialogState) {
          return AlertDialog(
            backgroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            title: Row(
              children: [
                Icon(Icons.security, color: primaryColor),
                const SizedBox(width: 8),
                Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
              ],
            ),
            content: SizedBox(
              width: 380,
              child: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (customInfoWidget != null)
                      customInfoWidget
                    else if (infoText != null)
                      Text(infoText, style: const TextStyle(fontSize: 14, color: Colors.black87)),
                    const SizedBox(height: 16),

                    TextFormField(
                      controller: otpController,
                      keyboardType: TextInputType.number,
                      maxLength: otpLength,
                      decoration: const InputDecoration(
                        labelText: "Mã OTP",
                        hintText: "Nhập mã OTP",
                        prefixIcon: Icon(Icons.key),
                        border: OutlineInputBorder(),
                        counterText: "",
                      ),
                      validator: (val) {
                        if (val == null || val.trim().isEmpty) {
                          return "Vui lòng nhập mã OTP";
                        }
                        if (int.tryParse(val.trim()) == null) {
                          return "Mã OTP phải là số";
                        }
                        return null;
                      },
                    ),

                    if (onSendOtp != null) ...[
                      const SizedBox(height: 8),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton.icon(
                          onPressed:
                              isSendingOtp
                                  ? null
                                  : () async {
                                    setDialogState(() => isSendingOtp = true);
                                    try {
                                      await onSendOtp();
                                    } finally {
                                      if (dialogCtx.mounted) {
                                        setDialogState(() => isSendingOtp = false);
                                      }
                                    }
                                  },
                          icon:
                              isSendingOtp
                                  ? const SizedBox(
                                    width: 14,
                                    height: 14,
                                    child: CircularProgressIndicator(strokeWidth: 2),
                                  )
                                  : const Icon(
                                    Icons.send_rounded,
                                    size: 16,
                                    color: Color(0xFF0088CC),
                                  ),
                          label: const Text(
                            "Gửi mã OTP qua Telegram",
                            style: TextStyle(color: Color(0xFF0088CC)),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),

            actions: buildDialogActions(
              context: context,
              confirmColor: primaryColor,
              onConfirm: () async {
                if (formKey.currentState!.validate()) {
                  final otp = int.parse(otpController.text.trim());
                  Navigator.pop(dialogCtx);
                  await onConfirm(otp);
                }
              },
            ),
          );
        },
      );
    },
  );
}

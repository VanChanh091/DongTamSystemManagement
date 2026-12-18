import "package:dongtam/data/controller/theme_controller.dart";
import "package:dongtam/data/controller/user_controller.dart";
import "package:dongtam/data/models/warehouse/outbound/outbound_history_model.dart";
import "package:dongtam/presentation/components/shared/animation/animated_button.dart";
import "package:dongtam/presentation/components/shared/other/dialog_preview_pdf.dart";
import "package:dongtam/service/warehouse_service.dart";
import "package:flutter/material.dart";
import "package:get/get.dart";
import "package:material_symbols_icons/symbols.dart";

class ButtonPreviewOutboundPdf extends StatelessWidget {
  final OutboundHistoryModel? selectedOutbound;
  final int? selectedOutboundId;

  const ButtonPreviewOutboundPdf({
    super.key,
    required this.selectedOutbound,
    required this.selectedOutboundId,
  });

  @override
  Widget build(BuildContext context) {
    final userController = Get.find<UserController>();
    if (userController.isReadOnly) {
      return const SizedBox.shrink();
    }
    final themeController = Get.find<ThemeController>();

    final bool canAction = userController.hasAnyPermission(permissions: ["accountant", "sale"]);

    // Chỉ sáng và cho phép click khi CẢ 2 điều kiện đều thỏa mãn: có ID và có data model
    final bool isEnabled = selectedOutboundId != null && selectedOutbound != null;

    return PopupMenuButton<String>(
      color: Colors.white,
      position: PopupMenuPosition.under,
      enabled: isEnabled,
      offset: const Offset(-6, 6), // Căn thẳng hàng ngay dưới nút, không bị lệch
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      elevation: 4,
      onSelected: (value) {
        if (!isEnabled) return;
        final bool hasMoney = (value == "hasMoney");
        final outbound = selectedOutbound!;
        final slipCode =
            outbound.outboundSlipCode.isNotEmpty
                ? outbound.outboundSlipCode
                : "#PXK-${outbound.outboundId}";
        final fileNameCode =
            outbound.outboundSlipCode.isNotEmpty
                ? outbound.outboundSlipCode
                : "PXK_${outbound.outboundId}";

        showPreviewPdfDialog(
          context: context,
          title: "Bản Xem Trước ($slipCode)",
          fileName: "$fileNameCode.pdf",
          loadingMessage: "Đang tải dữ liệu phiếu xuất kho...",
          errorMessage: "Không thể tải nội dung phiếu xuất kho",
          fetchPdf:
              () => WarehouseService().getOutboundPdfBytes(
                outboundId: outbound.outboundId,
                hasMoney: hasMoney,
              ),
        );
      },
      itemBuilder:
          (context) => [
            PopupMenuItem<String>(
              value: "hasMoney",
              enabled: canAction,
              child: ListTile(
                leading: const Icon(Symbols.attach_money, color: Colors.green),
                title: Text(
                  "Có Tiền",
                  style: TextStyle(color: canAction ? Colors.black87 : Colors.grey),
                ),
                subtitle:
                    !canAction
                        ? const Text("Chỉ dành cho kế toán / sale", style: TextStyle(fontSize: 10))
                        : null,
              ),
            ),
            const PopupMenuItem<String>(
              value: "noMoney",
              child: ListTile(
                leading: Icon(Symbols.money_off, color: Colors.blue),
                title: Text("Không Có Tiền"),
              ),
            ),
          ],
      child: IgnorePointer(
        child: AnimatedButton(
          onPressed: isEnabled ? () {} : null,
          label: "Xem và Xuất Phiếu",
          icon: Symbols.receipt_long,
          backgroundColor: isEnabled ? themeController.buttonColor : Colors.grey.shade300,
          foregroundColor: isEnabled ? Colors.white : Colors.grey.shade500,
        ),
      ),
    );
  }
}

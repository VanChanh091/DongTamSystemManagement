import "dart:io";

import "package:dongtam/presentation/components/shared/other/dialog_shared.dart";
import "package:dongtam/service/customer_service.dart";
import "package:dongtam/service/product_service.dart";
import "package:dongtam/utils/logger/app_logger.dart";
import "package:dongtam/utils/handleError/show_snack_bar.dart";
import "package:dongtam/utils/helper/picker_date_helper.dart";
import "package:dongtam/utils/validation/validation_helper.dart";
import "package:flutter/material.dart";

class DialogExportCusOrProd extends StatefulWidget {
  final bool isProduct;

  const DialogExportCusOrProd({super.key, this.isProduct = false});

  @override
  State<DialogExportCusOrProd> createState() => _DialogExportCusOrProdState();
}

class _DialogExportCusOrProdState extends State<DialogExportCusOrProd> {
  ValueNotifier<String?> selectedOption = ValueNotifier<String?>(null);
  DateTimeRange? selectedRange;
  String typeProduct = "Giấy Tấm";
  final List<String> itemsTypeProduct = [
    "Giấy Tấm",
    "Thùng/hộp",
    "Giấy Quấn Cuồn",
    "Giấy Cuộn",
    "Giấy Kg",
    "Phí Khác",
  ];

  void submit() async {
    if (selectedOption.value == "termPayment") {
      if (selectedRange == null) {
        showSnackBarError(context, "Vui lòng chọn khoảng thời gian");
        return;
      }
    }

    try {
      final File? file = await runWithLoadingDialog<File?>(
        context: context,
        message: "Đang xuất file...",
        task: () {
          if (widget.isProduct) {
            //export product
            return ProductService().exportExcelProduct(
              typeProduct: selectedOption.value == "typeProduct" ? typeProduct : null,
              all: selectedOption.value == "all" ? true : false,
            );
          } else {
            return CustomerService().exportExcelCustomer(
              fromDate: selectedRange?.start,
              toDate: selectedRange?.end,
              all: selectedOption.value == "all" ? true : false,
            );
          }
        },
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
      AppLogger.e("Lỗi khi xuất báo cáo", error: e, stackTrace: s);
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
      title: const Text("Xuất File Excel"),
      content: ValueListenableBuilder<String?>(
        valueListenable: selectedOption,
        builder: (context, value, _) {
          return RadioGroup<String>(
            groupValue: value,
            onChanged: (val) {
              if (val != null) selectedOption.value = val;
            },
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Option 1: Tất cả báo cáo
                RadioListTile<String>(
                  title: const Text("Tất cả", style: TextStyle(fontSize: 16)),
                  value: "all",
                ),

                // Option 2: Theo thời gian
                if (!widget.isProduct)
                  RadioListTile<String>(
                    title: const Text("Hạn Thanh Toán", style: TextStyle(fontSize: 16)),
                    value: "termPayment",
                  ),

                // Option 3: Theo loại sp
                if (widget.isProduct)
                  RadioListTile<String>(
                    title: const Text("Loại Sản Phẩm", style: TextStyle(fontSize: 16)),
                    value: "typeProduct",
                  ),

                const SizedBox(height: 10),
                if (value == "termPayment") ...[
                  Column(
                    children: [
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
                  ),
                ] else if (value == "typeProduct") ...[
                  ValidationHelper.dropdownForTypes(
                    items: itemsTypeProduct,
                    type: typeProduct,
                    onChanged: (value) {
                      setState(() {
                        typeProduct = value!;
                      });
                    },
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

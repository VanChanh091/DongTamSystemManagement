import "package:dongtam/data/controller/theme_controller.dart";
import "package:dongtam/data/models/customer/customer_model.dart";
import "package:dongtam/data/models/order/order_model.dart";
import "package:dongtam/data/models/warehouse/debt_deduction_request_model.dart";
import "package:dongtam/presentation/components/shared/other/auto_complete_field.dart";
import "package:dongtam/presentation/components/shared/other/base_validate_input.dart";
import "package:dongtam/presentation/components/shared/other/dialog_shared.dart";
import "package:dongtam/service/customer_service.dart";
import "package:dongtam/service/debt_service.dart";
import "package:dongtam/service/order_service.dart";
import "package:dongtam/utils/handleError/api_exception.dart";
import "package:dongtam/utils/handleError/show_snack_bar.dart";
import "package:dongtam/utils/helper/helper_model.dart";
import "package:dongtam/utils/logger/app_logger.dart";
import "package:dongtam/utils/validation/validation_helper.dart";
import "package:flutter/material.dart";
import "package:get/get.dart";
import "package:material_symbols_icons/symbols.dart";

class DialogDebtDeduction extends StatefulWidget {
  final DebtDeductionRequestModel? debtDeduction;
  final String? initialRequestType;
  final CustomerModel? initialCustomer;
  final OrderModel? initialOrder;
  final VoidCallback onSuccess;

  const DialogDebtDeduction({
    super.key,
    this.debtDeduction,
    this.initialRequestType,
    this.initialCustomer,
    this.initialOrder,
    required this.onSuccess,
  });

  @override
  State<DialogDebtDeduction> createState() => _DialogDebtDeductionState();
}

class _DialogDebtDeductionState extends State<DialogDebtDeduction> {
  final _formKey = GlobalKey<FormState>();
  final themeController = Get.find<ThemeController>();
  final _customerIdController = TextEditingController();
  final _customerNameController = TextEditingController();
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();

  String requestTypeLabel = "Cấn trừ công nợ";
  final List<String> requestTypeLabels = ["Cấn trừ công nợ", "Cọc tiền đơn hàng"];
  final Map<String, String> convertRequestType = {
    "Cấn trừ công nợ": "DEBT_DEDUCTION",
    "Cọc tiền đơn hàng": "ORDER_DEPOSIT",
  };

  String paymentMethod = "Chuyển khoản";
  final List<String> paymentMethodList = ["Chuyển khoản", "Tiền mặt"];
  final Map<String, String> convertPaymentMethod = {
    "Chuyển khoản": "bank_transfer",
    "Tiền mặt": "cash",
  };

  List<OrderModel> _customerPendingOrders = [];
  String? _selectedOrderId;
  bool _isLoadingOrders = false;
  bool _isLoading = false;

  bool get isEdit => widget.debtDeduction != null;
  bool get isDeposit => convertRequestType[requestTypeLabel] == "ORDER_DEPOSIT";

  OrderModel? get _selectedOrder {
    if (_selectedOrderId == null) return null;
    return _customerPendingOrders.where((o) => o.orderId == _selectedOrderId).firstOrNull;
  }

  @override
  void initState() {
    super.initState();
    if (widget.debtDeduction != null) {
      final item = widget.debtDeduction!;
      requestTypeLabel =
          item.requestType == "ORDER_DEPOSIT" ? "Cọc tiền đơn hàng" : "Cấn trừ công nợ";
      _customerIdController.text = item.customerId;
      _customerNameController.text = item.Customer?.customerName ?? "";
      _selectedOrderId = item.orderId;
      _noteController.text = item.note ?? "";
      if (_customerNameController.text.isEmpty && item.customerId.isNotEmpty) {
        _fetchCustomerName(item.customerId);
      }
      _amountController.text = OrderModel.formatCurrency(item.amountRequested);

      final feEntry =
          convertPaymentMethod.entries.where((e) => e.value == item.paymentMethod).firstOrNull;
      if (feEntry != null) {
        paymentMethod = feEntry.key;
      } else if (convertPaymentMethod.containsKey(item.paymentMethod)) {
        paymentMethod = item.paymentMethod;
      }
      if (item.Order != null) {
        _customerPendingOrders = [item.Order!];
      }
    } else {
      if (widget.initialRequestType == "ORDER_DEPOSIT") {
        requestTypeLabel = "Cọc tiền đơn hàng";
      }
      if (widget.initialCustomer != null) {
        _customerIdController.text = widget.initialCustomer!.customerId;
        _customerNameController.text = widget.initialCustomer!.customerName;
      }
      if (widget.initialOrder != null) {
        _selectedOrderId = widget.initialOrder!.orderId;
        _customerPendingOrders = [widget.initialOrder!];
        final suggested = ((widget.initialOrder!.totalPriceVAT ?? 0) * 0.3).round();
        if (suggested > 0) {
          _amountController.text = OrderModel.formatCurrency(suggested);
        }
      } else if (widget.initialCustomer != null && isDeposit) {
        _loadPendingOrdersForCustomer(widget.initialCustomer!.customerId);
      }
    }
  }

  @override
  void dispose() {
    super.dispose();
    _customerIdController.dispose();
    _customerNameController.dispose();
    _amountController.dispose();
    _noteController.dispose();
  }

  Future<void> _fetchCustomerName(String customerId) async {
    try {
      final result = await CustomerService().getCustomers(field: "customerId", keyword: customerId);
      if (result["customers"] != null && result["customers"] is List<CustomerModel>) {
        final list = result["customers"] as List<CustomerModel>;
        final matched = list.where((c) => c.customerId == customerId).firstOrNull;
        if (matched != null && mounted) {
          setState(() {
            _customerNameController.text = matched.customerName;
          });
        }
      }
    } catch (_) {}
  }

  Future<void> _loadPendingOrdersForCustomer(String customerId) async {
    if (customerId.trim().isEmpty) return;
    setState(() => _isLoadingOrders = true);
    try {
      final allPending = await OrderService().getOrderPendingAndReject();
      final filtered =
          allPending.where((o) => o.customerId == customerId && o.status == "pending").toList();
      if (mounted) {
        setState(() {
          _customerPendingOrders = filtered;
          if (_selectedOrderId != null && !filtered.any((o) => o.orderId == _selectedOrderId)) {
            _selectedOrderId = null;
          }
          _isLoadingOrders = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoadingOrders = false);
      }
    }
  }

  Future<void> _submit() async {
    if (_customerIdController.text.trim().isEmpty) {
      showSnackBarError(context, "Vui lòng chọn hoặc nhập mã khách hàng");
      return;
    }
    if (!isEdit && isDeposit && (_selectedOrderId == null || _selectedOrderId!.isEmpty)) {
      showSnackBarError(context, "Vui lòng chọn mã đơn hàng cần cọc tiền");
      return;
    }
    if (!_formKey.currentState!.validate()) return;

    final customerId = _customerIdController.text.trim();
    final amount = toDouble(_amountController.text);
    final reqType = convertRequestType[requestTypeLabel] ?? "DEBT_DEDUCTION";
    final methodToSend = convertPaymentMethod[paymentMethod] ?? paymentMethod;
    final note = _noteController.text.trim();

    setState(() => _isLoading = true);

    if (!mounted) return;
    showLoadingDialog(context, message: isEdit ? "Đang cập nhật..." : "Đang tạo yêu cầu...");

    try {
      bool success = false;
      if (isEdit) {
        success = await DebtService().updateDebtDeduction(
          requestId: widget.debtDeduction!.requestId,
          amountRequested: amount,
          paymentMethod: methodToSend,
          note: note,
        );
      } else {
        success = await DebtService().createDebtDeduction(
          customerId: customerId,
          amountRequested: amount,
          paymentMethod: methodToSend,
          requestType: reqType,
          orderId: isDeposit ? _selectedOrderId : null,
          note: note.isNotEmpty ? note : null,
        );
      }

      if (mounted) {
        Navigator.pop(context); // đóng dialog loading
        if (success) {
          showSnackBarSuccess(
            context,
            isEdit
                ? "Cập nhật yêu cầu thành công!"
                : isDeposit
                ? "Tạo phiếu cọc đơn hàng thành công, đang chờ Kế toán duyệt!"
                : "Tạo yêu cầu cấn trừ nợ thành công!",
          );

          widget.onSuccess();
          Navigator.of(context).pop(); // đóng dialog chính
        }
      }
    } on ApiException catch (e) {
      if (mounted) {
        Navigator.pop(context); // đóng dialog loading
        showSnackBarError(context, e.message ?? "Có lỗi xảy ra, vui lòng thử lại");
      }
    } catch (e, s) {
      AppLogger.e("Lỗi thao tác yêu cầu cấn trừ / cọc tiền", error: e, stackTrace: s);
      if (mounted) {
        Navigator.pop(context); // đóng dialog loading
        showSnackBarError(context, "Có lỗi xảy ra: $e");
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final selectedOrder = _selectedOrder;
    final suggested30Percent =
        selectedOrder != null ? ((selectedOrder.totalPriceVAT ?? 0) * 0.3).round() : 0;

    return AlertDialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      title: Row(
        children: [
          Icon(
            isEdit ? Symbols.edit_document : Symbols.add_circle,
            color: themeController.currentColor.value,
          ),
          const SizedBox(width: 8),
          Text(
            isEdit
                ? (isDeposit ? "Sửa Phiếu Cọc Đơn Hàng" : "Sửa Yêu Cầu Cấn Trừ Nợ")
                : (isDeposit ? "Tạo Phiếu Cọc Đơn Hàng" : "Tạo Yêu Cầu Cấn Trừ Nợ"),
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
          ),
        ],
      ),
      content: SizedBox(
        width: 440,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Chọn loại yêu cầu (khóa khi sửa)
                if (!isEdit) ...[
                  const Text(
                    "Loại Yêu Cầu",
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5),
                  ),
                  const SizedBox(height: 6),
                  ValidationHelper.dropdownForTypes(
                    type: requestTypeLabel,
                    items: requestTypeLabels,
                    onChanged: (value) {
                      if (value == null) return;
                      setState(() {
                        requestTypeLabel = value;
                      });
                      if (value == "Cọc tiền đơn hàng" &&
                          _customerIdController.text.trim().isNotEmpty) {
                        _loadPendingOrdersForCustomer(_customerIdController.text.trim());
                      }
                    },
                  ),
                  const SizedBox(height: 16),
                ],

                // Mã khách hàng
                if (isEdit || widget.initialCustomer != null)
                  TextFormField(
                    controller: _customerIdController,
                    enabled: false,
                    decoration: InputDecoration(
                      labelText: "Mã Khách Hàng",
                      labelStyle: const TextStyle(fontWeight: FontWeight.bold),
                      prefixIcon: const Icon(Symbols.badge, color: Colors.grey),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      floatingLabelBehavior: FloatingLabelBehavior.always,
                      filled: true,
                      fillColor: const Color(0xFFF1F5F9),
                    ),
                  )
                else
                  AutoCompleteField<CustomerModel>(
                    controller: _customerIdController,
                    labelText: "Mã Khách Hàng",
                    icon: Symbols.badge,
                    iconColor: themeController.currentColor.value,
                    suggestionsCallback: (pattern) async {
                      final result = await CustomerService().getCustomers(
                        field: "customerId",
                        keyword: pattern,
                      );
                      if (result["customers"] != null &&
                          result["customers"] is List<CustomerModel>) {
                        return result["customers"] as List<CustomerModel>;
                      }
                      return [];
                    },
                    displayStringForItem: (customer) => customer.customerId,
                    itemBuilder: (context, customer) {
                      return Material(
                        color: Colors.transparent,
                        child: ListTile(
                          title: Text(customer.customerId),
                          subtitle: Text(customer.customerName),
                        ),
                      );
                    },
                    onSelected: (customer) {
                      _customerIdController.text = customer.customerId;
                      setState(() {
                        _customerNameController.text = customer.customerName;
                        _selectedOrderId = null;
                      });
                      if (isDeposit) {
                        _loadPendingOrdersForCustomer(customer.customerId);
                      }
                    },
                    onChanged: (value) {
                      if (value.trim().isEmpty) {
                        setState(() {
                          _customerNameController.clear();
                          _customerPendingOrders = [];
                          _selectedOrderId = null;
                        });
                      }
                    },
                  ),
                const SizedBox(height: 16),

                // Tên khách hàng
                TextFormField(
                  controller: _customerNameController,
                  readOnly: true,
                  decoration: InputDecoration(
                    labelText: "Tên Khách Hàng",
                    labelStyle: const TextStyle(fontWeight: FontWeight.bold),
                    prefixIcon: Icon(Symbols.person, color: themeController.currentColor.value),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    floatingLabelBehavior: FloatingLabelBehavior.always,
                    filled: true,
                    fillColor: const Color(0xFFF1F5F9),
                  ),
                ),

                // Dropdown chọn đơn hàng (khi chọn Cọc tiền đơn hàng)
                if (isDeposit) ...[
                  const SizedBox(height: 16),
                  if (isEdit || widget.initialOrder != null)
                    TextFormField(
                      initialValue: _selectedOrderId ?? "",
                      enabled: false,
                      decoration: InputDecoration(
                        labelText: "Mã Đơn Hàng Cọc",
                        labelStyle: const TextStyle(fontWeight: FontWeight.bold),
                        prefixIcon: const Icon(Icons.receipt_long, color: Colors.grey),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        floatingLabelBehavior: FloatingLabelBehavior.always,
                        filled: true,
                        fillColor: const Color(0xFFF1F5F9),
                      ),
                    )
                  else
                    DropdownButtonFormField<String>(
                      key: ValueKey(
                        "${_customerIdController.text}_${_customerPendingOrders.length}_${_selectedOrderId ?? ""}",
                      ),
                      initialValue: _selectedOrderId,
                      isExpanded: true,
                      decoration: InputDecoration(
                        labelText:
                            _isLoadingOrders
                                ? "Đang tải đơn chờ duyệt..."
                                : "Chọn Đơn Hàng Chờ Duyệt",
                        labelStyle: const TextStyle(fontWeight: FontWeight.bold),
                        prefixIcon: Icon(
                          Icons.receipt_long,
                          color: themeController.currentColor.value,
                        ),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      ),
                      items:
                          _customerPendingOrders.map((order) {
                            final priceStr = OrderModel.formatCurrency(order.totalPriceVAT ?? 0);
                            return DropdownMenuItem<String>(
                              value: order.orderId,
                              child: Text(
                                "${order.orderId} • VAT: $priceStr đ",
                                overflow: TextOverflow.ellipsis,
                              ),
                            );
                          }).toList(),
                      onChanged: (val) {
                        setState(() {
                          _selectedOrderId = val;
                        });
                      },
                      validator: (val) {
                        if (isDeposit && (val == null || val.isEmpty)) {
                          return "Vui lòng chọn đơn hàng cần cọc";
                        }
                        return null;
                      },
                    ),
                ],
                const SizedBox(height: 16),

                // Số tiền yêu cầu
                BaseValidateInput(
                  label: isDeposit ? "Số Tiền Cọc (VNĐ)" : "Số Tiền Yêu Cầu (VNĐ)",
                  controller: _amountController,
                  icon: Icons.payments,
                  iconColor: themeController.currentColor.value,
                  isNumberOnly: true,
                  validator: (val) {
                    if (val == null || val.trim().isEmpty) {
                      return "Vui lòng nhập số tiền";
                    }
                    final numVal = toDouble(val);
                    if (numVal <= 0) {
                      return "Số tiền yêu cầu phải lớn hơn 0";
                    }
                    return null;
                  },
                ),

                if (isDeposit && selectedOrder != null) ...[
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          "Tham khảo 30% đơn (VAT): ${OrderModel.formatCurrency(suggested30Percent)} đ",
                          style: TextStyle(
                            fontSize: 12.5,
                            color: Colors.orange.shade800,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      if (suggested30Percent > 0)
                        TextButton(
                          onPressed: () {
                            _amountController.text = OrderModel.formatCurrency(suggested30Percent);
                          },
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            minimumSize: Size.zero,
                          ),
                          child: const Text("Điền 30%", style: TextStyle(fontSize: 12.5)),
                        ),
                    ],
                  ),
                ],
                const SizedBox(height: 16),

                // Kiểu thanh toán
                ValidationHelper.dropdownForTypes(
                  type: paymentMethod,
                  items: paymentMethodList,
                  onChanged: (value) {
                    setState(() {
                      paymentMethod = value!;
                    });
                  },
                ),
                const SizedBox(height: 16),

                // Ghi chú
                TextFormField(
                  controller: _noteController,
                  maxLines: 2,
                  decoration: InputDecoration(
                    labelText: "Ghi chú (tùy chọn)",
                    hintText: "Nội dung chuyển khoản / ghi chú kế toán...",
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),

      actions: buildDialogActions(
        context: context,
        confirmColor: themeController.currentColor.value,
        onConfirm: _isLoading ? null : _submit,
      ),
    );
  }
}

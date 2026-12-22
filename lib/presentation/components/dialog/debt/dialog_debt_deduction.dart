import "package:dongtam/data/controller/theme_controller.dart";
import "package:dongtam/data/models/customer/customer_model.dart";
import "package:dongtam/data/models/customer/customer_surplus_model.dart";
import "package:dongtam/data/models/order/order_model.dart";
import "package:dongtam/data/models/warehouse/debt_deduction_request_model.dart";
import "package:dongtam/presentation/components/shared/other/auto_complete_field.dart";
import "package:dongtam/presentation/components/shared/other/base_validate_input.dart";
import "package:dongtam/presentation/components/shared/other/dialog_shared.dart";
import "package:dongtam/presentation/components/shared/other/resizable_dialog.dart";
import "package:dongtam/service/customer_service.dart";
import "package:dongtam/service/debt_service.dart";
import "package:dongtam/service/order_service.dart";
import "package:dongtam/utils/handleError/api_exception.dart";
import "package:dongtam/utils/handleError/show_snack_bar.dart";
import "package:dongtam/utils/helper/customer_search_helper.dart";
import "package:dongtam/utils/helper/helper_model.dart";
import "package:dongtam/utils/helper/reponsive/reponsive_dialog.dart";
import "package:dongtam/utils/logger/app_logger.dart";
import "package:dongtam/utils/validation/validation_helper.dart";
import "package:flutter/material.dart";
import "package:get/get.dart";
import "package:material_symbols_icons/symbols.dart";

enum DebtRequestType {
  debtDeduction("DEBT_DEDUCTION", "Cấn trừ công nợ"),
  orderDeposit("ORDER_DEPOSIT", "Cọc tiền đơn hàng");

  final String apiValue;
  final String label;
  const DebtRequestType(this.apiValue, this.label);

  static DebtRequestType fromApi(String? value) {
    return DebtRequestType.values.firstWhere(
      (e) => e.apiValue == value,
      orElse: () => DebtRequestType.debtDeduction,
    );
  }
}

enum PaymentMethodType {
  bankTransfer("bank_transfer", "Chuyển khoản"),
  cash("cash", "Tiền mặt"),
  surplus("surplus", "Tiền Dư KH");

  final String apiValue;
  final String label;
  const PaymentMethodType(this.apiValue, this.label);

  static PaymentMethodType fromApi(String? value) {
    return PaymentMethodType.values.firstWhere(
      (e) => e.apiValue == value || e.label == value,
      orElse: () => PaymentMethodType.bankTransfer,
    );
  }
}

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
  final _orderIdController = TextEditingController();
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();

  DebtRequestType _requestType = DebtRequestType.debtDeduction;
  PaymentMethodType _paymentMethod = PaymentMethodType.bankTransfer;

  List<OrderModel> _customerPendingOrders = [];
  CustomerAvailableSurplusSummary? _surplusSummary;
  String? _selectedCustomerId;
  String? _selectedOrderId;
  bool _isLoadingOrders = false;
  bool _isLoadingSurplus = false;
  bool _isLoading = false;

  bool get isEdit => widget.debtDeduction != null;
  bool get isDeposit => _requestType == DebtRequestType.orderDeposit;
  bool get isUsingSurplus => isDeposit && _paymentMethod == PaymentMethodType.surplus;

  List<PaymentMethodType> get _availablePaymentMethods =>
      isDeposit
          ? PaymentMethodType.values
          : const [PaymentMethodType.bankTransfer, PaymentMethodType.cash];

  double get _usableSurplus => _surplusSummary?.usableSurplusForDeposit ?? 0;

  int get _minDepositAmount => (_selectedGroupTotalVat * _effectiveMinDepositRate).round();

  bool get _hasEnoughSurplusForDeposit =>
      _minDepositAmount > 0 && _usableSurplus >= _minDepositAmount;

  OrderModel? get _selectedOrder {
    final targetId =
        (isEdit || widget.initialOrder != null) ? _orderIdController.text.trim() : _selectedOrderId;
    if (targetId == null || targetId.isEmpty) {
      return widget.initialOrder;
    }
    return _customerPendingOrders.where((o) => o.orderId == targetId).firstOrNull ??
        widget.initialOrder;
  }

  double get _selectedGroupTotalVat {
    if (isEdit && widget.debtDeduction?.groupTotalPriceVAT != null) {
      return widget.debtDeduction!.groupTotalPriceVAT!;
    }
    final order = _selectedOrder;
    return order?.groupTotalPriceVAT ?? order?.totalPriceVAT ?? 0;
  }

  double get _effectiveMinDepositRate {
    if (isEdit && widget.debtDeduction?.minDepositRate != null) {
      return widget.debtDeduction!.minDepositRate!;
    }
    return _selectedOrder?.minDepositRate ?? 0.3;
  }

  @override
  void initState() {
    super.initState();
    _initFormData();
    if (!isEdit && widget.initialCustomer == null) {
      CustomerService().getCachedAllCustomers().catchError((_) => <CustomerModel>[]);
    }
  }

  void _initFormData() {
    if (widget.debtDeduction != null) {
      final item = widget.debtDeduction!;

      _requestType = DebtRequestType.fromApi(item.requestType);
      _paymentMethod = PaymentMethodType.fromApi(item.paymentMethod);

      _selectedCustomerId = item.customerId;
      _customerIdController.text = item.customerId;
      _customerNameController.text = item.Customer?.customerName ?? "";
      _selectedOrderId = item.orderGroupCode;
      _orderIdController.text = item.orderGroupCode ?? "";
      _noteController.text = item.note ?? "";

      if (_customerNameController.text.isEmpty && item.customerId.isNotEmpty) {
        _fetchCustomerName(item.customerId);
      }
      _amountController.text = OrderModel.formatCurrency(item.amountRequested);
      if (isDeposit && item.customerId.isNotEmpty) {
        _loadAvailableSurplusForCustomer(item.customerId);
      }
    } else {
      if (widget.initialRequestType == DebtRequestType.orderDeposit.apiValue ||
          widget.initialOrder != null) {
        _requestType = DebtRequestType.orderDeposit;
      }
      if (widget.initialCustomer != null) {
        _selectedCustomerId = widget.initialCustomer!.customerId;
        _customerIdController.text = widget.initialCustomer!.customerId;
        _customerNameController.text = widget.initialCustomer!.customerName;
      }
      if (widget.initialOrder != null) {
        final groupCode = OrderModel.extractGroupPrefix(widget.initialOrder!.orderId);
        _selectedOrderId = groupCode;
        _orderIdController.text = groupCode;
        _customerPendingOrders = [widget.initialOrder!];
      } else if (widget.initialCustomer != null && isDeposit) {
        _loadPendingOrdersForCustomer(widget.initialCustomer!.customerId);
      }
      if (widget.initialCustomer != null && isDeposit) {
        _loadAvailableSurplusForCustomer(widget.initialCustomer!.customerId);
      }
    }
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
    final trimmedId = customerId.trim();
    if (trimmedId.isEmpty) return;
    setState(() => _isLoadingOrders = true);

    try {
      final orders = await OrderService().getPendingOrdersByCustomer(customerId: trimmedId);

      if (mounted) {
        if (_customerIdController.text.trim() != trimmedId) return;

        setState(() {
          _customerPendingOrders = orders;
          if (_selectedOrderId != null && !orders.any((o) => o.orderId == _selectedOrderId)) {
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

  Future<void> _loadAvailableSurplusForCustomer(String customerId) async {
    final trimmedId = customerId.trim();
    if (trimmedId.isEmpty) return;
    setState(() => _isLoadingSurplus = true);

    try {
      final summary = await DebtService().getAvailableSurplusForDeposit(
        customerId: trimmedId,
        excludeRequestId: isEdit ? widget.debtDeduction?.requestId : null,
      );

      if (mounted) {
        if (_customerIdController.text.trim() != trimmedId) return;
        setState(() {
          _surplusSummary = summary;
          _isLoadingSurplus = false;
        });
      }
    } catch (_) {
      if (mounted) {
        if (_customerIdController.text.trim() != trimmedId) return;
        setState(() {
          _surplusSummary = null;
          _isLoadingSurplus = false;
        });
      }
    }
  }

  Future<void> _submit() async {
    if (_isLoading) return;

    final isValidCustomer =
        isEdit ||
        widget.initialCustomer != null ||
        (_selectedCustomerId != null && _selectedCustomerId == _customerIdController.text.trim());

    if (!isValidCustomer) {
      showSnackBarError(context, "Vui lòng chọn mã khách hàng hợp lệ từ danh sách");
      return;
    }
    if (!isEdit && isDeposit && (_selectedOrderId == null || _selectedOrderId!.isEmpty)) {
      showSnackBarError(context, "Vui lòng chọn mã đơn hàng cần cọc tiền");
      return;
    }
    if (isUsingSurplus && _isLoadingSurplus) {
      showSnackBarError(context, "Đang kiểm tra tiền dư khả dụng, vui lòng đợi giây lát");
      return;
    }
    if (!_formKey.currentState!.validate()) return;

    final customerId = _customerIdController.text.trim();
    final amount = toDouble(_amountController.text);
    final note = _noteController.text.trim();

    setState(() => _isLoading = true);

    // Show loading
    showLoadingDialog(context, message: isEdit ? "Đang cập nhật..." : "Đang tạo yêu cầu...");
    await Future.delayed(const Duration(seconds: 1));

    try {
      bool success = false;

      if (isEdit) {
        success = await DebtService().updateDebtDeduction(
          requestId: widget.debtDeduction!.requestId,
          amountRequested: amount,
          paymentMethod: _paymentMethod.apiValue,
          note: note,
        );
      } else {
        success = await DebtService().createDebtDeduction(
          customerId: customerId,
          amountRequested: amount,
          paymentMethod: _paymentMethod.apiValue,
          requestType: _requestType.apiValue,
          orderGroupCode: isDeposit ? _selectedOrderId : null,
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
                ? "Tạo phiếu cọc đơn hàng thành công, đang chờ duyệt!"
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
  void dispose() {
    _customerIdController.dispose();
    _customerNameController.dispose();
    _orderIdController.dispose();
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final themeColor = themeController.currentColor.value;

    return ResizableDialog(
      initialWidth: ResponsiveSize.getWidth(context, ResponsiveType.small),
      minWidth: 560,
      maxWidth: 820,
      minHeight: 460,
      backgroundColor: Colors.white,
      title: Center(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(isEdit ? Symbols.edit_document : Symbols.add_circle, color: themeColor),
            const SizedBox(width: 8),
            Text(
              isEdit
                  ? (isDeposit ? "Sửa Phiếu Cọc Đơn Hàng" : "Sửa Yêu Cầu Cấn Trừ Nợ")
                  : (isDeposit ? "Tạo Phiếu Cọc Đơn Hàng" : "Tạo Yêu Cầu Cấn Trừ Nợ"),
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 20),
            ),
          ],
        ),
      ),
      actions: _isLoading ? [] : buildDialogActions(context: context, onConfirm: _submit),

      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Padding(
            padding: const EdgeInsets.only(top: 10),
            child: _buildFormFields(themeColor),
          ),
        ),
      ),
    );
  }

  Widget _buildFormFields(Color themeColor) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (!isEdit) ...[
          _buildLabeledDropdown(
            label: "Loại Yêu Cầu",
            value: _requestType.label,
            items: DebtRequestType.values.map((e) => e.label).toList(),
            onChanged: (value) {
              if (value == null) return;
              final selected = DebtRequestType.values.firstWhere((e) => e.label == value);
              setState(() {
                _requestType = selected;
                if (!isDeposit && _paymentMethod == PaymentMethodType.surplus) {
                  _paymentMethod = PaymentMethodType.bankTransfer;
                }
              });
              final currentCustomerId = _customerIdController.text.trim();
              if (isDeposit && currentCustomerId.isNotEmpty) {
                _loadPendingOrdersForCustomer(currentCustomerId);
                _loadAvailableSurplusForCustomer(currentCustomerId);
              }
            },
          ),
          const SizedBox(height: 16),
        ],

        // customer
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(flex: 2, child: _buildCustomerIdField(themeColor)),
            const SizedBox(width: 10),

            Expanded(
              flex: 3,
              child: ValidationHelper.customerInput(
                label: "Tên khách hàng",
                controller: _customerNameController,
                icon: Symbols.person,
                readOnly: true,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),

        // order field
        if (isDeposit) ...[
          _buildOrderField(themeColor),
          _buildSurplusInfoCard(),
          _buildDepositQuickFill(),
          const SizedBox(height: 16),
        ],

        BaseValidateInput(
          label: isDeposit ? "Số Tiền Cọc" : "Số Tiền Yêu Cầu",
          controller: _amountController,
          icon: Icons.payments,
          iconColor: themeColor,
          isNumberOnly: true,
          validator: (val) {
            if (val == null || val.trim().isEmpty) return "Vui lòng nhập số tiền";
            final typed = toDouble(val);
            if (typed <= 0) return "Số tiền nhập vào phải lớn hơn 0";

            if (isUsingSurplus) {
              if (_isLoadingSurplus) {
                return "Đang tải thông tin tiền dư khả dụng...";
              }
              final totalVat = _selectedGroupTotalVat;
              if (totalVat <= 0) {
                return "Đơn hàng có tổng giá trị 0đ, không thể cọc từ tiền dư";
              }
              final minDeposit = _minDepositAmount;
              final percent = (_effectiveMinDepositRate * 100).round();
              if (_usableSurplus < minDeposit) {
                return "Tiền dư khả dụng (${OrderModel.formatCurrency(_usableSurplus)} đ) chưa đủ $percent% (${OrderModel.formatCurrency(minDeposit)} đ)";
              }
              if (typed < minDeposit) {
                return "Số tiền cọc từ tiền dư phải tối thiểu $percent% (${OrderModel.formatCurrency(minDeposit)} đ)";
              }
              if (typed > _usableSurplus) {
                return "Số tiền cọc vượt quá tiền dư khả dụng (${OrderModel.formatCurrency(_usableSurplus)} đ)";
              }
              if (typed > totalVat) {
                return "Số tiền cọc không được vượt quá giá trị đơn hàng (${OrderModel.formatCurrency(totalVat)} đ)";
              }
            }
            return null;
          },
        ),
        if (isDeposit && !isUsingSurplus) _buildLowDepositNotice(),
        const SizedBox(height: 12),

        // payment method
        _buildLabeledDropdown(
          label: "Phương Thức Thanh Toán",
          value: _paymentMethod.label,
          items: _availablePaymentMethods.map((e) => e.label).toList(),
          onChanged: (value) {
            if (value == null) return;
            final selected = _availablePaymentMethods.firstWhere((e) => e.label == value);
            setState(() => _paymentMethod = selected);
            if (selected == PaymentMethodType.surplus &&
                _hasEnoughSurplusForDeposit &&
                toDouble(_amountController.text) <= 0) {
              _fillSuggestedDeposit(_minDepositAmount);
            }
          },
        ),
        const SizedBox(height: 18),

        // note
        TextFormField(
          controller: _noteController,
          maxLines: 3,
          style: const TextStyle(fontSize: 15),
          decoration: InputDecoration(
            labelText: "Ghi chú (tùy chọn)",
            labelStyle: const TextStyle(fontWeight: FontWeight.bold),
            hintText: "Nội dung cấn trừ nợ / cọc tiền...",
            floatingLabelBehavior: FloatingLabelBehavior.always,
            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
          ),
        ),
        const SizedBox(height: 10),
      ],
    );
  }

  void _fillSuggestedDeposit(int amount) {
    final formatted = OrderModel.formatCurrency(amount);
    _amountController.value = TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }

  Widget _buildLowDepositNotice() {
    final totalVat = _selectedGroupTotalVat;
    final rate = _effectiveMinDepositRate;
    final minDeposit = (totalVat * rate).round();
    if (minDeposit <= 0) return const SizedBox.shrink();

    final percent = (rate * 100).round();

    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: _amountController,
      builder: (context, value, _) {
        final typedAmount = toDouble(value.text);
        if (typedAmount <= 0 || typedAmount >= minDeposit) {
          return const SizedBox.shrink();
        }

        return Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Row(
            children: [
              Icon(Icons.warning_amber_rounded, size: 16, color: Colors.orange.shade800),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  "Số tiền cọc thấp hơn $percent% (${OrderModel.formatCurrency(minDeposit)} đ). Đơn hàng sẽ cần Admin duyệt.",
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: Colors.orange.shade900,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSurplusInfoCard() {
    if (!isDeposit || _customerIdController.text.trim().isEmpty) {
      return const SizedBox.shrink();
    }

    if (_isLoadingSurplus) {
      return Padding(
        padding: const EdgeInsets.only(top: 10),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: const Row(
            children: [
              SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)),
              SizedBox(width: 10),
              Text(
                "Đang kiểm tra tiền dư khả dụng của khách hàng...",
                style: TextStyle(fontSize: 12.5, color: Color(0xFF475569)),
              ),
            ],
          ),
        ),
      );
    }

    final summary = _surplusSummary;
    if (summary == null || (summary.totalSurplusBalance <= 0 && !isUsingSurplus)) {
      return const SizedBox.shrink();
    }

    const bgColor = Color(0xFFF8FAFC);
    const borderColor = Color(0xFFCBD5E1);
    const textColor = Color(0xFF334155);

    final breakdownParts = <String>[
      if (summary.lockedDepositBalance > 0)
        "Đang khóa cọc đơn khác: ${OrderModel.formatCurrency(summary.lockedDepositBalance)} đ",
      if (summary.pendingSurplusDeposit > 0)
        "Đang chờ duyệt cọc: ${OrderModel.formatCurrency(summary.pendingSurplusDeposit)} đ",
    ];

    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: borderColor),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.only(top: 2),
              child: Icon(Symbols.account_balance_wallet, color: textColor, size: 20),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Tiền dư khả dụng cho cọc: ${OrderModel.formatCurrency(summary.usableSurplusForDeposit)} đ",
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: textColor,
                    ),
                  ),
                  if (breakdownParts.isNotEmpty) ...[
                    const SizedBox(height: 3),
                    Text(
                      "Tổng dư: ${OrderModel.formatCurrency(summary.totalSurplusBalance)} đ • ${breakdownParts.join(" • ")}",
                      style: TextStyle(fontSize: 12, color: textColor.withValues(alpha: 0.9)),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDepositQuickFill() {
    final totalVat = _selectedGroupTotalVat;
    final rate = _effectiveMinDepositRate;
    final percent = (rate * 100).round();
    final suggestedMin = (totalVat * rate).round();

    if (suggestedMin <= 0) return const SizedBox.shrink();
    if (isUsingSurplus && !_hasEnoughSurplusForDeposit) return const SizedBox.shrink();

    final suggestedStr = OrderModel.formatCurrency(suggestedMin);

    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: const Color(0xFFEFF6FF),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: const Color(0xFF93C5FD)),
        ),
        child: Row(
          children: [
            const Icon(Icons.info_outline_rounded, color: Color(0xFF1E40AF), size: 20),
            const SizedBox(width: 10),

            Expanded(
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    "Cần cọc tối thiểu $percent%: $suggestedStr đ",
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1E3A8A),
                    ),
                  ),

                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ElevatedButton.icon(
                        onPressed: () => _fillSuggestedDeposit(suggestedMin),
                        icon: const Icon(Icons.bolt_rounded, size: 16, color: Colors.white),
                        label: Text(
                          "Điền $percent%",
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF2563EB),
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLabeledDropdown({
    required String label,
    required String value,
    required List<String> items,
    required ValueChanged<String?> onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5)),
        const SizedBox(height: 6),
        ValidationHelper.dropdownForTypes(type: value, items: items, onChanged: onChanged),
      ],
    );
  }

  Widget _buildCustomerIdField(Color themeColor) {
    if (isEdit || widget.initialCustomer != null) {
      return ValidationHelper.customerInput(
        label: "Mã khách hàng",
        controller: _customerIdController,
        icon: Symbols.badge,
        readOnly: true,
      );
    }

    return AutoCompleteField<CustomerModel>(
      controller: _customerIdController,
      labelText: "Mã Khách Hàng",
      icon: Symbols.badge,
      iconColor: themeColor,
      suggestionsCallback: (pattern) async {
        final customers = await CustomerService().getCachedAllCustomers();
        return CustomerSearchHelper.search(customers, pattern);
      },
      displayStringForItem: (customer) => customer.customerId,
      itemBuilder:
          (context, customer) => Material(
            color: Colors.transparent,
            child: ListTile(
              title: Text(customer.customerId),
              subtitle: Text(customer.customerName),
            ),
          ),
      onSelected: (customer) {
        _selectedCustomerId = customer.customerId;
        _customerIdController.text = customer.customerId;
        setState(() {
          _customerNameController.text = customer.customerName;
          _selectedOrderId = null;
          _orderIdController.clear();
          _surplusSummary = null;
        });
        if (isDeposit) {
          _loadPendingOrdersForCustomer(customer.customerId);
          _loadAvailableSurplusForCustomer(customer.customerId);
        }
      },
      onChanged: (value) {
        if (value.trim() != _selectedCustomerId) {
          setState(() {
            _selectedCustomerId = null;
            _customerNameController.clear();
            _customerPendingOrders = [];
            _selectedOrderId = null;
            _orderIdController.clear();
            _surplusSummary = null;
          });
        }
      },
    );
  }

  Widget _buildOrderField(Color themeColor) {
    if (isEdit || widget.initialOrder != null) {
      return BaseValidateInput(
        label: "Mã Đơn Hàng Tổng",
        controller: _orderIdController,
        icon: Icons.receipt_long,
        iconColor: Colors.grey,
        readOnly: true,
      );
    }

    return DropdownButtonFormField<String>(
      key: ValueKey(
        "${_customerIdController.text}_${_customerPendingOrders.length}_${_selectedOrderId ?? ""}",
      ),
      initialValue: _selectedOrderId,
      isExpanded: true,
      decoration: InputDecoration(
        labelText: _isLoadingOrders ? "Đang tải đơn chờ duyệt..." : "Chọn Đơn Hàng Chờ Duyệt",
        labelStyle: const TextStyle(fontWeight: FontWeight.bold),
        floatingLabelBehavior: FloatingLabelBehavior.always,
        prefixIcon: Icon(Icons.receipt_long, color: themeColor),
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      ),
      items:
          _customerPendingOrders.map((order) {
            final priceStr = OrderModel.formatCurrency(order.totalPriceVAT ?? 0);
            final countLabel = order.itemCount != null ? " (${order.itemCount} mã)" : "";

            return DropdownMenuItem<String>(
              value: order.orderId,
              child: Text(
                "${order.orderId}$countLabel • Tổng Tiền (VAT): $priceStr đ",
                overflow: TextOverflow.ellipsis,
              ),
            );
          }).toList(),
      onChanged: (val) => setState(() => _selectedOrderId = val),
      validator: (val) {
        if (isDeposit && (val == null || val.isEmpty)) {
          return "Vui lòng chọn đơn hàng cần cọc";
        }
        return null;
      },
    );
  }
}

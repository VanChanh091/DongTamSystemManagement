import "dart:typed_data";

import "package:dongtam/data/controller/badges_controller.dart";
import "package:dongtam/data/controller/theme_controller.dart";
import "package:dongtam/data/controller/upload_process_controller.dart";
import "package:dongtam/data/models/customer/customer_credit_request_model.dart";
import "package:dongtam/data/models/customer/customer_model.dart";
import "package:dongtam/data/models/order/order_model.dart";
import "package:dongtam/presentation/components/shared/cardForm/building_card_form.dart";
import "package:dongtam/presentation/components/shared/cardForm/format_key_value_card.dart";
import "package:dongtam/presentation/components/shared/other/auto_complete_field.dart";
import "package:dongtam/presentation/components/shared/other/base_validate_input.dart";
import "package:dongtam/presentation/components/shared/other/dialog_shared.dart";
import "package:dongtam/presentation/components/shared/other/resizable_dialog.dart";
import "package:dongtam/service/config/upload_cloudinary_service.dart";
import "package:dongtam/service/customer_service.dart";
import "package:dongtam/service/debt_service.dart";
import "package:dongtam/utils/handleError/api_exception.dart";
import "package:dongtam/utils/handleError/show_snack_bar.dart";
import "package:dongtam/utils/helper/helper_model.dart";
import "package:dongtam/utils/helper/image/paste_multi_images.dart";
import "package:dongtam/utils/helper/reponsive/reponsive_dialog.dart";
import "package:dongtam/utils/logger/app_logger.dart";
import "package:dongtam/utils/validation/validation_helper.dart";
import "package:flutter/material.dart";
import "package:get/get.dart";
import "package:material_symbols_icons/symbols.dart";

typedef _ProfileRow = Map<String, dynamic>;

class DialogCustomerCreditRequest extends StatefulWidget {
  final CustomerCreditRequestModel? creditRequest;
  final CustomerModel? initialCustomer;
  final VoidCallback onSuccess;

  const DialogCustomerCreditRequest({
    super.key,
    this.creditRequest,
    this.initialCustomer,
    required this.onSuccess,
  });

  @override
  State<DialogCustomerCreditRequest> createState() => _DialogCustomerCreditRequestState();
}

class _DialogCustomerCreditRequestState extends State<DialogCustomerCreditRequest> {
  static const Map<String, String> _paymentMapping = {
    "daily": "Theo ngày",
    "weekly": "Theo tuần",
    "monthly": "Theo tháng",
    "custom_days": "Tùy chỉnh",
  };

  static const Map<int, String> _closingDaysWeekMapping = {
    1: "Thứ 2",
    2: "Thứ 3",
    3: "Thứ 4",
    4: "Thứ 5",
    5: "Thứ 6",
    6: "Thứ 7",
    0: "Chủ nhật",
  };

  static final List<String> _paymentTypeLabels = _paymentMapping.values.toList();
  static final List<String> _closingDayWeekLabels = _closingDaysWeekMapping.values.toList();

  final _formKey = GlobalKey<FormState>();
  final _themeController = Get.find<ThemeController>();
  final _badgesController = Get.find<BadgesController>();

  final _customerIdController = TextEditingController();
  final _customerNameController = TextEditingController();
  final _debtLimitController = TextEditingController();
  final _closingDaysController = TextEditingController();
  final _paymentTermDaysController = TextEditingController();
  final _reasonController = TextEditingController();

  String _paymentTypeLabel = "Theo ngày";
  String _closingDayWeekLabel = "Thứ 2";
  CustomerModel? _selectedCustomer;
  bool _isLoading = false;

  final List<CustomerCreditImageModel> _existingImages = [];
  final List<Uint8List> _pickedImages = [];
  final List<int> _deletedImageIds = [];

  bool get isEdit => widget.creditRequest != null;

  String get _paymentTypeCode =>
      _paymentMapping.entries
          .firstWhere(
            (e) => e.value == _paymentTypeLabel,
            orElse: () => const MapEntry("daily", "Theo ngày"),
          )
          .key;

  @override
  void initState() {
    super.initState();

    _debtLimitController.addListener(_onPreviewChanged);
    _closingDaysController.addListener(_onPreviewChanged);
    _paymentTermDaysController.addListener(_onPreviewChanged);

    _initFormData();
  }

  void _initFormData() {
    if (widget.creditRequest != null) {
      final item = widget.creditRequest!;
      _selectedCustomer = item.customer;
      _customerIdController.text = item.customerId;
      _customerNameController.text = item.customer?.customerName ?? "";
      _debtLimitController.text = OrderModel.formatCurrency(item.proposedDebtLimit);
      _paymentTermDaysController.text = item.proposedPaymentTermDays.toString();
      _reasonController.text = item.reason;
      _paymentTypeLabel = _paymentMapping[item.proposedPaymentType] ?? "Theo ngày";
      _applyClosingDaysToInputs(item.proposedPaymentType, item.proposedClosingDays);
      _existingImages
        ..clear()
        ..addAll(item.images);
    } else if (widget.initialCustomer != null) {
      _applyCustomerDefaults(widget.initialCustomer!);
    } else {
      _debtLimitController.text = "0";
      _paymentTermDaysController.text = "0";
    }
  }

  void _applyCustomerDefaults(CustomerModel customer) {
    _selectedCustomer = customer;
    _customerIdController.text = customer.customerId;
    _customerNameController.text = customer.customerName;

    final payment = customer.payment;
    if (payment == null) {
      _debtLimitController.text = "0";
      _paymentTermDaysController.text = "0";
      _paymentTypeLabel = "Theo ngày";
      _closingDaysController.clear();
      return;
    }

    final paymentCode = payment.paymentType ?? "daily";
    _debtLimitController.text = OrderModel.formatCurrency(payment.debtLimit ?? 0);
    _paymentTermDaysController.text = payment.paymentTermDays.toString();
    _paymentTypeLabel = _paymentMapping[paymentCode] ?? "Theo ngày";
    _applyClosingDaysToInputs(paymentCode, payment.closingDays ?? []);
  }

  void _applyClosingDaysToInputs(String paymentCode, List<int> days) {
    if (paymentCode == "weekly" && days.isNotEmpty) {
      _closingDayWeekLabel = _closingDaysWeekMapping[days.first] ?? "Thứ 2";
      _closingDaysController.clear();
    } else if (days.isNotEmpty) {
      _closingDaysController.text = days.join(", ");
    } else {
      _closingDaysController.clear();
    }
  }

  void _onPreviewChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _debtLimitController.removeListener(_onPreviewChanged);
    _closingDaysController.removeListener(_onPreviewChanged);
    _paymentTermDaysController.removeListener(_onPreviewChanged);

    _customerIdController.dispose();
    _customerNameController.dispose();
    _debtLimitController.dispose();
    _closingDaysController.dispose();
    _paymentTermDaysController.dispose();
    _reasonController.dispose();
    super.dispose();
  }

  String _formatClosingDaysText(String paymentCode, List<int> days) {
    if (paymentCode == "daily") return "Hằng ngày";
    if (days.isEmpty) return "-";
    if (paymentCode == "weekly") {
      return _closingDaysWeekMapping[days.first] ?? "Thứ ${days.first}";
    }
    return days.join(", ");
  }

  List<int> _parseClosingDays(String paymentCode) {
    if (paymentCode == "daily") return [];
    if (paymentCode == "weekly") {
      final selectedDay =
          _closingDaysWeekMapping.entries
              .firstWhere(
                (e) => e.value == _closingDayWeekLabel,
                orElse: () => const MapEntry(1, "Thứ 2"),
              )
              .key;
      return [selectedDay];
    }
    return ValidationHelper.parseClosingDays(_closingDaysController.text);
  }

  String? _validateClosingDays(String paymentCode, List<int> closingDays) {
    if (paymentCode == "weekly" || paymentCode == "daily") return null;
    return ValidationHelper.validateClosingDaysInput(
      paymentCode: paymentCode,
      rawText: _closingDaysController.text,
    );
  }

  Future<void> _submit() async {
    final customerId = _customerIdController.text.trim();
    if (customerId.isEmpty) {
      showSnackBarError(context, "Vui lòng chọn khách hàng");
      return;
    }
    if (!_formKey.currentState!.validate()) return;

    final paymentCode = _paymentTypeCode;
    final closingDays = _parseClosingDays(paymentCode);
    final closingError = _validateClosingDays(paymentCode, closingDays);
    if (closingError != null) {
      showSnackBarError(context, closingError);
      return;
    }

    final debtLimit = toDouble(_debtLimitController.text);
    final paymentTermDays = int.tryParse(_paymentTermDaysController.text.trim()) ?? 0;
    final reason = _reasonController.text.trim();
    final uploadCtrl = Get.find<UploadProcessController>();

    setState(() => _isLoading = true);
    if (!mounted) return;

    try {
      uploadCtrl.isUploading.value = true;
      uploadCtrl.updateProgress(0.1, "Đang xử lý...");

      List<Map<String, String>> uploadedImages = [];
      if (_pickedImages.isNotEmpty) {
        final total = _pickedImages.length;
        final result = await UploadCloudinaryService().uploadMultipleToCloudinary(
          folderName: "customer_credits",
          imageBytesList: List<Uint8List>.from(_pickedImages),
          onProgress: (p) {
            final totalProgress = 0.1 + (p * 0.7);
            uploadCtrl.updateProgress(totalProgress, "Đang tải $total ảnh lên hệ thống...");
          },
        );

        if (result == null) {
          uploadCtrl.isUploading.value = false;
          if (mounted) {
            setState(() => _isLoading = false);
            showSnackBarError(context, "Tải ảnh lên thất bại, vui lòng thử lại");
          }
          return;
        }
        uploadedImages = result;
      } else {
        uploadCtrl.updateProgress(0.8, "Đang gửi yêu cầu...");
      }

      uploadCtrl.updateProgress(0.85, isEdit ? "Đang cập nhật..." : "Đang lưu yêu cầu...");

      final success =
          isEdit
              ? await DebtService().updateCreditRequest(
                requestId: widget.creditRequest!.requestId,
                debtLimit: debtLimit,
                paymentType: paymentCode,
                closingDays: closingDays,
                paymentTermDays: paymentTermDays,
                reason: reason,
                images: uploadedImages,
                deleteImageIds: _deletedImageIds,
              )
              : await DebtService().createCreditRequest(
                customerId: customerId,
                debtLimit: debtLimit,
                paymentType: paymentCode,
                closingDays: closingDays,
                paymentTermDays: paymentTermDays,
                reason: reason,
                images: uploadedImages,
              );

      if (!mounted) {
        uploadCtrl.isUploading.value = false;
        return;
      }

      if (success) {
        uploadCtrl.updateProgress(1.0, "Đã lưu xong!");
        await Future.delayed(const Duration(milliseconds: 500));
        uploadCtrl.complete(
          isEdit
              ? "Cập nhật yêu cầu duyệt công nợ thành công!"
              : "Đã gửi yêu cầu duyệt công nợ lên Admin!",
        );
        _badgesController.fetchCreditRequests();
        widget.onSuccess();
        if (mounted) Navigator.of(context).pop();
      } else {
        uploadCtrl.isUploading.value = false;
      }
    } on ApiException catch (e) {
      uploadCtrl.isUploading.value = false;
      if (mounted) {
        showSnackBarError(context, e.message ?? "Có lỗi xảy ra, vui lòng thử lại");
      }
    } catch (e, s) {
      uploadCtrl.isUploading.value = false;
      AppLogger.e("Lỗi gửi yêu cầu công nợ", error: e, stackTrace: s);
      if (mounted) {
        showSnackBarError(context, "Có lỗi xảy ra: $e");
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final themeColor = _themeController.currentColor.value;

    return ResizableDialog(
      initialWidth: ResponsiveSize.getWidth(context, ResponsiveType.large),
      minWidth: 820,
      maxWidth: 1400,
      minHeight: 540,
      backgroundColor: Colors.white,
      title: Center(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(isEdit ? Symbols.edit_document : Symbols.request_quote, color: themeColor),
            const SizedBox(width: 8),
            Text(
              isEdit ? "Sửa Yêu Cầu Duyệt Công Nợ" : "Biểu Mẫu Xin Cấp / Đổi Công Nợ",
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
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 3,
                  child: Column(children: [_buildFormCard(themeColor), _buildImagesCard()]),
                ),
                const SizedBox(width: 18),
                Expanded(flex: 2, child: _buildPreviewColumn()),
              ],
            ),
          ),
        ),
      ),
    );
  }

  //left form card
  Widget _buildFormCard(Color themeColor) {
    final isDaily = _paymentTypeCode == "daily";
    final isWeekly = _paymentTypeCode == "weekly";

    return buildingCard(
      title: "Thông Tin Công Nợ",
      children: [
        // customer info
        _buildCustomerIdField(themeColor),
        const SizedBox(height: 16),

        ValidationHelper.customerInput(
          label: "Tên khách hàng",
          controller: _customerNameController,
          icon: Symbols.person,
          readOnly: true,
        ),
        const SizedBox(height: 16),

        // debt limit and payment term
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // debt limit
            Expanded(
              child: BaseValidateInput(
                label: "Hạn Mức Xin Cấp",
                controller: _debtLimitController,
                icon: Icons.money,
                iconColor: themeColor,
                isNumberOnly: true,
                validator: (val) {
                  if (val == null || val.trim().isEmpty) return "Vui lòng nhập hạn mức (>= 0)";
                  if (toDouble(val) < 0) return "Hạn mức phải >= 0";
                  return null;
                },
              ),
            ),
            const SizedBox(width: 14),

            // payment term days
            Expanded(
              child: BaseValidateInput(
                label: "Số Ngày Công Nợ",
                controller: _paymentTermDaysController,
                icon: Icons.timelapse,
                iconColor: themeColor,
                isNumberOnly: true,
                validator: (val) {
                  if (val == null || val.trim().isEmpty) {
                    return "Vui lòng nhập số ngày công nợ (>= 0)";
                  }
                  final parsed = int.tryParse(val.trim());
                  if (parsed == null || parsed < 0) {
                    return "Số ngày công nợ phải là số nguyên >= 0";
                  }
                  return null;
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),

        // payment type and closing days
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    "Kiểu Thanh Toán",
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5),
                  ),
                  const SizedBox(height: 6),

                  // payment type dropdown
                  ValidationHelper.dropdownForTypes(
                    type: _paymentTypeLabel,
                    items: _paymentTypeLabels,
                    onChanged: (value) {
                      if (value == null) return;
                      setState(() {
                        _paymentTypeLabel = value;
                        if (_paymentTypeCode == "daily") {
                          _closingDaysController.clear();
                        }
                      });
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(width: 14),

            // closing days input
            Expanded(
              child: _buildClosingDayField(
                isDaily: isDaily,
                isWeekly: isWeekly,
                themeColor: isDaily ? Colors.grey : themeColor,
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),

        // reason input
        TextFormField(
          controller: _reasonController,
          maxLines: 3,
          style: const TextStyle(fontSize: 14.5),
          decoration: InputDecoration(
            labelText: "Lý Do Xin Cấp / Điều Chỉnh Công Nợ *",
            labelStyle: const TextStyle(fontWeight: FontWeight.bold),
            hintText: "Nêu rõ lý do...",
            floatingLabelBehavior: FloatingLabelBehavior.always,
            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
          ),
          validator: (val) {
            if (val == null || val.trim().isEmpty) {
              return "Vui lòng nhập lý do đề xuất";
            }
            return null;
          },
        ),
      ],
    );
  }

  Widget _buildImagesCard() {
    return buildingCard(
      title: "Hình Ảnh Đính Kèm",
      children: [
        PasteMultiImages(
          existingImages: _existingImages,
          pickedImages: _pickedImages,
          onRemoveExisting: (imageId) {
            setState(() {
              _existingImages.removeWhere((img) => img.imageId == imageId);
              if (!_deletedImageIds.contains(imageId)) {
                _deletedImageIds.add(imageId);
              }
            });
          },
          onAddImages: (addedBytes) {
            setState(() {
              _pickedImages.addAll(addedBytes);
            });
          },
          onRemovePicked: (index) {
            setState(() {
              if (index >= 0 && index < _pickedImages.length) {
                _pickedImages.removeAt(index);
              }
            });
          },
        ),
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
        final result = await CustomerService().getCustomers(field: "customerId", keyword: pattern);
        final customers = result["customers"];
        return customers is List<CustomerModel> ? customers : [];
      },
      displayStringForItem: (c) => c.customerId,
      itemBuilder:
          (_, c) => Material(
            color: Colors.transparent,
            child: ListTile(title: Text(c.customerId), subtitle: Text(c.customerName)),
          ),
      onSelected: (c) => setState(() => _applyCustomerDefaults(c)),
    );
  }

  Widget _buildClosingDayField({
    required bool isDaily,
    required bool isWeekly,
    required Color themeColor,
  }) {
    if (isWeekly) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "Thứ Chốt Công Nợ",
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5),
          ),
          const SizedBox(height: 6),

          // closing day dropdown for weekly
          ValidationHelper.dropdownForTypes(
            type: _closingDayWeekLabel,
            items: _closingDayWeekLabels,
            onChanged: (val) {
              if (val != null) setState(() => _closingDayWeekLabel = val);
            },
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text("", style: TextStyle(fontSize: 13.5)),
        const SizedBox(height: 6),
        BaseValidateInput(
          label:
              _paymentTypeCode == "custom_days"
                  ? "Ngày Chốt (VD: 15, 30)"
                  : _paymentTypeCode == "monthly"
                  ? "Ngày Chốt (31 = cuối tháng)"
                  : "Ngày Chốt Công Nợ",
          controller: _closingDaysController,
          icon: Icons.calendar_today,
          iconColor: themeColor,
          readOnly: isDaily,
          validator: (value) {
            if (isDaily) return null;
            return ValidationHelper.validateClosingDaysInput(
              paymentCode: _paymentTypeCode,
              rawText: value ?? "",
            );
          },
        ),
      ],
    );
  }

  Widget _buildPreviewColumn() {
    final hasCustomerContext = isEdit || _selectedCustomer != null;

    return Column(
      children: [
        buildingCard(
          title: "Hồ Sơ Công Nợ Hiện Tại",
          children:
              hasCustomerContext
                  ? formatKeyValueRows(
                    rows: _buildCurrentProfileRows(),
                    columnCount: 1,
                    labelWidth: 155,
                    centerAlign: true,
                    fontSize: 15,
                  )
                  : const [
                    Padding(
                      padding: EdgeInsets.symmetric(vertical: 12),
                      child: Text(
                        "Chọn Mã Khách Hàng để xem dư nợ và hạn mức hiện tại.",
                        style: TextStyle(color: Colors.black54, fontSize: 14),
                      ),
                    ),
                  ],
        ),
        buildingCard(
          title: "Tóm Tắt Thay Đổi",
          children: formatKeyValueRows(
            rows: _buildDiffSummaryRows(hasCustomerContext: hasCustomerContext),
            columnCount: 1,
            labelWidth: 155,
            centerAlign: false,
            fontSize: 15,
          ),
        ),
      ],
    );
  }

  Widget _buildRightCardText(String text, {Color color = Colors.black87}) {
    return Text(text, style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15, color: color));
  }

  // profile rows for current profile
  List<_ProfileRow> _buildCurrentProfileRows() {
    final req = widget.creditRequest;
    final payment = _selectedCustomer?.payment;

    final oldHasCredit = isEdit ? req!.oldHasCredit : (payment?.hasCredit ?? false);
    final oldDebtCurrent = payment?.debtCurrent ?? 0;
    final oldDebtLimit = isEdit ? req!.oldDebtLimit : (payment?.debtLimit ?? 0);
    final oldPaymentCode = isEdit ? req!.oldPaymentType : (payment?.paymentType ?? "daily");
    final oldClosingDays = isEdit ? req!.oldClosingDays : (payment?.closingDays ?? []);
    final oldTermDays = isEdit ? req!.oldPaymentTermDays : (payment?.paymentTermDays ?? 0);

    final oldPaymentLabel = _paymentMapping[oldPaymentCode] ?? "Theo ngày";
    final oldClosingText = _formatClosingDaysText(oldPaymentCode, oldClosingDays);

    return [
      {"leftKey": "Trạng Thái", "leftValue": _buildStatusBadge(oldHasCredit)},
      {
        "leftKey": "Dư Nợ Hiện Tại",
        "leftValue": _buildRightCardText("${OrderModel.formatCurrency(oldDebtCurrent)} đ"),
      },
      {
        "leftKey": "Hạn Mức Hiện Tại",
        "leftValue": _buildRightCardText("${OrderModel.formatCurrency(oldDebtLimit)} đ"),
      },
      {
        "leftKey": "Điều Khoản",
        "leftValue": _buildRightCardText("$oldPaymentLabel • $oldTermDays ngày"),
      },
      if (oldPaymentCode != "daily")
        {"leftKey": "Ngày Chốt", "leftValue": _buildRightCardText(oldClosingText)},
    ];
  }

  // diff summary rows for the changes
  List<_ProfileRow> _buildDiffSummaryRows({required bool hasCustomerContext}) {
    final req = widget.creditRequest;
    final payment = _selectedCustomer?.payment;

    final oldDebtLimit = isEdit ? req!.oldDebtLimit : (payment?.debtLimit ?? 0);
    final oldPaymentCode = isEdit ? req!.oldPaymentType : (payment?.paymentType ?? "daily");
    final oldClosingDays = isEdit ? req!.oldClosingDays : (payment?.closingDays ?? []);
    final oldTermDays = isEdit ? req!.oldPaymentTermDays : (payment?.paymentTermDays ?? 0);

    final oldPaymentLabel = _paymentMapping[oldPaymentCode] ?? "Theo ngày";
    final oldClosingText = _formatClosingDaysText(oldPaymentCode, oldClosingDays);

    final newDebtLimit = toDouble(_debtLimitController.text);
    final newTermDays = int.tryParse(_paymentTermDaysController.text.trim()) ?? 0;
    final newClosingText = _formatClosingDaysText(
      _paymentTypeCode,
      _parseClosingDays(_paymentTypeCode),
    );

    final limitDiff = newDebtLimit - oldDebtLimit;
    final termDiff = newTermDays - oldTermDays;
    final isPaymentChanged = oldPaymentLabel != _paymentTypeLabel;
    final isClosingChanged = oldClosingText != newClosingText;

    return [
      {
        "leftKey": "Hạn Mức",
        "leftValue": Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildRightCardText(
              "${OrderModel.formatCurrency(oldDebtLimit)} → ${OrderModel.formatCurrency(newDebtLimit)} đ",
            ),

            // show diff if customer context exists
            if (hasCustomerContext && limitDiff != 0)
              Text(
                "(${limitDiff > 0 ? "+" : ""}${OrderModel.formatCurrency(limitDiff)} đ)",
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: limitDiff > 0 ? Colors.green.shade700 : Colors.orange.shade800,
                ),
              ),
          ],
        ),
      },
      {
        "leftKey": "Kiểu Thanh Toán",
        "leftValue": _buildRightCardText(
          isPaymentChanged
              ? "$oldPaymentLabel → $_paymentTypeLabel"
              : "$_paymentTypeLabel (không đổi)",
          color: isPaymentChanged ? Colors.blue.shade800 : Colors.black87,
        ),
      },
      {
        "leftKey": "Ngày Chốt",
        "leftValue": _buildRightCardText(
          isClosingChanged ? "$oldClosingText → $newClosingText" : newClosingText,
          color: isClosingChanged ? Colors.blue.shade800 : Colors.black87,
        ),
      },
      {
        "leftKey": "Hạn Thanh Toán",
        "leftValue": Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildRightCardText("$oldTermDays ngày → $newTermDays ngày"),
            if (hasCustomerContext && termDiff != 0)
              Text(
                "(${termDiff > 0 ? "+" : ""}$termDiff ngày)",
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: termDiff > 0 ? Colors.green.shade700 : Colors.orange.shade800,
                ),
              ),
          ],
        ),
      },
    ];
  }

  Widget _buildStatusBadge(bool hasCredit) {
    final bgColor = hasCredit ? const Color(0xFFE0F2FE) : const Color(0xFFFFF7ED);
    final borderColor = hasCredit ? const Color(0xFF7DD3FC) : const Color(0xFFFDBA74);
    final textColor = hasCredit ? const Color(0xFF0369A1) : const Color(0xFFC2410C);

    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: borderColor),
        ),
        child: Text(
          hasCredit ? "Đã cấp công nợ" : "Chưa cấp công nợ",
          style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: textColor),
        ),
      ),
    );
  }
}

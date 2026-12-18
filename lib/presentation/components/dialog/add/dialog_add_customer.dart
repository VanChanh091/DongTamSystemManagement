import "package:dongtam/data/controller/user_controller.dart";
import "package:dongtam/data/models/customer/customer_model.dart";
import "package:dongtam/data/models/customer/customer_payment_model.dart";
import "package:dongtam/data/models/order/order_model.dart";
import "package:dongtam/data/models/user/user_user_model.dart";
import "package:dongtam/presentation/components/dialog/debt/dialog_customer_credit_request.dart";
import "package:dongtam/service/customer_service.dart";
import "package:dongtam/utils/extension/extension_helper.dart";
import "package:dongtam/utils/handleError/api_exception.dart";
import "package:dongtam/presentation/components/shared/cardForm/building_card_form.dart";
import "package:dongtam/presentation/components/shared/cardForm/format_key_value_card.dart";
import "package:dongtam/presentation/components/shared/other/base_validate_input.dart";
import "package:dongtam/presentation/components/shared/other/dialog_shared.dart";
import "package:dongtam/presentation/components/shared/other/resizable_dialog.dart";
import "package:dongtam/utils/helper/helper_model.dart";
import "package:dongtam/utils/helper/reponsive/reponsive_dialog.dart";
import "package:dongtam/utils/logger/app_logger.dart";
import "package:dongtam/utils/handleError/show_snack_bar.dart";
import "package:dongtam/utils/validation/validation_helper.dart";
import "package:flutter/material.dart";
import "package:get/get.dart";

class CustomerDialog extends StatefulWidget {
  final CustomerModel? customer;
  final VoidCallback onCustomerAddOrUpdate;

  const CustomerDialog({super.key, this.customer, required this.onCustomerAddOrUpdate});

  @override
  State<CustomerDialog> createState() => _CustomerDialogState();
}

class _CustomerDialogState extends State<CustomerDialog> {
  late Future<List<UserUserModel>> futureUserSales;
  final formKey = GlobalKey<FormState>();
  final userController = Get.find<UserController>();

  List<CustomerModel> allCustomers = [];
  bool isLoading = true;
  String? idServerError;
  String? mstServerError;

  final _idController = TextEditingController();
  final _nameController = TextEditingController();
  final _companyNameController = TextEditingController();
  final _companyAddressController = TextEditingController();
  final _shippingAddressController = TextEditingController();
  final _distanceController = TextEditingController();
  final _mstController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _contactPersonController = TextEditingController();
  final _customerSourceController = TextEditingController();

  int? selectedUserId;
  String? cskhSelected;

  late String typeRating = "Bình Thường";
  final List<String> itemRating = ["Xấu", "Bình Thường", "Tốt", "VIP"];

  //payment
  String paymentType = "Theo ngày";
  final List<String> itemsPaymentType = ["Theo ngày", "Theo tuần", "Theo tháng", "Tùy chỉnh"];
  final Map<String, String> paymentMapping = {
    "daily": "Theo ngày",
    "weekly": "Theo tuần",
    "monthly": "Theo tháng",
    "custom_days": "Tùy chỉnh",
  };

  String closingDay = "Thứ 2";
  final List<String> itemClosingDay = [
    "Thứ 2",
    "Thứ 3",
    "Thứ 4",
    "Thứ 5",
    "Thứ 6",
    "Thứ 7",
    "Chủ nhật",
  ];
  final Map<int, String> closingDaysMapping = {
    1: "Thứ 2",
    2: "Thứ 3",
    3: "Thứ 4",
    4: "Thứ 5",
    5: "Thứ 6",
    6: "Thứ 7",
    0: "Chủ nhật",
  };

  final _debtLimitController = TextEditingController();
  final _closingDaysController = TextEditingController();
  final _paymentTermDaysController = TextEditingController();
  final _legalRepresentativeController = TextEditingController();
  final _invoiceRateController = TextEditingController();
  final _reasonController = TextEditingController();

  bool hasCredit = false;
  bool _hasManualCreditToggle = false;
  bool isAllowedToSell = true;

  @override
  void initState() {
    super.initState();

    if (widget.customer != null) {
      customerInitState();
    } else {
      _debtLimitController.text = "0";
      _paymentTermDaysController.text = "0";
      _invoiceRateController.text = "0";
    }

    _debtLimitController.addListener(_syncAutoHasCredit);
    _paymentTermDaysController.addListener(_syncAutoHasCredit);

    futureUserSales = CustomerService().getUserSales();
    getPhoneCustomer();
  }

  void _syncAutoHasCredit() {
    if (_hasManualCreditToggle || userController.role.value != "admin") return;
    final limit = toDouble(_debtLimitController.text);
    final termDays = int.tryParse(_paymentTermDaysController.trimmed) ?? 0;
    final isNonDaily = paymentType != "Theo ngày" && paymentType != "daily";
    final configured = limit > 0 || termDays > 0 || isNonDaily;
    if (hasCredit != configured && mounted) {
      setState(() => hasCredit = configured);
    }
  }

  //create value of customer to update
  void customerInitState() {
    final customer = widget.customer!;
    final payment = customer.payment;

    _idController.text = customer.customerId;
    _nameController.text = customer.customerName;
    _companyNameController.text = customer.companyName;
    _companyAddressController.text = customer.companyAddress;
    _shippingAddressController.text = customer.shippingAddress;
    _distanceController.text = customer.distance?.toString() ?? "0";
    _mstController.text = customer.mst;
    _phoneController.text = customer.phone;
    _emailController.text = customer.email ?? "";
    _contactPersonController.text = customer.contactPerson ?? "";
    _customerSourceController.text = customer.customerSource;
    _legalRepresentativeController.text = customer.legalRepresentative ?? "";
    final rate = customer.invoiceRate ?? 0;
    _invoiceRateController.text = rate % 1 == 0 ? rate.toInt().toString() : rate.toString();
    cskhSelected = customer.cskh;
    selectedUserId = customer.userId;

    //=====================PAYMENT=======================
    _debtLimitController.text = OrderModel.formatCurrency(payment?.debtLimit ?? 0);
    _closingDaysController.text =
        (payment?.closingDays != null && payment!.closingDays!.isNotEmpty)
            ? payment.closingDays!.join(", ")
            : "";
    _paymentTermDaysController.text = payment?.paymentTermDays.toString() ?? "0";
    hasCredit = payment?.hasCredit ?? false;
    isAllowedToSell = payment?.isAllowedToSell ?? true;
    _reasonController.text = payment?.reason ?? "";

    //dropdown
    typeRating = customer.rateCustomer ?? "";
    paymentType = paymentMapping[payment?.paymentType] ?? "Theo ngày";

    closingDay =
        (payment?.closingDays != null && payment!.closingDays!.isNotEmpty)
            ? closingDaysMapping[payment.closingDays!.first] ?? "Thứ 2"
            : "Thứ 2";
  }

  //get all customer to check sdt
  Future<void> getPhoneCustomer() async {
    try {
      final result = await CustomerService().getCustomers(noPaging: true);
      allCustomers = result["customers"] as List<CustomerModel>;
    } catch (e, s) {
      AppLogger.e("Lỗi khi tải danh sách khách hàng", error: e, stackTrace: s);
    } finally {
      setState(() {
        isLoading = false;
      });
    }
  }

  void submit() async {
    if (!formKey.currentState!.validate()) {
      return;
    }

    //check sdt is existed
    if (mounted) {
      if (widget.customer == null && _phoneController.text.isNotEmpty) {
        final isPhoneExist = allCustomers.any(
          (customer) => customer.phone == _phoneController.text,
        );

        if (isPhoneExist) {
          AppLogger.w("Số điện thoại đã tồn tại: ${_phoneController.text}");
          final shouldContinue = await showDialog<bool>(
            context: context,
            builder:
                (context) => AlertDialog(
                  backgroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  title: Row(
                    children: [
                      Icon(Icons.warning_amber_rounded, color: Colors.orange),
                      const SizedBox(width: 8),
                      const Text("Cảnh báo", style: TextStyle(fontWeight: FontWeight.bold)),
                    ],
                  ),
                  content: const Text(
                    "Số điện thoại này đã tồn tại trong hệ thống.\nBạn có chắc chắn muốn tiếp tục lưu không?",
                    style: TextStyle(fontSize: 16),
                  ),
                  actionsPadding: EdgeInsets.symmetric(horizontal: 15, vertical: 15),
                  actionsAlignment: MainAxisAlignment.end,
                  actions: [
                    TextButton.icon(
                      label: const Text(
                        "Huỷ",
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          color: Colors.red,
                        ),
                      ),
                      onPressed: () => Navigator.of(context).pop(false),
                    ),
                    ElevatedButton.icon(
                      label: const Text(
                        "Tiếp tục",
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          color: Colors.white,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      onPressed: () => Navigator.of(context).pop(true),
                    ),
                  ],
                ),
          );

          if (shouldContinue != true) return;
        }
      }
    }

    // Show loading
    if (!mounted) return;
    showLoadingDialog(context);
    await Future.delayed(const Duration(seconds: 1));

    try {
      final paymentTypeConvert = paymentMapping.keys.firstWhere(
        (k) => paymentMapping[k] == paymentType,
        orElse: () => "daily",
      );

      List<int> closingDays = [];

      if (paymentTypeConvert == 'weekly') {
        final selectedInt =
            closingDaysMapping.entries
                .firstWhere((e) => e.value == closingDay, orElse: () => const MapEntry(1, 'Thứ 2'))
                .key;
        closingDays = [selectedInt];
      } else if (paymentTypeConvert == 'monthly' || paymentTypeConvert == 'custom_days') {
        closingDays = ValidationHelper.parseClosingDays(_closingDaysController.trimmed);
      } else {
        closingDays = [];
      }

      if (selectedUserId == null || selectedUserId == 0) {
        if (!mounted) return;
        showSnackBarError(context, "Vui lòng chọn nhân viên CSKH hợp lệ");
        Navigator.pop(context);
        return;
      }

      // Chuẩn hóa dữ liệu đầu vào
      final payment = CustomerPaymentModel(
        cusPaymentId: widget.customer?.payment?.cusPaymentId ?? 0,
        customerId: widget.customer?.customerId ?? "",
        debtLimit: toDouble(_debtLimitController.text),
        paymentType: paymentTypeConvert,
        closingDays: closingDays,
        paymentTermDays: int.tryParse(_paymentTermDaysController.trimmed) ?? 0,
        hasCredit: hasCredit,
        isAllowedToSell: isAllowedToSell,
        reason: isAllowedToSell ? null : _reasonController.superClean,
      );

      final newCustomer = CustomerModel(
        customerId: _idController.trimmed.toUpperCase(), //prefix
        customerName: _nameController.superClean,
        companyName: _companyNameController.superClean,
        companyAddress: _companyAddressController.superClean,
        shippingAddress: _shippingAddressController.superClean,
        distance: double.tryParse(_distanceController.trimmed) ?? 0,
        mst: _mstController.trimmed,
        phone: _phoneController.trimmed,
        email: _emailController.trimmed,
        rateCustomer: typeRating,
        legalRepresentative: _legalRepresentativeController.superClean,
        invoiceRate: double.tryParse(_invoiceRateController.trimmed) ?? 0,
        contactPerson: _contactPersonController.superClean,
        customerSource: _customerSourceController.trimmed,
        cskh: cskhSelected ?? "",
        userId: selectedUserId,
        payment: payment,
      );

      final bool isAdd = widget.customer == null;
      AppLogger.i(
        isAdd
            ? "Thêm khách hàng mới: ${newCustomer.customerId}"
            : "Cập nhật khách hàng: ${newCustomer.customerId}",
      );

      final bool success;
      if (isAdd) {
        success = await CustomerService().addCustomer(customerData: newCustomer.toJson());
      } else {
        success = await CustomerService().updateCustomer(
          customerId: newCustomer.customerId,
          updateCustomer: newCustomer.toJson(),
        );
      }

      if (success) {
        if (!mounted) return;
        Navigator.pop(context); // đóng dialog loading

        // Thông báo thành công
        showSnackBarSuccess(context, isAdd ? "Thêm thành công" : "Cập nhật thành công");

        widget.onCustomerAddOrUpdate();
        Navigator.of(context).pop();
      }
    } on ApiException catch (e) {
      setState(() {
        switch (e.errorCode) {
          case "PREFIX_ALREADY_EXISTS":
            idServerError = "Mã khách hàng này đã tồn tại";
            break;
          case "MST_ALREADY_EXISTS":
            mstServerError = "Mã số thuế này đã tồn tại";
            break;
          case "INVALID_DEBT_LIMIT":
          case "INVALID_PAYMENT_TERM":
          case "INVALID_PAYMENT_TYPE":
          case "INVALID_CLOSING_DAYS":
          case "INVALID_INVOICE_RATE":
          case "INVALID_EMAIL":
            showSnackBarError(context, e.message ?? "Dữ liệu không hợp lệ");
            break;
          default:
            showSnackBarError(context, e.message ?? "Có lỗi xảy ra, vui lòng thử lại");
        }
      });

      WidgetsBinding.instance.addPostFrameCallback((_) {
        formKey.currentState!.validate();
      });

      if (!mounted) return;
      Navigator.pop(context); // đóng dialog loading
    } catch (e, s) {
      if (widget.customer == null) {
        AppLogger.e("Lỗi khi thêm khách hàng", error: e, stackTrace: s);
      } else {
        AppLogger.e("Lỗi khi sửa khách hàng", error: e, stackTrace: s);
      }

      if (!mounted) return;
      showSnackBarError(context, "Lỗi: Không thể lưu dữ liệu");
    }
  }

  @override
  void dispose() {
    _debtLimitController.removeListener(_syncAutoHasCredit);
    _paymentTermDaysController.removeListener(_syncAutoHasCredit);
    super.dispose();
    _idController.dispose();
    _nameController.dispose();
    _companyNameController.dispose();
    _companyAddressController.dispose();
    _shippingAddressController.dispose();
    _distanceController.dispose();
    _mstController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _contactPersonController.dispose();
    _debtLimitController.dispose();
    _customerSourceController.dispose();
    _closingDaysController.dispose();
    _paymentTermDaysController.dispose();
    _legalRepresentativeController.dispose();
    _invoiceRateController.dispose();
    _reasonController.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.customer != null;
    // Chỉ Admin mới được chỉnh sửa trực tiếp cấu hình công nợ; Sale/Manager phải gửi biểu mẫu xin duyệt
    final bool isAdmin = userController.role.value == "admin";
    final bool canEditDebtLimit = isAdmin;

    final List<Map<String, dynamic>> basicInfoRows = [
      {
        "leftKey": "Mã khách hàng",
        "leftValue": ValidationHelper.customerInput(
          label: "Mã khách hàng",
          controller: _idController,
          icon: Icons.badge,
          readOnly: isEdit,
          checkId: !isEdit,
          externalError: idServerError,
          onChanged: (val) {
            if (idServerError != null) setState(() => idServerError = null);
          },
        ),
        "rightKey": "Tên khách hàng",
        "rightValue": ValidationHelper.customerInput(
          label: "Tên khách hàng",
          controller: _nameController,
          icon: Icons.person,
        ),
      },

      {
        "leftKey": "Tên công ty",
        "leftValue": ValidationHelper.customerInput(
          label: "Tên công ty",
          controller: _companyNameController,
          icon: Icons.business,
        ),
        "rightKey": "Mã Số Thuế",
        "rightValue": ValidationHelper.customerInput(
          label: "MST",
          controller: _mstController,
          icon: Icons.numbers,
          externalError: mstServerError,
          onChanged: (val) {
            if (mstServerError != null) setState(() => mstServerError = null);
          },
        ),
      },

      {
        "leftKey": "Địa chỉ công ty",
        "leftValue": ValidationHelper.customerInput(
          label: "Địa chỉ công ty",
          controller: _companyAddressController,
          icon: Icons.location_city,
        ),
        "rightKey": "Địa chỉ giao hàng",
        "rightValue": ValidationHelper.customerInput(
          label: "Địa chỉ giao hàng",
          controller: _shippingAddressController,
          icon: Icons.local_shipping,
        ),
      },

      {
        "leftKey": "Số Điện Thoại",
        "leftValue": ValidationHelper.customerInput(
          label: "SDT",
          controller: _phoneController,
          icon: Icons.phone,
        ),
        "rightKey": "Người Liên Hệ",
        "rightValue": ValidationHelper.customerInput(
          label: "Người Liên Hệ",
          controller: _contactPersonController,
          icon: Icons.person,
        ),
      },

      {
        "leftKey": "CSKH",
        "leftValue": FormField<String>(
          validator: (_) {
            if ((cskhSelected ?? "").trim().isEmpty) {
              return "Vui lòng chọn nhân viên CSKH";
            }
            return null;
          },
          builder: (state) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FutureBuilder<List<UserUserModel>>(
                  future: futureUserSales,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Padding(
                        padding: EdgeInsets.symmetric(vertical: 8),
                        child: LinearProgressIndicator(),
                      );
                    }

                    if (snapshot.hasError) {
                      return Text("Lỗi tải nhân viên CSKH");
                    }

                    final users = snapshot.data ?? [];
                    // final items = users.map((u) => u.fullName).whereType<String>().toList();

                    if (users.isEmpty) {
                      return const Text("Không có dữ liệu nhân viên CSKH");
                    }

                    if (cskhSelected == null || !users.any((u) => u.fullName == cskhSelected)) {
                      cskhSelected = users.first.fullName;
                      selectedUserId = users.first.userId;
                    } else {
                      final matchedUser = users.firstWhere(
                        (u) => u.fullName == cskhSelected,
                        orElse: () => users.first,
                      );
                      selectedUserId = matchedUser.userId;
                    }

                    final items = users.map((u) => u.fullName).whereType<String>().toList();

                    return ValidationHelper.dropdownForTypes(
                      items: items,
                      type: cskhSelected!,
                      onChanged: (selectedName) {
                        final matchedUser = users.firstWhere(
                          (u) => u.fullName == selectedName,
                          orElse: () => users.first,
                        );

                        setState(() {
                          cskhSelected = selectedName;
                          selectedUserId = matchedUser.userId;
                        });

                        state.didChange(selectedName);
                      },
                    );
                  },
                ),
                if (state.hasError)
                  Padding(
                    padding: const EdgeInsets.only(top: 6, left: 12),
                    child: Text(
                      state.errorText!,
                      style: const TextStyle(color: Colors.red, fontSize: 12),
                    ),
                  ),
              ],
            );
          },
        ),

        "rightKey": "Nguồn Khách Hàng",
        "rightValue": ValidationHelper.customerInput(
          label: "Nguồn Khách Hàng",
          controller: _customerSourceController,
          icon: Icons.source,
        ),
      },

      {
        "leftKey": "Khoảng Cách Giao Hàng",
        "leftValue": ValidationHelper.customerInput(
          label: "Khoảng Cách Giao Hàng (km)",
          controller: _distanceController,
          icon: Icons.social_distance,
        ),
        "rightKey": "Đánh Giá",
        "rightValue": ValidationHelper.dropdownForTypes(
          items: itemRating,
          type: typeRating,
          onChanged: (value) {
            setState(() {
              typeRating = value!;
            });
          },
        ),
      },
      {
        "leftKey": "Người Đại Diện PL",
        "leftValue": ValidationHelper.customerInput(
          label: "Người Đại Diện Pháp Luật",
          controller: _legalRepresentativeController,
          icon: Icons.badge_outlined,
          isRequired: false,
        ),
        "rightKey": "Tỷ Lệ Xuất HĐ (%)",
        "rightValue": ValidationHelper.customerInput(
          label: "Tỷ Lệ Xuất Hóa Đơn (%)",
          controller: _invoiceRateController,
          icon: Icons.percent,
          isRequired: false,
        ),
      },
      {
        "leftKey": "Email",
        "leftValue": BaseValidateInput(
          label: "Email",
          controller: _emailController,
          icon: Icons.email_outlined,
          validator: (value) {
            final clean = (value ?? "").trim();
            if (clean.isEmpty) return null;
            if (!RegExp(r"^[^\s@]+@[^\s@]+\.[^\s@]+$").hasMatch(clean)) {
              return "Email không hợp lệ";
            }
            return null;
          },
        ),
      },
    ];

    final List<Map<String, dynamic>> otherInfoRows = [
      {
        "leftKey": "Hạn Mức Công Nợ",
        "leftValue": BaseValidateInput(
          label: "Hạn Mức Công Nợ",
          controller: _debtLimitController,
          icon: Icons.money,
          readOnly: !canEditDebtLimit,
          isNumberOnly: true,
          validator: (value) {
            if (!canEditDebtLimit) return null;
            if (value == null || value.trim().isEmpty) {
              return "Không được để trống";
            }
            if (toDouble(value) < 0) {
              return "Hạn mức phải >= 0";
            }
            return null;
          },
        ),

        "rightKey": "Ngày Chốt Công Nợ",
        "rightValue": () {
          if (paymentType == "Theo tuần" || paymentType == "weekly") {
            return IgnorePointer(
              ignoring: !canEditDebtLimit,
              child: Opacity(
                opacity: canEditDebtLimit ? 1.0 : 0.6,
                child: ValidationHelper.dropdownForTypes(
                  items: itemClosingDay,
                  type: closingDay,
                  onChanged: (value) {
                    if (value != null) {
                      setState(() {
                        closingDay = value;
                      });
                    }
                  },
                ),
              ),
            );
          }

          final isDaily = paymentType == "Theo ngày" || paymentType == "daily";
          final currentPaymentCode = paymentMapping.keys.firstWhere(
            (k) => paymentMapping[k] == paymentType,
            orElse: () => "daily",
          );
          return BaseValidateInput(
            label:
                currentPaymentCode == "custom_days"
                    ? "Ngày Chốt (VD: 15, 30)"
                    : currentPaymentCode == "monthly"
                    ? "Ngày Chốt (31 = cuối tháng)"
                    : "Ngày Chốt Công Nợ",
            controller: _closingDaysController,
            icon: Icons.calendar_today,
            readOnly: !canEditDebtLimit || isDaily,
            validator: (value) {
              if (!canEditDebtLimit || isDaily) return null;
              return ValidationHelper.validateClosingDaysInput(
                paymentCode: currentPaymentCode,
                rawText: value ?? "",
              );
            },
          );
        }(),
      },

      {
        "leftKey": "Kiểu Thanh Toán",
        "leftValue": IgnorePointer(
          ignoring: !canEditDebtLimit,
          child: Opacity(
            opacity: canEditDebtLimit ? 1.0 : 0.6,
            child: ValidationHelper.dropdownForTypes(
              items: itemsPaymentType,
              type: paymentType,
              onChanged: (value) {
                setState(() {
                  paymentType = value!;
                  if (paymentType == "Theo ngày" || paymentType == "daily") {
                    _closingDaysController.clear();
                  }
                });
                _syncAutoHasCredit();
              },
            ),
          ),
        ),
        "rightKey": "Số Ngày Công Nợ",
        "rightValue": ValidationHelper.customerInput(
          label: "Số Ngày Công Nợ",
          controller: _paymentTermDaysController,
          icon: Icons.calendar_today,
          isRequired: canEditDebtLimit,
          readOnly: !canEditDebtLimit,
        ),
      },
      {
        "leftKey": "Trạng Thái Công Nợ",
        "leftValue": _buildStatusToggle(
          value: hasCredit,
          enabled: canEditDebtLimit,
          trueLabel: "Đã cấp công nợ",
          falseLabel: "Khách mới",
          trueIcon: Icons.verified_outlined,
          falseIcon: Icons.person_outline,
          trueColor: const Color(0xFF0369A1),
          falseColor: const Color(0xFFC2410C),
          onChanged: (value) {
            setState(() {
              _hasManualCreditToggle = true;
              hasCredit = value;
            });
          },
        ),
        "rightKey": "Được Phép Bán",
        "rightValue": _buildStatusToggle(
          value: isAllowedToSell,
          enabled: canEditDebtLimit,
          trueLabel: "Được phép",
          falseLabel: "Không được phép",
          trueIcon: Icons.check_circle_outline,
          falseIcon: Icons.block_outlined,
          trueColor: Colors.green.shade700,
          falseColor: Colors.red.shade700,
          onChanged: (value) {
            setState(() {
              isAllowedToSell = value;
              if (value) {
                _reasonController.clear();
              }
            });
          },
        ),
      },
      {
        "leftKey": "Lý Do",
        "leftValue": BaseValidateInput(
          label: isAllowedToSell ? "Lý Do (chỉ nhập khi không được phép bán)" : "Lý Do *",
          controller: _reasonController,
          icon: Icons.note_alt_outlined,
          readOnly: !canEditDebtLimit || isAllowedToSell,
          validator: (value) {
            if (!canEditDebtLimit || isAllowedToSell) return null;
            if ((value ?? "").trim().isEmpty) {
              return "Vui lòng nhập lý do không được phép bán";
            }
            return null;
          },
        ),
      },
    ];

    return ResizableDialog(
      initialWidth: ResponsiveSize.getWidth(context, ResponsiveType.large),
      minWidth: 1100,
      maxWidth: 1500,
      minHeight: 600,

      title: Center(
        child: Text(
          isEdit ? "Cập nhật khách hàng" : "Thêm khách hàng",
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 20),
        ),
      ),

      actions: isLoading ? [] : buildDialogActions(context: context, onConfirm: submit),

      child:
          isLoading
              ? const Center(child: CircularProgressIndicator())
              : SingleChildScrollView(
                child: Form(
                  key: formKey,
                  child: Column(
                    children: [
                      //basic info
                      const SizedBox(height: 10),
                      buildingCard(
                        title: "Thông Tin Khách Hàng",
                        children: formatKeyValueRows(
                          rows: basicInfoRows,
                          columnCount: 2,
                          labelWidth: 150,
                          centerAlign: true,
                        ),
                      ),
                      const SizedBox(height: 10),

                      //other info
                      buildingCard(
                        title: "Cấu Hình Công Nợ",
                        children: [
                          if (!canEditDebtLimit || isEdit)
                            Padding(
                              padding: EdgeInsets.only(
                                bottom: (canEditDebtLimit || isEdit) ? 10 : 0,
                              ),
                              child: Row(
                                children: [
                                  if (!canEditDebtLimit) ...[
                                    Icon(
                                      Icons.lock_outline,
                                      size: 18,
                                      color: Colors.orange.shade800,
                                    ),
                                    const SizedBox(width: 6),
                                    Expanded(
                                      child: Text(
                                        isEdit
                                            ? "Thông tin công nợ do Admin phê duyệt. Bấm nút bên phải để gửi biểu mẫu xin cấp/đổi công nợ."
                                            : "Khách hàng mới mặc định chưa có công nợ. Sau khi tạo xong, vui lòng gửi biểu mẫu xin công nợ.",
                                        style: TextStyle(
                                          fontSize: 13,
                                          color: Colors.orange.shade900,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ),
                                  ] else
                                    const Spacer(),
                                  if (isEdit) ...[
                                    const SizedBox(width: 12),
                                    OutlinedButton.icon(
                                      style: OutlinedButton.styleFrom(
                                        backgroundColor: Colors.orange.shade50,
                                        foregroundColor: Colors.orange.shade800,
                                        side: BorderSide(color: Colors.orange.shade300, width: 1),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 14,
                                          vertical: 12,
                                        ),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(8),
                                        ),
                                      ),
                                      icon: Icon(
                                        Icons.request_quote_outlined,
                                        size: 18,
                                        color: Colors.orange.shade800,
                                      ),
                                      label: const Text(
                                        "Xin duyệt công nợ",
                                        style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                                      ),
                                      onPressed: () {
                                        showDialog(
                                          context: context,
                                          barrierDismissible: false,
                                          builder:
                                              (_) => DialogCustomerCreditRequest(
                                                initialCustomer: widget.customer,
                                                onSuccess: widget.onCustomerAddOrUpdate,
                                              ),
                                        );
                                      },
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          if (canEditDebtLimit || isEdit)
                            ...formatKeyValueRows(
                              rows: otherInfoRows,
                              columnCount: 2,
                              labelWidth: 150,
                              centerAlign: true,
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
    );
  }

  Widget _buildStatusToggle({
    required bool value,
    required bool enabled,
    required String trueLabel,
    required String falseLabel,
    required IconData trueIcon,
    required IconData falseIcon,
    required Color trueColor,
    required Color falseColor,
    required ValueChanged<bool> onChanged,
  }) {
    Widget buildOption({
      required bool optionValue,
      required String label,
      required IconData icon,
      required Color activeColor,
    }) {
      final isSelected = value == optionValue;
      return Expanded(
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: enabled ? () => onChanged(optionValue) : null,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: isSelected ? activeColor.withValues(alpha: 0.14) : Colors.transparent,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: isSelected ? activeColor : Colors.transparent,
                width: 1.2,
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  icon,
                  size: 16,
                  color: isSelected ? activeColor : Colors.grey.shade600,
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    label,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                      color: isSelected ? activeColor : Colors.grey.shade700,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Opacity(
      opacity: enabled ? 1.0 : 0.72,
      child: Container(
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          color: Colors.grey.shade100,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: Colors.grey.shade300),
        ),
        child: Row(
          children: [
            buildOption(
              optionValue: true,
              label: trueLabel,
              icon: trueIcon,
              activeColor: trueColor,
            ),
            const SizedBox(width: 4),
            buildOption(
              optionValue: false,
              label: falseLabel,
              icon: falseIcon,
              activeColor: falseColor,
            ),
          ],
        ),
      ),
    );
  }
}

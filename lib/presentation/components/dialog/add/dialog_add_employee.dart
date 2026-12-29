import "package:dongtam/data/models/admin/admin_position_model.dart";
import "package:dongtam/data/models/employee/employee_basic_info.dart";
import "package:dongtam/data/models/employee/employee_company_info.dart";
import "package:dongtam/service/admin/admin_service.dart";
import "package:dongtam/service/employee_service.dart";
import "package:dongtam/utils/extension/extension_helper.dart";
import "package:dongtam/utils/handleError/api_exception.dart";
import "package:dongtam/utils/handleError/show_snack_bar.dart";
import "package:dongtam/presentation/components/shared/cardForm/building_card_form.dart";
import "package:dongtam/presentation/components/shared/cardForm/format_key_value_card.dart";
import "package:dongtam/presentation/components/shared/other/dialog_shared.dart";
import "package:dongtam/utils/helper/reponsive/reponsive_dialog.dart";
import "package:dongtam/utils/logger/app_logger.dart";
import "package:dongtam/utils/validation/validation_helper.dart";
import "package:flutter/material.dart";
import "package:intl/intl.dart";
import "package:material_symbols_icons/symbols.dart";

class EmployeeDialog extends StatefulWidget {
  final EmployeeBasicInfoModel? employee;
  final VoidCallback onEmployeeAddOrUpdate;

  const EmployeeDialog({super.key, this.employee, required this.onEmployeeAddOrUpdate});

  @override
  State<EmployeeDialog> createState() => _EmployeeDialogState();
}

class _EmployeeDialogState extends State<EmployeeDialog> {
  final formKey = GlobalKey<FormState>();
  String? employeeCodeError;

  final List<String> itemGender = ["Nam", "Nữ"];
  late String typeGender = "Nam";

  final List<String> itemStatusWorking = EmployeeCompanyInfoModel.statusValues;
  String typeStatusWorking = EmployeeCompanyInfoModel.statusWorking;

  final _fullNameController = TextEditingController();
  final _birthPlaceController = TextEditingController();
  final _homeTownController = TextEditingController();
  final _educationLevelController = TextEditingController();
  final _phoneNumberController = TextEditingController();
  final _educationSystemController = TextEditingController();
  final _majorController = TextEditingController();
  final _citizenIdController = TextEditingController();
  final _citizenIssuedPlaceController = TextEditingController();
  final _permanentAddressController = TextEditingController();
  final _temporaryAddressController = TextEditingController();
  final _ethnicityController = TextEditingController();
  final _employeeCodeController = TextEditingController();
  final _emergencyPhoneController = TextEditingController();
  final _emergencyContactController = TextEditingController();

  List<AdminPositionModel> _positions = [];
  bool _isLoadingPositions = true;
  String? _positionsLoadError;
  String? _selectedDepartment;
  String? _selectedPosition;
  String? _initialDepartment;

  final _birthdayController = TextEditingController();
  final _citizenIssuedDateController = TextEditingController();
  final _joinDateController = TextEditingController();
  DateTime? birthday;
  DateTime? citizenIssuedDate;
  DateTime? joinDate;

  @override
  void initState() {
    super.initState();
    if (widget.employee != null) {
      employeeInitState();
    }
    _loadPositions();
  }

  Future<void> _loadPositions() async {
    try {
      final items = await AdminService().getCompanyPositions();
      if (!mounted) return;
      setState(() {
        _positions = items;
        _isLoadingPositions = false;
        _positionsLoadError = null;
      });
      AppLogger.i("Đã tải ${items.length} chức vụ vào form nhân viên");
    } catch (e, s) {
      AppLogger.e("Không thể tải danh sách chức vụ", error: e, stackTrace: s);
      if (!mounted) return;
      setState(() {
        _positions = [];
        _isLoadingPositions = false;
        _positionsLoadError = "Không tải được danh sách chức vụ";
      });
    }
  }

  void employeeInitState() {
    final employee = widget.employee!;
    final companyInfo = widget.employee!.companyInfo;
    AppLogger.i("Khởi tạo form với employeeId=${employee.employeeId}");

    _fullNameController.text = employee.fullName;
    _birthPlaceController.text = employee.birthPlace;
    _homeTownController.text = employee.homeTown ?? "";
    _educationLevelController.text = employee.educationLevel;
    _phoneNumberController.text = employee.phoneNumber;
    _educationSystemController.text = employee.educationSystem ?? "";
    _majorController.text = employee.major ?? "";
    _citizenIdController.text = employee.citizenId;
    _citizenIssuedPlaceController.text = employee.citizenIssuedPlace;
    _permanentAddressController.text = employee.permanentAddress;
    _temporaryAddressController.text = employee.temporaryAddress;
    _ethnicityController.text = employee.ethnicity;
    _employeeCodeController.text = companyInfo?.employeeCode ?? "";
    final initDept = companyInfo?.department.trim() ?? "";
    final initPos = companyInfo?.position.trim() ?? "";
    _initialDepartment = initDept.isNotEmpty ? initDept : null;
    _selectedDepartment = _initialDepartment;
    _selectedPosition = initPos.isNotEmpty ? initPos : null;
    _emergencyPhoneController.text = companyInfo?.emergencyPhone ?? "";
    _emergencyContactController.text = companyInfo?.emergencyContact ?? "";

    //dropdown
    typeGender = employee.gender;
    final currentStatus = companyInfo?.status ?? "";
    typeStatusWorking =
        itemStatusWorking.contains(currentStatus)
            ? currentStatus
            : EmployeeCompanyInfoModel.statusWorking;

    //date
    birthday = employee.birthday;
    _birthdayController.text = (birthday != null) ? DateFormat("dd/MM/yyyy").format(birthday!) : "";

    citizenIssuedDate = employee.citizenIssuedDate;
    _citizenIssuedDateController.text =
        (citizenIssuedDate != null) ? DateFormat("dd/MM/yyyy").format(citizenIssuedDate!) : "";

    joinDate = companyInfo?.joinDate;
    _joinDateController.text = (joinDate != null) ? DateFormat("dd/MM/yyyy").format(joinDate!) : "";
  }

  void submit() async {
    if (!formKey.currentState!.validate()) {
      return;
    }

    // Show loading
    showLoadingDialog(context);
    await Future.delayed(const Duration(seconds: 1));

    try {
      // Chuẩn hóa dữ liệu đầu vào
      final newCompanyInfoEmpl = EmployeeCompanyInfoModel(
        companyInfoId: 0,
        employeeCode: _employeeCodeController.trimmed.toUpperCase(),
        joinDate: joinDate ?? DateTime.now(),
        department: (_selectedDepartment ?? "").trim(),
        position: (_selectedPosition ?? "").trim(),
        emergencyPhone: _emergencyPhoneController.trimmed,
        emergencyContact: _emergencyContactController.superClean,
        status: typeStatusWorking,
      );

      final newEmployee = EmployeeBasicInfoModel(
        employeeId: 0,
        fullName: _fullNameController.superClean,
        gender: typeGender,
        birthday: birthday ?? DateTime.now(),
        birthPlace: _birthPlaceController.superClean,
        homeTown: _homeTownController.superClean,
        educationLevel: _educationLevelController.superClean,
        phoneNumber: _phoneNumberController.trimmed,
        educationSystem: _educationSystemController.superClean,
        major: _majorController.superClean,
        citizenId: _citizenIdController.trimmed,
        citizenIssuedDate: citizenIssuedDate ?? DateTime.now(),
        citizenIssuedPlace: _citizenIssuedPlaceController.superClean,
        permanentAddress: _permanentAddressController.superClean,
        temporaryAddress: _temporaryAddressController.superClean,
        ethnicity: _ethnicityController.superClean,
        companyInfo: newCompanyInfoEmpl,
      );

      final bool isAdd = widget.employee == null;
      AppLogger.i(
        isAdd ? "Thêm nhân viên mới" : "Cập nhật nhân viên: ${widget.employee!.fullName}",
      );

      final bool success;
      if (isAdd) {
        success = await EmployeeService().addEmployee(employeeData: newEmployee.toJson());
      } else {
        success = await EmployeeService().updateEmployee(
          employeeId: widget.employee!.employeeId,
          updateEmployeeData: newEmployee.toJson(),
        );
      }

      if (success) {
        if (!mounted) return;
        Navigator.pop(context); // đóng dialog loading

        // Thông báo thành công
        if (!mounted) return;
        showSnackBarSuccess(context, isAdd ? "Thêm thành công" : "Cập nhật thành công");

        widget.onEmployeeAddOrUpdate();
        Navigator.of(context).pop(); // đóng dialog chính
      }
    } on ApiException catch (e) {
      setState(() {
        switch (e.errorCode) {
          case "EMPLOYEE_CODE_EXISTS":
            employeeCodeError = "Mã nhân viên này đã tồn tại";
            break;
          default:
            showSnackBarError(context, "Có lỗi xảy ra, vui lòng thử lại");
        }
      });

      WidgetsBinding.instance.addPostFrameCallback((_) {
        formKey.currentState!.validate();
      });

      if (!mounted) return;
      Navigator.pop(context); // đóng dialog loading
    } catch (e, s) {
      if (!mounted) return;
      if (widget.employee == null) {
        AppLogger.e("Lỗi khi thêm nhân viên", error: e, stackTrace: s);
      } else {
        AppLogger.e("Lỗi khi sửa nhân viên", error: e, stackTrace: s);
      }
      showSnackBarError(context, "Lỗi: Không thể lưu dữ liệu");
    }
  }

  @override
  void dispose() {
    _fullNameController.dispose();
    _birthPlaceController.dispose();
    _homeTownController.dispose();
    _educationLevelController.dispose();
    _phoneNumberController.dispose();
    _educationSystemController.dispose();
    _majorController.dispose();
    _citizenIdController.dispose();
    _citizenIssuedPlaceController.dispose();
    _permanentAddressController.dispose();
    _temporaryAddressController.dispose();
    _ethnicityController.dispose();
    _employeeCodeController.dispose();
    _emergencyPhoneController.dispose();
    _emergencyContactController.dispose();
    _birthdayController.dispose();
    _citizenIssuedDateController.dispose();
    _joinDateController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.employee != null;

    final List<Map<String, dynamic>> basicInfoRows = [
      {
        "leftKey": "Tên Nhân Viên",
        "leftValue": ValidationHelper.employeeInput(
          label: "Tên Nhân Viên",
          controller: _fullNameController,
          icon: Symbols.person,
        ),
      },

      {
        "leftKey": "Ngày Sinh",
        "leftValue": ValidationHelper.employeeInput(
          label: "Ngày Sinh",
          controller: _birthdayController,
          icon: Symbols.calendar_month,
          readOnly: true,
          onTap: () async {
            // firstDate <= initDate <= lastDate
            DateTime? pickedDate = await showDatePicker(
              context: context,
              initialDate: birthday ?? DateTime.now(),
              firstDate: DateTime(1950),
              lastDate: DateTime(2100),
              builder: (BuildContext context, Widget? child) {
                return Theme(
                  data: Theme.of(context).copyWith(
                    colorScheme: ColorScheme.light(
                      primary: Colors.blue,
                      onPrimary: Colors.white,
                      onSurface: Colors.black,
                    ),
                    dialogTheme: DialogThemeData(backgroundColor: Colors.white12),
                  ),
                  child: child!,
                );
              },
            );
            if (pickedDate != null) {
              setState(() {
                birthday = pickedDate;
                _birthdayController.text = DateFormat("dd/MM/yyyy").format(pickedDate);
              });
            }
          },
        ),
        "rightKey": "Giới Tính",
        "rightValue": ValidationHelper.dropdownForTypes(
          items: itemGender,
          type: typeGender,
          onChanged: (value) {
            setState(() {
              typeGender = value!;
            });
          },
        ),
      },

      {
        "leftKey": "Nơi Sinh",
        "leftValue": ValidationHelper.employeeInput(
          label: "Nơi Sinh",
          controller: _birthPlaceController,
          icon: Symbols.place,
        ),
        "rightKey": "Nguyên Quán",
        "rightValue": ValidationHelper.employeeInput(
          label: "Nguyên Quán",
          controller: _homeTownController,
          icon: Symbols.home_pin,
        ),
      },

      {
        "leftKey": "Số Điện Thoại",
        "leftValue": ValidationHelper.employeeInput(
          label: "Số Điện Thoại",
          controller: _phoneNumberController,
          icon: Symbols.phone,
        ),
        "rightKey": "Trình Độ Văn Hóa",
        "rightValue": ValidationHelper.employeeInput(
          label: "Trình Độ Văn Hóa",
          controller: _educationLevelController,
          icon: Symbols.book_ribbon,
        ),
      },
      {
        "leftKey": "Hệ Đào Tạo",
        "leftValue": ValidationHelper.employeeInput(
          label: "Hệ Đào Tạo",
          controller: _educationSystemController,
          icon: Symbols.book_5,
        ),
        "rightKey": "Chuyên Ngành",
        "rightValue": ValidationHelper.employeeInput(
          label: "Chuyên Ngành",
          controller: _majorController,
          icon: Symbols.menu_book,
        ),
      },
    ];

    final List<Map<String, dynamic>> cccdInfoRows = [
      {
        "leftKey": "Số CCCD",
        "leftValue": ValidationHelper.employeeInput(
          label: "Số CCCD",
          controller: _citizenIdController,
          icon: Symbols.numbers,
        ),
        "rightKey": "Dân Tộc",
        "rightValue": ValidationHelper.employeeInput(
          label: "Dân Tộc",
          controller: _ethnicityController,
          icon: Symbols.accessibility,
        ),
      },

      {
        "leftKey": "Ngày Cấp",
        "leftValue": ValidationHelper.employeeInput(
          label: "Ngày Cấp",
          controller: _citizenIssuedDateController,
          icon: Symbols.calendar_month,
          readOnly: true,
          onTap: () async {
            DateTime? pickedDate = await showDatePicker(
              context: context,
              initialDate: citizenIssuedDate ?? DateTime.now(),
              firstDate: DateTime(2020),
              lastDate: DateTime(2100),
              builder: (BuildContext context, Widget? child) {
                return Theme(
                  data: Theme.of(context).copyWith(
                    colorScheme: ColorScheme.light(
                      primary: Colors.blue,
                      onPrimary: Colors.white,
                      onSurface: Colors.black,
                    ),
                    dialogTheme: DialogThemeData(backgroundColor: Colors.white12),
                  ),
                  child: child!,
                );
              },
            );
            if (pickedDate != null) {
              setState(() {
                citizenIssuedDate = pickedDate;
                _citizenIssuedDateController.text = DateFormat("dd/MM/yyyy").format(pickedDate);
              });
            }
          },
        ),
        "rightKey": "Nơi Cấp",
        "rightValue": ValidationHelper.employeeInput(
          label: "Nơi Cấp",
          controller: _citizenIssuedPlaceController,
          icon: Symbols.location_on,
        ),
      },

      {
        "leftKey": "ĐC Thường Trú",
        "leftValue": ValidationHelper.employeeInput(
          label: "ĐC Thường Trú",
          controller: _permanentAddressController,
          icon: Symbols.add_location,
        ),
      },

      {
        "leftKey": "ĐC Tạm Trú",
        "leftValue": ValidationHelper.employeeInput(
          label: "ĐC Tạm Trú",
          controller: _temporaryAddressController,
          icon: Symbols.edit_location,
        ),
      },
    ];

    final departmentItems = AdminPositionModel.departmentOptions(
      _positions,
      currentDepartment: _selectedDepartment,
    );
    final resolvedDepartment = AdminPositionModel.resolveMatchingOption(
      departmentItems,
      _selectedDepartment,
    );
    final positionItems = AdminPositionModel.positionOptions(
      _positions,
      department: resolvedDepartment ?? _selectedDepartment,
      currentPosition: _selectedPosition,
      initialDepartment: _initialDepartment,
    );
    final resolvedPosition = AdminPositionModel.resolveMatchingOption(
      positionItems,
      _selectedPosition,
    );

    final List<Map<String, dynamic>> companyInfoRows = [
      {
        "leftKey": "Mã Nhân Viên",
        "leftValue": ValidationHelper.employeeInput(
          label: "Mã Nhân Viên",
          controller: _employeeCodeController,
          icon: Symbols.person_pin,
          empCode: !isEdit,
          externalError: employeeCodeError,
          onChanged: (val) {
            if (employeeCodeError != null) setState(() => employeeCodeError = null);
          },
        ),
        "rightKey": "Ngày Vào Làm",
        "rightValue": ValidationHelper.employeeInput(
          label: "Ngày Vào Làm",
          controller: _joinDateController,
          icon: Symbols.calendar_month,
          readOnly: true,
          onTap: () async {
            DateTime? pickedDate = await showDatePicker(
              context: context,
              initialDate: joinDate ?? DateTime.now(),
              firstDate: DateTime(2019),
              lastDate: DateTime(2100),
              builder: (BuildContext context, Widget? child) {
                return Theme(
                  data: Theme.of(context).copyWith(
                    colorScheme: ColorScheme.light(
                      primary: Colors.blue,
                      onPrimary: Colors.white,
                      onSurface: Colors.black,
                    ),
                    dialogTheme: DialogThemeData(backgroundColor: Colors.white12),
                  ),
                  child: child!,
                );
              },
            );
            if (pickedDate != null) {
              setState(() {
                joinDate = pickedDate;
                _joinDateController.text = DateFormat("dd/MM/yyyy").format(pickedDate);
              });
            }
          },
        ),
      },

      {
        "leftKey": "Bộ Phận",
        "leftValue": ValidationHelper.dropdownForTypes<String>(
          items: departmentItems,
          type: resolvedDepartment,
          hintText:
              _isLoadingPositions
                  ? "Đang tải..."
                  : (_positionsLoadError ??
                      (departmentItems.isEmpty
                          ? "Chưa có bộ phận"
                          : "Chọn bộ phận")),
          onChanged: (value) {
            setState(() {
              _selectedDepartment = value;
              final nextPositions = AdminPositionModel.positionOptions(
                _positions,
                department: value,
                currentPosition: _selectedPosition,
                initialDepartment: _initialDepartment,
              );
              _selectedPosition = AdminPositionModel.resolveMatchingOption(
                nextPositions,
                _selectedPosition,
              );
            });
          },
        ),
        "rightKey": "Chức Vụ",
        "rightValue": ValidationHelper.dropdownForTypes<String>(
          items: positionItems,
          type: resolvedPosition,
          hintText:
              _isLoadingPositions
                  ? "Đang tải..."
                  : (_positionsLoadError ??
                      (positionItems.isEmpty
                          ? "Chưa có chức vụ"
                          : "Chọn chức vụ")),
          validator:
              (value) => (value == null || value.trim().isEmpty) ? "Không được để trống" : null,
          onChanged: (value) {
            setState(() {
              _selectedPosition = value;
            });
          },
        ),
      },

      {
        "leftKey": "SDT Liên Hệ",
        "leftValue": ValidationHelper.employeeInput(
          label: "Số LH Khẩn Cấp",
          controller: _emergencyPhoneController,
          icon: Symbols.emergency,
        ),
        "rightKey": "Người Liên Hệ",
        "rightValue": ValidationHelper.employeeInput(
          label: "Người LH Khẩn Cấp",
          controller: _emergencyContactController,
          icon: Symbols.emergency,
        ),
      },

      {
        "leftKey": "Tình Trạng",
        "leftValue": ValidationHelper.dropdownForTypes<String>(
          items: itemStatusWorking,
          type: typeStatusWorking,
          itemLabelBuilder: EmployeeCompanyInfoModel.statusLabel,
          onChanged: (value) {
            if (value == null) return;
            setState(() {
              typeStatusWorking = value;
            });
          },
        ),
        "rightKey": "",
        "rightValue": const SizedBox(),
      },
    ];

    return AlertDialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Center(
        child: Text(
          isEdit ? "Cập nhật nhân viên" : "Thêm nhân viên",
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 20),
        ),
      ),
      content: SizedBox(
        width: ResponsiveSize.getWidth(context, ResponsiveType.large),
        child: SingleChildScrollView(
          child: Form(
            key: formKey,
            child: Column(
              children: [
                //basic info
                const SizedBox(height: 10),
                buildingCard(
                  title: "Thông Tin Cơ Bản",
                  children: formatKeyValueRows(
                    rows: basicInfoRows,
                    columnCount: 2,
                    labelWidth: 150,
                    centerAlign: true,
                  ),
                ),
                const SizedBox(height: 10),

                //CCCD info
                buildingCard(
                  title: "Thông Tin CCCD",
                  children: formatKeyValueRows(
                    rows: cccdInfoRows,
                    columnCount: 2,
                    labelWidth: 150,
                    centerAlign: true,
                  ),
                ),
                const SizedBox(height: 10),

                //company info
                buildingCard(
                  title: "Thông Tin Trong CTY",
                  children: formatKeyValueRows(
                    rows: companyInfoRows,
                    columnCount: 2,
                    labelWidth: 150,
                    centerAlign: true,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      actionsPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      actions: buildDialogActions(context: context, onConfirm: submit),
    );
  }
}

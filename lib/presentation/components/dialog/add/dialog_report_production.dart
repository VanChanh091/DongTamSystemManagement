import "dart:async";
import "package:dongtam/data/controller/badges_controller.dart";
import "package:dongtam/data/controller/user_controller.dart";
import "package:dongtam/data/models/employee/employee_basic_info.dart";
import "package:dongtam/data/models/report/production_paper_report_payload.dart";
import "package:dongtam/service/employee_service.dart";
import "package:dongtam/service/manufacture_service.dart";
import "package:dongtam/utils/extension/extension_helper.dart";
import "package:dongtam/utils/handleError/api_exception.dart";
import "package:dongtam/presentation/components/shared/other/dialog_shared.dart";
import "package:dongtam/utils/logger/app_logger.dart";
import "package:dongtam/utils/handleError/show_snack_bar.dart";
import "package:dongtam/utils/validation/validation_helper.dart";
import "package:flutter/material.dart";
import "package:get/get.dart";
import "package:material_symbols_icons/material_symbols_icons.dart";

class DialogReportProduction extends StatefulWidget {
  final int planningId;
  final int? qtyPaper, runningPlan;
  final bool isPaper;
  final bool isPlanning;
  final String? machine;
  final VoidCallback onReport;

  //model
  final dynamic initialData;

  const DialogReportProduction({
    super.key,
    required this.planningId,
    required this.onReport,
    this.isPaper = true,
    required this.isPlanning,
    this.machine,
    this.qtyPaper,
    this.runningPlan,

    this.initialData,
  });

  @override
  State<DialogReportProduction> createState() => _DialogReportProductionState();
}

class _DialogReportProductionState extends State<DialogReportProduction> {
  late Future<List<EmployeeBasicInfoModel>> futureEmployee;
  final formKey = GlobalKey<FormState>();

  final badgesController = Get.find<BadgesController>();
  final userController = Get.find<UserController>();

  bool _isLoading = false;
  bool _isPlanningReport = false;

  final qtyProducedController = TextEditingController();
  final qtyWasteNormController = TextEditingController();
  final dayCompletedController = TextEditingController();
  final employeeCodeController = TextEditingController();

  late String shiftProduction = "Ca 1";
  final List<String> itemShiftProduction = ["Ca 1", "Ca 2", "Ca 3"];
  final shiftProductionController = TextEditingController();

  String? shiftManagementSelected;
  final shiftManagementController = TextEditingController();

  @override
  void initState() {
    super.initState();
    if (widget.isPlanning == true) {
      _isPlanningReport = true;
    }

    futureEmployee = EmployeeService().getEmployeeByPosition();

    if (widget.initialData != null) {
      Map<String, dynamic> data = widget.initialData;

      //helper lấy giá trị cuối sau dấu phẩy
      String getLastValue(dynamic input) {
        if (input == null || input.toString().isEmpty) return "";
        String str = input.toString();
        return str.contains(",") ? str.split(",").last.trim() : str.trim();
      }

      shiftManagementSelected = getLastValue(data["manager"]).toUpperCase();
      shiftManagementController.text = shiftManagementSelected!;

      if (widget.isPaper) {
        shiftProduction = getLastValue(data["shift"]);
        shiftProductionController.text = shiftProduction;
      }
    }
  }

  void submit() async {
    if (_isLoading) return;
    if (!formKey.currentState!.validate()) {
      return;
    }

    final int runningPlan = widget.runningPlan ?? 0;
    final int qtyProduced = int.tryParse(qtyProducedController.trimmed) ?? 0;

    final DateTime completedDate = DateTime.now();
    final String shiftManagement = shiftManagementSelected ?? "";
    final double qtyWasteNorm = double.tryParse(qtyWasteNormController.trimmed) ?? 0;

    final reportData = ProductionPaperReportPayload(
      shiftManagement: shiftManagement,
      shiftProduction: shiftProduction,
      isPlanningReport: _isPlanningReport,
    );

    if (runningPlan > 0) {
      final double limit = runningPlan * 1.05;
      if (qtyProduced > limit) {
        final int excessQty = qtyProduced - runningPlan;

        // Hiển thị dialog cảnh báo
        final bool confirmExcess = await showConfirmDialog(
          context: context,
          title: "⚠️ Cảnh Báo Vượt Mức Số Lượng",
          content:
              "Số lượng nhập dư: $excessQty.\n"
              "Bạn có chắc chắn vẫn muốn lưu kết quả này không?",
          confirmText: "Vẫn lưu",
          cancelText: "Hủy",
        );

        // Nếu user chọn "Hủy" hoặc đóng dialog thì dừng lại
        if (confirmExcess != true) {
          return;
        }
      }
    }

    setState(() {
      _isLoading = true;
    });

    try {
      bool success = false;
      bool isLastStage = false;

      final String prefix = _isPlanningReport ? "ĐTVP-" : "ĐTSX-";
      if (widget.isPaper == true) {
        success = await ManufactureService().createOrUpdateReportPaper(
          planningId: widget.planningId,
          qtyProduced: qtyProduced,
          dayCompleted: completedDate,
          reportedBy: "$prefix${employeeCodeController.trimmed}",
          reportData: reportData,
          isUpdate: widget.initialData != null ? true : false,
          action: "EDIT_REPORT",
        );
      } else {
        if (widget.qtyPaper == null || widget.qtyPaper == 0) {
          if (!mounted) return;

          final confirm = await showConfirmDialog(
            context: context,
            title: "⚠️ Thiếu số lượng giấy tấm",
            content:
                "Kế hoạch này chưa có số lượng giấy tấm.\n"
                "Bạn có chắc muốn tiếp tục báo cáo không?",
            confirmText: "Tiếp tục",
            cancelText: "Hủy",
          );

          if (confirm != true) {
            return;
          }
        }

        AppLogger.i("Báo cáo sản xuất thùng: ID = ${widget.planningId}");
        final resultBox = await ManufactureService().createOrUpdateReportBox(
          planningBoxId: widget.planningId,
          machine: widget.machine ?? "",
          dayCompleted: completedDate,
          qtyProduced: qtyProduced,
          rpWasteLoss: qtyWasteNorm,
          shiftManagement: shiftManagement,
          reportedBy: "$prefix${employeeCodeController.trimmed}",
          isPlanningReport: _isPlanningReport,
          isUpdate: widget.initialData != null ? true : false,
          action: "EDIT_REPORT",
        );

        success = resultBox["success"] ?? false;
        isLastStage = resultBox["isLastStage"] ?? false;
      }

      if (success) {
        // Show loading
        if (!mounted) return;
        showLoadingDialog(context);
        await Future.delayed(const Duration(seconds: 1));

        if (!mounted) return;
        Navigator.pop(context); // đóng dialog loading

        if (!widget.isPaper && isLastStage) {
          if (!mounted) return;
          await showConfirmDialog(
            context: context,
            title: "Hoàn Thành Các Công Đoạn",
            content: "Đây là công đoạn cuối cùng của đơn hàng này.\nVui lòng gửi yêu cầu kiểm hàng",
            confirmText: "Xác nhận",
            cancelText: "Hủy",
          );
        }

        if (!mounted) return;
        showSnackBarSuccess(context, "Báo cáo sản xuất thành công");
        widget.onReport();

        //cập nhật badge
        if (widget.isPaper) {
          badgesController.fetchPaperWaitingCheck();
          badgesController.fetchOrderPendingPlanning();
        }

        if (!mounted) return;
        Navigator.of(context).pop();
      }
    } on ApiException catch (e) {
      final errorText = switch (e.errorCode) {
        "ACCESS_DENIED" => "Bạn không có quyền báo cáo máy này",
        "INVALID_MACHINE" => "Máy không hợp lệ",
        "EMPLOYEE_NOT_FOUND" => "Mã nhân viên không tồn tại",
        _ => "Có lỗi xảy ra, vui lòng thử lại",
      };

      if (mounted) {
        showSnackBarError(context, errorText);
      }
    } catch (e, s) {
      AppLogger.e("Lỗi khi báo cáo sản xuất", error: e, stackTrace: s);
      if (mounted) {
        showSnackBarError(context, "Lỗi: Không thể lưu dữ liệu");
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Widget validateInput(
    String label,
    TextEditingController controller,
    IconData icon, {
    VoidCallback? onTap,
    String? prefix,
  }) {
    return TextFormField(
      controller: controller,
      style: const TextStyle(fontSize: 16),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(fontWeight: FontWeight.bold),
        prefixText: prefix,
        prefixIcon: Icon(icon),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        floatingLabelBehavior: FloatingLabelBehavior.always,
        fillColor: Colors.white,
        filled: true,
      ),
      validator: (value) {
        final text = value?.trim() ?? "";

        if (text.isEmpty) return "Vui lòng nhập $label";

        if (label == "Số Lượng Đã Sản Xuất") {
          final intValue = int.tryParse(text);

          if (!RegExp(r"^\d+$").hasMatch(text)) {
            return "Chỉ được nhập số nguyên dương";
          } else if (intValue == 0 || intValue! < 0) {
            return "Số lượng không được bé hơn hoặc bằng 0";
          }
        } else if (label == "Phế Liệu Thực Tế") {
          final doubleValue = double.tryParse(text);

          if (!RegExp(r"^\d+([.]\d+)?$").hasMatch(text)) {
            return "Chỉ được nhập số thực, chỉ được dùng dấu chấm";
          } else if (doubleValue == 0 || doubleValue! < 0) {
            return "Số lượng phế liệu không được bé hơn 0";
          }
        } else if (label == "Trưởng Máy") {
          if (!RegExp(r"^[a-zA-ZÀ-ỹ\s]+$").hasMatch(text)) {
            return "Chỉ được chứa chữ cái và khoảng trắng";
          }
        }

        return null;
      },
      onTap: onTap,
    );
  }

  @override
  void dispose() {
    super.dispose();
    qtyProducedController.dispose();
    dayCompletedController.dispose();
    shiftManagementController.dispose();
    shiftProductionController.dispose();
    employeeCodeController.dispose();
    qtyWasteNormController.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Center(
        child: Text(
          widget.initialData != null ? "Cập Nhật Báo Cáo" : "Báo Cáo Sản Xuất",
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20),
        ),
      ),
      content: SizedBox(
        width: 400,
        child: SingleChildScrollView(
          child: Form(
            key: formKey,
            child: Column(
              children: [
                const SizedBox(height: 15),
                validateInput(
                  "Số Lượng Đã Sản Xuất",
                  qtyProducedController,
                  Symbols.production_quantity_limits,
                ),
                const SizedBox(height: 10),

                if (!widget.isPaper) ...[
                  const SizedBox(height: 10),
                  validateInput("Phế Liệu Thực Tế", qtyWasteNormController, Symbols.box),
                  const SizedBox(height: 10),
                ],

                FormField<String>(
                  validator: (_) {
                    if (_isPlanningReport) return null;
                    if ((shiftManagementSelected ?? "").trim().isEmpty) {
                      return "Vui lòng chọn Trưởng Máy";
                    }
                    return null;
                  },
                  builder: (state) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        FutureBuilder<List<EmployeeBasicInfoModel>>(
                          future: futureEmployee,
                          builder: (context, snapshot) {
                            if (snapshot.connectionState == ConnectionState.waiting) {
                              return const Padding(
                                padding: EdgeInsets.symmetric(vertical: 8),
                                child: LinearProgressIndicator(),
                              );
                            }

                            if (snapshot.hasError) {
                              return Text("Lỗi tải trưởng máy");
                            }

                            final employees = snapshot.data ?? [];
                            final items =
                                employees
                                    .map((e) => e.fullName.toUpperCase())
                                    .whereType<String>()
                                    .toList();

                            if (items.isEmpty) {
                              return const Text("Không có dữ liệu trưởng máy");
                            }

                            if (shiftManagementSelected != null) {
                              if (!items.contains(shiftManagementSelected)) {
                                shiftManagementSelected = items.first;
                              }
                            } else {
                              shiftManagementSelected = items.first;
                            }

                            return IgnorePointer(
                              ignoring: _isPlanningReport,
                              child: Opacity(
                                opacity: _isPlanningReport ? 0.5 : 1.0,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      "Trưởng Máy",
                                      style: TextStyle(fontWeight: FontWeight.w500),
                                    ),
                                    const SizedBox(height: 6),
                                    ValidationHelper.dropdownForTypes(
                                      items: items,
                                      type: shiftManagementSelected!,
                                      onChanged: (value) {
                                        setState(() {
                                          shiftManagementSelected = value;
                                        });
                                      },
                                    ),
                                  ],
                                ),
                              ),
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

                const SizedBox(height: 10),

                if (widget.isPaper) ...[
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text("Ca Sản Xuất", style: TextStyle(fontWeight: FontWeight.w500)),
                      const SizedBox(height: 6),
                      ValidationHelper.dropdownForTypes(
                        items: itemShiftProduction,
                        type: shiftProduction,
                        onChanged: (value) {
                          setState(() {
                            shiftProduction = value!;
                          });
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                ],
                const SizedBox(height: 10),

                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      flex: 6,
                      child: validateInput(
                        "Mã nhân viên báo cáo",
                        employeeCodeController,
                        Symbols.code,
                        prefix: _isPlanningReport ? "ĐTVP-" : "ĐTSX-",
                      ),
                    ),
                    if (widget.isPlanning) ...[
                      const SizedBox(width: 8),
                      Expanded(
                        flex: 4,
                        child: InkWell(
                          onTap: () {
                            setState(() {
                              _isPlanningReport = !_isPlanningReport;
                            });
                          },
                          borderRadius: BorderRadius.circular(6),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Checkbox(
                                  value: _isPlanningReport,
                                  onChanged: (val) {
                                    setState(() {
                                      _isPlanningReport = val ?? false;
                                    });
                                  },
                                  activeColor: Colors.blue,
                                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                ),
                                const SizedBox(width: 4),
                                const Flexible(
                                  child: Text(
                                    "Kế hoạch",
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: Colors.blue,
                                      fontSize: 13,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
      actionsPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      actions: buildDialogActions(context: context, isLoading: _isLoading, onConfirm: submit),
    );
  }
}

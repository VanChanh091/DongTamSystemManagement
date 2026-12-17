import "dart:typed_data";

import "package:dongtam/data/controller/notification_controller.dart";
import "package:dongtam/data/controller/upload_process_controller.dart";
import "package:dongtam/data/controller/user_controller.dart";
import "package:dongtam/data/models/admin/qcInspection/admin_inspection_box.dart";
import "package:dongtam/data/models/admin/qcInspection/admin_inspection_paper.dart";
import "package:dongtam/data/models/admin/qcInspection/inspection_ui_model.dart";
import "package:dongtam/data/models/qualityControl/qcInspection/inspection_request_model.dart";
import "package:dongtam/presentation/components/shared/cardForm/building_card_form.dart";
import "package:dongtam/presentation/components/shared/cardForm/format_key_value_card.dart";
import "package:dongtam/presentation/components/shared/other/dialog_shared.dart";
import "package:dongtam/presentation/components/shared/other/resizable_dialog.dart";
import "package:dongtam/service/admin/admin_service.dart";
import "package:dongtam/service/config/upload_cloudinary_service.dart";
import "package:dongtam/service/manufacture_service.dart";
import "package:dongtam/service/quality_control_service.dart";
import "package:dongtam/utils/handleError/api_exception.dart";
import "package:dongtam/utils/extension/extension_helper.dart";
import "package:dongtam/utils/handleError/show_snack_bar.dart";
import "package:dongtam/utils/helper/machine_helper.dart";
import "package:dongtam/utils/helper/image/paste_image_order.dart";
import "package:dongtam/utils/helper/reponsive/reponsive_dialog.dart";
import "package:dongtam/utils/logger/app_logger.dart";
import "package:dongtam/utils/validation/validation_helper.dart";
import "package:flutter/material.dart";
import "package:get/get.dart";
import "package:material_symbols_icons/symbols.dart";

class DialogInspectionCheck extends StatefulWidget {
  final bool isQC;
  final bool isPaper;
  final String? machine;
  final int? planningId;
  final int? planningBoxId;
  final double? paperSize;
  final double? paperLength;
  final int? ghepKho;
  final int? prevGhepKho;
  final bool? isGhepKhoChanged;
  final int? runningPlan;
  final String? canLan;
  final VoidCallback onSubmit;

  const DialogInspectionCheck({
    super.key,
    this.machine,
    this.planningId,
    this.planningBoxId,
    this.paperSize,
    this.paperLength,
    this.ghepKho,
    this.prevGhepKho,
    this.isGhepKhoChanged,
    this.runningPlan,
    this.canLan,
    required this.isQC,
    required this.isPaper,
    required this.onSubmit,
  });

  @override
  State<DialogInspectionCheck> createState() => _DialogInspectionCheckState();
}

class _DialogInspectionCheckState extends State<DialogInspectionCheck> {
  final formKey = GlobalKey<FormState>();
  late Future<List<InspectionUiModel>> futureCriteria;

  final userController = Get.find<UserController>();
  late bool isAdmin;

  final List<String> fixErrorPermissions = [
    ...MachineHelper.machinePermissionKeys,
    "step2Production",
  ];

  List<InspectionUiModel> criteriaList = [];
  Map<String, bool?> checkedCriteria = {};

  Map<String, num> checking = {};
  Map<String, bool> errProgress = {};

  double uploadProgress = 0.0;
  bool isUploading = false;

  Uint8List? pickedOrderImage;
  String? orderImageUrl;
  bool isDeleteImage = false; //to track if user wants to delete existing image

  Map<String, dynamic>? savedErrorData;
  bool _isDataFilled = false;

  final _moistureController = TextEditingController();
  final _steamPressureController = TextEditingController();
  final _preheaterTempController = TextEditingController();
  final _fctValueController = TextEditingController();
  final _patValueController = TextEditingController();
  final _noteController = TextEditingController();

  bool get isFctRequired {
    if (!widget.isPaper) return false;

    // ĐK 1: Đổi khổ
    final bool isKhoChanged =
        widget.isGhepKhoChanged ??
        (widget.ghepKho != null &&
            widget.prevGhepKho != null &&
            widget.ghepKho != widget.prevGhepKho);

    // ĐK 2: Số mét tới >= 3000 (dài (m) x khổ (m) x số lượng)
    final double lengthPaper = (widget.paperLength ?? 0) / 100;
    final double sizeInPaper = (widget.paperSize ?? 0) / 100;
    final int qty = widget.runningPlan ?? 0;

    final double soMetToi = lengthPaper * sizeInPaper * qty;
    final bool isMetToiExceeded = soMetToi >= 3000;

    return isKhoChanged || isMetToiExceeded;
  }

  InspectionRequestModel? _currentInspectionRequest;
  bool _isReceivingRequest = false;

  @override
  void initState() {
    super.initState();
    isAdmin = userController.hasAnyRole(roles: ["admin"]);
    futureCriteria = _fetchCriteriaData();
    if (widget.planningId != null) {
      _fetchInspectionRequest();
    }
  }

  Future<void> _fetchInspectionRequest() async {
    if (widget.planningId == null) return;
    try {
      final requests = await QualityControlService().getInspectionRequest(
        planningId: widget.planningId!,
      );
      if (mounted && requests.isNotEmpty) {
        setState(() {
          _currentInspectionRequest = requests.first;
        });
      }
    } catch (e) {
      AppLogger.w("Không tải được yêu cầu kiểm tra cho planningId=${widget.planningId}: $e");
    }
  }

  Future<void> _handleReceiveRequest() async {
    if (_currentInspectionRequest == null) return;
    setState(() => _isReceivingRequest = true);

    try {
      final success = await QualityControlService().qcReceivedRequest(
        inspectionId: _currentInspectionRequest!.inspectionId,
      );
      if (mounted) {
        if (success) {
          showSnackBarSuccess(context, "Đã tiếp nhận yêu cầu kiểm tra thành công");
          await _fetchInspectionRequest();
          if (Get.isRegistered<NotificationController>()) {
            Get.find<NotificationController>().fetchOldNotifications();
          }
        } else {
          showSnackBarError(context, "Tiếp nhận yêu cầu thất bại");
        }
      }
    } on ApiException catch (e) {
      if (mounted) {
        if (Navigator.canPop(context)) Navigator.of(context).pop();
        final errorText = switch (e.errorCode) {
          "INSPECTION_REQUEST_NOT_FOUND" => e.message!,
          "REQUEST_ALREADY_RECEIVED_OR_EXPIRED" => e.message!,
          _ => "Có lỗi xảy ra, vui lòng thử lại",
        };
        showSnackBarError(context, errorText);
      }
    } catch (e, s) {
      AppLogger.e("Lỗi tiếp nhận yêu cầu kiểm tra", error: e, stackTrace: s);
      if (mounted) {
        showSnackBarError(context, "Có lỗi xảy ra khi tiếp nhận");
      }
    } finally {
      if (mounted) {
        setState(() => _isReceivingRequest = false);
      }
    }
  }

  // Lấy danh sách tiêu chí QC từ API
  Future<List<InspectionUiModel>> _fetchCriteriaData() async {
    if (!widget.isQC) {
      try {
        savedErrorData = await QualityControlService().getQcInspectionErr<Map<String, dynamic>>(
          isPaper: widget.isPaper ? "paper" : "box",
          planningId: widget.planningId ?? 0,
          planningBoxId: widget.planningBoxId ?? 0,
          machine: widget.machine ?? "",
          fromJson: (json) => json,
        );
        if (savedErrorData != null) {
          if (savedErrorData!["note"] != null) {
            _noteController.text = savedErrorData!["note"].toString();
          }
          if (savedErrorData!["imgError"] != null &&
              savedErrorData!["imgError"].toString().isNotEmpty) {
            orderImageUrl = savedErrorData!["imgError"].toString();
          }
          if (widget.isPaper) {
            if (savedErrorData!["moisture"] != null) {
              _moistureController.text = savedErrorData!["moisture"].toString();
            }
            if (savedErrorData!["steamPressure"] != null) {
              _steamPressureController.text = savedErrorData!["steamPressure"].toString();
            }
            if (savedErrorData!["preheaterTemp"] != null) {
              _preheaterTempController.text = savedErrorData!["preheaterTemp"].toString();
            }
            if (savedErrorData!["fctValue"] != null) {
              _fctValueController.text = savedErrorData!["fctValue"].toString();
            }
            if (savedErrorData!["patValue"] != null) {
              _patValueController.text = savedErrorData!["patValue"].toString();
            }
          }
        }
      } catch (e, s) {
        // Nếu lỗi hoặc không có data cũ, cứ cho qua để tải tiếp danh sách tiêu chí bên dưới
        AppLogger.e("Lỗi khi lấy dữ liệu lỗi cũ", error: e, stackTrace: s);
        savedErrorData = null;
      }
    }

    if (widget.isPaper) {
      final List<AdminInspectionPaperModel> data = await AdminService().getAllCriteriaCheck(
        isPaper: true,
        fromJson: (json) => AdminInspectionPaperModel.fromJson(json),
      );

      return data
          .map(
            (e) => InspectionUiModel(
              criteriaCode: e.criteriaPaperCode,
              criteriaName: e.criteriaPaperName,
              variance: e.variance,
              isRequired: e.isRequired,
            ),
          )
          .toList();
    } else {
      final List<AdminInspectionBoxModel> data = await AdminService().getAllCriteriaCheck(
        isPaper: false,
        machine: widget.machine,
        fromJson: (json) => AdminInspectionBoxModel.fromJson(json),
      );

      return data
          .map(
            (e) => InspectionUiModel(
              criteriaCode: e.criteriaBoxCode,
              criteriaName: e.criteriaBoxName,
              variance: e.variance,
              isRequired: false,
              machine: e.machine,
            ),
          )
          .toList();
    }
  }

  // check REQUIRED criteria
  bool get isAllChecked {
    if (criteriaList.isEmpty) return false;

    if (widget.isPaper) {
      return criteriaList
          .where((e) => e.isRequired == true)
          .every((e) => checkedCriteria[e.criteriaCode] != null);
    } else {
      return criteriaList.every((e) => checkedCriteria[e.criteriaCode] != null);
    }
  }

  void submit() async {
    if (!formKey.currentState!.validate()) {
      return;
    }

    try {
      Map<String, bool?> errProgressData = {};
      for (var item in criteriaList) {
        errProgressData[item.criteriaCode] = checkedCriteria[item.criteriaCode];
      }

      Map<String, num> checkingData = {};
      if (widget.isPaper) {
        checkingData = {
          "moisture": double.tryParse(_moistureController.text.trim()) ?? 0.0,
          "steamPressure": double.tryParse(_steamPressureController.text.trim()) ?? 0.0,
          "preheaterTemp": double.tryParse(_preheaterTempController.text.trim()) ?? 0.0,
          "fctValue": double.tryParse(_fctValueController.text.trim()) ?? 0.0,
          "patValue": double.tryParse(_patValueController.text.trim()) ?? 0.0,
        };
      }

      final bool success = await _startBackgroundUpload(
        errProgressData: errProgressData,
        checkingData: widget.isPaper ? checkingData : null,
        successMessage: "Báo cáo chất lượng thành công",
      );

      if (success) {
        if (!mounted) return;
        Navigator.of(context).pop(); // đóng dialog QC
      }
    } catch (e, s) {
      if (!mounted) return;
      AppLogger.e("Lỗi khi đánh giá tiến trình sản xuất", error: e, stackTrace: s);
      showSnackBarError(context, "Lỗi: Không thể lưu dữ liệu");
    }
  }

  void _sendQuickNotification() async {
    final hasAnyError = checkedCriteria.values.any((v) => v == false);
    final hasNote = _noteController.text.trim().isNotEmpty;
    final hasImage =
        pickedOrderImage != null || (orderImageUrl != null && orderImageUrl!.isNotEmpty);

    if (!hasAnyError && !hasNote && !hasImage) {
      showSnackBarError(context, "Vui lòng đánh dấu ít nhất 1 lỗi hoặc nhập ghi chú / chọn ảnh");
      return;
    }

    try {
      // Đảm bảo gửi đầy đủ 100% tất cả tiêu chí xuống BE (giữ nguyên null / true / false)
      Map<String, bool?> errProgressData = {};
      for (var item in criteriaList) {
        errProgressData[item.criteriaCode] = checkedCriteria[item.criteriaCode];
      }

      // Ô nào có giá trị thì giữ, không có thì mặc định là 0.0
      Map<String, num> checkingData = {};
      if (widget.isPaper) {
        checkingData = {
          "moisture": double.tryParse(_moistureController.text.trim()) ?? 0.0,
          "steamPressure": double.tryParse(_steamPressureController.text.trim()) ?? 0.0,
          "preheaterTemp": double.tryParse(_preheaterTempController.text.trim()) ?? 0.0,
          "fctValue": double.tryParse(_fctValueController.text.trim()) ?? 0.0,
          "patValue": double.tryParse(_patValueController.text.trim()) ?? 0.0,
        };
      }

      final bool success = await _startBackgroundUpload(
        errProgressData: errProgressData,
        checkingData: widget.isPaper ? checkingData : null,
        successMessage: "Đã gửi thông báo lỗi đến sản xuất",
      );

      if (success) {
        if (!mounted) return;
        Navigator.of(context).pop(); // đóng dialog QC
      }
    } catch (e, s) {
      if (!mounted) return;
      AppLogger.e("Lỗi khi gửi thông báo nhanh", error: e, stackTrace: s);
      showSnackBarError(context, "Lỗi: Không thể gửi thông báo");
    }
  }

  Future<bool> _startBackgroundUpload({
    required Map<String, bool?> errProgressData,
    Map<String, num>? checkingData,
    required String successMessage,
  }) async {
    final uploadCtrl = Get.find<UploadProcessController>();

    try {
      uploadCtrl.isUploading.value = true;

      // Khởi tạo dữ liệu (15%)
      uploadCtrl.updateProgress(0.15, "Đang xử lý...");

      String? finalImageUrl = orderImageUrl;

      // Upload ảnh lên Cloudinary (15% -> 80%)
      if (pickedOrderImage != null) {
        final uploadResult = await UploadCloudinaryService().uploadToCloudinary(
          folderName: "qcInspection",
          imageBytes: pickedOrderImage!,
          onProgress: (p) {
            double totalProgress = 0.15 + (p * 0.65);
            uploadCtrl.updateProgress(totalProgress, "Đang tải ảnh...");
          },
        );
        finalImageUrl = uploadResult?["imageUrl"];
      } else if (isDeleteImage) {
        finalImageUrl = null;
        uploadCtrl.updateProgress(0.8, "Bỏ qua tải ảnh...");
      } else {
        uploadCtrl.updateProgress(0.8, "Bỏ qua tải ảnh...");
      }

      // Lưu dữ liệu vào hệ thống (80% -> 85%)
      uploadCtrl.updateProgress(0.85, "Đang lưu kết quả kiểm tra vào hệ thống...");

      bool success = await QualityControlService().checkingInspection(
        isPaper: widget.isPaper ? "paper" : "box",
        machine: widget.machine ?? "",
        errProgress: errProgressData,
        checking: checkingData,
        planningId: widget.isPaper ? widget.planningId : null,
        planningBoxId: !widget.isPaper ? widget.planningBoxId : null,
        note: _noteController.superClean,
        imgErr: finalImageUrl,
      );

      if (success) {
        uploadCtrl.updateProgress(1.0, "Đã lưu xong!");
        await Future.delayed(const Duration(milliseconds: 800));

        uploadCtrl.complete(successMessage);
        widget.onSubmit();
        return true;
      } else {
        uploadCtrl.handleError("Không thể lưu kết quả kiểm tra");
        return false;
      }
    } catch (e, s) {
      AppLogger.e("Lỗi lưu dữ liệu kiểm tra", error: e, stackTrace: s);
      uploadCtrl.handleError("Không thể lưu dữ liệu kiểm tra");
      return false;
    }
  }

  void _handleFixError() async {
    final id = widget.isPaper ? widget.planningId : widget.planningBoxId;
    if (id == null) {
      showSnackBarError(context, "Không tìm thấy thông tin kế hoạch");
      return;
    }

    final bool confirm = await showConfirmDialog(
      context: context,
      title: "⚠️ Xác nhận",
      content: "Xác nhận sửa lỗi cho kế hoạch này?",
      confirmText: "Ok",
      confirmColor: const Color(0xffEA4346),
    );

    if (!confirm) return;

    if (!mounted) return;
    showLoadingDialog(context);

    try {
      final success =
          widget.isPaper
              ? await ManufactureService().handlePutManufacturePaper(
                planningId: [id],
                action: "CONFIRM_FIX_ERROR",
              )
              : await ManufactureService().handlePutManufactureBox(
                planningBoxId: [id],
                machine: widget.machine ?? "",
                action: "CONFIRM_FIX_ERROR",
              );

      if (!mounted) return;
      Navigator.of(context).pop(); // Đóng loading dialog

      if (success) {
        widget.onSubmit();
        if (!mounted) return;
        showSnackBarSuccess(context, "Yêu cầu thành công");
        Navigator.of(context).pop(); // Đóng DialogInspectionCheck
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      Navigator.of(context).pop(); // Đóng loading dialog
      final errorText = switch (e.errorCode) {
        "PLANNING_ALREADY_REQUESTED" => e.message!,
        "PLANNING_NO_PRODUCED_QUANTITY" => e.message!,
        "PLANNING_NOT_FAILED" => e.message!,
        _ => e.message ?? "Có lỗi xảy ra, vui lòng thử lại",
      };
      showSnackBarError(context, errorText);
    } catch (e, s) {
      if (!mounted) return;
      Navigator.of(context).pop(); // Đóng loading dialog
      AppLogger.e("Lỗi khi xác nhận sửa lỗi", error: e, stackTrace: s);
      showSnackBarError(context, "Có lỗi xảy ra, vui lòng thử lại sau");
    }
  }

  @override
  void dispose() {
    super.dispose();
    _moistureController.dispose();
    _steamPressureController.dispose();
    _preheaterTempController.dispose();
    _fctValueController.dispose();
    _patValueController.dispose();
    _noteController.dispose();
  }

  // ===== CONTENT =====
  Widget buildQcContent() {
    return FutureBuilder<List<InspectionUiModel>>(
      future: futureCriteria,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Padding(
            padding: EdgeInsets.all(20),
            child: Center(child: CircularProgressIndicator()),
          );
        }

        if (snapshot.hasError) {
          return const Center(child: Text("Lỗi tải tiêu chí QC"));
        }

        if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return const Center(child: Text("Không có tiêu chí nào"));
        }

        criteriaList = snapshot.data!;

        if (!_isDataFilled) {
          if (savedErrorData != null) {
            final savedCheckList = savedErrorData!["checkList"];
            if (savedCheckList is Map) {
              savedCheckList.forEach((key, value) {
                checkedCriteria[key] = value as bool?;
              });
            }
          } else {
            // Nếu đơn hàng sạch, chưa có lỗi cũ -> Khởi tạo Map trống như ban đầu
            for (var item in criteriaList) {
              checkedCriteria.putIfAbsent(item.criteriaCode, () => null);
            }
          }
          _isDataFilled = true; // Khóa lại
        }

        // Khởi tạo trạng thái ban đầu (Đồng bộ dùng criteriaCode làm Key)
        for (var item in criteriaList) {
          checkedCriteria.putIfAbsent(item.criteriaCode, () => null);
        }

        // TÁCH DATA THÀNH 2 NỬA DỌC (Trái và Phải)
        int halfLength = (criteriaList.length / 2).ceil();
        List<InspectionUiModel> leftList = criteriaList.take(halfLength).toList();
        List<InspectionUiModel> rightList = criteriaList.skip(halfLength).toList();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: EdgeInsets.only(bottom: 16, left: 4),
              child: Text(
                "Tiêu chí đánh giá lỗi: ${widget.machine}",
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.black87),
              ),
            ),

            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: buildMinimalTable(leftList)),
                const SizedBox(width: 18),
                Expanded(
                  child:
                      rightList.isNotEmpty ? buildMinimalTable(rightList) : const SizedBox.shrink(),
                ),
              ],
            ),
            const SizedBox(height: 16),
          ],
        );
      },
    );
  }

  String _getCriteriaExtraInfo(String code, String name) {
    final upperCode = code.toUpperCase();
    final lowerName = name.toLowerCase();

    if (upperCode == "WRONG_WIDTH" || lowerName.contains("sai khổ")) {
      if (widget.paperSize != null && widget.paperSize! > 0) {
        final sizeStr = widget.paperSize!.toString().replaceAll(RegExp(r"\.0$"), "");
        return " ($sizeStr cm)";
      }
    } else if (upperCode == "WRONG_LENGTH" ||
        lowerName.contains("sai chiều dài") ||
        lowerName.contains("sai dài")) {
      if (widget.paperLength != null && widget.paperLength! > 0) {
        final lenStr = widget.paperLength!.toString().replaceAll(RegExp(r"\.0$"), "");
        return " ($lenStr cm)";
      }
    } else if (upperCode == "WRONG_SCORING_SPEC" ||
        lowerName.contains("sai qc cấn lằn") ||
        lowerName.contains("sai cấn lằn")) {
      if (widget.canLan != null && widget.canLan!.isNotEmpty) {
        return " (${widget.canLan})";
      }
    }
    return "";
  }

  // Hàm helper để render từng bảng độc lập
  Widget buildMinimalTable(List<InspectionUiModel> list) {
    // Kiểm tra xem tất cả item trong nửa bảng này đã được tick Chọn hết chưa
    bool isAllSelected =
        list.isNotEmpty && list.every((item) => checkedCriteria[item.criteriaCode] == true);

    return Table(
      columnWidths: const {
        0: FixedColumnWidth(95), // Đủ chỗ cho cụm 2 nút tròn ✓ và ✕
        1: FlexColumnWidth(3), // Tên tiêu chí
        2: FlexColumnWidth(1.2), // Sai số
      },
      border: TableBorder(
        horizontalInside: BorderSide(color: Colors.grey.shade300, width: 1),
        bottom: BorderSide(color: Colors.grey.shade300, width: 1),
      ),
      children: [
        // HEADER BẢNG
        TableRow(
          decoration: BoxDecoration(
            color: Color.fromARGB(255, 250, 235, 148),
            border: Border(bottom: BorderSide(color: Colors.grey.shade300, width: 1.5)),
          ),
          children: [
            TableCell(
              verticalAlignment: TableCellVerticalAlignment.middle,
              child: Container(
                height: 40,
                padding: const EdgeInsets.only(left: 10),
                alignment: Alignment.centerLeft,
                child:
                    isAdmin
                        ? InkWell(
                          onTap: () {
                            setState(() {
                              final newStatus = isAllSelected ? null : true;
                              for (var item in list) {
                                checkedCriteria[item.criteriaCode] = newStatus;
                              }
                            });
                          },
                          child: Row(
                            children: [
                              Icon(
                                isAllSelected ? Icons.check_circle : Icons.check_circle_outline,
                                size: 17,
                                color: isAllSelected ? Colors.green : Colors.grey.shade600,
                              ),
                              const SizedBox(width: 4),
                              const Text(
                                "Hết",
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.black54,
                                ),
                              ),
                            ],
                          ),
                        )
                        : const Text(
                          "ĐẠT / LỖI",
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                            letterSpacing: 0.5,
                          ),
                        ),
              ),
            ),

            TableCell(
              verticalAlignment: TableCellVerticalAlignment.middle,
              child: Container(
                height: 40,
                alignment: Alignment.centerLeft,
                child: const Text(
                  "TIÊU CHÍ KIỂM TRA",
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, letterSpacing: 0.5),
                ),
              ),
            ),
            TableCell(
              verticalAlignment: TableCellVerticalAlignment.middle,
              child: Container(
                height: 40,
                padding: const EdgeInsets.only(right: 12),
                alignment: Alignment.centerRight,
                child: const Text(
                  "SAI SỐ",
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, letterSpacing: 0.5),
                ),
              ),
            ),
          ],
        ),

        // CÁC DÒNG TIÊU CHÍ CHI TIẾT
        ...list.map((item) {
          final currentRes = checkedCriteria[item.criteriaCode];
          final isPass = currentRes == true; // Trạng thái dấu Check (✓)
          final isFail = currentRes == false; // Trạng thái dấu X (✕)

          // Đổi màu nền nhẹ nhàng theo trạng thái true / false
          Color rowBgColor = Colors.white;
          if (isPass) rowBgColor = Colors.green.shade50.withValues(alpha: 0.25);
          if (isFail) rowBgColor = Colors.red.shade50.withValues(alpha: 0.35);

          return TableRow(
            decoration: BoxDecoration(color: rowBgColor),
            children: [
              // CỤM NÚT TRÒN (✓) VÀ (✕) SONG SONG
              TableCell(
                child: Container(
                  height: 46,
                  padding: const EdgeInsets.only(left: 6),
                  child: Row(
                    children: [
                      // Nút Dấu Check (✓) -> Gán true
                      GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () {
                          setState(() {
                            checkedCriteria[item.criteriaCode] = isPass ? null : true;
                          });
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 120),
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: isPass ? Colors.green : Colors.transparent,
                              border: Border.all(
                                color: isPass ? Colors.green : Colors.grey.shade400,
                                width: 1.5,
                              ),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.check,
                              size: 13,
                              color: isPass ? Colors.white : Colors.grey.shade400,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 3),

                      // Nút Dấu X (✕) -> Gán false
                      GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () {
                          setState(() {
                            checkedCriteria[item.criteriaCode] = isFail ? null : false;
                          });
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 120),
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: isFail ? Colors.red : Colors.transparent,
                              border: Border.all(
                                color: isFail ? Colors.red : Colors.grey.shade400,
                                width: 1.5,
                              ),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.close,
                              size: 13,
                              color: isFail ? Colors.white : Colors.grey.shade400,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // TÊN TIÊU CHÍ QC
              TableCell(
                child: InkWell(
                  onTap: () {
                    setState(() {
                      checkedCriteria[item.criteriaCode] = isPass ? null : true;
                    });
                  },
                  child: Container(
                    height: 44,
                    alignment: Alignment.centerLeft,
                    padding: const EdgeInsets.only(right: 8),
                    child: RichText(
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      text: TextSpan(
                        children: [
                          TextSpan(
                            text: item.criteriaName,
                            style: TextStyle(
                              fontSize: 16,
                              color:
                                  isFail
                                      ? Colors.red.shade800
                                      : (isPass ? Colors.green.shade800 : Colors.black87),
                              fontWeight: (isPass || isFail) ? FontWeight.bold : FontWeight.w500,
                            ),
                          ),
                          if (_getCriteriaExtraInfo(
                            item.criteriaCode,
                            item.criteriaName,
                          ).isNotEmpty)
                            TextSpan(
                              text: _getCriteriaExtraInfo(item.criteriaCode, item.criteriaName),
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color:
                                    isFail
                                        ? Colors.red.shade700
                                        : (isPass ? Colors.green.shade700 : Colors.blue.shade700),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),

              // SAI SỐ CHO PHÉP
              TableCell(
                child: Container(
                  height: 44,
                  padding: const EdgeInsets.only(right: 8),
                  alignment: Alignment.centerRight,
                  child: Text(
                    item.displayVariance,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: (isPass || isFail) ? FontWeight.bold : FontWeight.w500,
                      color:
                          item.variance > 0
                              ? (isFail
                                  ? Colors.red.shade800
                                  : (isPass ? Colors.green.shade800 : Colors.black54))
                              : Colors.grey.shade400,
                    ),
                  ),
                ),
              ),
            ],
          );
        }),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final isQC = widget.isQC;
    final bool isReadOnly = !isQC;

    final List<Map<String, dynamic>> inspectionRows = [
      if (widget.isPaper) ...[
        {
          "leftKey": "Độ Ẩm",
          "leftValue": ValidationHelper.qcInspectionInput(
            label: "Độ Ẩm",
            controller: _moistureController,
            icon: Symbols.water_drop,
            readOnly: isReadOnly,
          ),
          "middleKey": "Nhiệt Độ",
          "middleValue": ValidationHelper.qcInspectionInput(
            label: "Nhiệt Độ Đầu Sóng",
            controller: _preheaterTempController,
            icon: Symbols.thermostat_auto,
            readOnly: isReadOnly,
          ),
          "rightKey": "Áp Suất Hơi",
          "rightValue": ValidationHelper.qcInspectionInput(
            label: "Áp Suất Hơi",
            controller: _steamPressureController,
            icon: Symbols.thermostat,
            readOnly: isReadOnly,
          ),
        },

        {
          "leftKey": "FCT Nén Ngang",
          "leftValue": ValidationHelper.qcInspectionInput(
            label: "FCT Nén Ngang",
            controller: _fctValueController,
            icon: Symbols.speed,
            readOnly: isReadOnly,
            isRequired: isFctRequired,
          ),
          "middleKey": "PAT Bám Keo",
          "middleValue": ValidationHelper.qcInspectionInput(
            label: "PAT Bám Keo",
            controller: _patValueController,
            icon: Symbols.speed,
            readOnly: isReadOnly,
          ),
          "rightKey": "",
          "rightValue": const SizedBox.shrink(),
        },
      ],

      {
        "leftKey": "Ghi Chú",
        "leftValue": ValidationHelper.qcInspectionInput(
          label: "Ghi Chú",
          controller: _noteController,
          icon: Symbols.note,
          isNumeric: false,
          readOnly: isReadOnly,
        ),
      },
    ];

    return ResizableDialog(
      initialWidth: ResponsiveSize.getWidth(context, ResponsiveType.large),
      minWidth: 900,
      maxWidth: 1500,
      minHeight: 410,

      //title
      title: Center(
        child: Text(
          isQC ? "Kiểm tra chất lượng sản xuất" : "Báo cáo lỗi sản xuất",
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 20),
        ),
      ),

      //button
      actions: buildDialogActions(
        context: context,
        onConfirm: isQC && isAllChecked ? submit : null,
        cancelText: isQC ? "Hủy" : "Đóng",
        customConfirmButton: isQC ? null : const SizedBox.shrink(),
        middleActions: [
          if ((!isQC || isAdmin) &&
              userController.hasAnyPermission(permissions: fixErrorPermissions))
            ElevatedButton(
              onPressed: _handleFixError,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xff78D761),
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              child: const Text(
                "Sửa lỗi",
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17, color: Colors.white),
              ),
            ),

          if (isQC) ...[
            if (_currentInspectionRequest != null && _currentInspectionRequest!.isPending)
              ElevatedButton(
                onPressed: _isReceivingRequest ? null : _handleReceiveRequest,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xff78D761),
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
                child: const Text(
                  "Tiếp nhận YC",
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.white),
                ),
              ),
            if (_currentInspectionRequest != null && _currentInspectionRequest!.isInProgress)
              OutlinedButton(
                onPressed: null,
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  side: BorderSide(color: Colors.green.shade200, width: 1),
                  backgroundColor: Colors.green.shade50,
                  disabledForegroundColor: const Color(0xff78D761),
                ),
                child: const Text(
                  "Đã tiếp nhận",
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: Color(0xff78D761),
                  ),
                ),
              ),
            ElevatedButton(
              onPressed: _sendQuickNotification,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xff78D761),
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              child: const Text(
                "Thông báo nhanh",
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17, color: Colors.white),
              ),
            ),
          ],
        ],
      ),

      child: SingleChildScrollView(
        scrollDirection: Axis.vertical,
        child: Form(
          key: formKey,
          child: IgnorePointer(
            ignoring: !widget.isQC,
            child: Column(
              children: [
                //criteria list
                buildQcContent(),

                //input user
                buildingCard(
                  title: "📃 Thông Tin Kiểm Tra",
                  children: formatKeyValueRows(
                    rows: inspectionRows,
                    labelWidth: 120,
                    columnCount: 4,
                    centerAlign: true,
                  ),
                ),

                //upload image
                PasteImageOrder(
                  initialImage: pickedOrderImage,
                  initialImageUrl: orderImageUrl,
                  initialIsDelete: isDeleteImage,
                  onImageChanged: (bytes, url, isDelete) {
                    pickedOrderImage = bytes;
                    orderImageUrl = url;
                    isDeleteImage = isDelete;
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

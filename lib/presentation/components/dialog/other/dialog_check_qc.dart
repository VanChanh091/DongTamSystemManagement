import "package:dongtam/data/controller/badges_controller.dart";
import "package:dongtam/data/models/admin/qc_criteria_model.dart";
import "package:dongtam/data/models/qualityControl/qcWaitingCheck/qc_sample_submit_model.dart";
import "package:dongtam/service/admin/admin_service.dart";
import "package:dongtam/service/quality_control_service.dart";
import "package:dongtam/utils/extension/extension_helper.dart";
import "package:dongtam/utils/handleError/api_exception.dart";
import "package:dongtam/utils/handleError/show_snack_bar.dart";
import "package:dongtam/presentation/components/shared/other/dialog_shared.dart";
import "package:dongtam/utils/helper/reponsive/reponsive_dialog.dart";
import "package:dongtam/utils/logger/app_logger.dart";
import "package:flutter/material.dart";
import "package:get/get.dart";

class DialogCheckQC extends StatefulWidget {
  final int? planningId, planningBoxId;
  final VoidCallback onQcSessionAddOrUpdate;
  final String type;
  final int valueInbound;
  final int? quantityCustomer;
  final int? totalProduced;
  final int? totalInbounded;

  const DialogCheckQC({
    super.key,
    this.planningId,
    this.planningBoxId,
    required this.onQcSessionAddOrUpdate,
    required this.type,
    required this.valueInbound,
    this.quantityCustomer,
    this.totalProduced,
    this.totalInbounded,
  });

  @override
  State<DialogCheckQC> createState() => _DialogCheckQcPaperState();
}

class _DialogCheckQcPaperState extends State<DialogCheckQC> {
  late Future<List<QcCriteriaModel>> futureCriteria;

  final formKey = GlobalKey<FormState>();
  final badgesController = Get.find<BadgesController>();
  final qtyController = TextEditingController();

  List<QcCriteriaModel> criteriaList = [];
  Map<int, Map<String, bool>> samples = {};
  String? inboundQtyError;
  bool isFinal = false;

  int get _enteredQty => int.tryParse(qtyController.trimmed) ?? widget.valueInbound;
  int get _totalInboundAfter => (widget.totalInbounded ?? 0) + _enteredQty;
  bool get _isShortOfCustomer =>
      (widget.quantityCustomer ?? 0) > 0 && _totalInboundAfter < widget.quantityCustomer!;
  bool get _isAllProducedInbounded =>
      (widget.totalProduced ?? 0) > 0 && _totalInboundAfter >= widget.totalProduced!;

  @override
  void initState() {
    super.initState();

    futureCriteria = AdminService().getAllQcCriteria(type: widget.type);
    qtyController.text = widget.valueInbound.toString();

    // Chỉ tự động check khi tổng số lượng nhập >= số lượng khách đặt
    if (widget.type == "box") {
      final totalInboundAfter = (widget.totalInbounded ?? 0) + widget.valueInbound;
      final customerQty = widget.quantityCustomer ?? 0;

      if (customerQty > 0 && totalInboundAfter >= customerQty) {
        isFinal = true;
      }
    }
  }

  // check REQUIRED criteria
  bool get isAllChecked {
    if (samples.isEmpty) return false;

    return samples.values.every((sample) {
      return criteriaList.where((c) => c.isRequired).every((c) => sample[c.criteriaCode] == true);
    });
  }

  bool isRowAllChecked(Map<String, bool> checklist) {
    return criteriaList.every((c) => checklist[c.criteriaCode] == true);
  }

  void submit() async {
    if (!formKey.currentState!.validate()) {
      return;
    }

    // Chốt chặn 2: Nếu nhập hết hàng xưởng làm nhưng chưa đủ đơn đặt VÀ user chưa tick isFinal
    if (widget.type == "box" && !isFinal && _isShortOfCustomer && _isAllProducedInbounded) {
      final bool? confirmFinal = await showDialog<bool>(
        context: context,
        builder:
            (ctx) => AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              title: const Row(
                children: [
                  Icon(Icons.warning_amber_rounded, color: Colors.orange, size: 28),
                  SizedBox(width: 8),
                  Text(
                    "Xác nhận đợt nhập kho",
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                  ),
                ],
              ),
              content: Text(
                "Bạn đang nhập kho toàn bộ sản lượng hiện có ($_totalInboundAfter/${widget.totalProduced} thùng), "
                "nhưng số lượng vẫn ít hơn đơn đặt (${widget.quantityCustomer} thùng) và bạn CHƯA chọn Chốt hoàn tất.\n\n"
                "Đơn hàng này có tiếp tục chạy bù đợt tiếp theo không?",
                style: const TextStyle(fontSize: 15),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  child: const Text(
                    "Có, xưởng sẽ chạy bù",
                    style: TextStyle(color: Colors.blueGrey, fontWeight: FontWeight.bold),
                  ),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                  ),
                  onPressed: () => Navigator.pop(ctx, true),
                  child: const Text(
                    "Không, chốt hoàn tất",
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
      );

      if (confirmFinal == null) return;
      if (confirmFinal == true) {
        setState(() => isFinal = true);
      }
    }

    _executeSubmit();
  }

  void _executeSubmit() async {
    try {
      final submitSamples =
          samples.entries.map((entry) {
            return QcSampleSubmitModel(sampleIndex: entry.key, checklist: entry.value);
          }).toList();

      await QualityControlService().submitQC(
        inboundQty: int.parse(qtyController.trimmed),
        processType: widget.type,
        planningId: widget.planningId,
        planningBoxId: widget.planningBoxId,
        totalSample: submitSamples.length,
        samples: submitSamples,
        isFinal: widget.type == "box" ? isFinal : null,
      );

      // clear lỗi
      setState(() => inboundQtyError = null);

      // Show loading
      if (!mounted) return;
      showLoadingDialog(context);
      await Future.delayed(const Duration(seconds: 1));

      if (!mounted) return;
      Navigator.pop(context); // đóng dialog loading

      // Thông báo thành công
      showSnackBarSuccess(context, "Báo cáo thành công");

      widget.type == "paper"
          ? badgesController.fetchPaperWaitingCheck()
          : badgesController.fetchBoxWaitingCheck();

      widget.onQcSessionAddOrUpdate();

      if (!mounted) return;
      Navigator.of(context).pop(); //đóng dialog QC
    } on ApiException catch (e) {
      setState(() {
        inboundQtyError = switch (e.errorCode) {
          "INBOUND_EXCEED_PRODUCED" => "Số lượng nhập kho vượt quá số lượng sản xuất",
          _ => null,
        };
      });
    } catch (e, s) {
      if (!mounted) return;
      AppLogger.e("Lỗi khi thêm phiên QC", error: e, stackTrace: s);
      showSnackBarError(context, "Lỗi: Không thể lưu dữ liệu");
    }
  }

  @override
  void dispose() {
    super.dispose();
    qtyController.dispose();
  }

  // ===== CONTENT =====
  Widget buildQcContent() {
    return FutureBuilder<List<QcCriteriaModel>>(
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

        criteriaList = snapshot.data!;

        if (samples.isEmpty) {
          // init 3 samples dựa trên criteria từ API
          samples = {
            for (int i = 1; i <= 3; i++) i: {for (final c in criteriaList) c.criteriaCode: false},
          };
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [buildQcTable(), const SizedBox(height: 24), buildQtyInput()],
        );
      },
    );
  }

  // ===== TABLE QC =====
  Widget buildQcTable() {
    return Table(
      border: TableBorder.all(color: Colors.grey.shade400),
      defaultVerticalAlignment: TableCellVerticalAlignment.middle,
      children: [
        /// HEADER
        TableRow(
          decoration: BoxDecoration(color: Colors.grey.shade200),
          children: [
            const Padding(
              padding: EdgeInsets.all(10),
              child: Text(
                "Các Tiêu Chí",
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
            ),
            ...criteriaList.map(
              (c) => Padding(
                padding: const EdgeInsets.all(10),
                child: Text(
                  c.criteriaName,
                  textAlign: TextAlign.center,
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
              ),
            ),
          ],
        ),

        /// BODY
        ...samples.entries.map((entry) {
          final sampleIndex = entry.key;
          final checklist = entry.value;

          return TableRow(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      "Mẫu $sampleIndex",
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                    ),
                    const SizedBox(width: 6),
                    Checkbox(
                      value: isRowAllChecked(checklist),
                      activeColor: Colors.green,
                      checkColor: Colors.white,
                      onChanged: (val) {
                        setState(() {
                          for (final c in criteriaList) {
                            checklist[c.criteriaCode] = val ?? false;
                          }
                        });
                      },
                    ),
                  ],
                ),
              ),

              ...criteriaList.map(
                (c) => Center(
                  child: Checkbox(
                    activeColor: Colors.green,
                    checkColor: Colors.white,
                    value: checklist[c.criteriaCode],
                    onChanged: (val) {
                      setState(() {
                        checklist[c.criteriaCode] = val ?? false;
                      });
                    },
                  ),
                ),
              ),
            ],
          );
        }),
      ],
    );
  }

  // ===== QTY INPUT & FINAL CHECKBOX =====
  Widget buildQtyInput() {
    final enabled = isAllChecked;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const Text("SL Nhập Kho:", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            const SizedBox(width: 12),
            Expanded(
              flex: 4,
              child: TextFormField(
                controller: qtyController,
                enabled: enabled,
                keyboardType: TextInputType.number,
                onChanged: (val) {
                  setState(() {
                    if (widget.type == "box") {
                      final customerQty = widget.quantityCustomer ?? 0;
                      if (customerQty > 0 && _totalInboundAfter >= customerQty) {
                        isFinal = true;
                      }
                    }
                  });
                },
                decoration: InputDecoration(
                  hintText: "Nhập số lượng",
                  filled: true,
                  fillColor: enabled ? Colors.white : Colors.grey.shade200,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                  errorText: inboundQtyError,
                ),
                validator: (value) {
                  if (!enabled) return null;
                  if (value == null || value.isEmpty) {
                    return "Vui lòng nhập số lượng";
                  }

                  final qty = int.tryParse(value);
                  if (qty == null) {
                    return "Chỉ chấp nhận số nguyên";
                  }

                  if (qty <= 0) {
                    return "Số lượng phải lớn hơn 0";
                  }
                  return null;
                },
              ),
            ),
            if (widget.type == "box") ...[
              const SizedBox(width: 20),
              InkWell(
                onTap: () => setState(() => isFinal = !isFinal),
                borderRadius: BorderRadius.circular(6),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Checkbox(
                      value: isFinal,
                      activeColor: Colors.green,
                      onChanged: (val) => setState(() => isFinal = val ?? false),
                    ),
                    const Text(
                      "Chốt nhập kho (Đợt cuối)",
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
        if (widget.type == "box" && _isShortOfCustomer && _isAllProducedInbounded)
          Padding(
            padding: const EdgeInsets.only(top: 8.0, left: 4.0),
            child: Text(
              "⚠️ Đơn hàng thiếu ${widget.quantityCustomer! - _totalInboundAfter} thùng so với đơn đặt "
              "($_totalInboundAfter/${widget.quantityCustomer}), nhưng đã nhập hết toàn bộ sản phẩm xưởng làm ra "
              "($_totalInboundAfter/${widget.totalProduced}). Nếu xưởng KHÔNG chạy bù thêm đợt sau, vui lòng tích chọn để chốt hoàn tất đơn.",
              style: const TextStyle(
                color: Colors.orange,
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      title: const Center(
        child: Text(
          "Kiểm tra chất lượng giấy",
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20),
        ),
      ),
      content: SizedBox(
        width: ResponsiveSize.getWidth(context, ResponsiveType.large),
        child: SingleChildScrollView(child: Form(key: formKey, child: buildQcContent())),
      ),
      actions: buildDialogActions(
        context: context,
        onConfirm: isAllChecked ? submit : null,
        confirmText: "Nhập kho",
      ),
    );
  }
}

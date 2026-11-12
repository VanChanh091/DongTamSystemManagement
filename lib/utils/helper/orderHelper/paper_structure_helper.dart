import "package:flutter/material.dart";
import "package:dongtam/utils/helper/orderHelper/paper_picker_dialog.dart";
import "package:dongtam/data/models/order/model_helper/paper_structure_result.dart";
import "package:dongtam/data/models/order/model_helper/paper_classification_item.dart";

class PaperStructureHelper extends StatefulWidget {
  final List<PaperClassificationItem> allPapers;
  final Map<String, String?>? initialData;
  final String? initialWave;
  final int? initialLayerCount;
  final String? productName;

  const PaperStructureHelper({
    super.key,
    required this.allPapers,
    this.initialData,
    this.initialWave,
    this.initialLayerCount,
    this.productName,
  });

  @override
  State<PaperStructureHelper> createState() => _PaperStructureHelperState();
}

class _PaperStructureHelperState extends State<PaperStructureHelper> {
  late String currentWave;
  late int currentLayerCount;
  final Map<int, PaperClassificationItem?> chosenSlots = {};

  @override
  void initState() {
    super.initState();
    _initFromExistingData();
  }

  // --- HÀM TỰ ĐỘNG BÓC TÁCH DỮ LIỆU CŨ KHI SỬA ĐƠN ---
  void _initFromExistingData() {
    final data = widget.initialData;

    // Nếu tạo mới hoàn toàn
    if (data == null || data.values.every((v) => v == null || v.trim().isEmpty)) {
      // Trường hợp 1 lớp: chỉ có Đáy, không có sóng
      if (widget.initialLayerCount == 1) {
        currentWave = "";
        currentLayerCount = 1;
        return;
      }

      // Trường hợp có truyền wave & layerCount từ sản phẩm
      final wave = widget.initialWave?.trim();
      final layer = widget.initialLayerCount;

      if (wave != null && wave.isNotEmpty && waveConfigs.containsKey(wave)) {
        currentWave = wave;
        final allowed = waveConfigs[wave]?["layers"] as List<int>? ?? [2, 3];
        if (layer != null && allowed.contains(layer)) {
          currentLayerCount = layer;
        } else {
          currentLayerCount = waveConfigs[wave]!["defaultLayer"] as int;
        }
      } else {
        // Fallback về mặc định (sóng E, 2 lớp hoặc theo layer nếu hợp lệ)
        currentWave = "E";
        currentLayerCount = (layer != null && [2, 3].contains(layer)) ? layer : 2;
      }
      return;
    }

    bool hasField(String key) => data[key] != null && data[key]!.trim().isNotEmpty;

    final hasDay = hasField("day");
    final hasE = hasField("songE") || hasField("matE");
    final hasB = hasField("songB") || hasField("matB");
    final hasC = hasField("songC") || hasField("matC");
    final hasA = hasField("songA") || hasField("matA");
    final hasE2 = hasField("songE2") || hasField("matE2");

    // Đếm số lớp đang có dữ liệu
    int filledLayers = 0;
    for (final val in data.values) {
      if (val != null && val.trim().isNotEmpty) filledLayers++;
    }

    // Nếu chỉ có Đáy (1 lớp) và không có bất kỳ sóng/mặt nào
    if (hasDay && !hasE && !hasB && !hasC && !hasE2 && !hasA) {
      currentWave = "";
      currentLayerCount = 1;
    } else {
      // Tự suy luận loại sóng chính xác 100%
      final detected =
          hasE2
              ? (hasB ? "EBE" : (hasC ? "ECE" : "EE"))
              : [if (hasE) "E", if (hasB) "B", if (hasC) "C", if (hasA) "A"].join();

      currentWave = waveConfigs.containsKey(detected) ? detected : "BC";

      final allowed = waveConfigs[currentWave]?["layers"] as List<int>? ?? [4, 5];
      currentLayerCount =
          allowed.contains(filledLayers)
              ? filledLayers
              : (waveConfigs[currentWave]!["defaultLayer"] as int);
    }

    // Khớp giấy vào từng tầng tương ứng
    final activeSlots = _generateSlots(currentWave, currentLayerCount);
    for (int i = 0; i < activeSlots.length; i++) {
      final fieldKey = activeSlots[i]["field"] as String;
      final rawCode = data[fieldKey];
      if (rawCode != null && rawCode.trim().isNotEmpty) {
        chosenSlots[i] = _findMatchingPaper(rawCode);
      }
    }
  }

  // Hàm tìm cuộn giấy trong allPapers (tự bóc tách prefix E, B, C nếu có)
  PaperClassificationItem? _findMatchingPaper(String rawCode) {
    final clean = rawCode.trim().toUpperCase();

    // Tìm khớp trực tiếp
    for (final p in widget.allPapers) {
      if (p.paperCode.toUpperCase() == clean) return p;
    }

    // Tìm sau khi gỡ bỏ tiền tố E2, B, C, A, E
    for (final prefix in ["E2", "B", "C", "A", "E"]) {
      if (clean.startsWith(prefix) && clean.length > prefix.length) {
        final stripped = clean.substring(prefix.length);
        for (final p in widget.allPapers) {
          if (p.paperCode.toUpperCase() == stripped) return p;
        }
      }
    }

    return PaperClassificationItem(
      classificationId: 0,
      paperCode: clean,
      layerType: "NONE",
      supplierName: "Hiện tại",
    );
  }

  final waveConfigs = {
    // Sóng đơn: 2 & 3 lớp
    "E": {
      "layers": [2, 3],
      "defaultLayer": 2,
    },
    "B": {
      "layers": [2, 3],
      "defaultLayer": 2,
    },
    "C": {
      "layers": [2, 3],
      "defaultLayer": 2,
    },
    "A": {
      "layers": [3],
      "defaultLayer": 3,
    },

    // Sóng đôi: 4 & 5 lớp
    "EE": {
      "layers": [4, 5],
      "defaultLayer": 4,
    },
    "EB": {
      "layers": [4, 5],
      "defaultLayer": 4,
    },
    "EC": {
      "layers": [4, 5],
      "defaultLayer": 4,
    },
    "BA": {
      "layers": [4, 5],
      "defaultLayer": 4,
    },
    "BC": {
      "layers": [4, 5],
      "defaultLayer": 4,
    },

    // Sóng ba: 6 & 7 lớp
    "EBE": {
      "layers": [6, 7],
      "defaultLayer": 6,
    },
    "EBC": {
      "layers": [6, 7],
      "defaultLayer": 6,
    },
    "ECE": {
      "layers": [6, 7],
      "defaultLayer": 6,
    },
  };

  // Sinh slot theo loại sóng và số lớp
  // Lớp chẵn (2,4,6): không có Đáy, bắt đầu từ Sóng/Mặt
  // Lớp lẻ (3,5,7): bắt đầu từ Đáy
  // Lớp 1: chỉ có Đáy
  List<Map<String, dynamic>> _generateSlots(String wave, int layers) {
    if (layers == 1) {
      return [
        {"name": "Đáy", "isFlute": false, "prefix": "", "field": "day"},
      ];
    }

    const waveFlutes = {
      "E": ["E"],
      "B": ["B"],
      "C": ["C"],
      "A": ["A"],
      "EE": ["E", "E2"],
      "EB": ["E", "B"],
      "EC": ["E", "C"],
      "BA": ["B", "A"],
      "BC": ["B", "C"],
      "EBE": ["E", "B", "E2"],
      "ECE": ["E", "C", "E2"],
      "EBC": ["E", "B", "C"],
    };

    final flutes = waveFlutes[wave] ?? [wave];
    final hasDay = layers.isOdd; // Lớp lẻ mới có Đáy
    final slots = <Map<String, dynamic>>[];

    if (hasDay) {
      slots.add({"name": "Đáy", "isFlute": false, "prefix": "", "field": "day"});
    }

    for (final f in flutes) {
      // Lớp Sóng
      slots.add({"name": "Sóng $f", "isFlute": true, "prefix": f, "field": "song$f"});

      // Lớp Mặt tương ứng
      if (slots.length < layers) {
        slots.add({"name": "Mặt $f", "isFlute": false, "prefix": "", "field": "mat$f"});
      }
    }

    return slots;
  }

  // Hàm phân loại slot là Giấy Sóng hay Giấy Mặt theo productName
  bool _isSlotFlute(int index, int totalSlots, bool defaultIsFlute) {
    final name = (widget.productName ?? "").toUpperCase();
    if (name.isEmpty) return defaultIsFlute;

    // 1. Kiểm tra có chứa mã giấy mặt (2N, 1W, 1N, 2W, 1V, 1T, 1I...) hay không
    final hasLiner = RegExp(r'\b\d+[NWVTI]\b').hasMatch(name);
    final hasX = RegExp(r'\b\d+X\b').hasMatch(name);

    // 2. Case All-X (2X, 3X, 4X, 5X...): Chỉ kích hoạt khi KHÔNG CÓ bất kỳ mã giấy mặt nào
    if (!hasLiner && RegExp(r'\b[2-7]X\b').hasMatch(name)) {
      return true; // Tất cả slot đều là Giấy Sóng
    }

    // 3. Case All-Liner (vd: 2B 2N, 2B 2W...): Có mã giấy mặt, KHÔNG CÓ X và tổng số bằng số lớp -> tất cả là Giấy Mặt
    if (hasLiner && !hasX && RegExp('\\b$currentLayerCount[NWVTI]\\b').hasMatch(name)) {
      return false; // Tất cả slot đều là Giấy Mặt
    }

    // Nhóm lớp lẻ (có đáy ở index 0)
    if (currentLayerCount.isOdd) {
      // 2N/3X, 2W/3X, 2N/1X, 1W/3X/1N... -> Đáy (0) và Mặt cuối cùng (totalSlots - 1) là Giấy Mặt, ở giữa là Giấy Sóng
      if (RegExp(r'\b2[NW]\b').hasMatch(name) ||
          (RegExp(r'\b1W\b').hasMatch(name) && RegExp(r'\b1N\b').hasMatch(name))) {
        return index != 0 && index != totalSlots - 1;
      }

      // 1W/4X, 1N/4X, 1W/2X, 1V/4X, 1T/4X... -> Đáy (0) là Giấy Mặt, còn lại là Giấy Sóng
      if (RegExp(r'\b1[NWVTI]\b').hasMatch(name)) {
        return index != 0;
      }

      // 3N/2X -> các lớp mặt là Giấy Mặt, các lớp sóng là Giấy Sóng
      if (RegExp(r'\b3N\b').hasMatch(name)) {
        return defaultIsFlute;
      }
    }

    // Nhóm lớp chẵn (không có đáy: 2B, 4BC, 6EBC...)
    if (currentLayerCount.isEven) {
      // 1W/3X, 1N/3X, 1W/1X, 1N/1X... -> mặt sóng lớn nhất (slot cuối) là Giấy Mặt, còn lại là Giấy Sóng
      if (RegExp(r'\b1[NWVTI]\b').hasMatch(name)) {
        return index != totalSlots - 1;
      }

      // Case 4BC 2N/2X, 4BC 2W/2X...
      if (RegExp(r'\b2[NWVTI]\b').hasMatch(name)) {
        return defaultIsFlute;
      }
    }

    return defaultIsFlute;
  }

  @override
  Widget build(BuildContext context) {
    final activeSlots = _generateSlots(currentWave, currentLayerCount);
    final waveLayers =
        (currentWave.isNotEmpty && waveConfigs.containsKey(currentWave))
            ? (waveConfigs[currentWave]!["layers"] as List<int>)
            : [2, 3];
    final availableLayers = [1, ...waveLayers];

    List<String> previewParts = [];
    bool isFull = true;
    for (int i = 0; i < activeSlots.length; i++) {
      final paper = chosenSlots[i];
      final prefix = activeSlots[i]["prefix"] as String;
      if (paper != null) {
        previewParts.add("$prefix${paper.paperCode}");
      } else {
        previewParts.add("---");
        isFull = false;
      }
    }
    final previewResult = previewParts.join("/");

    return Dialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        width: 750,
        height: 750,
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEFF6FF),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.layers_rounded, color: Color(0xFF2563EB), size: 22),
                    ),
                    const SizedBox(width: 12),
                    const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "Thiết Lập Kết Cấu Giấy",
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF1E293B),
                          ),
                        ),
                        Text(
                          "Chọn loại sóng trước, sau đó bấm chọn giấy cho từng loại sóng/mặt",
                          style: TextStyle(fontSize: 13, color: Color(0xFF64748B)),
                        ),
                      ],
                    ),
                  ],
                ),
                IconButton(
                  icon: const Icon(Icons.close, color: Color(0xFF64748B)),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Loại sóng & Quy cách
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Padding(
                        padding: EdgeInsets.only(top: 8),
                        child: Text(
                          "Loại sóng:",
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF475569),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children:
                              waveConfigs.keys.map((wave) {
                                final isSelected = currentWave == wave && currentLayerCount > 1;
                                return ChoiceChip(
                                  label: Text(wave),
                                  selected: isSelected,
                                  selectedColor: const Color(0xFF2563EB),
                                  checkmarkColor: Colors.white,
                                  labelStyle: TextStyle(
                                    color: isSelected ? Colors.white : const Color(0xFF334155),
                                    fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                                    fontSize: 12,
                                  ),
                                  onSelected: (_) {
                                    setState(() {
                                      currentWave = wave;
                                      currentLayerCount = waveConfigs[wave]!["defaultLayer"] as int;
                                      chosenSlots.clear();
                                    });
                                  },
                                );
                              }).toList(),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Padding(
                        padding: EdgeInsets.only(top: 8),
                        child: Text(
                          "Số lớp:",
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF475569),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children:
                              availableLayers.map((layer) {
                                final isSelected = currentLayerCount == layer;
                                return ChoiceChip(
                                  label: Text("$layer Lớp"),
                                  selected: isSelected,
                                  selectedColor: const Color(0xFF2563EB),
                                  checkmarkColor: Colors.white,
                                  labelStyle: TextStyle(
                                    color: isSelected ? Colors.white : const Color(0xFF334155),
                                    fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                                    fontSize: 12,
                                  ),
                                  onSelected: (_) {
                                    setState(() {
                                      if (layer == 1) {
                                        currentWave = "";
                                        currentLayerCount = 1;
                                        chosenSlots.clear();
                                      } else {
                                        if (currentWave.isEmpty) {
                                          currentWave = "E";
                                        }
                                        currentLayerCount = layer;
                                        chosenSlots.removeWhere((key, _) => key >= layer);
                                      }
                                    });
                                  },
                                );
                              }).toList(),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 12),

            // Danh sách nhập giấy cho từng slot
            Expanded(
              child: ListView.separated(
                physics: const BouncingScrollPhysics(),
                itemCount: activeSlots.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (context, index) {
                  final slot = activeSlots[index];
                  final paper = chosenSlots[index];
                  final isFlute = _isSlotFlute(index, activeSlots.length, slot["isFlute"] as bool);
                  final typeText = isFlute ? "Giấy Sóng" : "Giấy Mặt";

                  return Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: paper != null ? const Color(0xFF93C5FD) : const Color(0xFFE2E8F0),
                      ),
                    ),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 180,
                          child: Row(
                            children: [
                              Icon(
                                isFlute ? Icons.waves_rounded : Icons.horizontal_rule_rounded,
                                size: 16,
                                color: isFlute ? const Color(0xFFD97706) : const Color(0xFF2563EB),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                slot["name"],
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                  color: Color(0xFF1E293B),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                                decoration: BoxDecoration(
                                  color: isFlute ? const Color(0xFFFEF3C7) : const Color(0xFFDCFCE7),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  typeText,
                                  style: TextStyle(
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.bold,
                                    color: isFlute ? const Color(0xFFB45309) : const Color(0xFF15803D),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),

                        Expanded(
                          child:
                              paper == null
                                  ? const Text(
                                    "Chưa chọn loại giấy",
                                    style: TextStyle(
                                      color: Color(0xFF94A3B8),
                                      fontSize: 13,
                                      fontStyle: FontStyle.italic,
                                    ),
                                  )
                                  : Text(
                                    "${paper.paperCode}  (${paper.supplierName})",
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 13,
                                      color: Color(0xFF1E293B),
                                    ),
                                  ),
                        ),
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor:
                                paper == null ? const Color(0xFFEFF6FF) : const Color(0xFFF1F5F9),
                            foregroundColor:
                                paper == null ? const Color(0xFF2563EB) : const Color(0xFF475569),
                            elevation: 0,
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          ),
                          icon: Icon(
                            paper == null ? Icons.add_rounded : Icons.edit_rounded,
                            size: 14,
                          ),
                          label: Text(
                            paper == null ? "Chọn giấy" : "Đổi",
                            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                          ),
                          onPressed: () {
                            PaperPickerDialog.show(
                              context: context,
                              title: "${slot["name"]} ($typeText)",
                              isFluteOnly: isFlute,
                              allPapers: widget.allPapers,
                              onSelect: (selectedPaper) {
                                setState(() {
                                  chosenSlots[index] = selectedPaper;
                                });
                              },
                            );
                          },
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 12),

            // Preview kết quả và nút áp dụng / xóa kết cấu
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Row(
                children: [
                  const Text(
                    "KẾT CẤU TỰ SINH:",
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF64748B),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      previewResult,
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1E3A8A),
                        letterSpacing: 0.5,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 14),

            // --- 2. HÀNG NÚT BẤM CHUẨN UX (TRÁI: XÓA | PHẢI: HỦY & ÁP DỤNG) ---
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                TextButton.icon(
                  style: TextButton.styleFrom(
                    foregroundColor: const Color(0xFFDC2626),
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  ),
                  icon: const Icon(Icons.delete_outline_rounded, size: 18),
                  label: const Text("Xóa kết cấu", style: TextStyle(fontWeight: FontWeight.w600)),
                  onPressed: () {
                    Navigator.pop(context, PaperStructureResult.empty());
                  },
                ),

                Row(
                  children: [
                    TextButton(
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                      ),
                      onPressed: () => Navigator.pop(context),
                      child: const Text(
                        "Hủy",
                        style: TextStyle(color: Color(0xFF64748B), fontWeight: FontWeight.w600),
                      ),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF2563EB),
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 11),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                      onPressed:
                          isFull
                              ? () {
                                final data = {
                                  for (int i = 0; i < activeSlots.length; i++)
                                    activeSlots[i]["field"] as String: chosenSlots[i]?.paperCode,
                                };
                                Navigator.pop(
                                  context,
                                  PaperStructureResult.fromMap(
                                    previewResult,
                                    data,
                                    wave: currentWave,
                                    layerCount: currentLayerCount,
                                  ),
                                );
                              }
                              : null,
                      child: const Text(
                        "Áp dụng vào đơn",
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

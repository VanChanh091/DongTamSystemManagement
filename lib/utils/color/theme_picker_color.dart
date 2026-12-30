import 'package:dongtam/data/controller/theme_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_colorpicker/flutter_colorpicker.dart';
import 'package:get/get.dart';

enum _ColorTarget { theme, button }

const List<Color> _presetColors = [
  ThemeController.defaultThemeColor, // #CFA381
  ThemeController.defaultButtonColor, // #78D761
  Color(0xFF0F766E), // Teal
  Color(0xFF1D4ED8), // Blue
  Color(0xFF334155), // Slate
  Color(0xFFD97706), // Amber
  Color(0xFFFFF176), // Bright Yellow (test tương phản)
];

Future<void> showThemeColorDialog(BuildContext context) async {
  await showDialog<void>(
    context: context,
    barrierDismissible: true,
    builder: (_) => const _ThemeColorPickerDialog(),
  );
}

class _ThemeColorPickerDialog extends StatefulWidget {
  const _ThemeColorPickerDialog();

  @override
  State<_ThemeColorPickerDialog> createState() => _ThemeColorPickerDialogState();
}

class _ThemeColorPickerDialogState extends State<_ThemeColorPickerDialog> {
  final ThemeController _themeController = Get.find<ThemeController>();

  _ColorTarget _activeTarget = _ColorTarget.theme;
  late Color _tempThemeColor;
  late Color _tempButtonColor;
  late TextEditingController _hexController;
  final FocusNode _hexFocusNode = FocusNode();

  // Tăng revision mỗi khi đổi màu từ bên ngoài ColorPicker (preset / reset / đổi tab)
  // để đồng bộ lại vòng màu HSV mà không làm giật khi người dùng đang kéo wheel.
  int _pickerRevision = 0;

  bool get _isThemeTab => _activeTarget == _ColorTarget.theme;
  Color get _activeColor => _isThemeTab ? _tempThemeColor : _tempButtonColor;

  @override
  void initState() {
    super.initState();
    _tempThemeColor = _themeController.currentColor.value;
    _tempButtonColor = _themeController.buttonColor.value;
    _hexController = TextEditingController(text: _formatHex(_activeColor));
  }

  @override
  void dispose() {
    _hexController.dispose();
    _hexFocusNode.dispose();
    super.dispose();
  }

  String _formatHex(Color color) {
    final rgb = color.toARGB32() & 0x00FFFFFF;
    return '#${rgb.toRadixString(16).padLeft(6, '0').toUpperCase()}';
  }

  Color? _parseHex(String raw) {
    final cleaned = raw.trim().replaceAll('#', '');
    if (cleaned.length != 6) return null;

    final value = int.tryParse('FF$cleaned', radix: 16);
    if (value == null) return null;

    return Color(value);
  }

  void _syncHexText(Color color) {
    if (_hexFocusNode.hasFocus) return;

    final formatted = _formatHex(color);

    if (_hexController.text != formatted) {
      _hexController.text = formatted;
    }
  }

  void _setActiveColor(Color color, {bool syncPicker = false, bool forceHexText = false}) {
    setState(() {
      if (_isThemeTab) {
        _tempThemeColor = color;
      } else {
        _tempButtonColor = color;
      }
      if (syncPicker) {
        _pickerRevision++;
      }
    });
    if (forceHexText) {
      _hexController.text = _formatHex(color);
    } else {
      _syncHexText(color);
    }
  }

  void _selectTarget(_ColorTarget target) {
    if (_activeTarget == target) return;
    setState(() {
      _activeTarget = target;
      _pickerRevision++;
    });
    _hexFocusNode.unfocus();
    _hexController.text = _formatHex(_activeColor);
  }

  void _resetSingle(_ColorTarget target) {
    setState(() {
      if (target == _ColorTarget.theme) {
        _tempThemeColor = ThemeController.defaultThemeColor;
      } else {
        _tempButtonColor = ThemeController.defaultButtonColor;
      }
      if (_activeTarget == target) {
        _pickerRevision++;
      }
    });
    if (_activeTarget == target) {
      _hexFocusNode.unfocus();
      _hexController.text = _formatHex(_activeColor);
    }
  }

  Future<void> _resetAndSaveBoth() async {
    await _themeController.resetColor();
    if (mounted) Navigator.pop(context);
  }

  Future<void> _saveAndClose() async {
    final bool themeChanged = _tempThemeColor != _themeController.currentColor.value;
    final bool buttonChanged = _tempButtonColor != _themeController.buttonColor.value;

    // Nếu người dùng đặt lại màu Theme về mặc định -> reset cờ isThemeCustomized về false.
    if (themeChanged) {
      if (_tempThemeColor == ThemeController.defaultThemeColor) {
        await _themeController.resetThemeColor();
      } else {
        await _themeController.updateThemeColor(newColor: _tempThemeColor);
      }
    }

    if (buttonChanged) {
      if (_tempButtonColor == ThemeController.defaultButtonColor) {
        await _themeController.resetButtonColor();
      } else {
        await _themeController.updateButtonColor(newColor: _tempButtonColor);
      }
    }

    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final btnFg = ThemeController.contrastForeground(_tempButtonColor);
    final isDarkBtnText = _tempButtonColor.computeLuminance() > 0.65;

    return Dialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: Color(0xFFE2E8F0)),
      ),
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 780),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildHeader(),
              const Divider(height: 1, color: Color(0xFFF1F5F9)),
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(
                      width: 320,
                      child: _buildLeftPanel(btnFg: btnFg, isDarkBtnText: isDarkBtnText),
                    ),
                    const VerticalDivider(width: 1, color: Color(0xFFF1F5F9)),
                    Expanded(child: _buildRightPanel()),
                  ],
                ),
              ),
              const Divider(height: 1, color: Color(0xFFF1F5F9)),
              _buildFooter(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: const Color(0xFFF1F5F9),
              borderRadius: BorderRadius.circular(9),
            ),
            child: const Icon(Icons.palette_outlined, size: 18, color: Color(0xFF334155)),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Tùy chỉnh màu giao diện",
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF0F172A),
                  ),
                ),
                SizedBox(height: 1),
                Text(
                  "Áp dụng tức thì sau khi lưu",
                  style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: () => Navigator.pop(context),
            tooltip: "Đóng",
            icon: const Icon(Icons.close, size: 18, color: Color(0xFF64748B)),
            splashRadius: 18,
          ),
        ],
      ),
    );
  }

  Widget _buildLeftPanel({required Color btnFg, required bool isDarkBtnText}) {
    return Container(
      color: const Color(0xFFF8FAFC),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildMiniAppPreview(btnFg),
          const SizedBox(height: 12),

          _buildTargetCard(target: _ColorTarget.theme, title: "Màu Theme", color: _tempThemeColor),
          const SizedBox(height: 8),

          _buildTargetCard(target: _ColorTarget.button, title: "Màu Nút", color: _tempButtonColor),

          const Spacer(),
          const SizedBox(height: 12),

          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  "Chữ trên nút",
                  style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                ),
                Text(
                  isDarkBtnText ? "Chữ tối" : "Chữ trắng",
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF0F172A),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMiniAppPreview(Color btnFg) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: const [BoxShadow(color: Color(0x0A0F172A), blurRadius: 6, offset: Offset(0, 2))],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          // Titlebar
          Container(
            height: 16,
            color: _tempThemeColor,
            padding: const EdgeInsets.symmetric(horizontal: 7),
            child: Row(
              children: [
                Container(
                  width: 5,
                  height: 5,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.65),
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 4),
                Container(
                  width: 5,
                  height: 5,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.65),
                    shape: BoxShape.circle,
                  ),
                ),
              ],
            ),
          ),

          // Body (sidebar + table + button + FAB)
          SizedBox(
            height: 140,
            child: Row(
              children: [
                // Mini sidebar
                Container(
                  width: 44,
                  color: _tempThemeColor,
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 10),
                  child: Column(
                    children: [
                      _miniBar(height: 8, alpha: 0.35),
                      const SizedBox(height: 6),
                      _miniBar(height: 6, alpha: 0.85),
                      const SizedBox(height: 6),
                      _miniBar(height: 6, alpha: 0.25),
                      const SizedBox(height: 6),
                      _miniBar(height: 6, alpha: 0.25),
                    ],
                  ),
                ),

                // Mini content
                Expanded(
                  child: Stack(
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(8),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Container(
                                  width: 48,
                                  height: 7,
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFCBD5E1),
                                    borderRadius: BorderRadius.circular(3),
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: _tempButtonColor,
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: Text(
                                    "Tìm kiếm",
                                    style: TextStyle(
                                      fontSize: 9,
                                      fontWeight: FontWeight.w700,
                                      color: btnFg,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),

                            Expanded(
                              child: Container(
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(4),
                                  border: Border.all(color: const Color(0xFFE2E8F0)),
                                ),
                                clipBehavior: Clip.antiAlias,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Container(
                                      height: 14,
                                      color: _tempThemeColor.withValues(alpha: 0.9),
                                      padding: const EdgeInsets.symmetric(horizontal: 6),
                                      child: Row(
                                        children: [
                                          Container(
                                            width: 24,
                                            height: 4,
                                            decoration: BoxDecoration(
                                              color: Colors.white.withValues(alpha: 0.8),
                                              borderRadius: BorderRadius.circular(2),
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Container(
                                            width: 32,
                                            height: 4,
                                            decoration: BoxDecoration(
                                              color: Colors.white.withValues(alpha: 0.65),
                                              borderRadius: BorderRadius.circular(2),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Padding(
                                      padding: const EdgeInsets.all(6),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Container(
                                            height: 5,
                                            width: double.infinity,
                                            decoration: BoxDecoration(
                                              color: const Color(0xFFF1F5F9),
                                              borderRadius: BorderRadius.circular(2),
                                            ),
                                          ),
                                          const SizedBox(height: 5),
                                          Container(
                                            height: 5,
                                            width: 90,
                                            decoration: BoxDecoration(
                                              color: const Color(0xFFF1F5F9),
                                              borderRadius: BorderRadius.circular(2),
                                            ),
                                          ),
                                          const SizedBox(height: 5),
                                          Container(
                                            height: 5,
                                            width: 64,
                                            decoration: BoxDecoration(
                                              color: _tempThemeColor.withValues(alpha: 0.45),
                                              borderRadius: BorderRadius.circular(2),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      // Mini FAB
                      Positioned(
                        right: 6,
                        bottom: 6,
                        child: Container(
                          width: 20,
                          height: 20,
                          decoration: BoxDecoration(
                            color: _tempButtonColor,
                            shape: BoxShape.circle,
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x330F172A),
                                blurRadius: 4,
                                offset: Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Icon(Icons.refresh, size: 12, color: btnFg),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _miniBar({required double height, required double alpha}) {
    return Container(
      height: height,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: alpha),
        borderRadius: BorderRadius.circular(3),
      ),
    );
  }

  Widget _buildTargetCard({
    required _ColorTarget target,
    required String title,
    required Color color,
  }) {
    final isSelected = _activeTarget == target;
    final defaultColor =
        target == _ColorTarget.theme
            ? ThemeController.defaultThemeColor
            : ThemeController.defaultButtonColor;
    final isDefault = color == defaultColor;

    return InkWell(
      onTap: () => _selectTarget(target),
      borderRadius: BorderRadius.circular(10),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
        decoration: BoxDecoration(
          color: isSelected ? Colors.white : Colors.white.withValues(alpha: 0.65),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isSelected ? const Color(0xFF0F172A) : const Color(0xFFE2E8F0),
            width: isSelected ? 1.8 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(7),
                border: Border.all(color: Colors.black12),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                  Text(
                    _formatHex(color),
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontFamily: 'monospace',
                      color: Color(0xFF64748B),
                    ),
                  ),
                ],
              ),
            ),
            Tooltip(
              message: isDefault ? "Đang ở mặc định" : "Đặt lại $title",
              child: InkWell(
                onTap: isDefault ? null : () => _resetSingle(target),
                borderRadius: BorderRadius.circular(6),
                child: Padding(
                  padding: const EdgeInsets.all(4),
                  child: Icon(
                    Icons.refresh,
                    size: 16,
                    color: isDefault ? const Color(0xFFCBD5E1) : const Color(0xFF475569),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRightPanel() {
    final activeHex = _formatHex(_activeColor);

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                _isThemeTab ? "Đang chỉnh: Màu Theme" : "Đang chỉnh: Màu Nút",
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF334155),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  activeHex,
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontFamily: 'monospace',
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF334155),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Center(
            child: ColorPicker(
              key: ValueKey('${_activeTarget.name}-$_pickerRevision'),
              pickerColor: _activeColor,
              onColorChanged: (color) => _setActiveColor(color),
              paletteType: PaletteType.hueWheel,
              portraitOnly: true,
              colorPickerWidth: 290,
              pickerAreaHeightPercent: 0.72,
              enableAlpha: false,
              displayThumbColor: true,
              labelTypes: const [],
            ),
          ),
          const SizedBox(height: 6),
          const Text("Gợi ý nhanh", style: TextStyle(fontSize: 12, color: Color(0xFF64748B))),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children:
                _presetColors.map((color) {
                  final isSelected = _activeColor.toARGB32() == color.toARGB32();
                  return Tooltip(
                    message: _formatHex(color),
                    child: InkWell(
                      onTap: () => _setActiveColor(color, syncPicker: true, forceHexText: true),
                      customBorder: const CircleBorder(),
                      child: Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: color,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: isSelected ? const Color(0xFF0F172A) : Colors.black12,
                            width: isSelected ? 2.2 : 1,
                          ),
                        ),
                        child:
                            isSelected
                                ? Icon(
                                  Icons.check,
                                  size: 14,
                                  color: ThemeController.contrastForeground(color),
                                )
                                : null,
                      ),
                    ),
                  );
                }).toList(),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const Text(
                "HEX",
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF64748B),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: SizedBox(
                  height: 36,
                  child: TextField(
                    controller: _hexController,
                    focusNode: _hexFocusNode,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontFamily: 'monospace',
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF0F172A),
                    ),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'[#0-9a-fA-F]')),
                      LengthLimitingTextInputFormatter(7),
                    ],
                    decoration: InputDecoration(
                      isDense: true,
                      filled: true,
                      fillColor: const Color(0xFFF8FAFC),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: const BorderSide(color: Color(0xFF0F172A)),
                      ),
                    ),
                    onChanged: (value) {
                      final parsed = _parseHex(value);
                      if (parsed != null) {
                        _setActiveColor(parsed, syncPicker: true);
                      }
                    },
                    onSubmitted: (value) {
                      final parsed = _parseHex(value);
                      if (parsed != null) {
                        _setActiveColor(parsed, syncPicker: true, forceHexText: true);
                      } else {
                        _hexController.text = _formatHex(_activeColor);
                      }
                    },
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFooter() {
    return Container(
      color: const Color(0xFFF8FAFC),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          OutlinedButton(
            onPressed: () => Navigator.pop(context),
            style: OutlinedButton.styleFrom(
              foregroundColor: const Color(0xFF475569),
              backgroundColor: Colors.white,
              side: const BorderSide(color: Color(0xFFCBD5E1)),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            child: const Text("Hủy", style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
          ),
          const SizedBox(width: 8),
          Tooltip(
            message: "Đặt lại & lưu cả hai màu về mặc định",
            child: OutlinedButton.icon(
              onPressed: _resetAndSaveBoth,
              icon: const Icon(Icons.refresh, size: 16),
              label: const Text(
                "Đặt lại",
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFF1D4ED8),
                backgroundColor: const Color(0xFFEFF6FF),
                side: const BorderSide(color: Color(0xFFBFDBFE)),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
            ),
          ),
          const SizedBox(width: 8),
          ElevatedButton.icon(
            onPressed: _saveAndClose,
            icon: const Icon(Icons.check, size: 16),
            label: const Text(
              "Lưu thay đổi",
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: ThemeController.defaultButtonColor,
              foregroundColor: Colors.white,
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
          ),
        ],
      ),
    );
  }
}

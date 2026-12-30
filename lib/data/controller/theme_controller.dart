import "package:flutter/material.dart";
import "package:get/get.dart";
import "package:shared_preferences/shared_preferences.dart";

class ThemeController extends GetxController {
  static const _keyThemeColor = "theme_color";
  static const _keyButtonColor = "button_color";
  static const _keyIsThemeCustomized = "is_theme_customized";

  SharedPreferences? _prefs;

  //default color
  static const Color defaultThemeColor = Color(0xffcfa381);
  static const Color defaultButtonColor = Color(0xff78D761);
  static const Color defaultBackgroundColor = Color(0xFFF5F5F7);

  final Rx<Color> currentColor = defaultThemeColor.obs;
  final Rx<Color> buttonColor = defaultButtonColor.obs;
  final Rx<Color> backgroundColor = defaultBackgroundColor.obs;
  final RxBool isThemeCustomized = false.obs;

  @override
  void onInit() {
    super.onInit();
    _loadTheme();
  }

  Future<void> _loadTheme() async {
    _prefs = await SharedPreferences.getInstance();

    final savedThemeColor = _prefs?.getInt(_keyThemeColor);
    final savedButtonColor = _prefs?.getInt(_keyButtonColor);
    final customizedFlag = _prefs?.getBool(_keyIsThemeCustomized);

    if (savedThemeColor != null) {
      currentColor.value = Color(savedThemeColor);
    }
    if (savedButtonColor != null) {
      buttonColor.value = Color(savedButtonColor);
    }

    isThemeCustomized.value = customizedFlag ?? false;
  }

  /// Chọn màu chữ/icon dễ đọc trên nền [background].
  /// Ngưỡng 0.65 giữ chữ trắng cho màu nút mặc định #78D761 (luminance ~0.5346)
  /// và chuyển sang chữ tối khi user chọn màu nền sáng (vàng, pastel, trắng...).
  static Color contrastForeground(Color background) {
    return background.computeLuminance() > 0.65 ? Colors.black87 : Colors.white;
  }

  Color get buttonForegroundColor => contrastForeground(buttonColor.value);

  Future<void> updateThemeColor({required Color newColor}) async {
    currentColor.value = newColor;
    isThemeCustomized.value = true;

    _prefs ??= await SharedPreferences.getInstance();
    await _prefs!.setInt(_keyThemeColor, newColor.toARGB32());
    await _prefs!.setBool(_keyIsThemeCustomized, true);
  }

  Future<void> updateButtonColor({required Color newColor}) async {
    buttonColor.value = newColor;

    _prefs ??= await SharedPreferences.getInstance();
    await _prefs!.setInt(_keyButtonColor, newColor.toARGB32());
  }

  Future<void> resetThemeColor() async {
    currentColor.value = defaultThemeColor;
    isThemeCustomized.value = false;

    _prefs ??= await SharedPreferences.getInstance();
    await _prefs!.setInt(_keyThemeColor, defaultThemeColor.toARGB32());
    await _prefs!.setBool(_keyIsThemeCustomized, false);
  }

  Future<void> resetButtonColor() async {
    buttonColor.value = defaultButtonColor;

    _prefs ??= await SharedPreferences.getInstance();
    await _prefs!.setInt(_keyButtonColor, defaultButtonColor.toARGB32());
  }

  Future<void> resetColor() async {
    currentColor.value = defaultThemeColor;
    buttonColor.value = defaultButtonColor;
    isThemeCustomized.value = false;

    _prefs ??= await SharedPreferences.getInstance();

    await _prefs!.setInt(_keyThemeColor, defaultThemeColor.toARGB32());
    await _prefs!.setInt(_keyButtonColor, defaultButtonColor.toARGB32());
    await _prefs!.setBool(_keyIsThemeCustomized, false);
  }
}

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

  Future<void> updateColor({required Color newColor}) async {
    currentColor.value = newColor;
    buttonColor.value = newColor;
    isThemeCustomized.value = true;

    _prefs ??= await SharedPreferences.getInstance();

    // Lưu mã màu ARGB 32-bit và cờ boolean trực tiếp
    await _prefs!.setInt(_keyThemeColor, newColor.toARGB32());
    await _prefs!.setInt(_keyButtonColor, newColor.toARGB32());
    await _prefs!.setBool(_keyIsThemeCustomized, true);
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

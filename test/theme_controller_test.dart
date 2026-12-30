import 'package:dongtam/data/controller/theme_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  tearDown(() {
    Get.reset();
  });

  Future<ThemeController> initController([Map<String, Object> initialPrefs = const {}]) async {
    SharedPreferences.setMockInitialValues(initialPrefs);
    final controller = Get.put(ThemeController());
    await Future<void>.delayed(Duration.zero);
    return controller;
  }

  group('ThemeController defaults & persistence', () {
    test('uses default theme and button colors when SharedPreferences is empty', () async {
      final controller = await initController();

      expect(controller.currentColor.value, ThemeController.defaultThemeColor);
      expect(controller.buttonColor.value, ThemeController.defaultButtonColor);
      expect(controller.isThemeCustomized.value, isFalse);
    });

    test('preserves previously saved theme and button colors across version upgrades', () async {
      const savedTheme = Color(0xff1E3A8A);
      const savedButton = Color(0xffF59E0B);

      final controller = await initController({
        'theme_color': savedTheme.toARGB32(),
        'button_color': savedButton.toARGB32(),
        'is_theme_customized': true,
      });

      expect(controller.currentColor.value, savedTheme);
      expect(controller.buttonColor.value, savedButton);
      expect(controller.isThemeCustomized.value, isTrue);
    });

    test('updateButtonColor only updates buttonColor and keeps theme untouched', () async {
      final controller = await initController();
      const newButtonColor = Color(0xff2563EB);

      await controller.updateButtonColor(newColor: newButtonColor);

      final prefs = await SharedPreferences.getInstance();
      expect(controller.buttonColor.value, newButtonColor);
      expect(prefs.getInt('button_color'), newButtonColor.toARGB32());
      expect(controller.currentColor.value, ThemeController.defaultThemeColor);
      expect(controller.isThemeCustomized.value, isFalse);
      expect(prefs.getInt('theme_color'), isNull);
      expect(prefs.getBool('is_theme_customized'), isNull);
    });

    test('updateThemeColor only updates themeColor and isThemeCustomized', () async {
      final controller = await initController();
      const customButton = Color(0xff9333EA);
      const newTheme = Color(0xff0F766E);

      await controller.updateButtonColor(newColor: customButton);
      await controller.updateThemeColor(newColor: newTheme);

      final prefs = await SharedPreferences.getInstance();
      expect(controller.currentColor.value, newTheme);
      expect(controller.isThemeCustomized.value, isTrue);
      expect(prefs.getInt('theme_color'), newTheme.toARGB32());
      expect(prefs.getBool('is_theme_customized'), isTrue);
      expect(controller.buttonColor.value, customButton);
      expect(prefs.getInt('button_color'), customButton.toARGB32());
    });

    test('resetButtonColor only resets buttonColor and keeps theme customization', () async {
      final controller = await initController();
      const customTheme = Color(0xff0F766E);
      const customButton = Color(0xff9333EA);

      await controller.updateThemeColor(newColor: customTheme);
      await controller.updateButtonColor(newColor: customButton);
      await controller.resetButtonColor();

      final prefs = await SharedPreferences.getInstance();
      expect(controller.buttonColor.value, ThemeController.defaultButtonColor);
      expect(prefs.getInt('button_color'), ThemeController.defaultButtonColor.toARGB32());
      expect(controller.currentColor.value, customTheme);
      expect(controller.isThemeCustomized.value, isTrue);
    });

    test('resetThemeColor only resets themeColor and isThemeCustomized', () async {
      final controller = await initController();
      const customTheme = Color(0xff0F766E);
      const customButton = Color(0xff9333EA);

      await controller.updateThemeColor(newColor: customTheme);
      await controller.updateButtonColor(newColor: customButton);
      await controller.resetThemeColor();

      final prefs = await SharedPreferences.getInstance();
      expect(controller.currentColor.value, ThemeController.defaultThemeColor);
      expect(controller.isThemeCustomized.value, isFalse);
      expect(prefs.getInt('theme_color'), ThemeController.defaultThemeColor.toARGB32());
      expect(prefs.getBool('is_theme_customized'), isFalse);
      expect(controller.buttonColor.value, customButton);
      expect(prefs.getInt('button_color'), customButton.toARGB32());
    });

    test('re-initialized controller restores independent theme and button colors', () async {
      final controller = await initController();
      const customTheme = Color(0xff0F766E);
      const customButton = Color(0xffFFF176);

      await controller.updateThemeColor(newColor: customTheme);
      await controller.updateButtonColor(newColor: customButton);

      Get.reset();
      final reloaded = Get.put(ThemeController());
      await Future<void>.delayed(Duration.zero);

      expect(reloaded.currentColor.value, customTheme);
      expect(reloaded.buttonColor.value, customButton);
      expect(reloaded.isThemeCustomized.value, isTrue);
    });
  });

  group('ThemeController.contrastForeground', () {
    test('returns white for default button color and dark colors', () {
      expect(
        ThemeController.contrastForeground(ThemeController.defaultButtonColor),
        Colors.white,
      );
      expect(ThemeController.contrastForeground(const Color(0xff1E3A8A)), Colors.white);
    });

    test('returns black87 for bright yellow and white', () {
      expect(ThemeController.contrastForeground(const Color(0xffFFF176)), Colors.black87);
      expect(ThemeController.contrastForeground(Colors.white), Colors.black87);
    });
  });
}

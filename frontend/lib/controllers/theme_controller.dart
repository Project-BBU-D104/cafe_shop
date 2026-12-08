import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';

class ThemeController extends GetxController {
  ThemeController({GetStorage? box}) : _box = box ?? GetStorage('.appsettings');

  final GetStorage _box;
  final isDark = false.obs;

  ThemeMode get mode => isDark.value ? ThemeMode.dark : ThemeMode.light;

  @override
  void onInit() {
    super.onInit();
    isDark.value = _box.read<bool>('darkMode') ?? false;
  }

  Future<void> toggleTheme() async {
    isDark.value = !isDark.value;

    Get.changeThemeMode(isDark.value ? ThemeMode.dark : ThemeMode.light);
    await _box.write('darkMode', isDark.value);
  }
}

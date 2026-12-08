import 'dart:io';

import 'package:device_preview/device_preview.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/controllers/font_size_controller.dart';
import 'package:frontend/controllers/landing_controller.dart';
import 'package:frontend/controllers/language_controller.dart';
import 'package:frontend/controllers/theme_controller.dart';
import 'package:frontend/main.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';

class _TestPaths extends PathProviderPlatform {
  _TestPaths(this.path);
  final String path;

  @override
  Future<String?> getApplicationDocumentsPath() async => path;
}

class _IdleLandingController extends LandingController {
  @override
  void onReady() {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory temporary;

  setUpAll(() async {
    temporary = await Directory.systemTemp.createTemp('device-preview-test-');
    PathProviderPlatform.instance = _TestPaths(temporary.path);
    await GetStorage('GetStorage', temporary.path).initStorage;
    await GetStorage('.appsettings', temporary.path).initStorage;
  });
  tearDown(Get.reset);
  tearDownAll(() async {
    // GetStorage retains open file handles until the test process exits.
    if (!Platform.isWindows) await temporary.delete(recursive: true);
  });

  for (final enabled in [true, false]) {
    testWidgets('app rebuilds safely with DevicePreview enabled=$enabled', (
      tester,
    ) async {
      Get.put<LandingController>(_IdleLandingController());
      await tester.pumpWidget(
        DevicePreview(
          enabled: enabled,
          isToolbarVisible: false,
          storage: DevicePreviewStorage.none(),
          builder: (_) => const MyApp(),
        ),
      );
      // The landing indicator is intentionally animated, so don't settle it.
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(tester.takeException(), isNull);
      expect(find.byType(GetMaterialApp), findsOneWidget);

      final theme = Get.find<ThemeController>();
      for (final dark in [true, false, true]) {
        theme.isDark.value = dark;
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));
        expect(
          tester.widget<GetMaterialApp>(find.byType(GetMaterialApp)).themeMode,
          dark ? ThemeMode.dark : ThemeMode.light,
        );
        expect(tester.takeException(), isNull);
      }
      Get.find<LanguageController>().locale.value = const Locale('km', 'KH');
      Get.find<FontSizeController>().scale.value = 1.2;
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}

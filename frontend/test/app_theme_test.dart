import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/controllers/theme_controller.dart';
import 'package:frontend/screen/auth/widgets/email_field.dart';
import 'package:frontend/screen/auth/widgets/password_field.dart';
import 'package:frontend/themes/app_theme.dart';
import 'package:frontend/widget/bottom_sheets.dart';
import 'package:frontend/widget/card_feature_widget.dart';
import 'package:frontend/widget/custom_app_bar.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';

class _MemorySettings implements GetStorage {
  final values = <String, dynamic>{};

  @override
  T? read<T>(String key) => values[key] as T?;

  @override
  Future<void> write(String key, dynamic value) async => values[key] = value;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

double _contrast(Color foreground, Color background) {
  final first = foreground.computeLuminance();
  final second = background.computeLuminance();
  return ((first > second ? first : second) + 0.05) /
      ((first > second ? second : first) + 0.05);
}

void main() {
  tearDown(Get.reset);

  test('light and dark palettes provide readable text, hints and controls', () {
    for (final theme in [AppTheme.light, AppTheme.dark]) {
      final colors = theme.colorScheme;
      for (final pair in [
        (colors.onSurface, colors.surface),
        (colors.onSurfaceVariant, colors.surfaceContainerHighest),
        (colors.onPrimary, colors.primary),
        (colors.onPrimaryContainer, colors.primaryContainer),
        (colors.onError, colors.error),
      ]) {
        expect(_contrast(pair.$1, pair.$2), greaterThanOrEqualTo(4.5));
      }
    }
  });

  testWidgets('theme changes update app bars, login fields and feature cards', (
    tester,
  ) async {
    final settings = _MemorySettings();
    final controller = Get.put(ThemeController(box: settings));
    final email = TextEditingController();
    final password = TextEditingController();
    addTearDown(email.dispose);
    addTearDown(password.dispose);
    await tester.pumpWidget(
      Obx(
        () => GetMaterialApp(
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: controller.mode,
          home: Scaffold(
            appBar: const CustomAppBar(title: 'Theme test', showBack: false),
            body: Column(
              children: [
                EmailField(controller: email),
                PasswordField(controller: password),
                SizedBox(
                  height: 150,
                  child: CardFeatureWidget(
                    title: 'Products',
                    icon: Icons.inventory_2,
                    onTap: () {},
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    for (final theme in [AppTheme.light, AppTheme.dark, AppTheme.light]) {
      if (controller.mode !=
          (theme.brightness == Brightness.dark
              ? ThemeMode.dark
              : ThemeMode.light)) {
        await controller.toggleTheme();
        await tester.pumpAndSettle();
      }
      final appBar = tester.widget<AppBar>(find.byType(AppBar));
      expect(appBar.backgroundColor, theme.colorScheme.surface);
      for (final field in tester.widgetList<TextField>(
        find.byType(TextField),
      )) {
        expect(field.style!.color, theme.colorScheme.onSurface);
        expect(
          field.decoration!.fillColor,
          theme.colorScheme.surfaceContainerHighest,
        );
      }
      final cardContext = tester.element(find.byType(CardFeatureWidget));
      expect(Theme.of(cardContext).brightness, theme.brightness);
      expect(tester.takeException(), isNull);
    }
    expect(settings.read<bool>('darkMode'), false);
  });

  test('theme choice is restored by a new controller', () {
    final settings = _MemorySettings()..values['darkMode'] = true;
    final restored = ThemeController(box: settings)..onInit();
    expect(restored.mode, ThemeMode.dark);
    expect(restored.isDark.value, isTrue);
  });

  for (final theme in [AppTheme.light, AppTheme.dark]) {
    testWidgets('form sheets follow ${theme.brightness.name} mode', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => AppBottomSheets.show(
                  context,
                  child: const Text('Form content'),
                ),
                child: const Text('Open form'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open form'));
      await tester.pumpAndSettle();
      final sheet = tester.widget<BottomSheet>(find.byType(BottomSheet));
      final luminance = sheet.backgroundColor!.computeLuminance();
      expect(
        luminance,
        theme.brightness == Brightness.dark ? lessThan(0.1) : greaterThan(0.8),
      );
      expect(tester.takeException(), isNull);
    });
  }
}

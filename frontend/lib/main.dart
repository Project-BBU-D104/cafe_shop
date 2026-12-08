import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:frontend/app_background.dart';
import 'package:frontend/controllers/language_controller.dart';
import 'package:frontend/controllers/font_size_controller.dart';
import 'package:frontend/controllers/theme_controller.dart';
import 'package:frontend/locator.dart';
import 'package:frontend/themes/app_theme.dart';
import 'package:get/get.dart';
import 'routes/app_pages.dart';
import 'routes/app_routes.dart';
import 'localization/app_translation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter/gestures.dart';
import 'package:get_storage/get_storage.dart';
import 'package:device_preview/device_preview.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await dotenv.load(fileName: "assets/.env");
  await _initConfig();

  await _initStorage();

  setupLocator();

  Get.put(LanguageController());

  runApp(
    DevicePreview(enabled: kDebugMode, builder: (context) => const MyApp()),
  );
}

Future<void> _initConfig() async {
  await dotenv.load(fileName: "assets/.env");
}

Future<void> _initStorage() async {
  await GetStorage.init(".appsettings");
}

class _CustomScrollBehavior extends MaterialScrollBehavior {
  @override
  Set<PointerDeviceKind> get dragDevices => {
    PointerDeviceKind.touch,
    PointerDeviceKind.mouse,
    PointerDeviceKind.trackpad,
  };
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    final languageController = Get.put(LanguageController());
    final fontSizeController = Get.put(FontSizeController(), permanent: true);
    final themeController = Get.put(ThemeController(), permanent: true);
    // DevicePreview uses Provider selectors, which must read this context while
    // MyApp itself is building, before entering the separate Obx widget build.
    final previewLocale = DevicePreview.isEnabled(context)
        ? DevicePreview.locale(context)
        : null;

    return Obx(
      () => GetMaterialApp(
        debugShowCheckedModeBanner: false,

        useInheritedMediaQuery: true,
        locale: previewLocale ?? languageController.locale.value,
        fallbackLocale: const Locale("en", "US"),

        scrollBehavior: _CustomScrollBehavior(),
        initialRoute: AppRoutes.landing,
        getPages: AppPages.pages,

        translations: AppTranslation(),

        transitionDuration: const Duration(milliseconds: 0),
        defaultTransition: Transition.noTransition,
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: themeController.mode,

        builder: (context, child) {
          return DevicePreview.appBuilder(
            context,
            Builder(
              builder: (previewContext) => Obx(
                () => MediaQuery(
                  data: MediaQuery.of(previewContext).copyWith(
                    textScaler: TextScaler.linear(
                      MediaQuery.textScalerOf(previewContext).scale(14) /
                          14 *
                          fontSizeController.scale.value,
                    ),
                  ),
                  child: Stack(
                    children: [
                      const AppBackground(child: SizedBox.expand()),
                      child ?? const SizedBox(),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

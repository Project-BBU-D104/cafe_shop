import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:frontend/constants/constant.dart';

class AppBottomSheets {
  static Future<T?> show<T>(BuildContext context, {required Widget child}) {
    // Get.back() closes routes on the root navigator, so the sheet/dialog must
    // live there too when it is opened from a page inside the nested navigator.
    // Phone-sized browser viewports (device emulation, phone browsers) keep
    // the bottom sheet, same as the native apps.
    if (kIsWeb && MediaQuery.of(context).size.width >= 600) {
      return showDialog<T>(
        context: context,
        useRootNavigator: true,
        builder: (_) => Dialog(
          backgroundColor: Theme.of(context).brightness == Brightness.dark
              ? Theme.of(context).colorScheme.surface
              : lightColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: 480,
              maxHeight: MediaQuery.of(context).size.height * 0.9,
            ),
            child: SingleChildScrollView(child: child),
          ),
        ),
      );
    }
    return showModalBottomSheet<T>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Theme.of(context).brightness == Brightness.dark
          ? Theme.of(context).colorScheme.surface
          : lightColor,
      builder: (_) {
        return child;
      },
    );
  }
}

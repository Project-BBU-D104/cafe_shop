import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:frontend/constants/constant.dart';

class AppBottomSheets {
  static Future<T?> show<T>(
    BuildContext context, {
    required Widget child,
  }) {
    // Get.back() closes routes on the root navigator, so the sheet/dialog must
    // live there too when it is opened from a page inside the nested navigator.
    if (kIsWeb) {
      return showDialog<T>(
        context: context,
        useRootNavigator: true,
        builder: (_) => Dialog(
          backgroundColor: lightColor,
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
    backgroundColor: lightColor,
    builder: (_) {
      return child;
    },
  );
  }
}
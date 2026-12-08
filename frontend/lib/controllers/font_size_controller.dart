import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';

class FontSizeController extends GetxController {
  final _box = GetStorage('.appsettings');
  final scale = 1.0.obs;

  @override
  void onInit() {
    super.onInit();
    final saved = _box.read('fontScale');
    if (saved is num && saved.isFinite) {
      scale.value = saved.toDouble().clamp(0.8, 1.4);
    }
  }

  Future<void> setScale(double value) async {
    scale.value = value.clamp(0.8, 1.4);
    await _box.write('fontScale', scale.value);
  }
}

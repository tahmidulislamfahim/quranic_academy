import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:quranic_academy/app/app.dart';
import 'package:quranic_academy/features/settings/settings_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final settingsCtrl = Get.put(SettingsController(), permanent: true);
  await settingsCtrl.init();
  runApp(const App());
}

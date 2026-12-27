import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:get/get.dart';
import '../core/l10n/app_strings.dart';
import '../features/onboarding/onboarding_page.dart';
import '../features/settings/settings_controller.dart';
import '../features/shell/main_shell_page.dart';
import '../theme/app_theme.dart';

class App extends StatelessWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context) {
    final settingsCtrl = Get.find<SettingsController>();

    return Obx(() {
      final s = settingsCtrl.settings.value;
      final lang = s.languageCode;

      return GetMaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'Quranic Academy',
        translations: AppStrings(),
        locale: Locale(lang),
        fallbackLocale: const Locale('en'),
        supportedLocales: const [Locale('bn'), Locale('en')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        theme: AppTheme.buildLightTheme(lang),
        darkTheme: AppTheme.buildDarkTheme(lang),
        themeMode: s.themeMode,
        home: s.onboardingComplete
            ? const MainShellPage()
            : const OnboardingPage(),
      );
    });
  }
}

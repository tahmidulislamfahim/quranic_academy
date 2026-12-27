import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:quranic_academy/app/app.dart';
import 'package:quranic_academy/features/onboarding/onboarding_page.dart';
import 'package:quranic_academy/features/settings/settings_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
    SharedPreferences.setMockInitialValues({});
    Get.reset();
  });

  testWidgets('First launch shows Onboarding flow with Bangla/English selection', (
    WidgetTester tester,
  ) async {
    final settingsCtrl = Get.put(SettingsController());
    await settingsCtrl.init();

    await tester.pumpWidget(const App());
    await tester.pumpAndSettle();

    expect(find.byType(OnboardingPage), findsOneWidget);
    expect(find.text('বাংলা (Bangla)'), findsOneWidget);
    expect(find.text('English'), findsOneWidget);
  });
}

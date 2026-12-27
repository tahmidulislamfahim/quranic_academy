import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../controllers/home_controller.dart';
import '../../views/homepage.dart';
import '../about/attribution_page.dart';
import '../calendar/hijri_calendar_page.dart';
import '../duas/duas_page.dart';
import '../fasting/ramadan_fasting_page.dart';
import '../hadith/hadith_browser_page.dart';
import '../hadith/hadith_controller.dart';
import '../notifications/notification_settings_page.dart';
import '../prayer/monthly_timetable_page.dart';
import '../qibla/qibla_page.dart';
import '../quran/quran_browser_page.dart';
import '../quran/quran_controller.dart';
import '../settings/settings_page.dart';
import '../tasbih/tasbih_page.dart';
import '../zakat/zakat_calculator_page.dart';

class MainShellPage extends StatefulWidget {
  const MainShellPage({super.key});

  @override
  State<MainShellPage> createState() => _MainShellPageState();
}

class _MainShellPageState extends State<MainShellPage> {
  int _index = 0;

  @override
  void initState() {
    super.initState();
    if (!Get.isRegistered<HomeController>()) {
      Get.put(HomeController(), permanent: true);
    }
    if (!Get.isRegistered<QuranController>()) {
      Get.put(QuranController(), permanent: true);
    }
    if (!Get.isRegistered<HadithController>()) {
      Get.put(HadithController(), permanent: true);
    }
    if (!Get.isRegistered<NotificationSettingsController>()) {
      Get.put(NotificationSettingsController(), permanent: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    const pages = [
      HomePage(),
      QuranBrowserPage(),
      HadithBrowserPage(),
      _WorshipHubTab(),
      SettingsPage(),
    ];

    return Scaffold(
      body: IndexedStack(index: _index, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.home_outlined),
            selectedIcon: const Icon(Icons.home),
            label: 'nav_home'.tr,
          ),
          NavigationDestination(
            icon: const Icon(Icons.menu_book_outlined),
            selectedIcon: const Icon(Icons.menu_book),
            label: 'nav_quran'.tr,
          ),
          NavigationDestination(
            icon: const Icon(Icons.auto_stories_outlined),
            selectedIcon: const Icon(Icons.auto_stories),
            label: 'nav_hadith'.tr,
          ),
          NavigationDestination(
            icon: const Icon(Icons.explore_outlined),
            selectedIcon: const Icon(Icons.explore),
            label: 'nav_tools'.tr,
          ),
          NavigationDestination(
            icon: const Icon(Icons.settings_outlined),
            selectedIcon: const Icon(Icons.settings),
            label: 'nav_settings'.tr,
          ),
        ],
      ),
    );
  }
}

class _WorshipHubTab extends StatelessWidget {
  const _WorshipHubTab();

  @override
  Widget build(BuildContext context) {
    final items = [
      (
        icon: Icons.notifications_active_outlined,
        title: 'notif_title'.tr,
        page: () => const NotificationSettingsPage(),
      ),
      (
        icon: Icons.explore,
        title: 'qibla_compass'.tr,
        page: () => const QiblaPage(),
      ),
      (
        icon: Icons.volunteer_activism_outlined,
        title: 'duas_adhkar_title'.tr,
        page: () => const DuasPage(),
      ),
      (
        icon: Icons.nights_stay_outlined,
        title: 'ramadan_fasting_title'.tr,
        page: () => const RamadanFastingPage(),
      ),
      (
        icon: Icons.event_note_outlined,
        title: 'hijri_calendar_title'.tr,
        page: () => const HijriCalendarPage(),
      ),
      (
        icon: Icons.calendar_month,
        title: 'monthly_timetable'.tr,
        page: () => const MonthlyTimetablePage(),
      ),
      (
        icon: Icons.calculate,
        title: 'zakat_calculator'.tr,
        page: () => const ZakatCalculatorPage(),
      ),
      (
        icon: Icons.touch_app,
        title: 'tasbih_counter'.tr,
        page: () => const TasbihPage(),
      ),
      (
        icon: Icons.verified_outlined,
        title: 'about_attribution'.tr,
        page: () => const AttributionPage(),
      ),
    ];

    return Scaffold(
      appBar: AppBar(title: Text('quick_actions'.tr)),
      body: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: items.length,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (context, i) {
          final item = items[i];
          return Card(
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: Theme.of(
                  context,
                ).colorScheme.primary.withValues(alpha: 0.12),
                child: Icon(
                  item.icon,
                  color: Theme.of(context).colorScheme.primary,
                ),
              ),
              title: Text(
                item.title,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Get.to(item.page),
            ),
          );
        },
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../core/utils/number_formatter.dart';
import '../../theme/app_theme.dart';
import '../settings/settings_controller.dart';
import 'hadith_category_list_page.dart';
import 'hadith_controller.dart';
import 'hadith_detail_page.dart';
import 'hadith_search_page.dart';

class HadithBrowserPage extends StatefulWidget {
  const HadithBrowserPage({super.key});

  @override
  State<HadithBrowserPage> createState() => _HadithBrowserPageState();
}

class _HadithBrowserPageState extends State<HadithBrowserPage>
    with SingleTickerProviderStateMixin {
  late final TabController _tabCtrl;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = Get.find<HadithController>();
    final settingsCtrl = Get.find<SettingsController>();

    return Obx(() {
      final lang = settingsCtrl.lang;

      return Scaffold(
        appBar: AppBar(
          title: Text('nav_hadith'.tr),
          actions: [
            IconButton(
              onPressed: () => Get.to(() => const HadithSearchPage()),
              icon: const Icon(Icons.search),
              tooltip: 'hadith_search_title'.tr,
            ),
            IconButton(
              onPressed: ctrl.loadInitialData,
              icon: const Icon(Icons.refresh),
            ),
          ],
          bottom: TabBar(
            controller: _tabCtrl,
            tabs: [
              Tab(text: 'hadith_categories'.tr),
              Tab(text: 'hadith_favourites'.tr),
            ],
          ),
        ),
        body: TabBarView(
          controller: _tabCtrl,
          children: [
            _buildCategoriesTab(context, ctrl, lang),
            _buildFavouritesTab(context, ctrl, lang),
          ],
        ),
      );
    });
  }

  Widget _buildCategoriesTab(
    BuildContext context,
    HadithController ctrl,
    String lang,
  ) {
    if (ctrl.loadingCategories.value && ctrl.allCategories.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    final roots = ctrl.rootCategories;
    final offlineReady = ctrl.offlinePackReady.value;
    final downloading = ctrl.downloadingPack.value;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
      children: [
        // Offline SQLite Pack Banner
        Container(
          margin: const EdgeInsets.only(bottom: 14),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            gradient: const LinearGradient(
              colors: [AppTheme.emeraldDeep, AppTheme.emeraldPrimary],
            ),
          ),
          child: Row(
            children: [
              Icon(
                offlineReady ? Icons.offline_pin : Icons.cloud_download,
                color: AppTheme.warmGold,
                size: 28,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'hadith_offline_pack'.tr,
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      downloading
                          ? 'hadith_downloading_pack'.tr
                          : offlineReady
                          ? 'hadith_offline_ready'.tr
                          : 'hadith_download_offline'.tr,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 13.5,
                      ),
                    ),
                  ],
                ),
              ),
              if (downloading)
                const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.2,
                    color: Colors.white,
                  ),
                )
              else if (!offlineReady)
                FilledButton.tonal(
                  onPressed: ctrl.installOfflinePack,
                  child: Text(lang == 'bn' ? 'ডাউনলোড' : 'Install'),
                ),
            ],
          ),
        ),

        ...roots.map((cat) {
          final subs = ctrl.subcategoriesOf(cat.id);
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Card(
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 6,
                ),
                leading: CircleAvatar(
                  backgroundColor: Theme.of(
                    context,
                  ).colorScheme.primary.withValues(alpha: 0.12),
                  child: Icon(
                    Icons.auto_stories_outlined,
                    size: 20,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
                title: Text(
                  cat.title,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text(
                  '${NumberFormatter.localizeDigits(cat.hadeethsCount.toString(), lang)} ${'hadith_items_count'.tr}'
                  '${subs.isNotEmpty ? ' • ${NumberFormatter.localizeDigits(subs.length.toString(), lang)} ${'hadith_subcategories'.tr}' : ''}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () =>
                    Get.to(() => HadithCategoryListPage(category: cat)),
              ),
            ),
          );
        }),

        const SizedBox(height: 8),
        Text(
          'Source: HadeethEnc.com (Free & Unmodified)',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }

  Widget _buildFavouritesTab(
    BuildContext context,
    HadithController ctrl,
    String lang,
  ) {
    final list = ctrl.favourites;
    if (list.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Text(
            'hadith_no_favourites'.tr,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: list.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, i) {
        final fav = list[i];
        return Card(
          child: ListTile(
            leading: const Icon(Icons.bookmark, color: AppTheme.warmGold),
            title: Text(
              fav.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            subtitle: Text('${fav.grade} • ${fav.attribution}'),
            trailing: IconButton(
              icon: const Icon(Icons.delete_outline),
              onPressed: () => ctrl.removeFavouriteById(fav.id),
            ),
            onTap: () => Get.to(() => HadithDetailPage(hadithId: fav.id)),
          ),
        );
      },
    );
  }
}

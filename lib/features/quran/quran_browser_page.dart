import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../core/constants/quran_metadata.dart';
import '../../core/utils/number_formatter.dart';
import '../../theme/app_theme.dart';
import '../settings/settings_controller.dart';
import 'quran_controller.dart';
import 'quran_search_page.dart';
import 'surah_reader_page.dart';
import 'widgets/translation_edition_sheet.dart';

class QuranBrowserPage extends StatefulWidget {
  const QuranBrowserPage({super.key});

  @override
  State<QuranBrowserPage> createState() => _QuranBrowserPageState();
}

class _QuranBrowserPageState extends State<QuranBrowserPage>
    with SingleTickerProviderStateMixin {
  late final TabController _tabCtrl;
  String _surahFilter = '';

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final quranCtrl = Get.find<QuranController>();
    final settingsCtrl = Get.find<SettingsController>();

    return Obx(() {
      final lang = settingsCtrl.lang;

      return Scaffold(
        appBar: AppBar(
          title: Text('nav_quran'.tr),
          actions: [
            IconButton(
              onPressed: () => Get.to(() => const QuranSearchPage()),
              icon: const Icon(Icons.search),
              tooltip: 'quran_search_verses'.tr,
            ),
            IconButton(
              onPressed: () => TranslationEditionSheet.show(context),
              icon: const Icon(Icons.translate),
              tooltip: 'quran_translation_edition'.tr,
            ),
          ],
          bottom: TabBar(
            controller: _tabCtrl,
            tabs: [
              Tab(text: 'quran_surahs'.tr),
              Tab(text: 'quran_juz'.tr),
              Tab(text: 'quran_bookmarks'.tr),
            ],
          ),
        ),
        body: quranCtrl.initError.value != null
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.error_outline,
                        size: 42,
                        color: Colors.redAccent,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Please perform a full Stop & Run (flutter run) so native SQLite plugins link cleanly.\n\n${quranCtrl.initError.value}',
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 14),
                      FilledButton.icon(
                        onPressed: quranCtrl.retryBootstrap,
                        icon: const Icon(Icons.refresh),
                        label: const Text('Retry'),
                      ),
                    ],
                  ),
                ),
              )
            : !quranCtrl.ready.value
            ? const Center(child: CircularProgressIndicator())
            : TabBarView(
                controller: _tabCtrl,
                children: [
                  _buildSurahListTab(context, quranCtrl, lang),
                  _buildJuzListTab(context, lang),
                  _buildBookmarksTab(context, quranCtrl, lang),
                ],
              ),
      );
    });
  }

  Widget _buildSurahListTab(
    BuildContext context,
    QuranController quranCtrl,
    String lang,
  ) {
    final last = quranCtrl.lastRead.value;
    final filtered = QuranMetadata.surahs.where((s) {
      if (_surahFilter.isEmpty) return true;
      final q = _surahFilter.toLowerCase();
      return s.number.toString() == q ||
          s.nameTranslit.toLowerCase().contains(q) ||
          s.nameBn.contains(q) ||
          s.nameArabic.contains(q) ||
          s.meaningEn.toLowerCase().contains(q) ||
          s.meaningBn.contains(q);
    }).toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: TextField(
            onChanged: (v) => setState(() => _surahFilter = v.trim()),
            decoration: InputDecoration(
              hintText: 'quran_search_hint'.tr,
              prefixIcon: const Icon(Icons.filter_list),
              isDense: true,
              filled: true,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none,
              ),
            ),
          ),
        ),
        if (last != null && _surahFilter.isEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: () => Get.to(
                () => SurahReaderPage(
                  surahNumber: last.surah,
                  initialAyah: last.ayah,
                ),
              ),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  gradient: const LinearGradient(
                    colors: [AppTheme.emeraldDeep, AppTheme.emeraldPrimary],
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.auto_stories, color: AppTheme.warmGold),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'quran_continue_reading'.tr,
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 12,
                            ),
                          ),
                          Text(
                            '${QuranMetadata.getSurah(last.surah).displayName(lang)} • ${'quran_ayahs_label'.tr} ${NumberFormatter.localizeDigits(last.ayah.toString(), lang)}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                              fontSize: 15.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.arrow_forward_ios, color: Colors.white, size: 16),
                  ],
                ),
              ),
            ),
          ),
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
            itemCount: filtered.length,
            separatorBuilder: (_, _) => const SizedBox(height: 8),
            itemBuilder: (context, i) {
              final s = filtered[i];
              return Card(
                child: ListTile(
                  onTap: () =>
                      Get.to(() => SurahReaderPage(surahNumber: s.number)),
                  leading: Container(
                    width: 38,
                    height: 38,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Theme.of(
                        context,
                      ).colorScheme.primary.withValues(alpha: 0.12),
                    ),
                    child: Text(
                      NumberFormatter.localizeDigits(s.number.toString(), lang),
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                    ),
                  ),
                  title: Text(
                    s.displayName(lang),
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    '${s.displayMeaning(lang)} • ${s.revelationLabel(lang)} • ${NumberFormatter.localizeDigits(s.ayahCount.toString(), lang)} ${'quran_ayahs_label'.tr}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  trailing: Text(
                    s.nameArabic,
                    style: AppTheme.arabicStyle(
                      fontSize: 21,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildJuzListTab(BuildContext context, String lang) {
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: QuranMetadata.juzList.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (context, i) {
        final juz = QuranMetadata.juzList[i];
        final startSurah = QuranMetadata.getSurah(juz.startSurah);
        return Card(
          child: ListTile(
            onTap: () => Get.to(
              () => SurahReaderPage(
                surahNumber: juz.startSurah,
                initialAyah: juz.startAyah,
              ),
            ),
            leading: CircleAvatar(
              backgroundColor: Theme.of(
                context,
              ).colorScheme.primary.withValues(alpha: 0.12),
              child: Text(
                NumberFormatter.localizeDigits(juz.juzNumber.toString(), lang),
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: Theme.of(context).colorScheme.primary,
                ),
              ),
            ),
            title: Text(
              lang == 'bn' ? juz.nameBn : juz.nameEn,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            subtitle: Text(
              '${startSurah.displayName(lang)} (${NumberFormatter.localizeDigits('${juz.startSurah}:${juz.startAyah}', lang)})',
            ),
            trailing: Text(
              juz.nameArabic,
              style: AppTheme.arabicStyle(fontSize: 20),
            ),
          ),
        );
      },
    );
  }

  Widget _buildBookmarksTab(
    BuildContext context,
    QuranController quranCtrl,
    String lang,
  ) {
    final list = quranCtrl.bookmarks;
    if (list.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Text(
            'quran_no_bookmarks'.tr,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: list.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (context, i) {
        final b = list[i];
        final meta = QuranMetadata.getSurah(b.surah);
        return Card(
          child: ListTile(
            leading: const Icon(Icons.bookmark, color: AppTheme.warmGold),
            title: Text(
              '${meta.displayName(lang)} • ${NumberFormatter.localizeDigits('${b.surah}:${b.ayah}', lang)}',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            subtitle: Text(meta.displayMeaning(lang)),
            trailing: IconButton(
              icon: const Icon(Icons.delete_outline),
              onPressed: () => quranCtrl.toggleBookmark(b.surah, b.ayah),
            ),
            onTap: () => Get.to(
              () => SurahReaderPage(surahNumber: b.surah, initialAyah: b.ayah),
            ),
          ),
        );
      },
    );
  }
}

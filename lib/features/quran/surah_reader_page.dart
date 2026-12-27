import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:share_plus/share_plus.dart';
import '../../core/constants/quran_metadata.dart';
import '../../core/utils/number_formatter.dart';
import '../../core/utils/quran_text_utils.dart';
import '../../data/models/quran_models.dart';
import '../../theme/app_theme.dart';
import '../settings/settings_controller.dart';
import 'quran_controller.dart';
import 'widgets/translation_edition_sheet.dart';

class SurahReaderPage extends StatefulWidget {
  final int surahNumber;
  final int? initialAyah;

  const SurahReaderPage({
    super.key,
    required this.surahNumber,
    this.initialAyah,
  });

  @override
  State<SurahReaderPage> createState() => _SurahReaderPageState();
}

class _SurahReaderPageState extends State<SurahReaderPage> {
  final QuranController _quranCtrl = Get.find<QuranController>();
  final SettingsController _settingsCtrl = Get.find<SettingsController>();
  final Map<int, GlobalKey> _ayahKeys = {};

  List<QuranAyah> _ayahs = const [];
  bool _loading = true;
  Worker? _editionWorker;

  @override
  void initState() {
    super.initState();
    _loadAyahs();
    _editionWorker = ever<String>(_quranCtrl.activeEditionKey, (_) {
      _loadAyahs();
    });
  }

  @override
  void dispose() {
    _editionWorker?.dispose();
    super.dispose();
  }

  Future<void> _loadAyahs() async {
    setState(() => _loading = true);
    final rows = await _quranCtrl.loadSurah(widget.surahNumber);
    if (!mounted) return;
    _ayahKeys.clear();
    for (final r in rows) {
      _ayahKeys[r.ayah] = GlobalKey();
    }
    setState(() {
      _ayahs = rows;
      _loading = false;
    });

    final targetAyah = widget.initialAyah ?? 1;
    await _quranCtrl.recordLastRead(widget.surahNumber, targetAyah);

    if (widget.initialAyah != null && widget.initialAyah! > 1) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final keyCtx = _ayahKeys[widget.initialAyah!]?.currentContext;
        if (keyCtx != null) {
          Scrollable.ensureVisible(
            keyCtx,
            duration: const Duration(milliseconds: 350),
            alignment: 0.08,
          );
        }
      });
    }
  }

  String _arabicEndMarker(int ayahNumber) {
    const arDigits = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
    final s = ayahNumber.toString();
    final buf = StringBuffer(' ﴿');
    for (int i = 0; i < s.length; i++) {
      buf.write(arDigits[s.codeUnitAt(i) - 48]);
    }
    buf.write('﴾');
    return buf.toString();
  }

  String _buildCitedShareText(QuranAyah ayah, SurahMeta meta, String lang) {
    final editionTitle = _quranCtrl.activeEdition.displayTitle(lang);
    return '${ayah.arabicUthmani}\n\n'
        '${ayah.translation}\n\n'
        '— ${meta.displayName(lang)} (${meta.nameArabic}) ${meta.number}:${ayah.ayah}\n'
        'Source: Tanzil Uthmani • $editionTitle (QuranEnc.com v${_quranCtrl.activeEdition.version})';
  }

  void _showFootnoteSheet(BuildContext context, QuranAyah ayah, String lang) {
    final clean = QuranTextUtils.cleanFootnoteText(ayah.footnotes);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) {
        return DraggableScrollableSheet(
          initialChildSize: 0.55,
          minChildSize: 0.35,
          maxChildSize: 0.9,
          expand: false,
          builder: (_, scrollCtrl) {
            return Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade400,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    '${'quran_footnotes'.tr} • ${NumberFormatter.localizeDigits('${ayah.surah}:${ayah.ayah}', lang)}',
                    style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${_quranCtrl.activeEdition.displayTitle(lang)} • QuranEnc.com',
                    style: Theme.of(ctx).textTheme.bodySmall,
                  ),
                  const Divider(height: 20),
                  Expanded(
                    child: SingleChildScrollView(
                      controller: scrollCtrl,
                      child: SelectableText(
                        clean,
                        style: Theme.of(
                          ctx,
                        ).textTheme.bodyLarge?.copyWith(height: 1.65),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _showDisplaySettingsSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) {
        return Obx(() {
          final s = _settingsCtrl.settings.value;
          final lang = s.languageCode;
          return Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'quran_font_size'.tr,
                  style: Theme.of(
                    ctx,
                  ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 10),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text('quran_show_arabic'.tr),
                  value: _quranCtrl.showArabic.value,
                  onChanged: (v) {
                    if (!v && !_quranCtrl.showTranslation.value) return;
                    _quranCtrl.showArabic.value = v;
                  },
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text('quran_show_translation'.tr),
                  value: _quranCtrl.showTranslation.value,
                  onChanged: (v) {
                    if (!v && !_quranCtrl.showArabic.value) return;
                    _quranCtrl.showTranslation.value = v;
                  },
                ),
                Text(
                  lang == 'bn'
                      ? 'আরবি ফন্টের আকার'
                      : 'Arabic Script Font Scale',
                ),
                Slider(
                  value: s.arabicFontScale,
                  min: 0.8,
                  max: 1.6,
                  divisions: 8,
                  onChanged: _settingsCtrl.setArabicFontScale,
                ),
                Text(
                  lang == 'bn'
                      ? 'অনুবাদের ফন্টের আকার'
                      : 'Translation Font Scale',
                ),
                Slider(
                  value: s.translationFontScale,
                  min: 0.85,
                  max: 1.5,
                  divisions: 13,
                  onChanged: _settingsCtrl.setTranslationFontScale,
                ),
              ],
            ),
          );
        });
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final meta = QuranMetadata.getSurah(widget.surahNumber);

    return Obx(() {
      final s = _settingsCtrl.settings.value;
      final lang = s.languageCode;

      return Scaffold(
        appBar: AppBar(
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(meta.displayName(lang)),
              Text(
                '${meta.displayMeaning(lang)} • ${meta.revelationLabel(lang)} • ${NumberFormatter.localizeDigits(meta.ayahCount.toString(), lang)} ${'quran_ayahs_label'.tr}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
          actions: [
            IconButton(
              onPressed: () => TranslationEditionSheet.show(context),
              icon: const Icon(Icons.translate),
              tooltip: 'quran_translation_edition'.tr,
            ),
            IconButton(
              onPressed: () => _showDisplaySettingsSheet(context),
              icon: const Icon(Icons.text_fields),
              tooltip: 'quran_font_size'.tr,
            ),
          ],
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : ListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
                itemCount: _ayahs.length + 2,
                itemBuilder: (context, index) {
                  if (index == 0) {
                    return _buildSurahBanner(context, meta, lang);
                  }
                  if (index == _ayahs.length + 1) {
                    return Padding(
                      padding: const EdgeInsets.only(top: 16),
                      child: Text(
                        '${'quran_source_credit'.tr} (${_quranCtrl.activeEdition.displayTitle(lang)} v${_quranCtrl.activeEdition.version})',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    );
                  }

                  final ayah = _ayahs[index - 1];
                  return _buildAyahCard(
                    context: context,
                    ayah: ayah,
                    meta: meta,
                    lang: lang,
                    arabicScale: s.arabicFontScale,
                    transScale: s.translationFontScale,
                  );
                },
              ),
      );
    });
  }

  Widget _buildSurahBanner(
    BuildContext context,
    SurahMeta meta,
    String lang,
  ) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: const LinearGradient(
          colors: [AppTheme.emeraldDeep, AppTheme.emeraldPrimary],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Column(
        children: [
          Text(
            meta.nameArabic,
            style: AppTheme.arabicStyle(
              fontSize: 30,
              color: AppTheme.warmGold,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${meta.displayName(lang)} — ${meta.displayMeaning(lang)}',
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w700,
              fontSize: 15,
            ),
          ),
          if (meta.showPreSurahBasmalah) ...[
            const Divider(color: Colors.white24, height: 24),
            Text(
              QuranMetadata.basmalahUthmani,
              textAlign: TextAlign.center,
              textDirection: TextDirection.rtl,
              style: AppTheme.arabicStyle(fontSize: 25, color: Colors.white),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildAyahCard({
    required BuildContext context,
    required QuranAyah ayah,
    required SurahMeta meta,
    required String lang,
    required double arabicScale,
    required double transScale,
  }) {
    return Container(
      key: _ayahKeys[ayah.ayah],
      margin: const EdgeInsets.only(bottom: 12),
      child: Card(
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () => _quranCtrl.recordLastRead(ayah.surah, ayah.ayah),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Obx(() {
              final bookmarked = _quranCtrl.isBookmarked(ayah.surah, ayah.ayah);
              final showAr = _quranCtrl.showArabic.value;
              final showTr = _quranCtrl.showTranslation.value;

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Top Ayah toolbar
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Theme.of(
                            context,
                          ).colorScheme.primary.withValues(alpha: 0.10),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          NumberFormatter.localizeDigits(
                            '${ayah.surah}:${ayah.ayah}',
                            lang,
                          ),
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 12.5,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                        ),
                      ),
                      const Spacer(),
                      if (ayah.hasFootnotes)
                        TextButton.icon(
                          onPressed: () =>
                              _showFootnoteSheet(context, ayah, lang),
                          icon: const Icon(Icons.notes_rounded, size: 16),
                          label: Text(
                            lang == 'bn' ? 'টীকা' : 'Notes',
                            style: const TextStyle(fontSize: 12.5),
                          ),
                        ),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        icon: Icon(
                          bookmarked ? Icons.bookmark : Icons.bookmark_border,
                          size: 20,
                          color: bookmarked ? AppTheme.warmGold : null,
                        ),
                        onPressed: () async {
                          final added = await _quranCtrl.toggleBookmark(
                            ayah.surah,
                            ayah.ayah,
                          );
                          Get.snackbar(
                            meta.displayName(lang),
                            added
                                ? 'quran_bookmark_added'.tr
                                : 'quran_bookmark_removed'.tr,
                            snackPosition: SnackPosition.BOTTOM,
                            duration: const Duration(seconds: 1),
                          );
                        },
                      ),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        icon: const Icon(Icons.copy_outlined, size: 18),
                        onPressed: () async {
                          await Clipboard.setData(
                            ClipboardData(
                              text: _buildCitedShareText(ayah, meta, lang),
                            ),
                          );
                          Get.snackbar(
                            meta.displayName(lang),
                            'quran_copied'.tr,
                            snackPosition: SnackPosition.BOTTOM,
                            duration: const Duration(seconds: 1),
                          );
                        },
                      ),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        icon: const Icon(Icons.share_outlined, size: 18),
                        onPressed: () {
                          SharePlus.instance.share(
                            ShareParams(
                              text: _buildCitedShareText(ayah, meta, lang),
                            ),
                          );
                        },
                      ),
                    ],
                  ),

                  if (showAr) ...[
                    const SizedBox(height: 12),
                    SelectableText(
                      '${ayah.arabicUthmani}${_arabicEndMarker(ayah.ayah)}',
                      textAlign: TextAlign.right,
                      textDirection: TextDirection.rtl,
                      style: AppTheme.arabicStyle(
                        fontSize: 26,
                        scale: arabicScale,
                      ),
                    ),
                  ],

                  if (showAr && showTr) const SizedBox(height: 12),

                  if (showTr)
                    SelectableText(
                      ayah.translation,
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        fontSize: 15.5 * transScale,
                        height: 1.65,
                      ),
                    ),
                ],
              );
            }),
          ),
        ),
      ),
    );
  }
}

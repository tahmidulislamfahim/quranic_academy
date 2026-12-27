import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/utils/number_formatter.dart';
import '../../data/models/hadith_models.dart';
import '../../theme/app_theme.dart';
import '../settings/settings_controller.dart';
import 'hadith_controller.dart';

/// Enforces the plan's strict 8-section scholarly display order (§4.3):
/// 1. Authenticity Grade badge (exact returned grade, never altered)
/// 2. Arabic text (`hadeeth_ar`)
/// 3. Bangla / English translation
/// 4. Source / Attribution (`attribution`)
/// 5. Scholarly Explanation (`explanation`)
/// 6. Benefits / Lessons (`hints`)
/// 7. Arabic Word Meanings (`words_meanings`)
/// 8. Explicit HadeethEnc.com link & attribution
class HadithDetailPage extends StatefulWidget {
  final int hadithId;
  final String? initialTitle;

  const HadithDetailPage({
    super.key,
    required this.hadithId,
    this.initialTitle,
  });

  @override
  State<HadithDetailPage> createState() => _HadithDetailPageState();
}

class _HadithDetailPageState extends State<HadithDetailPage> {
  final HadithController _ctrl = Get.find<HadithController>();
  final SettingsController _settingsCtrl = Get.find<SettingsController>();

  HadithDetail? _detail;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final res = await _ctrl.repo.getHadithDetail(
      id: widget.hadithId,
      langCode: _settingsCtrl.lang,
    );
    if (!mounted) return;
    setState(() {
      _detail = res;
      _loading = false;
    });
  }

  Color _gradeColor(HadithAuthenticityTone tone) {
    switch (tone) {
      case HadithAuthenticityTone.sahih:
        return AppTheme.emeraldPrimary;
      case HadithAuthenticityTone.hasan:
        return const Color(0xFF1D6FA5);
      case HadithAuthenticityTone.daifOrOther:
        return const Color(0xFFB45309);
    }
  }

  String _buildCitedShareText(HadithDetail d) {
    final buf = StringBuffer();
    if (d.hadeethAr.isNotEmpty) {
      buf.writeln(d.hadeethAr);
      buf.writeln();
    }
    buf.writeln(d.hadeethTranslation);
    buf.writeln();
    buf.writeln(
      '— ${'hadith_source_label'.tr}: ${d.attribution} | ${'hadith_grade_label'.tr}: ${d.grade}',
    );
    buf.write(
      'Source: HadeethEnc.com (https://hadeethenc.com/${d.languageCode}/browse/hadith/${d.id})',
    );
    return buf.toString();
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final s = _settingsCtrl.settings.value;
      final lang = s.languageCode;
      final d = _detail;

      return Scaffold(
        appBar: AppBar(
          title: Text(
            '${'nav_hadith'.tr} #${NumberFormatter.localizeDigits(widget.hadithId.toString(), lang)}',
          ),
          actions: [
            if (d != null) ...[
              IconButton(
                icon: Icon(
                  _ctrl.isFavourite(d.id)
                      ? Icons.bookmark
                      : Icons.bookmark_border,
                  color: _ctrl.isFavourite(d.id) ? AppTheme.warmGold : null,
                ),
                onPressed: () => _ctrl.toggleFavourite(d),
              ),
              IconButton(
                icon: const Icon(Icons.copy_outlined),
                onPressed: () async {
                  await Clipboard.setData(
                    ClipboardData(text: _buildCitedShareText(d)),
                  );
                  Get.snackbar(
                    'nav_hadith'.tr,
                    'hadith_copied'.tr,
                    snackPosition: SnackPosition.BOTTOM,
                    duration: const Duration(seconds: 1),
                  );
                },
              ),
              IconButton(
                icon: const Icon(Icons.share_outlined),
                onPressed: () {
                  SharePlus.instance.share(
                    ShareParams(text: _buildCitedShareText(d)),
                  );
                },
              ),
            ],
          ],
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : d == null
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.wifi_off, size: 42),
                      const SizedBox(height: 12),
                      Text(
                        lang == 'bn'
                            ? 'হাদীসটি লোড করা যায়নি। ইন্টারনেট সংযোগ পরীক্ষা করুন অথবা অফলাইন হাদীস প্যাক ডাউনলোড করুন।'
                            : 'Could not load this hadith offline. Connect to the internet or install the Offline Hadith Pack.',
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 14),
                      FilledButton(
                        onPressed: _load,
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                ),
              )
            : ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
                children: [
                  // 1. Authenticity Grade Badge + 2. Arabic + 3. Translation + 4. Attribution
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // (1) Grade Badge
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              if (d.grade.isNotEmpty)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: _gradeColor(
                                      d.gradeTone,
                                    ).withValues(alpha: 0.14),
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(
                                      color: _gradeColor(d.gradeTone),
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.verified,
                                        size: 15,
                                        color: _gradeColor(d.gradeTone),
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        '${'hadith_grade_label'.tr}: ${d.grade}',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w800,
                                          fontSize: 12.5,
                                          color: _gradeColor(d.gradeTone),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                            ],
                          ),

                          // (2) Arabic Hadith Text
                          if (d.hadeethAr.isNotEmpty) ...[
                            const SizedBox(height: 16),
                            SelectableText(
                              d.hadeethAr,
                              textAlign: TextAlign.right,
                              textDirection: TextDirection.rtl,
                              style: AppTheme.arabicStyle(
                                fontSize: 24,
                                scale: s.arabicFontScale,
                              ),
                            ),
                          ],

                          // (3) Verbatim Translation
                          const Divider(height: 26),
                          SelectableText(
                            d.hadeethTranslation,
                            style: Theme.of(context).textTheme.bodyLarge
                                ?.copyWith(
                                  fontSize: 15.5 * s.translationFontScale,
                                  height: 1.68,
                                  fontWeight: FontWeight.w500,
                                ),
                          ),

                          // (4) Source / Attribution
                          if (d.attribution.isNotEmpty) ...[
                            const SizedBox(height: 14),
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Theme.of(
                                  context,
                                ).colorScheme.primary.withValues(alpha: 0.07),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Icon(
                                    Icons.menu_book_outlined,
                                    size: 18,
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.primary,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      '${'hadith_source_label'.tr}: ${d.attribution}',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 13.5,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),

                  // 5. Scholarly Explanation
                  if (d.explanation.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'hadith_explanation'.tr,
                              style: Theme.of(context).textTheme.titleMedium
                                  ?.copyWith(fontWeight: FontWeight.w800),
                            ),
                            const SizedBox(height: 10),
                            SelectableText(
                              d.explanation,
                              style: Theme.of(context).textTheme.bodyLarge
                                  ?.copyWith(
                                    fontSize: 15 * s.translationFontScale,
                                    height: 1.65,
                                  ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],

                  // 6. Key Benefits / Hints
                  if (d.hints.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'hadith_benefits'.tr,
                              style: Theme.of(context).textTheme.titleMedium
                                  ?.copyWith(fontWeight: FontWeight.w800),
                            ),
                            const SizedBox(height: 10),
                            ...List.generate(d.hints.length, (i) {
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Container(
                                      margin: const EdgeInsets.only(top: 3),
                                      width: 22,
                                      height: 22,
                                      alignment: Alignment.center,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: AppTheme.warmGold.withValues(
                                          alpha: 0.22,
                                        ),
                                      ),
                                      child: Text(
                                        NumberFormatter.localizeDigits(
                                          '${i + 1}',
                                          lang,
                                        ),
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w800,
                                          fontSize: 11.5,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: SelectableText(
                                        d.hints[i],
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodyMedium
                                            ?.copyWith(
                                              fontSize:
                                                  14.5 * s.translationFontScale,
                                              height: 1.6,
                                            ),
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            }),
                          ],
                        ),
                      ),
                    ),
                  ],

                  // 7. Arabic Word Meanings
                  if (d.wordMeanings.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'hadith_word_meanings'.tr,
                              style: Theme.of(context).textTheme.titleMedium
                                  ?.copyWith(fontWeight: FontWeight.w800),
                            ),
                            const SizedBox(height: 10),
                            ...d.wordMeanings.map(
                              (wm) => Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: Text('${wm.word} : ${wm.meaning}'),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],

                  // 8. Required HadeethEnc.com Source Attribution & Direct Link
                  const SizedBox(height: 16),
                  Center(
                    child: TextButton.icon(
                      onPressed: () => launchUrl(
                        Uri.parse(
                          'https://hadeethenc.com/${d.languageCode}/browse/hadith/${d.id}',
                        ),
                        mode: LaunchMode.externalApplication,
                      ),
                      icon: const Icon(Icons.open_in_new, size: 16),
                      label: const Text(
                        'Source: HadeethEnc.com (Unmodified)',
                      ),
                    ),
                  ),
                ],
              ),
      );
    });
  }
}

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../core/constants/quran_metadata.dart';
import '../../core/utils/number_formatter.dart';
import '../../data/models/quran_models.dart';
import '../../theme/app_theme.dart';
import '../settings/settings_controller.dart';
import 'quran_controller.dart';
import 'surah_reader_page.dart';

class QuranSearchPage extends StatefulWidget {
  const QuranSearchPage({super.key});

  @override
  State<QuranSearchPage> createState() => _QuranSearchPageState();
}

class _QuranSearchPageState extends State<QuranSearchPage> {
  final _ctrl = TextEditingController();
  final _quranCtrl = Get.find<QuranController>();
  List<QuranAyah> _results = const [];
  bool _searching = false;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _runSearch(String q) async {
    if (q.trim().length < 2) {
      setState(() => _results = const []);
      return;
    }
    setState(() => _searching = true);
    final rows = await _quranCtrl.search(q);
    if (!mounted) return;
    setState(() {
      _results = rows;
      _searching = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final lang = Get.find<SettingsController>().lang;

    return Scaffold(
      appBar: AppBar(title: Text('quran_search_verses'.tr)),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: TextField(
              controller: _ctrl,
              autofocus: true,
              onChanged: _runSearch,
              decoration: InputDecoration(
                hintText: 'quran_search_hint'.tr,
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _ctrl.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _ctrl.clear();
                          _runSearch('');
                        },
                      )
                    : null,
                filled: true,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          if (_searching) const LinearProgressIndicator(),
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: _results.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, i) {
                final ayah = _results[i];
                final meta = QuranMetadata.getSurah(ayah.surah);
                return Card(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(18),
                    onTap: () => Get.to(
                      () => SurahReaderPage(
                        surahNumber: ayah.surah,
                        initialAyah: ayah.ayah,
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            '${meta.displayName(lang)} • ${NumberFormatter.localizeDigits('${ayah.surah}:${ayah.ayah}', lang)}',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              color: Theme.of(context).colorScheme.primary,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            ayah.arabicUthmani,
                            textAlign: TextAlign.right,
                            textDirection: TextDirection.rtl,
                            style: AppTheme.arabicStyle(fontSize: 22),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            ayah.translation,
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

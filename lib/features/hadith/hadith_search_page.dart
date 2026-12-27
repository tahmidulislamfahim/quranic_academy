import 'dart:async';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../core/utils/number_formatter.dart';
import '../../data/models/hadith_models.dart';
import '../settings/settings_controller.dart';
import 'hadith_controller.dart';
import 'hadith_detail_page.dart';

class HadithSearchPage extends StatefulWidget {
  const HadithSearchPage({super.key});

  @override
  State<HadithSearchPage> createState() => _HadithSearchPageState();
}

class _HadithSearchPageState extends State<HadithSearchPage> {
  final _textCtrl = TextEditingController();
  final _ctrl = Get.find<HadithController>();
  final _settingsCtrl = Get.find<SettingsController>();

  Timer? _debounce;
  List<HadithSummary> _results = const [];
  bool _searching = false;

  @override
  void dispose() {
    _debounce?.cancel();
    _textCtrl.dispose();
    super.dispose();
  }

  void _onChanged(String q) {
    _debounce?.cancel();
    if (q.trim().length < 2) {
      setState(() {
        _results = const [];
        _searching = false;
      });
      return;
    }
    setState(() => _searching = true);
    _debounce = Timer(const Duration(milliseconds: 350), () async {
      final rows = await _ctrl.repo.searchHadiths(
        query: q,
        langCode: _settingsCtrl.lang,
      );
      if (!mounted) return;
      setState(() {
        _results = rows;
        _searching = false;
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final lang = _settingsCtrl.lang;

    return Scaffold(
      appBar: AppBar(title: Text('hadith_search_title'.tr)),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: TextField(
              controller: _textCtrl,
              autofocus: true,
              onChanged: _onChanged,
              decoration: InputDecoration(
                hintText: 'hadith_search_hint'.tr,
                prefixIcon: const Icon(Icons.search),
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
                final item = _results[i];
                return Card(
                  child: ListTile(
                    leading: Text(
                      '#${NumberFormatter.localizeDigits(item.id.toString(), lang)}',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                    ),
                    title: Text(
                      item.title,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () =>
                        Get.to(() => HadithDetailPage(hadithId: item.id)),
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

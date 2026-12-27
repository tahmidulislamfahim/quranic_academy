import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../core/utils/number_formatter.dart';
import '../../data/models/hadith_models.dart';
import '../settings/settings_controller.dart';
import 'hadith_controller.dart';
import 'hadith_detail_page.dart';

class HadithCategoryListPage extends StatefulWidget {
  final HadithCategory category;

  const HadithCategoryListPage({super.key, required this.category});

  @override
  State<HadithCategoryListPage> createState() => _HadithCategoryListPageState();
}

class _HadithCategoryListPageState extends State<HadithCategoryListPage> {
  final HadithController _ctrl = Get.find<HadithController>();
  final SettingsController _settingsCtrl = Get.find<SettingsController>();

  final List<HadithSummary> _items = [];
  int _currentPage = 1;
  int _lastPage = 1;
  bool _loading = true;
  bool _loadingMore = false;

  @override
  void initState() {
    super.initState();
    _fetchPage(1);
  }

  Future<void> _fetchPage(int page) async {
    if (page == 1) {
      setState(() => _loading = true);
    } else {
      setState(() => _loadingMore = true);
    }

    final res = await _ctrl.repo.getHadithsByCategory(
      langCode: _settingsCtrl.lang,
      categoryId: widget.category.id,
      page: page,
    );
    if (!mounted) return;
    setState(() {
      if (page == 1) _items.clear();
      _items.addAll(res.items);
      _currentPage = res.currentPage;
      _lastPage = res.lastPage;
      _loading = false;
      _loadingMore = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final lang = _settingsCtrl.lang;
    final subcats = _ctrl.subcategoriesOf(widget.category.id);

    return Scaffold(
      appBar: AppBar(title: Text(widget.category.title)),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (subcats.isNotEmpty) ...[
                  Text(
                    'hadith_subcategories'.tr,
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: subcats.map((sub) {
                      return ActionChip(
                        label: Text(
                          '${sub.title} (${NumberFormatter.localizeDigits(sub.hadeethsCount.toString(), lang)})',
                        ),
                        onPressed: () => Get.to(
                          () => HadithCategoryListPage(category: sub),
                          preventDuplicates: false,
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 16),
                ],
                ..._items.map((item) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Card(
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        leading: CircleAvatar(
                          backgroundColor: Theme.of(
                            context,
                          ).colorScheme.primary.withValues(alpha: 0.12),
                          child: Text(
                            '#${NumberFormatter.localizeDigits(item.id.toString(), lang)}',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: Theme.of(context).colorScheme.primary,
                            ),
                          ),
                        ),
                        title: Text(
                          item.title,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            height: 1.45,
                          ),
                        ),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => Get.to(
                          () => HadithDetailPage(
                            hadithId: item.id,
                            initialTitle: item.title,
                          ),
                        ),
                      ),
                    ),
                  );
                }),
                if (_currentPage < _lastPage)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Center(
                      child: _loadingMore
                          ? const CircularProgressIndicator()
                          : OutlinedButton.icon(
                              onPressed: () => _fetchPage(_currentPage + 1),
                              icon: const Icon(Icons.expand_more),
                              label: Text(
                                lang == 'bn' ? 'আরও লোড করুন' : 'Load More',
                              ),
                            ),
                    ),
                  ),
              ],
            ),
    );
  }
}

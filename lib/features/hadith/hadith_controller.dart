import 'package:get/get.dart';
import '../../data/models/app_settings.dart';
import '../../data/models/hadith_models.dart';
import '../../data/repositories/hadith_repository.dart';
import '../settings/settings_controller.dart';

class HadithController extends GetxController {
  final HadithRepository repo;
  HadithController({HadithRepository? repository})
    : repo = repository ?? HadithRepository();

  final SettingsController _settingsCtrl = Get.find<SettingsController>();

  final RxBool loadingCategories = false.obs;
  final RxBool offlinePackReady = false.obs;
  final RxBool downloadingPack = false.obs;

  final RxList<HadithCategory> allCategories = <HadithCategory>[].obs;
  final RxList<HadithFavourite> favourites = <HadithFavourite>[].obs;
  final Rxn<HadithDetail> hadithOfTheDay = Rxn<HadithDetail>();

  Worker? _langWorker;
  String _lastLang = '';

  String get activeLang => _settingsCtrl.lang;

  List<HadithCategory> get rootCategories =>
      allCategories.where((c) => c.isRoot).toList();

  List<HadithCategory> subcategoriesOf(int parentId) =>
      allCategories.where((c) => c.parentId == parentId).toList();

  @override
  void onInit() {
    super.onInit();
    _lastLang = activeLang;
    loadInitialData();

    _langWorker = ever<AppSettings>(_settingsCtrl.settings, (s) {
      if (s.languageCode != _lastLang) {
        _lastLang = s.languageCode;
        loadInitialData();
      }
    });
  }

  @override
  void onClose() {
    _langWorker?.dispose();
    super.onClose();
  }

  Future<void> loadInitialData() async {
    loadingCategories.value = true;
    try {
      final lang = activeLang;
      offlinePackReady.value = await repo.hasOfflinePack(lang);
      favourites.assignAll(await repo.loadFavourites());
      final cats = await repo.getAllCategories(lang);
      allCategories.assignAll(cats);
      hadithOfTheDay.value = await repo.getHadithOfTheDay(
        date: DateTime.now(),
        langCode: lang,
      );
    } finally {
      loadingCategories.value = false;
    }
  }

  Future<bool> installOfflinePack() async {
    downloadingPack.value = true;
    try {
      final lang = activeLang;
      final ok = await repo.downloadOfflinePack(lang);
      if (ok) {
        offlinePackReady.value = true;
        allCategories.assignAll(await repo.getAllCategories(lang));
        hadithOfTheDay.value = await repo.getHadithOfTheDay(
          date: DateTime.now(),
          langCode: lang,
        );
      }
      return ok;
    } finally {
      downloadingPack.value = false;
    }
  }

  bool isFavourite(int id) => favourites.any((f) => f.id == id);

  Future<bool> toggleFavourite(HadithDetail detail) async {
    final idx = favourites.indexWhere((f) => f.id == detail.id);
    bool added;
    if (idx >= 0) {
      favourites.removeAt(idx);
      added = false;
    } else {
      favourites.insert(
        0,
        HadithFavourite(
          id: detail.id,
          title: detail.title,
          grade: detail.grade,
          attribution: detail.attribution,
          languageCode: detail.languageCode,
          savedAt: DateTime.now(),
        ),
      );
      added = true;
    }
    await repo.saveFavourites(favourites.toList());
    return added;
  }

  Future<void> removeFavouriteById(int id) async {
    favourites.removeWhere((f) => f.id == id);
    await repo.saveFavourites(favourites.toList());
  }
}

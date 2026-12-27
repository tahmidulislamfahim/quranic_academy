import 'package:get/get.dart';
import '../../core/constants/quran_metadata.dart';
import '../../core/utils/app_logger.dart';
import '../../data/models/quran_models.dart';
import '../../data/repositories/quran_repository.dart';

class QuranController extends GetxController {
  final QuranRepository repo;
  QuranController({QuranRepository? repository})
    : repo = repository ?? QuranRepository();

  final RxBool ready = false.obs;
  final RxnString initError = RxnString();
  final RxString activeEditionKey = 'bengali_rwwad'.obs;
  final RxSet<String> downloadedEditions = <String>{'bengali_rwwad'}.obs;
  final RxnString downloadingEditionKey = RxnString();

  final RxList<QuranBookmark> bookmarks = <QuranBookmark>[].obs;
  final Rxn<LastReadPosition> lastRead = Rxn<LastReadPosition>();
  final Rxn<QuranAyah> ayahOfTheDay = Rxn<QuranAyah>();

  final RxBool showArabic = true.obs;
  final RxBool showTranslation = true.obs;

  QuranTranslationEdition get activeEdition =>
      QuranMetadata.supportedEditions.firstWhere(
        (e) => e.key == activeEditionKey.value,
        orElse: () => QuranMetadata.supportedEditions.first,
      );

  @override
  void onInit() {
    super.onInit();
    retryBootstrap();
  }

  Future<void> retryBootstrap() async {
    initError.value = null;
    try {
      await repo.init();
      activeEditionKey.value = await repo.loadActiveEditionKey();

      for (final ed in QuranMetadata.supportedEditions) {
        if (await repo.isEditionDownloaded(ed.key)) {
          downloadedEditions.add(ed.key);
        }
      }
      if (!downloadedEditions.contains(activeEditionKey.value)) {
        activeEditionKey.value = 'bengali_rwwad';
      }

      bookmarks.assignAll(await repo.loadBookmarks());
      lastRead.value = await repo.loadLastRead();
      ayahOfTheDay.value = await repo.getAyahOfTheDay(
        DateTime.now(),
        editionKey: activeEditionKey.value,
      );
      ready.value = true;
    } catch (e, st) {
      AppLogger.error('QuranController bootstrap failed', error: e, stackTrace: st);
      initError.value = e.toString();
    }
  }

  Future<List<QuranAyah>> loadSurah(int surahNumber) {
    return repo.getSurahAyahs(
      surahNumber,
      editionKey: activeEditionKey.value,
    );
  }

  Future<List<QuranAyah>> search(String query) {
    return repo.searchQuran(query, editionKey: activeEditionKey.value);
  }

  Future<bool> selectOrDownloadEdition(QuranTranslationEdition edition) async {
    if (downloadedEditions.contains(edition.key)) {
      activeEditionKey.value = edition.key;
      await repo.saveActiveEditionKey(edition.key);
      ayahOfTheDay.value = await repo.getAyahOfTheDay(
        DateTime.now(),
        editionKey: edition.key,
      );
      return true;
    }

    downloadingEditionKey.value = edition.key;
    try {
      final ok = await repo.downloadEdition(edition);
      if (ok) {
        downloadedEditions.add(edition.key);
        activeEditionKey.value = edition.key;
        await repo.saveActiveEditionKey(edition.key);
        ayahOfTheDay.value = await repo.getAyahOfTheDay(
          DateTime.now(),
          editionKey: edition.key,
        );
      }
      return ok;
    } finally {
      downloadingEditionKey.value = null;
    }
  }

  bool isBookmarked(int surah, int ayah) =>
      bookmarks.any((b) => b.surah == surah && b.ayah == ayah);

  Future<bool> toggleBookmark(int surah, int ayah) async {
    final idx = bookmarks.indexWhere((b) => b.surah == surah && b.ayah == ayah);
    bool added;
    if (idx >= 0) {
      bookmarks.removeAt(idx);
      added = false;
    } else {
      bookmarks.insert(
        0,
        QuranBookmark(surah: surah, ayah: ayah, savedAt: DateTime.now()),
      );
      added = true;
    }
    await repo.saveBookmarks(bookmarks.toList());
    return added;
  }

  Future<void> recordLastRead(int surah, int ayah) async {
    final pos = LastReadPosition(
      surah: surah,
      ayah: ayah,
      updatedAt: DateTime.now(),
    );
    lastRead.value = pos;
    await repo.saveLastRead(pos);
  }
}

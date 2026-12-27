import 'dart:io';
import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quranic_academy/core/constants/quran_metadata.dart';
import 'package:quranic_academy/data/repositories/quran_repository.dart';

void main() {
  group('Quran Offline Corpus — 6,236-Ayah Integrity & SHA-256 Verification', () {
    test('Bundled Tanzil Uthmani & Rowwad Bengali SQLite match verified SHA-256 checksums', () async {
      final tanzilBytes = await File('assets/quran/tanzil_uthmani.txt').readAsBytes();
      final rwwadBytes = await File('assets/quran/bengali_rwwad.sqlite').readAsBytes();

      final tanzilHash = sha256.convert(tanzilBytes).toString().toLowerCase();
      final rwwadHash = sha256.convert(rwwadBytes).toString().toLowerCase();

      expect(tanzilHash, equals(QuranMetadata.bundledTanzilUthmaniSha256));
      expect(rwwadHash, equals(QuranMetadata.bundledBengaliSha256));
    });

    test(
      'All 114 Surahs sum to 6,236 ayahs with zero empty Arabic or Bangla translations',
      () async {
        final totalMetaAyahs = QuranMetadata.surahs.fold<int>(
          0,
          (sum, s) => sum + s.ayahCount,
        );
        expect(QuranMetadata.surahs.length, 114);
        expect(totalMetaAyahs, 6236);
        expect(QuranMetadata.juzList.length, 30);

        final repo = QuranRepository();
        await repo.init(overrideAssetDirForTests: 'assets/quran');
        expect(repo.totalLoadedArabicAyahs, 6236);

        int verifiedCount = 0;
        for (int s = 1; s <= 114; s++) {
          final meta = QuranMetadata.getSurah(s);
          final ayahs = await repo.getSurahAyahs(s);
          expect(
            ayahs.length,
            meta.ayahCount,
            reason: 'Surah $s (${meta.nameTranslit}) ayah count mismatch',
          );

          for (int i = 0; i < ayahs.length; i++) {
            final a = ayahs[i];
            expect(a.ayah, i + 1);
            expect(
              a.arabicUthmani.trim().isNotEmpty,
              isTrue,
              reason: 'Empty Uthmani Arabic at $s:${a.ayah}',
            );
            expect(
              a.translation.trim().isNotEmpty,
              isTrue,
              reason: 'Empty Bangla translation at $s:${a.ayah}',
            );
            verifiedCount++;
          }
        }
        expect(verifiedCount, 6236);

        // Verify Surah Al-Fatihah 1:1 retains Basmalah while Surah Al-Ikhlas 112:1 starts with قُلْ هُوَ
        final fatihah = await repo.getSurahAyahs(1);
        expect(fatihah.first.arabicUthmani, QuranMetadata.basmalahUthmani);

        final ikhlas = await repo.getSurahAyahs(112);
        expect(ikhlas.first.arabicUthmani.startsWith('قُلْ'), isTrue);

        // Verify diacritic-insensitive Arabic & Bangla keyword search
        final arHits = await repo.searchQuran('الحمد لله رب العالمين');
        expect(arHits.any((x) => x.surah == 1 && x.ayah == 2), isTrue);

        final bnHits = await repo.searchQuran('সৃষ্টিকুলের রব');
        expect(bnHits.any((x) => x.surah == 1 && x.ayah == 2), isTrue);

        await repo.closeAll();
      },
    );
  });
}

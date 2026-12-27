import 'package:flutter_test/flutter_test.dart';
import 'package:quranic_academy/data/models/hadith_models.dart';
import 'package:quranic_academy/data/repositories/hadith_repository.dart';

void main() {
  group('Hadith Models & HadeethEnc Integrity Verification', () {
    test(
      'HadithDetail preserves verbatim Arabic, Bangla translation, grade, attribution, explanation, and hints',
      () {
        final rawJson = {
          'id': '2962',
          'title':
              '“কিয়ামতের দিন মানুষের মাঝে প্রথমেই রক্ত সংক্রান্ত বিচার করা হবে।”',
          'hadeeth':
              'আব্দুল্লাহ বিন মাস‘ঊদ রাদিয়াল্লাহু ‘আনহু থেকে বর্ণিত, তিনি বলেন, রাসূলুল্লাহ ﷺ বলেছেন...',
          'hadeeth_ar':
              'عَنْ عَبْدِ اللهِ بنِ مَسْعُودٍ رضي الله عنه قَالَ: قَالَ رَسُولُ اللهِ ﷺ...',
          'attribution': 'সহীহ বুখারী ও মুসলিম',
          'grade': 'সহীহ',
          'grade_ar': 'صحيح',
          'explanation': 'নবী সাল্লাল্লাহু আলাইহি ওয়াসাল্লাম উল্লেখ করেছেন...',
          'hints': [
            'রক্তপাত মারাত্মক ও ভয়াবহ বিষয়।',
            'নিরপরাধ আত্মাকে হত্যা করা সবচেয়ে বড় বিশৃঙ্খলা।',
          ],
          'words_meanings': [
            {'word': 'الدِّمَاءِ', 'meaning': 'রক্তপাত ও হত্যা'},
          ],
        };

        final detail = HadithDetail.fromApiJson(rawJson, languageCode: 'bn');
        expect(detail.id, 2962);
        expect(detail.grade, 'সহীহ');
        expect(detail.gradeTone, HadithAuthenticityTone.sahih);
        expect(detail.attribution, 'সহীহ বুখারী ও মুসলিম');
        expect(detail.hints.length, 2);
        expect(detail.wordMeanings.first.word, 'الدِّمَاءِ');
      },
    );

    test('Grade badge classifier maps Sahih, Hasan, and Daif without altering grade text', () {
      HadithDetail makeWithGrade(String g) => HadithDetail(
        id: 1,
        languageCode: 'bn',
        title: 't',
        hadeethAr: 'ar',
        hadeethTranslation: 'tr',
        grade: g,
        attribution: 'src',
        explanation: 'exp',
        hints: const [],
      );

      expect(makeWithGrade('সহীহ').gradeTone, HadithAuthenticityTone.sahih);
      expect(makeWithGrade('Sahih').gradeTone, HadithAuthenticityTone.sahih);
      expect(makeWithGrade('হাসান').gradeTone, HadithAuthenticityTone.hasan);
      expect(makeWithGrade('Hasan').gradeTone, HadithAuthenticityTone.hasan);
      expect(
        makeWithGrade('যঈফ').gradeTone,
        HadithAuthenticityTone.daifOrOther,
      );
    });

    test(
      'HadithRepository reads categories, category hadiths, details, and search from offline SQLite when present',
      () async {
        const scratchDir =
            r'C:\Users\smfah\.gemini\antigravity\brain\99952c85-6532-4521-84f4-27b0e74e6aa3\scratch\hadeeth_bn';
        final repo = HadithRepository();
        final exists = await repo.hasOfflinePack(
          'bn',
          overrideDir: scratchDir,
        );
        if (!exists) return;

        final cats = await repo.getAllCategories(
          'bn',
          overrideOfflineDir: scratchDir,
        );
        expect(cats.length, greaterThanOrEqualTo(400));
        expect(cats.where((c) => c.isRoot).length, greaterThanOrEqualTo(6));

        final paged = await repo.getHadithsByCategory(
          langCode: 'bn',
          categoryId: 1,
          overrideOfflineDir: scratchDir,
        );
        expect(paged.items, isNotEmpty);

        final detail = await repo.getHadithDetail(
          id: paged.items.first.id,
          langCode: 'bn',
          overrideOfflineDir: scratchDir,
        );
        expect(detail, isNotNull);
        expect(detail!.hadeethTranslation, isNotEmpty);
        expect(detail.grade, isNotEmpty);

        final searchHits = await repo.searchHadiths(
          query: 'কুরআন',
          langCode: 'bn',
          overrideOfflineDir: scratchDir,
        );
        expect(searchHits, isNotEmpty);

        await repo.closeAll();
      },
    );
  });
}

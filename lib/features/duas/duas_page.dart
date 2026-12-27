import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:share_plus/share_plus.dart';
import '../../core/utils/number_formatter.dart';
import '../../theme/app_theme.dart';
import '../settings/settings_controller.dart';

enum DuaCategory { morningEvening, afterSalah, fastingAndFood, dailyProtection }

extension DuaCategoryX on DuaCategory {
  String label(String lang) {
    final bn = lang == 'bn';
    switch (this) {
      case DuaCategory.morningEvening:
        return bn ? 'সকাল ও সন্ধ্যার যিকির' : 'Morning & Evening';
      case DuaCategory.afterSalah:
        return bn ? 'সালাতের পরবর্তী আমল' : 'After Salah';
      case DuaCategory.fastingAndFood:
        return bn ? 'ইফতার ও পানাহার' : 'Fasting & Meals';
      case DuaCategory.dailyProtection:
        return bn ? 'দৈনন্দিন ও নিরাপত্তা' : 'Daily & Protection';
    }
  }
}

class AuthenticDuaItem {
  final String id;
  final DuaCategory category;
  final String titleBn;
  final String titleEn;
  final String arabic;
  final String translationBn;
  final String translationEn;
  final String referenceBn;
  final String referenceEn;
  final int recommendedCount;

  const AuthenticDuaItem({
    required this.id,
    required this.category,
    required this.titleBn,
    required this.titleEn,
    required this.arabic,
    required this.translationBn,
    required this.translationEn,
    required this.referenceBn,
    required this.referenceEn,
    this.recommendedCount = 1,
  });

  String title(String lang) => lang == 'bn' ? titleBn : titleEn;
  String translation(String lang) =>
      lang == 'bn' ? translationBn : translationEn;
  String reference(String lang) => lang == 'bn' ? referenceBn : referenceEn;
}

/// Curated strictly from Quran & Sahih/Hasan Hadith (*Hisn al-Muslim* by Dr. Sa'id bin 'Ali bin Wahf Al-Qahtani)
/// with exact hadith book and numbering citations.
class AuthenticDuasCatalog {
  static const List<AuthenticDuaItem> items = [
    // Morning & Evening
    AuthenticDuaItem(
      id: 'sayyidul_istighfar',
      category: DuaCategory.morningEvening,
      titleBn: 'সাইয়্যিদুল ইস্তিগফার (শ্রেষ্ঠ ক্ষমা প্রার্থনা)',
      titleEn: 'Sayyid al-Istighfar (Master Supplication for Forgiveness)',
      arabic:
          'اللَّهُمَّ أَنْتَ رَبِّي لَا إِلَهَ إِلَّا أَنْتَ، خَلَقْتَنِي وَأَنَا عَبْدُكَ، وَأَنَا عَلَى عَهْدِكَ وَوَعْدِكَ مَا اسْتَطَعْتُ، أَعُوذُ بِكَ مِنْ شَرِّ مَا صَنَعْتُ، أَبُوءُ لَكَ بِنِعْمَتِكَ عَلَيَّ، وَأَبُوءُ لَكَ بِذَنْبِي فَاغْفِرْ لِي فَإِنَّهُ لَا يَغْفِرُ الذُّنُوبَ إِلَّا أَنْتَ',
      translationBn:
          'হে আল্লাহ! আপনি আমার রব, আপনি ছাড়া কোনো সত্য ইলাহ নেই। আপনিই আমাকে সৃষ্টি করেছেন এবং আমি আপনার বান্দা। আমি আমার সাধ্যমতো আপনার অঙ্গীকার ও ওয়াদার ওপর প্রতিষ্ঠিত আছি। আমি যা করেছি তার অনিষ্ট থেকে আপনার কাছে আশ্রয় চাই। আমার ওপর আপনার প্রদত্ত নিয়ামতের স্বীকৃতি দিচ্ছি এবং আমার গুনাহও স্বীকার করছি। অতএব আমাকে ক্ষমা করুন; কেননা আপনি ছাড়া গুনাহ ক্ষমা করার আর কেউ নেই।',
      translationEn:
          'O Allah, You are my Lord, none has the right to be worshipped except You. You created me and I am Your servant, and I abide to Your covenant and promise as best I can. I seek refuge in You from the evil of what I have done. I acknowledge Your favor upon me and I acknowledge my sin, so forgive me, for verily none can forgive sins except You.',
      referenceBn: 'সহীহ বুখারী ৬৩০৬ (হিসনুল মুসলিম)',
      referenceEn: 'Sahih al-Bukhari 6306 (Hisn al-Muslim)',
      recommendedCount: 1,
    ),
    AuthenticDuaItem(
      id: 'bismillahi_la_yadurru',
      category: DuaCategory.morningEvening,
      titleBn: 'সর্বপ্রকার ক্ষতি থেকে নিরাপত্তার দু‘আ',
      titleEn: 'Protection from Sudden Harm',
      arabic:
          'بِسْمِ اللَّهِ الَّذِي لَا يَضُرُّ مَعَ اسْمِهِ شَيْءٌ فِي الْأَرْضِ وَلَا فِي السَّمَاءِ وَهُوَ السَّمِيعُ الْعَلِيمُ',
      translationBn:
          'আল্লাহর নামে—যাঁর নামের বরকতে আসমান ও যমীনের কোনো কিছুই কোনো ক্ষতি করতে পারে না; আর তিনি সর্বশ্রোতা, সর্বজ্ঞ।',
      translationEn:
          'In the Name of Allah, with Whose Name nothing on earth or in heaven can cause harm, and He is the All-Hearing, the All-Knowing.',
      referenceBn: 'সুনান আবূ দাউদ ৫০৮৮, তিরমিযী ৩৩৮৮ — সহীহ (সকাল ও সন্ধ্যায় ৩ বার)',
      referenceEn: 'Abu Dawud 5088, At-Tirmidhi 3388 — Sahih (3× morning & evening)',
      recommendedCount: 3,
    ),
    AuthenticDuaItem(
      id: 'subhanallahi_wabihamdihi',
      category: DuaCategory.morningEvening,
      titleBn: 'সকাল-সন্ধ্যার তাসবীহ',
      titleEn: 'Morning & Evening Tasbih',
      arabic: 'سُبْحَانَ اللَّهِ وَبِحَمْدِهِ',
      translationBn: 'আমি আল্লাহর সপ্রশংস পবিত্রতা ও মহিমা ঘোষণা করছি।',
      translationEn: 'Glory is to Allah and praise is to Him.',
      referenceBn: 'সহীহ মুসলিম ২৬৯২ (সকাল ও সন্ধ্যায় ১০০ বার)',
      referenceEn: 'Sahih Muslim 2692 (100× morning & evening)',
      recommendedCount: 100,
    ),

    // After Salah
    AuthenticDuaItem(
      id: 'istighfar_salam_after_salah',
      category: DuaCategory.afterSalah,
      titleBn: 'সালাম ফেরানোর পর ইস্তিগফার ও দু‘আ',
      titleEn: 'Immediately After Concluding Prayer (Salam)',
      arabic:
          'أَسْتَغْفِرُ اللَّهَ (ثَلَاثًا) اللَّهُمَّ أَنْتَ السَّلَامُ وَمِنْكَ السَّلَامُ، تَبَارَكْتَ يَا ذَا الْجَلَالِ وَالْإِكْرَامِ',
      translationBn:
          'আমি আল্লাহর কাছে ক্ষমা প্রার্থনা করছি (৩ বার)। হে আল্লাহ! আপনিই শান্তিদাতা এবং আপনার পক্ষ থেকেই শান্তি আসে। হে মহামহিম ও মহানুভব! আপনি বরকতময়।',
      translationEn:
          'I seek the forgiveness of Allah (three times). O Allah, You are Peace and from You comes peace. Blessed are You, O Possessor of Majesty and Honor.',
      referenceBn: 'সহীহ মুসলিম ৫৯১ (হিসনুল মুসলিম)',
      referenceEn: 'Sahih Muslim 591 (Hisn al-Muslim)',
      recommendedCount: 1,
    ),
    AuthenticDuaItem(
      id: 'allahumma_ainni_ala_dhikrika',
      category: DuaCategory.afterSalah,
      titleBn: 'ইবাদতে আল্লাহর সাহায্য লাভের দু‘আ',
      titleEn: 'Seeking Help in Remembrance & Worship',
      arabic: 'اللَّهُمَّ أَعِنِّي عَلَى ذِكْرِكَ، وَشُكْرِكَ، وَحُسْنِ عِبَادَتِكَ',
      translationBn:
          'হে আল্লাহ! আপনার যিকির করার, আপনার শুকরিয়া আদায় করার এবং উত্তমরূপে আপনার ইবাদত করার ব্যাপারে আমাকে সাহায্য করুন।',
      translationEn:
          'O Allah, help me to remember You, to give thanks to You, and to worship You in the best of manners.',
      referenceBn: 'সুনান আবূ দাউদ ১৫২২, নাসাঈ ১৩০৩ — সহীহ',
      referenceEn: 'Abu Dawud 1522, An-Nasa\'i 1303 — Sahih',
      recommendedCount: 1,
    ),

    // Fasting & Meals
    AuthenticDuaItem(
      id: 'dua_at_iftar',
      category: DuaCategory.fastingAndFood,
      titleBn: 'ইফতারের সহীহ দু‘আ',
      titleEn: 'Authentic Supplication Upon Breaking Fast (Iftar)',
      arabic:
          'ذَهَبَ الظَّمَأُ وَابْتَلَّتِ الْعُرُوقُ، وَثَبَتَ الْأَجْرُ إِنْ شَاءَ اللَّهُ',
      translationBn:
          'তৃষ্ণা দূর হলো, শিরা-উপশিরা সিক্ত হলো এবং আল্লাহ চান তো প্রতিদানও নির্ধারিত হলো।',
      translationEn:
          'The thirst is gone, the veins are moistened, and the reward is confirmed, if Allah wills.',
      referenceBn: 'সুনান আবূ দাউদ ২৩৫৭ — হাসান (হিসনুল মুসলিম)',
      referenceEn: 'Sunan Abi Dawud 2357 — Hasan (Hisn al-Muslim)',
      recommendedCount: 1,
    ),
    AuthenticDuaItem(
      id: 'dua_after_eating',
      category: DuaCategory.fastingAndFood,
      titleBn: 'খাবার শেষ করার পর দু‘আ',
      titleEn: 'After Finishing a Meal',
      arabic:
          'الْحَمْدُ لِلَّهِ الَّذِي أَطْعَمَنِي هَذَا، وَرَزَقَنِيهِ، مِنْ غَيْرِ حَوْلٍ مِنِّي وَلَا قُوَّةٍ',
      translationBn:
          'সকল প্রশংসা আল্লাহর জন্য, যিনি আমাকে আমার কোনো ক্ষমতা ও শক্তি ছাড়াই এই খাবার খাওয়ালেন এবং তা আমার রিযিক হিসেবে দান করলেন।',
      translationEn:
          'All praise is for Allah who fed me this and provided it for me without any might nor power from myself.',
      referenceBn: 'সুনান তিরমিযী ৩৪৫৮, আবূ দাউদ ৪০২৩ — হাসান',
      referenceEn: 'At-Tirmidhi 3458, Abu Dawud 4023 — Hasan',
      recommendedCount: 1,
    ),

    // Daily & Protection
    AuthenticDuaItem(
      id: 'rabbana_atina_fid_dunya',
      category: DuaCategory.dailyProtection,
      titleBn: 'দুনিয়া ও আখিরাতের কল্যাণের কুরআনী দু‘আ',
      titleEn: 'Quranic Supplication for Good in Both Worlds',
      arabic:
          'رَبَّنَا آتِنَا فِي الدُّنْيَا حَسَنَةً وَفِي الْآخِرَةِ حَسَنَةً وَقِنَا عَذَابَ النَّارِ',
      translationBn:
          'হে আমাদের রব! আমাদেরকে দুনিয়াতে কল্যাণ দান করুন এবং আখিরাতেও কল্যাণ দান করুন এবং আমাদেরকে জাহান্নামের আযাব থেকে রক্ষা করুন।',
      translationEn:
          'Our Lord, give us in this world [that which is] good and in the Hereafter [that which is] good and protect us from the punishment of the Fire.',
      referenceBn: 'সূরা আল-বাকারা ২:২০১; সহীহ বুখারী ৪৫২২',
      referenceEn: 'Surah Al-Baqarah 2:201; Sahih al-Bukhari 4522',
      recommendedCount: 1,
    ),
    AuthenticDuaItem(
      id: 'leaving_home',
      category: DuaCategory.dailyProtection,
      titleBn: 'ঘর থেকে বের হওয়ার দু‘আ',
      titleEn: 'When Leaving the Home',
      arabic:
          'بِسْمِ اللَّهِ، تَوَكَّلْتُ عَلَى اللَّهِ، وَلَا حَوْلَ وَلَا قُوَّةَ إِلَّا بِاللَّهِ',
      translationBn:
          'আল্লাহর নামে (বের হচ্ছি), আল্লাহর ওপর ভরসা করলাম; আর আল্লাহর সাহায্য ছাড়া গুনাহ থেকে বেঁচে থাকার ও নেক কাজ করার কোনো ক্ষমতা বা শক্তি নেই।',
      translationEn:
          'In the Name of Allah, I place my trust in Allah, and there is no might nor power except with Allah.',
      referenceBn: 'সুনান আবূ দাউদ ৫০৯৫, তিরমিযী ৩৪২৬ — সহীহ',
      referenceEn: 'Abu Dawud 5095, At-Tirmidhi 3426 — Sahih',
      recommendedCount: 1,
    ),
  ];
}

class DuasPage extends StatefulWidget {
  const DuasPage({super.key});

  @override
  State<DuasPage> createState() => _DuasPageState();
}

class _DuasPageState extends State<DuasPage> {
  DuaCategory _selectedCategory = DuaCategory.morningEvening;
  final Map<String, int> _progress = {};

  @override
  Widget build(BuildContext context) {
    final settingsCtrl = Get.find<SettingsController>();

    return Obx(() {
      final s = settingsCtrl.settings.value;
      final lang = s.languageCode;
      final filtered = AuthenticDuasCatalog.items
          .where((d) => d.category == _selectedCategory)
          .toList();

      return Scaffold(
        appBar: AppBar(title: Text('duas_adhkar_title'.tr)),
        body: Column(
          children: [
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
              child: Row(
                children: DuaCategory.values.map((cat) {
                  final selected = cat == _selectedCategory;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(cat.label(lang)),
                      selected: selected,
                      onSelected: (_) =>
                          setState(() => _selectedCategory = cat),
                    ),
                  );
                }).toList(),
              ),
            ),
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                itemCount: filtered.length,
                separatorBuilder: (_, _) => const SizedBox(height: 12),
                itemBuilder: (context, i) {
                  final dua = filtered[i];
                  final count = _progress[dua.id] ?? 0;
                  final done = count >= dua.recommendedCount;

                  String sharePayload() =>
                      '${dua.arabic}\n\n${dua.translation(lang)}\n\n— ${dua.reference(lang)}';

                  return Card(
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  dua.title(lang),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 15.5,
                                  ),
                                ),
                              ),
                              IconButton(
                                visualDensity: VisualDensity.compact,
                                icon: const Icon(Icons.copy_outlined, size: 18),
                                onPressed: () => Clipboard.setData(
                                  ClipboardData(text: sharePayload()),
                                ),
                              ),
                              IconButton(
                                visualDensity: VisualDensity.compact,
                                icon: const Icon(
                                  Icons.share_outlined,
                                  size: 18,
                                ),
                                onPressed: () => SharePlus.instance.share(
                                  ShareParams(text: sharePayload()),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          SelectableText(
                            dua.arabic,
                            textAlign: TextAlign.right,
                            textDirection: TextDirection.rtl,
                            style: AppTheme.arabicStyle(
                              fontSize: 24,
                              scale: s.arabicFontScale,
                            ),
                          ),
                          const SizedBox(height: 12),
                          SelectableText(
                            dua.translation(lang),
                            style: Theme.of(context).textTheme.bodyLarge
                                ?.copyWith(
                                  fontSize: 15 * s.translationFontScale,
                                  height: 1.6,
                                ),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  dua.reference(lang),
                                  style: Theme.of(context).textTheme.bodySmall
                                      ?.copyWith(fontWeight: FontWeight.w700),
                                ),
                              ),
                              FilledButton.tonalIcon(
                                onPressed: () {
                                  HapticFeedback.lightImpact();
                                  setState(() {
                                    final next = count + 1;
                                    _progress[dua.id] =
                                        next > dua.recommendedCount ? 0 : next;
                                  });
                                },
                                icon: Icon(
                                  done ? Icons.check_circle : Icons.touch_app,
                                  size: 16,
                                ),
                                label: Text(
                                  NumberFormatter.localizeDigits(
                                    '$count / ${dua.recommendedCount}',
                                    lang,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      );
    });
  }
}

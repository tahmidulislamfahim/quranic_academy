import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import '../../core/utils/number_formatter.dart';
import '../../theme/app_theme.dart';
import '../settings/settings_controller.dart';

class TasbihPage extends StatefulWidget {
  const TasbihPage({super.key});

  @override
  State<TasbihPage> createState() => _TasbihPageState();
}

class _TasbihPageState extends State<TasbihPage> {
  int _count = 0;
  int _target = 33;
  int _presetIdx = 0;

  static const _presets = [
    (
      ar: 'سُبْحَانَ ٱللَّٰهِ',
      bn: 'সুবহানাল্লাহ (আল্লাহ পবিত্র)',
      en: 'SubhanAllah (Glory be to Allah)',
      target: 33,
    ),
    (
      ar: 'ٱلْحَمْدُ لِلَّٰهِ',
      bn: 'আলহামদুলিল্লাহ (সকল প্রশংসা আল্লাহর)',
      en: 'Alhamdulillah (All praise is for Allah)',
      target: 33,
    ),
    (
      ar: 'ٱللَّٰهُ أَكْبَرُ',
      bn: 'আল্লাহু আকবার (আল্লাহ সর্বশ্রেষ্ঠ)',
      en: 'Allahu Akbar (Allah is the Greatest)',
      target: 34,
    ),
    (
      ar: 'أَسْتَغْفِرُ ٱللَّٰهَ',
      bn: 'আস্তাগফিরুল্লাহ (আমি আল্লাহর ক্ষমা প্রার্থনা করছি)',
      en: 'Astaghfirullah (I seek forgiveness from Allah)',
      target: 100,
    ),
  ];

  void _increment() {
    HapticFeedback.lightImpact();
    setState(() {
      _count++;
      if (_count == _target) {
        HapticFeedback.heavyImpact();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final lang = Get.find<SettingsController>().lang;
    final preset = _presets[_presetIdx];

    return Scaffold(
      appBar: AppBar(
        title: Text('tasbih_counter'.tr),
        actions: [
          IconButton(
            onPressed: () => setState(() => _count = 0),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: SizedBox(
        width: double.infinity,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 8,
                runSpacing: 8,
                children: List.generate(_presets.length, (i) {
                  return ChoiceChip(
                    label: Text(_presets[i].ar),
                    selected: _presetIdx == i,
                    onSelected: (_) => setState(() {
                      _presetIdx = i;
                      _target = _presets[i].target;
                      _count = 0;
                    }),
                  );
                }),
              ),
              const SizedBox(height: 28),
              SizedBox(
                width: double.infinity,
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: 22,
                      horizontal: 20,
                    ),
                    child: Column(
                      children: [
                        Text(
                          preset.ar,
                          textAlign: TextAlign.center,
                          textDirection: TextDirection.rtl,
                          style: AppTheme.arabicStyle(fontSize: 34),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          lang == 'bn' ? preset.bn : preset.en,
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const Spacer(),
              GestureDetector(
                onTap: _increment,
                child: Container(
                  width: 220,
                  height: 220,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const LinearGradient(
                      colors: [AppTheme.emeraldDeep, AppTheme.emeraldPrimary],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: AppTheme.emeraldPrimary.withValues(alpha: 0.35),
                        blurRadius: 24,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          NumberFormatter.localizeDigits(
                            _count.toString(),
                            lang,
                          ),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 54,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          '/ ${NumberFormatter.localizeDigits(_target.toString(), lang)}',
                          style: const TextStyle(
                            color: AppTheme.warmGold,
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const Spacer(),
            ],
          ),
        ),
      ),
    );
  }
}

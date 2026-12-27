import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';

class AttributionPage extends StatelessWidget {
  const AttributionPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('about_attribution'.tr)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _sourceCard(
            context,
            title: 'Tanzil Project — Verbatim Uthmani Quran Text',
            desc:
                'Authentic Uthmani script of the Noble Quran (6,236 ayahs, Hafs \'an \'Asim) distributed verbatim under the Tanzil Project open terms without modification.',
            url: 'https://tanzil.net',
          ),
          const SizedBox(height: 12),
          _sourceCard(
            context,
            title: 'QuranEnc.com — Noble Quran Encyclopedia',
            desc:
                'Authentic multilingual translations & footnotes of the meanings of the Noble Quran (including Rowwad Translation Center Bengali edition). Provided free and unmodified.',
            url: 'https://quranenc.com',
          ),
          const SizedBox(height: 12),
          _sourceCard(
            context,
            title: 'HadeethEnc.com — Prophetic Hadith Encyclopedia',
            desc:
                'Translated & explained authentic Prophetic Hadiths with scholarly grading, benefits, and Arabic word meanings. Provided free and unmodified.',
            url: 'https://hadeethenc.com',
          ),
          const SizedBox(height: 12),
          _sourceCard(
            context,
            title: 'IslamHouse.com',
            desc:
                'Multilingual Islamic books, articles, lectures, and fatwas maintained by the Islamic Content Service Association in Languages.',
            url: 'https://islamhouse.com',
          ),
          const SizedBox(height: 12),
          _sourceCard(
            context,
            title: 'Astronomical Prayer & Qibla Calculations',
            desc:
                'Computed deterministically offline on-device via the open-source Adhan astronomical library (Batoul Apps) and Umm al-Qura Hijri calendar.',
            url: 'https://pub.dev/packages/adhan',
          ),
          const SizedBox(height: 12),
          _sourceCard(
            context,
            title: 'Zakat Nisab Market Reference',
            desc:
                'Live gold & silver market rates provided via IslamicAPI.com using classical Fiqh thresholds (87.48g gold / 612.36g silver).',
            url: 'https://islamicapi.com',
          ),
        ],
      ),
    );
  }

  Widget _sourceCard(
    BuildContext context, {
    required String title,
    required String desc,
    required String url,
  }) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Text(desc, style: Theme.of(context).textTheme.bodyMedium),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: () => launchUrl(
                  Uri.parse(url),
                  mode: LaunchMode.externalApplication,
                ),
                icon: const Icon(Icons.open_in_new, size: 16),
                label: Text(url),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

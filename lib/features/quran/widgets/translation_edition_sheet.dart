import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/constants/quran_metadata.dart';
import '../../settings/settings_controller.dart';
import '../quran_controller.dart';

class TranslationEditionSheet extends StatelessWidget {
  const TranslationEditionSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (_) => const TranslationEditionSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final quranCtrl = Get.find<QuranController>();
    final lang = Get.find<SettingsController>().lang;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      child: Obx(() {
        final activeKey = quranCtrl.activeEditionKey.value;
        final downloadingKey = quranCtrl.downloadingEditionKey.value;

        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'quran_translation_edition'.tr,
              style: Theme.of(
                context,
              ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 4),
            Text(
              'Source: QuranEnc.com (100% Free & Unmodified)',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 14),
            ...QuranMetadata.supportedEditions.map((ed) {
              final isDownloaded = quranCtrl.downloadedEditions.contains(
                ed.key,
              );
              final isActive = activeKey == ed.key;
              final isDownloading = downloadingKey == ed.key;

              return Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: ListTile(
                  leading: Icon(
                    isActive
                        ? Icons.check_circle
                        : isDownloaded
                        ? Icons.offline_pin_outlined
                        : Icons.cloud_download_outlined,
                    color: isActive
                        ? Theme.of(context).colorScheme.primary
                        : null,
                  ),
                  title: Text(
                    ed.displayTitle(lang),
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    isDownloading
                        ? 'quran_downloading'.tr
                        : 'v${ed.version} • ${isDownloaded ? "Offline Ready" : 'quran_download_edition'.tr}',
                  ),
                  trailing: isDownloading
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(strokeWidth: 2.2),
                        )
                      : null,
                  onTap: isDownloading
                      ? null
                      : () async {
                          final ok = await quranCtrl.selectOrDownloadEdition(
                            ed,
                          );
                          if (ok && context.mounted) {
                            Navigator.of(context).pop();
                          }
                        },
                ),
              );
            }),
          ],
        );
      }),
    );
  }
}

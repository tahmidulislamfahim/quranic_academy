import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:get/get.dart';
import '../../core/constants/islamic_constants.dart';
import '../../data/models/app_settings.dart';
import '../../services/location_service.dart';
import 'settings_controller.dart';

class LocationPickerSheet extends StatefulWidget {
  final bool autoApplyRegionalDefaults;
  final ValueChanged<UserLocationConfig>? onSelected;

  const LocationPickerSheet({
    super.key,
    this.autoApplyRegionalDefaults = false,
    this.onSelected,
  });

  static Future<UserLocationConfig?> show(
    BuildContext context, {
    bool autoApplyRegionalDefaults = false,
  }) {
    return showModalBottomSheet<UserLocationConfig>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => LocationPickerSheet(
        autoApplyRegionalDefaults: autoApplyRegionalDefaults,
      ),
    );
  }

  @override
  State<LocationPickerSheet> createState() => _LocationPickerSheetState();
}

class _LocationPickerSheetState extends State<LocationPickerSheet> {
  final _searchCtrl = TextEditingController();
  final _latCtrl = TextEditingController();
  final _lonCtrl = TextEditingController();
  final _labelCtrl = TextEditingController();

  String _query = '';
  bool _detectingGps = false;
  String? _gpsError;
  bool _showOpenSettings = false;
  bool _showCustomCoords = false;

  @override
  void dispose() {
    _searchCtrl.dispose();
    _latCtrl.dispose();
    _lonCtrl.dispose();
    _labelCtrl.dispose();
    super.dispose();
  }

  Future<void> _handleUseGps() async {
    setState(() {
      _detectingGps = true;
      _gpsError = null;
      _showOpenSettings = false;
    });

    final outcome = await LocationService.detectGpsLocation();
    if (!mounted) return;

    if (outcome.isSuccess && outcome.location != null) {
      await _selectLocation(outcome.location!);
      return;
    }

    setState(() {
      _detectingGps = false;
      if (outcome.failure == LocationFailureReason.serviceDisabled) {
        _gpsError = 'gps_disabled_msg'.tr;
      } else {
        _gpsError = 'gps_denied_msg'.tr;
        _showOpenSettings =
            outcome.failure == LocationFailureReason.permissionDeniedForever;
      }
    });
  }

  Future<void> _selectLocation(UserLocationConfig config) async {
    final settingsCtrl = Get.find<SettingsController>();
    await settingsCtrl.setLocation(
      config,
      autoApplyRegionalDefaults: widget.autoApplyRegionalDefaults,
    );
    widget.onSelected?.call(config);
    if (mounted && Navigator.of(context).canPop()) {
      Navigator.of(context).pop(config);
    }
  }

  void _applyCustomCoordinates() {
    final lat = double.tryParse(_latCtrl.text.trim());
    final lon = double.tryParse(_lonCtrl.text.trim());
    if (lat == null ||
        lon == null ||
        lat < -90 ||
        lat > 90 ||
        lon < -180 ||
        lon > 180) {
      Get.snackbar(
        'choose_city'.tr,
        'Latitude (-90..90) & Longitude (-180..180)',
        snackPosition: SnackPosition.BOTTOM,
      );
      return;
    }
    final label = _labelCtrl.text.trim().isNotEmpty
        ? _labelCtrl.text.trim()
        : '${lat.toStringAsFixed(3)}°, ${lon.toStringAsFixed(3)}°';
    _selectLocation(
      UserLocationConfig(
        mode: LocationMode.manual,
        latitude: lat,
        longitude: lon,
        label: label,
        countryCode: 'BD',
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final settingsCtrl = Get.find<SettingsController>();
    final lang = settingsCtrl.lang;

    final filtered = IslamicConstants.presetCities.where((c) {
      if (_query.isEmpty) return true;
      final q = _query.toLowerCase();
      return c.nameEn.toLowerCase().contains(q) ||
          c.nameBn.contains(q) ||
          c.countryEn.toLowerCase().contains(q) ||
          c.countryBn.contains(q);
    }).toList();

    return DraggableScrollableSheet(
      initialChildSize: 0.85,
      minChildSize: 0.55,
      maxChildSize: 0.95,
      expand: false,
      builder: (context, scrollController) {
        return Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 14,
            bottom: MediaQuery.of(context).viewInsets.bottom + 16,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade400,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'choose_city'.tr,
                style: Theme.of(
                  context,
                ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 12),

              // GPS Button
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _detectingGps ? null : _handleUseGps,
                  icon: _detectingGps
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.my_location),
                  label: Text('use_gps'.tr),
                ),
              ),

              if (_gpsError != null) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.amber.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: Colors.amber.shade700.withValues(alpha: 0.4),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _gpsError!,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      if (_showOpenSettings)
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton(
                            onPressed: Geolocator.openAppSettings,
                            child: Text('open_settings'.tr),
                          ),
                        ),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 12),
              TextField(
                controller: _searchCtrl,
                onChanged: (v) => setState(() => _query = v.trim()),
                decoration: InputDecoration(
                  hintText: 'search_city_hint'.tr,
                  prefixIcon: const Icon(Icons.search),
                  filled: true,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),

              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: () =>
                      setState(() => _showCustomCoords = !_showCustomCoords),
                  icon: Icon(
                    _showCustomCoords ? Icons.expand_less : Icons.pin_drop_outlined,
                    size: 18,
                  ),
                  label: Text('custom_coordinates'.tr),
                ),
              ),

              if (_showCustomCoords) ...[
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _latCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                          signed: true,
                        ),
                        decoration: InputDecoration(
                          labelText: 'latitude'.tr,
                          isDense: true,
                          border: const OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: _lonCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                          signed: true,
                        ),
                        decoration: InputDecoration(
                          labelText: 'longitude'.tr,
                          isDense: true,
                          border: const OutlineInputBorder(),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _labelCtrl,
                        decoration: InputDecoration(
                          labelText: 'city_label_input'.tr,
                          isDense: true,
                          border: const OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    FilledButton(
                      onPressed: _applyCustomCoordinates,
                      child: Text('apply_coordinates'.tr),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
              ],

              Expanded(
                child: ListView.separated(
                  controller: scrollController,
                  itemCount: filtered.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (context, idx) {
                    final city = filtered[idx];
                    return ListTile(
                      leading: const Icon(Icons.location_city_outlined),
                      title: Text(
                        city.displayName(lang),
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        '${city.latitude.toStringAsFixed(2)}°, ${city.longitude.toStringAsFixed(2)}°',
                      ),
                      onTap: () => _selectLocation(
                        UserLocationConfig.fromPreset(city, lang: lang),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

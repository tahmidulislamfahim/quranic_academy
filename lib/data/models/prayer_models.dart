enum ObligatoryPrayer { fajr, sunrise, dhuhr, asr, maghrib, isha }

extension ObligatoryPrayerX on ObligatoryPrayer {
  bool get isFardPrayer => this != ObligatoryPrayer.sunrise;

  String label(String lang) {
    final bn = lang == 'bn';
    switch (this) {
      case ObligatoryPrayer.fajr:
        return bn ? 'ফজর' : 'Fajr';
      case ObligatoryPrayer.sunrise:
        return bn ? 'সূর্যোদয়' : 'Sunrise';
      case ObligatoryPrayer.dhuhr:
        return bn ? 'যোহর' : 'Dhuhr';
      case ObligatoryPrayer.asr:
        return bn ? 'আসর' : 'Asr';
      case ObligatoryPrayer.maghrib:
        return bn ? 'মাগরিব' : 'Maghrib';
      case ObligatoryPrayer.isha:
        return bn ? 'এশা' : 'Isha';
    }
  }

  String arabicLabel() {
    switch (this) {
      case ObligatoryPrayer.fajr:
        return 'الفجر';
      case ObligatoryPrayer.sunrise:
        return 'الشروق';
      case ObligatoryPrayer.dhuhr:
        return 'الظهر';
      case ObligatoryPrayer.asr:
        return 'العصر';
      case ObligatoryPrayer.maghrib:
        return 'المغرب';
      case ObligatoryPrayer.isha:
        return 'العشاء';
    }
  }
}

class ProhibitedWindow {
  final String id; // sunrise, zawal, sunset
  final DateTime start;
  final DateTime end;

  const ProhibitedWindow({
    required this.id,
    required this.start,
    required this.end,
  });

  String label(String lang) {
    final bn = lang == 'bn';
    switch (id) {
      case 'sunrise':
        return bn ? 'সূর্যোদয়ের সময় (ইশরাক পূর্ব)' : 'During Sunrise';
      case 'zawal':
        return bn ? 'দ্বিপ্রহর / যাওয়াল (যোহরের পূর্বে)' : 'Solar Noon (Zawal)';
      case 'sunset':
        return bn ? 'সূর্যাস্তের সময় (মাগরিবের পূর্বে)' : 'Before Sunset';
      default:
        return id;
    }
  }
}

class DailyPrayerSchedule {
  final DateTime date;
  final DateTime imsak; // Precaution ~10 min before Fajr
  final DateTime fajr;
  final DateTime sunrise;
  final DateTime dhuhr;
  final DateTime asr;
  final DateTime maghrib;
  final DateTime isha;
  final DateTime middleOfTheNight;
  final DateTime lastThirdOfTheNight;
  final DateTime nextDayFajr;
  final List<ProhibitedWindow> prohibitedWindows;

  const DailyPrayerSchedule({
    required this.date,
    required this.imsak,
    required this.fajr,
    required this.sunrise,
    required this.dhuhr,
    required this.asr,
    required this.maghrib,
    required this.isha,
    required this.middleOfTheNight,
    required this.lastThirdOfTheNight,
    required this.nextDayFajr,
    required this.prohibitedWindows,
  });

  DateTime timeFor(ObligatoryPrayer p) {
    switch (p) {
      case ObligatoryPrayer.fajr:
        return fajr;
      case ObligatoryPrayer.sunrise:
        return sunrise;
      case ObligatoryPrayer.dhuhr:
        return dhuhr;
      case ObligatoryPrayer.asr:
        return asr;
      case ObligatoryPrayer.maghrib:
        return maghrib;
      case ObligatoryPrayer.isha:
        return isha;
    }
  }

  /// Fasting duration from Sehri end (Fajr start) to Iftar (Maghrib).
  Duration get fastingDuration => maghrib.difference(fajr);

  /// Active fard prayer at [now], or null during sunrise->dhuhr gap.
  ObligatoryPrayer? currentFardPrayer(DateTime now) {
    if (!now.isBefore(isha)) return ObligatoryPrayer.isha;
    if (!now.isBefore(maghrib)) return ObligatoryPrayer.maghrib;
    if (!now.isBefore(asr)) return ObligatoryPrayer.asr;
    if (!now.isBefore(dhuhr)) return ObligatoryPrayer.dhuhr;
    if (!now.isBefore(sunrise)) return null; // Post-sunrise before Dhuhr
    if (!now.isBefore(fajr)) return ObligatoryPrayer.fajr;
    return ObligatoryPrayer.isha; // After midnight before Fajr
  }

  /// Next upcoming fard prayer and its exact DateTime relative to [now].
  ({ObligatoryPrayer prayer, DateTime time}) nextFardPrayer(DateTime now) {
    if (now.isBefore(fajr)) {
      return (prayer: ObligatoryPrayer.fajr, time: fajr);
    }
    if (now.isBefore(dhuhr)) {
      return (prayer: ObligatoryPrayer.dhuhr, time: dhuhr);
    }
    if (now.isBefore(asr)) {
      return (prayer: ObligatoryPrayer.asr, time: asr);
    }
    if (now.isBefore(maghrib)) {
      return (prayer: ObligatoryPrayer.maghrib, time: maghrib);
    }
    if (now.isBefore(isha)) {
      return (prayer: ObligatoryPrayer.isha, time: isha);
    }
    return (prayer: ObligatoryPrayer.fajr, time: nextDayFajr);
  }

  /// Checks if [now] falls inside any prohibited window for voluntary prayer.
  ProhibitedWindow? activeProhibitedWindow(DateTime now) {
    for (final w in prohibitedWindows) {
      if (!now.isBefore(w.start) && now.isBefore(w.end)) {
        return w;
      }
    }
    return null;
  }
}

class FastingApiInfo {
  final String date;
  final String? hijriDate;
  final String? hijriReadable;
  final String? sahur24h;
  final String? iftar24h;
  final String? durationText;
  final Map<String, String> whiteDays; // {'13th': '2026-12-23', ...}

  const FastingApiInfo({
    required this.date,
    this.hijriDate,
    this.hijriReadable,
    this.sahur24h,
    this.iftar24h,
    this.durationText,
    this.whiteDays = const {},
  });

  /// Parses the real islamicapi.com `/fasting/` payload:
  /// `{ "data": { "fasting": [{ "date": "...", "time": { "sahur": "05:18", "iftar": "17:20" } }], "white_days": { "days": { "13th": "..." } } } }`
  static FastingApiInfo? tryParse(Map<String, dynamic>? root) {
    if (root == null) return null;
    final data = root['data'];
    if (data is! Map<String, dynamic>) return null;

    final fastingList = data['fasting'];
    if (fastingList is! List || fastingList.isEmpty) return null;
    final first = fastingList.first;
    if (first is! Map<String, dynamic>) return null;

    final time = first['time'];
    final timeMap = time is Map<String, dynamic> ? time : const <String, dynamic>{};

    final whiteMap = <String, String>{};
    final whiteDaysObj = data['white_days'];
    if (whiteDaysObj is Map<String, dynamic>) {
      final days = whiteDaysObj['days'];
      if (days is Map) {
        days.forEach((k, v) {
          if (v != null) whiteMap[k.toString()] = v.toString();
        });
      }
    }

    return FastingApiInfo(
      date: first['date']?.toString() ?? '',
      hijriDate: first['hijri']?.toString(),
      hijriReadable: first['hijri_readable']?.toString(),
      sahur24h: timeMap['sahur']?.toString(),
      iftar24h: timeMap['iftar']?.toString(),
      durationText: timeMap['duration']?.toString(),
      whiteDays: whiteMap,
    );
  }
}

class NisabSnapshot {
  final String currency;
  final double goldWeightGrams;
  final double silverWeightGrams;
  final double? goldPricePerGram;
  final double? silverPricePerGram;
  final double? goldNisabAmount;
  final double? silverNisabAmount;
  final DateTime? updatedAt;
  final bool isFromCache;

  const NisabSnapshot({
    required this.currency,
    required this.goldWeightGrams,
    required this.silverWeightGrams,
    this.goldPricePerGram,
    this.silverPricePerGram,
    this.goldNisabAmount,
    this.silverNisabAmount,
    this.updatedAt,
    this.isFromCache = false,
  });

  bool get hasMarketPrices =>
      goldNisabAmount != null && silverNisabAmount != null;

  /// Parses islamicapi.com `/zakat-nisab/` response accurately including `updated_at`.
  static NisabSnapshot? tryParseApi(
    Map<String, dynamic>? root, {
    required String fallbackCurrency,
    bool isFromCache = false,
    DateTime? cachedTimestamp,
  }) {
    if (root == null) return null;
    final data = root['data'];
    if (data is! Map<String, dynamic>) return null;
    final thresholds = data['nisab_thresholds'];
    if (thresholds is! Map<String, dynamic>) return null;

    final gold = thresholds['gold'];
    final silver = thresholds['silver'];
    if (gold is! Map<String, dynamic> || silver is! Map<String, dynamic>) {
      return null;
    }

    DateTime? parsedUpdated;
    final rawUpdated = root['updated_at']?.toString();
    if (rawUpdated != null && rawUpdated.isNotEmpty) {
      parsedUpdated = DateTime.tryParse(rawUpdated);
    }
    parsedUpdated ??= cachedTimestamp;

    final currency = (root['currency']?.toString() ?? fallbackCurrency)
        .toUpperCase();

    return NisabSnapshot(
      currency: currency,
      goldWeightGrams: (gold['weight'] as num?)?.toDouble() ?? 87.48,
      silverWeightGrams: (silver['weight'] as num?)?.toDouble() ?? 612.36,
      goldPricePerGram: (gold['unit_price'] as num?)?.toDouble(),
      silverPricePerGram: (silver['unit_price'] as num?)?.toDouble(),
      goldNisabAmount: (gold['nisab_amount'] as num?)?.toDouble(),
      silverNisabAmount: (silver['nisab_amount'] as num?)?.toDouble(),
      updatedAt: parsedUpdated,
      isFromCache: isFromCache,
    );
  }
}

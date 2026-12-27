import 'package:adhan/adhan.dart';

class PresetCity {
  final String id;
  final String nameEn;
  final String nameBn;
  final String countryEn;
  final String countryBn;
  final String countryCode;
  final double latitude;
  final double longitude;
  final int utcOffsetMinutes;

  const PresetCity({
    required this.id,
    required this.nameEn,
    required this.nameBn,
    required this.countryEn,
    required this.countryBn,
    required this.countryCode,
    required this.latitude,
    required this.longitude,
    required this.utcOffsetMinutes,
  });

  String displayName(String lang) =>
      lang == 'bn' ? '$nameBn, $countryBn' : '$nameEn, $countryEn';
}

enum PrayerCalcMethodId {
  karachi,
  muslimWorldLeague,
  ummAlQura,
  egyptian,
  northAmerica,
  kuwait,
  qatar,
  singapore,
  turkey,
  dubai,
  moonsightingCommittee,
}

extension PrayerCalcMethodX on PrayerCalcMethodId {
  CalculationParameters toParameters() {
    switch (this) {
      case PrayerCalcMethodId.karachi:
        return CalculationMethod.karachi.getParameters();
      case PrayerCalcMethodId.muslimWorldLeague:
        return CalculationMethod.muslim_world_league.getParameters();
      case PrayerCalcMethodId.ummAlQura:
        return CalculationMethod.umm_al_qura.getParameters();
      case PrayerCalcMethodId.egyptian:
        return CalculationMethod.egyptian.getParameters();
      case PrayerCalcMethodId.northAmerica:
        return CalculationMethod.north_america.getParameters();
      case PrayerCalcMethodId.kuwait:
        return CalculationMethod.kuwait.getParameters();
      case PrayerCalcMethodId.qatar:
        return CalculationMethod.qatar.getParameters();
      case PrayerCalcMethodId.singapore:
        return CalculationMethod.singapore.getParameters();
      case PrayerCalcMethodId.turkey:
        return CalculationMethod.turkey.getParameters();
      case PrayerCalcMethodId.dubai:
        return CalculationMethod.dubai.getParameters();
      case PrayerCalcMethodId.moonsightingCommittee:
        return CalculationMethod.moon_sighting_committee.getParameters();
    }
  }

  /// Maps to islamicapi.com `method` query integer for reference verification tests.
  int get islamicApiMethodCode {
    switch (this) {
      case PrayerCalcMethodId.karachi:
        return 1;
      case PrayerCalcMethodId.northAmerica:
        return 2;
      case PrayerCalcMethodId.muslimWorldLeague:
        return 3;
      case PrayerCalcMethodId.ummAlQura:
        return 4;
      case PrayerCalcMethodId.egyptian:
        return 5;
      case PrayerCalcMethodId.kuwait:
        return 9;
      case PrayerCalcMethodId.qatar:
        return 10;
      case PrayerCalcMethodId.singapore:
        return 11;
      case PrayerCalcMethodId.turkey:
        return 13;
      case PrayerCalcMethodId.moonsightingCommittee:
        return 15;
      case PrayerCalcMethodId.dubai:
        return 16;
    }
  }

  String label(String lang) {
    final bn = lang == 'bn';
    switch (this) {
      case PrayerCalcMethodId.karachi:
        return bn
            ? 'ইসলামিক ফাউন্ডেশন / করাচি বিশ্ববিদ্যালয় (১৮°/১৮°)'
            : 'Islamic Foundation BD / Univ. of Islamic Sciences, Karachi (18°/18°)';
      case PrayerCalcMethodId.muslimWorldLeague:
        return bn ? 'মুসলিম ওয়ার্ল্ড লীগ (১৮°/১৭°)' : 'Muslim World League (18°/17°)';
      case PrayerCalcMethodId.ummAlQura:
        return bn
            ? 'উম্মুল কুরা বিশ্ববিদ্যালয়, মক্কা'
            : 'Umm Al-Qura University, Makkah';
      case PrayerCalcMethodId.egyptian:
        return bn
            ? 'মিশরীয় জেনারেল অথরিটি অব সার্ভে'
            : 'Egyptian General Authority of Survey';
      case PrayerCalcMethodId.northAmerica:
        return bn ? 'উত্তর আমেরিকা (ISNA, ১৫°/১৫°)' : 'ISNA — North America (15°/15°)';
      case PrayerCalcMethodId.kuwait:
        return bn ? 'কুয়েত' : 'Kuwait';
      case PrayerCalcMethodId.qatar:
        return bn ? 'কাতার' : 'Qatar';
      case PrayerCalcMethodId.singapore:
        return bn ? 'সিঙ্গাপুর / মালয়েশিয়া (MUIS)' : 'MUIS — Singapore';
      case PrayerCalcMethodId.turkey:
        return bn ? 'দিয়ানেত, তুরস্ক' : 'Diyanet, Turkey';
      case PrayerCalcMethodId.dubai:
        return bn ? 'দুবাই / সংযুক্ত আরব আমিরাত' : 'Dubai / UAE';
      case PrayerCalcMethodId.moonsightingCommittee:
        return bn
            ? 'মুনসাইটিং কমিটি ওয়ার্ল্ডওয়াইড'
            : 'Moonsighting Committee Worldwide';
    }
  }
}

enum AsrJurisprudence { hanafi, shafi }

extension AsrJurisprudenceX on AsrJurisprudence {
  Madhab toAdhanMadhab() =>
      this == AsrJurisprudence.hanafi ? Madhab.hanafi : Madhab.shafi;

  /// Maps to islamicapi.com `school` integer (1 = Shafi, 2 = Hanafi).
  int get islamicApiSchoolCode => this == AsrJurisprudence.hanafi ? 2 : 1;

  String label(String lang) {
    if (lang == 'bn') {
      return this == AsrJurisprudence.hanafi
          ? 'হানাফী মাযহাব (দ্বিগুণ ছায়া — বাংলাদেশে প্রচলিত)'
          : 'শাফিঈ / মালেকী / হাম্বলী (একগুণ ছায়া)';
    }
    return this == AsrJurisprudence.hanafi
        ? 'Hanafi (2× shadow — standard in Bangladesh)'
        : "Shafi'i / Maliki / Hanbali (1× shadow)";
  }
}

enum HighLatRuleId { middleOfTheNight, seventhOfTheNight, twilightAngle }

extension HighLatRuleX on HighLatRuleId {
  HighLatitudeRule toAdhanRule() {
    switch (this) {
      case HighLatRuleId.middleOfTheNight:
        return HighLatitudeRule.middle_of_the_night;
      case HighLatRuleId.seventhOfTheNight:
        return HighLatitudeRule.seventh_of_the_night;
      case HighLatRuleId.twilightAngle:
        return HighLatitudeRule.twilight_angle;
    }
  }

  String label(String lang) {
    final bn = lang == 'bn';
    switch (this) {
      case HighLatRuleId.middleOfTheNight:
        return bn ? 'রাতের মধ্যভাগ' : 'Middle of the Night';
      case HighLatRuleId.seventhOfTheNight:
        return bn ? 'রাতের সপ্তমাংশ' : 'One-Seventh of the Night';
      case HighLatRuleId.twilightAngle:
        return bn ? 'গোধূলি কোণ ভিত্তিক' : 'Twilight Angle';
    }
  }
}

class IslamicConstants {
  /// Classical Nisab thresholds (7.5 tola gold = 87.48 g, 52.5 tola silver = 612.36 g).
  /// Matches islamicapi.com `standard=classical` and South Asian scholarly consensus.
  static const double classicalGoldNisabGrams = 87.48;
  static const double classicalSilverNisabGrams = 612.36;
  static const double gramsPerBhori = 11.664; // 1 bhori / tola = 11.664g
  static const double zakatRate = 0.025; // 2.5%

  /// Kaaba coordinates (Masjid al-Haram, Makkah).
  static const double kaabaLatitude = 21.422487;
  static const double kaabaLongitude = 39.826206;

  /// Supported currencies with country code defaults.
  static const List<String> supportedCurrencies = [
    'BDT',
    'USD',
    'SAR',
    'AED',
    'GBP',
    'EUR',
    'INR',
    'PKR',
    'MYR',
  ];

  static String defaultCurrencyForCountry(String? countryCode) {
    switch (countryCode?.toUpperCase()) {
      case 'BD':
        return 'BDT';
      case 'SA':
        return 'SAR';
      case 'AE':
        return 'AED';
      case 'GB':
        return 'GBP';
      case 'IN':
        return 'INR';
      case 'PK':
        return 'PKR';
      case 'MY':
        return 'MYR';
      case 'US':
      case 'CA':
        return 'USD';
      default:
        return 'BDT';
    }
  }

  static PrayerCalcMethodId defaultMethodForCountry(String? countryCode) {
    switch (countryCode?.toUpperCase()) {
      case 'BD':
      case 'PK':
      case 'IN':
      case 'AF':
        return PrayerCalcMethodId.karachi;
      case 'SA':
        return PrayerCalcMethodId.ummAlQura;
      case 'AE':
        return PrayerCalcMethodId.dubai;
      case 'KW':
        return PrayerCalcMethodId.kuwait;
      case 'QA':
        return PrayerCalcMethodId.qatar;
      case 'SG':
      case 'MY':
        return PrayerCalcMethodId.singapore;
      case 'TR':
        return PrayerCalcMethodId.turkey;
      case 'EG':
        return PrayerCalcMethodId.egyptian;
      case 'US':
      case 'CA':
        return PrayerCalcMethodId.northAmerica;
      default:
        return PrayerCalcMethodId.muslimWorldLeague;
    }
  }

  static AsrJurisprudence defaultMadhabForCountry(String? countryCode) {
    switch (countryCode?.toUpperCase()) {
      case 'BD':
      case 'PK':
      case 'IN':
      case 'AF':
      case 'TR':
        return AsrJurisprudence.hanafi;
      default:
        return AsrJurisprudence.shafi;
    }
  }

  static int defaultHijriAdjustmentForCountry(String? countryCode) {
    switch (countryCode?.toUpperCase()) {
      case 'BD':
      case 'IN':
      case 'PK':
        return -1;
      default:
        return 0;
    }
  }

  /// Built-in preset cities (8 Bangladesh divisions + key international hubs)
  /// so users NEVER get silently forced to Dhaka if GPS is off.
  static const List<PresetCity> presetCities = [
    PresetCity(
      id: 'bd_dhaka',
      nameEn: 'Dhaka',
      nameBn: 'ঢাকা',
      countryEn: 'Bangladesh',
      countryBn: 'বাংলাদেশ',
      countryCode: 'BD',
      latitude: 23.8103,
      longitude: 90.4125,
      utcOffsetMinutes: 360,
    ),
    PresetCity(
      id: 'bd_chattogram',
      nameEn: 'Chattogram',
      nameBn: 'চট্টগ্রাম',
      countryEn: 'Bangladesh',
      countryBn: 'বাংলাদেশ',
      countryCode: 'BD',
      latitude: 22.3569,
      longitude: 91.7832,
      utcOffsetMinutes: 360,
    ),
    PresetCity(
      id: 'bd_sylhet',
      nameEn: 'Sylhet',
      nameBn: 'সিলেট',
      countryEn: 'Bangladesh',
      countryBn: 'বাংলাদেশ',
      countryCode: 'BD',
      latitude: 24.8949,
      longitude: 91.8687,
      utcOffsetMinutes: 360,
    ),
    PresetCity(
      id: 'bd_rajshahi',
      nameEn: 'Rajshahi',
      nameBn: 'রাজশাহী',
      countryEn: 'Bangladesh',
      countryBn: 'বাংলাদেশ',
      countryCode: 'BD',
      latitude: 24.3745,
      longitude: 88.6042,
      utcOffsetMinutes: 360,
    ),
    PresetCity(
      id: 'bd_khulna',
      nameEn: 'Khulna',
      nameBn: 'খুলনা',
      countryEn: 'Bangladesh',
      countryBn: 'বাংলাদেশ',
      countryCode: 'BD',
      latitude: 22.8456,
      longitude: 89.5403,
      utcOffsetMinutes: 360,
    ),
    PresetCity(
      id: 'bd_barishal',
      nameEn: 'Barishal',
      nameBn: 'বরিশাল',
      countryEn: 'Bangladesh',
      countryBn: 'বাংলাদেশ',
      countryCode: 'BD',
      latitude: 22.7010,
      longitude: 90.3535,
      utcOffsetMinutes: 360,
    ),
    PresetCity(
      id: 'bd_rangpur',
      nameEn: 'Rangpur',
      nameBn: 'রংপুর',
      countryEn: 'Bangladesh',
      countryBn: 'বাংলাদেশ',
      countryCode: 'BD',
      latitude: 25.7439,
      longitude: 89.2752,
      utcOffsetMinutes: 360,
    ),
    PresetCity(
      id: 'bd_mymensingh',
      nameEn: 'Mymensingh',
      nameBn: 'ময়মনসিংহ',
      countryEn: 'Bangladesh',
      countryBn: 'বাংলাদেশ',
      countryCode: 'BD',
      latitude: 24.7471,
      longitude: 90.4203,
      utcOffsetMinutes: 360,
    ),
    PresetCity(
      id: 'bd_cumilla',
      nameEn: 'Cumilla',
      nameBn: 'কুমিল্লা',
      countryEn: 'Bangladesh',
      countryBn: 'বাংলাদেশ',
      countryCode: 'BD',
      latitude: 23.4607,
      longitude: 91.1809,
      utcOffsetMinutes: 360,
    ),
    PresetCity(
      id: 'bd_bogura',
      nameEn: 'Bogura',
      nameBn: 'বগুড়া',
      countryEn: 'Bangladesh',
      countryBn: 'বাংলাদেশ',
      countryCode: 'BD',
      latitude: 24.8481,
      longitude: 89.3730,
      utcOffsetMinutes: 360,
    ),
    PresetCity(
      id: 'sa_makkah',
      nameEn: 'Makkah',
      nameBn: 'মক্কা',
      countryEn: 'Saudi Arabia',
      countryBn: 'সৌদি আরব',
      countryCode: 'SA',
      latitude: 21.4225,
      longitude: 39.8262,
      utcOffsetMinutes: 180,
    ),
    PresetCity(
      id: 'sa_madinah',
      nameEn: 'Madinah',
      nameBn: 'মদিনা',
      countryEn: 'Saudi Arabia',
      countryBn: 'সৌদি আরব',
      countryCode: 'SA',
      latitude: 24.4672,
      longitude: 39.6111,
      utcOffsetMinutes: 180,
    ),
    PresetCity(
      id: 'in_kolkata',
      nameEn: 'Kolkata',
      nameBn: 'কলকাতা',
      countryEn: 'India',
      countryBn: 'ভারত',
      countryCode: 'IN',
      latitude: 22.5726,
      longitude: 88.3639,
      utcOffsetMinutes: 330,
    ),
    PresetCity(
      id: 'gb_london',
      nameEn: 'London',
      nameBn: 'লন্ডন',
      countryEn: 'United Kingdom',
      countryBn: 'যুক্তরাজ্য',
      countryCode: 'GB',
      latitude: 51.5074,
      longitude: -0.1278,
      utcOffsetMinutes: 0,
    ),
    PresetCity(
      id: 'my_kualalumpur',
      nameEn: 'Kuala Lumpur',
      nameBn: 'কুয়ালালামপুর',
      countryEn: 'Malaysia',
      countryBn: 'মালয়েশিয়া',
      countryCode: 'MY',
      latitude: 3.1390,
      longitude: 101.6869,
      utcOffsetMinutes: 480,
    ),
    PresetCity(
      id: 'us_newyork',
      nameEn: 'New York',
      nameBn: 'নিউ ইয়র্ক',
      countryEn: 'United States',
      countryBn: 'যুক্তরাষ্ট্র',
      countryCode: 'US',
      latitude: 40.7128,
      longitude: -74.0060,
      utcOffsetMinutes: -300,
    ),
    PresetCity(
      id: 'ca_toronto',
      nameEn: 'Toronto',
      nameBn: 'টরন্টো',
      countryEn: 'Canada',
      countryBn: 'কানাডা',
      countryCode: 'CA',
      latitude: 43.6532,
      longitude: -79.3832,
      utcOffsetMinutes: -300,
    ),
  ];
}

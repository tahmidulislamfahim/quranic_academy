# Quranic Academy: Plan for Content, Accuracy and Design

> Prepared: 27 Dec 2026. Covers the codebase at commit `7e891e9`.
> Every API fact below comes from a live request made on 27 Dec 2026, not from memory.

---

## 0. TL;DR

| Area | Finding |
|---|---|
| The email (IslamHouse / QuranEnc / HadeethEnc) | Real and useful. All three APIs are **public with no login needed**, so no account credentials are required. |
| What the app does today | One screen: prayer times, Hijri date, Qibla compass, prohibited times, fasting time, Zakat nisab. |
| What the app lacks | **No Quran and no Hadith**, despite the name "Quranic Academy". There are **25 missing features** (§3). |
| Accuracy problems in current code | **12 issues** (§2). Two are serious: (1) **the Asr time shown follows the Shafi'i method while the code intends Hanafi.** In Dhaka today that puts Asr at 14:59 instead of 15:44, a 45-minute gap. (2) **Made-up prayer times are shown with no warning when the API fails.** |
| Recommended order | Fix accuracy first, then rebuild the architecture, then add Quran, Hadith, worship tools, the Library and polish (§7). |

---

## 1. Analysis of the email

**Sender:** Abdullah Radman, IslamHouse.com team (Islamic Content Service Association in Languages).
**Offer:** Free content for developers, on the condition that the source is credited. They also invite you to become a partner and ask you to reply with your **project name and needs**.

### What I verified live

| Service | Endpoint base | Auth | Bangla? | Verified data |
|---|---|---|---|---|
| **QuranEnc** (Quran translations) | `https://quranenc.com/api/v1` | None | Yes: `bengali_rwwad` v1.1.4 (Rowwad Translation Center) | 78 translations. Each ayah has `arabic_text`, `translation`, `footnotes`. Full **SQLite / CSV / XML / Excel** downloads exist, with `version` and `last_update` fields that can drive update checks. |
| **HadeethEnc** (Hadith + explanation) | `https://hadeethenc.com/api/v1` | None | Yes: `bn` | Category tree, paged lists, search, single hadith with `hadeeth`, `hadeeth_ar`, `explanation`, `hints` (benefits), `words_meanings_ar`, `grade` (e.g. সহীহ), `attribution` (e.g. সহীহ বুখারী ও মুসলিম). |
| **IslamHouse** (books, articles, audio, video, fatwa) | `https://api3.islamhouse.com/v3/{key}/...` | **Public key** `paV29H2gm56kvLP` (published in their docs) | Yes: `bn` | Books list returns title, cover image, authors and PDF attachments. |

**Licence terms (HadeethEnc, and QuranEnc in the same spirit):**
- Credit the source.
- Do not change the text or its meaning.
- Offline storage is allowed.
- Commercial apps are allowed **only if the content is not put behind a paywall.**

> [!IMPORTANT]
> **No login is needed.** None of these APIs needs your email or password. If your dev.islamiccontent.org dashboard shows a *personal* API key, copy it yourself into a `--dart-define` value (§6.6). Never paste a password into chat, code or commits.

> [!NOTE]
> **Bangla translation availability:** `bengali_zakaria` (Dr. Abu Bakr Zakaria) still answers on the API, but it is **not in the official list** (`/translations/list/bn` returns only `bengali_rwwad`). Use only listed translations until the IslamHouse team confirms `bengali_zakaria` is supported. That question is in the reply draft (§9).

---

## 2. Accuracy and correctness issues in the current code (fix first)

These matter most because users act on this information for their worship.

| # | Severity | Issue | Evidence | Fix |
|---|---|---|---|---|
| **B1** | Critical | **Asr follows the wrong madhab.** The controller calls `fetchPrayer` with `school=2` (Hanafi, the default). It then calls `PrayerService.getPrayerTimes`, which calls the API **again** with `school: 1` (Shafi'i), and **that second result is what the screen shows.** Both responses write to the same cache key, so the offline Asr depends on which request finished last. | [prayer_service.dart L14-19](file:///f:/Flutter/quranic_academy/lib/services/prayer_service.dart#L14-L19), [api_service.dart L14-19](file:///f:/Flutter/quranic_academy/lib/services/api_service.dart#L14-L19), [home_controller.dart L303-315](file:///f:/Flutter/quranic_academy/lib/controllers/home_controller.dart#L303-L315). Live, Dhaka 27 Dec: Hanafi **15:44** vs Shafi'i **14:59**. | Make one prayer-time source with a single madhab value taken from the user's settings. Remove the duplicate call. |
| **B2** | Critical | **Made-up fallback prayer times.** If the API fails, fixed times (05:00, 06:20, 12:30…) are shown as if they were real. | [prayer_service.dart L25-39](file:///f:/Flutter/quranic_academy/lib/services/prayer_service.dart#L25-L39) | Never show invented times. Calculate them **on the device** (§4.1), so the network is no longer needed for prayer times at all. |
| **B3** | High | **Silent fallback to Dhaka.** If GPS fails, Dhaka's times are shown wherever the user is, with only a snackbar. | [location_service.dart](file:///f:/Flutter/quranic_academy/lib/services/location_service.dart) | Ask the user to choose a city or enter coordinates. Show the active location on every time-related screen. |
| **B4** | High | **Stale cache shown as today.** Cached times are put on *today's* date even if they were saved days ago, and so is the Hijri date. The only safeguard is a "6h old" snackbar. | [home_controller.dart L52-70](file:///f:/Flutter/quranic_academy/lib/controllers/home_controller.dart#L52-L70) | Calculate locally. If the API is used, cache a whole month (`date=YYYY-MM`) and pick the row matching today's date. |
| **B5** | High | **The fasting API response is never actually read.** The real response shape is `data.fasting[0].time.sahur / iftar`, but the parser looks for keys `imsak/fajr/start…` at the top level. It always falls back to Fajr→Maghrib and gets the right result by coincidence. `white_days` (Ayyam al-Bid) is ignored. | [home_controller.dart L383-460](file:///f:/Flutter/quranic_academy/lib/controllers/home_controller.dart#L383-L460) plus the live response | Typed models. Label times clearly: "Sehri ends (Fajr begins)" and "Iftar (Maghrib)". Show a separate "Imsak (precaution)" line. |
| **B6** | High | **The calculation method is hard-coded to 3 (Muslim World League).** Bangladesh's Islamic Foundation uses the Karachi convention (Fajr 18°, Isha 18°), which is method 1. MWL uses Isha 17°, so Isha differs by a few minutes. | [api_service.dart L18](file:///f:/Flutter/quranic_academy/lib/services/api_service.dart#L18), [prayer_service.dart L17](file:///f:/Flutter/quranic_academy/lib/services/prayer_service.dart#L17) | Choose a default per country (BD → Karachi + Hanafi) and let the user change it in Settings. |
| **B7** | High | **No Hijri adjustment control.** The API quietly applied `shift: -1` for Bangladesh. The user cannot see or change it, and the screen never says the date may differ from the local moon-sighting announcement. | live response `hijri.shift = -1` | Add a Hijri adjustment setting (−2…+2), show the method used, and add a disclaimer. |
| **B8** | Medium | **Inconsistent Zakat nisab.** The API (`classical`) returns gold **87.48 g** / silver **612.36 g**, but the offline fallback text says **85 g / 595 g**. The currency is fixed to BDT for every country. The price date (`updated_at`) is not shown. It is only a nisab value, not a calculator. | [zakat_service.dart L9-10, L95](file:///f:/Flutter/quranic_academy/lib/services/zakat_service.dart#L9-L10) | Use one documented standard, show the price date, choose currency by location, and build a real calculator (§4.6). |
| **B9** | Medium | **The prayer list shows raw API keys** (`FIRSTTHIRD`, `LASTTHIRD`, `MIDNIGHT`, `SUNSET` plus `MAGHRIB`, `IMSAK`) in capitals, without explanation. There is no current or next prayer, and Sunrise is not marked as "not a prayer time". | [prayer_card.dart](file:///f:/Flutter/quranic_academy/lib/views/widgets/prayer_card.dart) | Show a fixed, ordered list of localized names. Put the optional times in a separate "Night & extra times" section. |
| **B10** | Medium | **Qibla compass limits.** It does not correct for magnetic declination (the API bearing is from true north, the phone gives magnetic north). It gives no calibration prompt. If the phone has no compass sensor, the needle silently shows a fixed angle. It also needs the internet. | [qibla_compass.dart](file:///f:/Flutter/quranic_academy/lib/views/widgets/compass/qibla_compass.dart) | Calculate the bearing on the device (great-circle formula), add a declination correction, a calibration hint, an accuracy indicator, a "no sensor" state and haptic feedback when aligned. |
| **B11** | Medium | **Errors are swallowed.** More than 30 bare `catch (_) {}` blocks hide failures. Location permission is requested twice. The app opens system location settings without asking. `Get.put` is called inside `build`. The offline and online parsing code is copied twice in a 488-line controller. | [home_controller.dart](file:///f:/Flutter/quranic_academy/lib/controllers/home_controller.dart) | Restructure (§5): typed models, repositories, a Result/error type, logging, one permission flow. |
| **B12** | Low | **Housekeeping.** The default widget test (counter test) is broken. `flutter analyze` reports 17 lint warnings. Online status is checked only by pinging Google. The app bar says "Islamic Times" but the app is "Quranic Academy". The pubspec description is the template text. | [widget_test.dart](file:///f:/Flutter/quranic_academy/test/widget_test.dart) | Write real tests, set up CI, use `connectivity_plus` and treat an actual request failure as offline, and use the same name everywhere. |

> [!NOTE]
> `lib/secrets.dart` is in `.gitignore` and was **never committed** (checked with `git log --all`), which is good. The islamicapi.com key is still compiled into the APK and can be extracted. That is another reason to calculate prayer times on the device.

---

## 3. Missing features (25)

**P0** = needed for a trustworthy v2 · **P1** = high value · **P2** = nice to have

### A. Content from the IslamHouse family (11)
| # | Feature | Source | Priority |
|---|---|---|---|
| 1 | **Quran reader**: surah list, juz/hizb navigation, Uthmani Arabic | QuranEnc `arabic_text` checked against the Tanzil/KFGQPC Uthmani text | P0 |
| 2 | **Translations**: Bangla (Rowwad), English (Saheeh Intl / Rowwad), with footnotes and a translation switcher | QuranEnc | P0 |
| 3 | **Quran search** (Arabic without diacritics, plus translation) | Local SQLite FTS5 | P1 |
| 4 | **Bookmarks, last read, khatm progress** | Local DB | P0 |
| 5 | **Recitation audio** (per ayah, repeat, reciter choice) | QuranEnc has `audio_path` (null for Bangla) → use a licensed recitation source (e.g. EveryAyah / mp3quran) after confirming the licence | P1 |
| 6 | **Hadith encyclopedia**: category tree; hadith detail with Arabic, translation, explanation, benefits, word meanings, **grade and source** | HadeethEnc | P0 |
| 7 | **Hadith search and favourites** | HadeethEnc `/hadeeths/search` plus local FTS | P1 |
| 8 | **IslamHouse library**: Bangla books (PDF), articles, audio lectures, videos, fatwas | IslamHouse API v3 | P1 |
| 9 | **Offline content packs** with version checks and auto-update | QuranEnc SQLite plus `version`/`last_update`; HadeethEnc SQLite downloads | P0 |
| 10 | **Share an ayah or hadith** (text or image card) with the credit attached automatically | — | P2 |
| 11 | **Ayah of the day / Hadith of the day** on Home | Local DB, chosen deterministically from the date | P1 |

### B. Worship tools (9)
| # | Feature | Priority |
|---|---|---|
| 12 | **Adhan and prayer reminders**: per-prayer on/off, a reminder X minutes before, Sehri and Iftar alarms, adhan sound | P0 |
| 13 | **Next prayer with live countdown** and highlighting of the current prayer | P0 |
| 14 | **Monthly prayer timetable** (export/print as PDF) | P1 |
| 15 | **Ramadan and fasting calendar**: Sehri/Iftar for 30 days, white days (13–15), Monday/Thursday reminders | P1 |
| 16 | **Full Zakat calculator** | P1 |
| 17 | **Tasbih counter** with dhikr presets, haptics and history | P2 |
| 18 | **Duas and adhkar** (morning/evening, after salah, daily) from a verified source only (e.g. Hisn al-Muslim in Bangla on IslamHouse; availability to be confirmed) | P1 |
| 19 | **Hijri calendar** with Islamic events, the user's adjustment applied | P1 |
| 20 | **Manual location**: city search, saved locations, travel mode | P0 |

### C. Platform (5)
| # | Feature | Priority |
|---|---|---|
| 21 | **Settings**: calculation method, madhab, high-latitude rule, Hijri adjustment, per-prayer minute adjustments, language, theme, Arabic and translation font size | P0 |
| 22 | **Bangla and English localization**, including Bangla numerals and Bangla prayer names | P0 |
| 23 | **Onboarding**: language → location → method/madhab → notifications | P0 |
| 24 | **Home-screen widget** (next prayer and countdown) | P2 |
| 25 | **About and Attribution page**, licences, and a "Report an error" button | P0 (required by the content terms) |

---

## 4. How each major feature will be built

### 4.1 Prayer times: calculated on the device, checked against references
- **Engine:** the open-source [`adhan`](https://pub.dev/packages/adhan) package, a Dart port of Batoul Apps' widely used Adhan library. It is deterministic, works offline, needs no API key and has no stale cache.
- **Defaults by country:** BD/IN/PK → `karachi` + `hanafi`. Saudi Arabia → `ummAlQura`. Everywhere else → `muslimWorldLeague` + `shafi`. The user can always change these.
- **Per-prayer minute offsets** (−10…+10), so users can match their local mosque or the Islamic Foundation calendar.
- **High-latitude rule** (middle of night / seventh of night / twilight angle) for users abroad.
- **Time zone:** use `flutter_timezone` + `timezone` and compute in the *location's* time zone, not just the phone's.
- **islamicapi.com becomes optional:** use it for the nisab gold/silver price, and in the test suite as a second source to check the local results.
- **Verification (required before release):** an automated test compares local results with
  1. the islamicapi.com month endpoint and
  2. the published Islamic Foundation Bangladesh timetable,

  for 8 BD divisional cities plus 4 international cities (Makkah, London, Kuala Lumpur, Toronto), across 12 months. **Tolerance ±1 minute.** Any larger difference fails CI.

### 4.2 Quran module
1. **Data:** on first launch, or bundled, download `bengali_rwwad.sqlite` and an English translation from QuranEnc (`database_url`). Keep `{key, version, last_update, sha256}` in a `content_versions` table.
2. **Arabic text as the source of truth:** bundle the **Tanzil Uthmani** (or KFGQPC Hafs) text, which may be copied verbatim with credit. A CI test checks that QuranEnc `arabic_text` matches it for all **6,236 ayahs**, ignoring only Unicode normalization differences.
3. **Integrity tests:** 114 surahs; ayah counts per surah equal the standard Hafs counts; no empty translations; SHA-256 of the bundled DB checked when it loads.
4. **Rendering:**
   - Arabic font: **KFGQPC Uthmanic Script HAFS** or **Amiri Quran** (OFL licence).
   - Bangla font: **Noto Serif/Sans Bengali** or **Hind Siliguri**.
   - Text runs right-to-left with ayah-end markers.
   - A golden test checks that no glyphs fail to render (no empty boxes) on a sample of difficult ayahs.
5. **Footnotes:** QuranEnc returns simple HTML (`<b>`). Render it through a safe allowlist (`b`, `i`, `br`, `sup`) and never through a WebView.
6. **Updates:** check `/translations/list` every week. If `last_update` is newer, show "Translation updated, download?" and keep the old DB until the new one passes integrity checks.
7. **UI:** surah list (Arabic name, Bangla name, meaning, Makki/Madani, ayah count), reader (Arabic plus translation on/off), juz index, bookmarks, last read, search, adjustable font size, a "translation only" mode and a "Read from mushaf page" option later.

### 4.3 Hadith module
- **Online first, with caching:** `categories/roots` → `categories/list` → `hadeeths/list` (paged) → `hadeeths/one`. Cache every hadith opened. Offer the **full Bangla SQLite pack** from the HadeethEnc downloads page for offline use.
- **Detail screen (fixed order):**
  1. Grade badge: green for সহীহ, a different colour for হাসান, and so on. Values are mapped exactly as returned, never interpreted by us.
  2. Arabic text (`hadeeth_ar`)
  3. Bangla translation
  4. Source (`attribution`)
  5. Explanation (`explanation`)
  6. Benefits (`hints`)
  7. Word meanings (Arabic)
  8. "Source: HadeethEnc.com" with a link
- **Search:** the API search when online, local FTS when offline. **Favourites** stored locally.

### 4.4 IslamHouse library
- `main/books|articles|audios|videos|fatwa/bn/bn/{page}/{limit}/json` → a list with covers → `get-item/{id}/bn/json` for detail.
- **Books:** in-app PDF viewer (`pdfx`) with download-for-offline. **Audio:** `just_audio` + `audio_service` for background playback. **Video:** open in an external player or YouTube.
- Always show the author/translator from `prepared_by` and credit IslamHouse.
- Put the API key in `--dart-define=ISLAMHOUSE_KEY=...` and fall back to the public key.

### 4.5 Notifications and adhan
- `flutter_local_notifications` + `timezone`. Schedule a rolling **7 days** of alarms and reschedule on app open, at midnight, after a reboot (`RECEIVE_BOOT_COMPLETED`) and when settings change.
- **Android:**
  - `POST_NOTIFICATIONS` (Android 13+)
  - `SCHEDULE_EXACT_ALARM` (Android 12+), with a settings deep-link if the user denies it
  - a notification channel per prayer
  - a custom adhan sound in `res/raw`
  - battery-optimization guidance for Xiaomi and Oppo phones
- **iOS:** at most 64 pending notifications, so schedule about 5 days × 6 events. The adhan sound file must be under 30 seconds.
- **Extras:** a "Pre-reminder 10 min", Sehri alarm, Iftar alarm, and Jumu'ah reminder.

### 4.6 Zakat calculator
- **Inputs:** cash in hand and in the bank, gold (grams or bhori/tola, with karat), silver, business stock, money owed to you that you expect to receive, investments. **Minus** debts due now.
- **Nisab basis:** user choice of **silver** (the more cautious option, common in Hanafi fatwas in South Asia) or **gold**. Weights follow the API's classical standard: **87.48 g gold / 612.36 g silver**, which is 7.5 and 52.5 tola.
- Show the **price source and date** (`updated_at`), let the user enter today's local price manually, and apply **2.5%**.
- A clear disclaimer ("For guidance; consult a qualified scholar for your specific case"). **The logic must be reviewed by a scholar before release** (§6.4).

### 4.7 Qibla
- Bearing to the Kaaba (21.4225° N, 39.8262° E) using the great-circle formula, calculated offline.
- Correct the phone's magnetic heading to true north with the World Magnetic Model declination for the location.
- Calibration animation (figure-8) when the sensor reports low accuracy. A "No compass sensor" state that shows the bearing in degrees instead.
- Haptic feedback plus a green ring when within ±3°, replacing the repeated snackbar.

### 4.8 Hijri date
- Use the API or the local Umm al-Qura conversion, **plus the user's adjustment** (default for BD = −1, which matches what the API applied).
- Label: "Hijri date is calculated; local moon-sighting may differ by ±1 day."
- Islamic events (Ramadan start, Eid, Ashura, Arafah, and others) computed from the *adjusted* date.

---

## 5. Target architecture

Keep **GetX**, since it is already in use, to avoid a full rewrite. Reorganize the code by feature.

```mermaid
flowchart TD
  UI["Views: Home, Quran, Hadith, Library, Prayer, Qibla, Zakat, Settings"] --> C["GetX Controllers (one per feature)"]
  C --> R["Repositories"]
  R --> L["Local: SQLite (drift) + SharedPreferences"]
  R --> N["Remote: QuranEnc, HadeethEnc, IslamHouse, islamicapi"]
  C --> E["Engines: adhan prayer calc, Qibla, Hijri, Zakat"]
  S["Services: Notifications, Location, Connectivity, Audio"] --> C
```

```
lib/
  core/        (theme, l10n, router, result type, logger, constants, attribution)
  data/        (db (drift), api clients, models (json_serializable), repositories)
  features/
    home/  prayer/  qibla/  quran/  hadith/  library/
    zakat/ tasbih/  duas/   calendar/ settings/ onboarding/ about/
  services/    (notification_service, location_service, connectivity_service, audio_service)
```

**Packages to add:**
- Core: `adhan`, `drift` + `sqlite3_flutter_libs`, `json_serializable`, `connectivity_plus`
- Notifications and time zones: `flutter_local_notifications`, `timezone`, `flutter_timezone`
- Media: `just_audio`, `audio_service`, `pdfx`, `cached_network_image`
- Utilities: `url_launcher`, `share_plus`, `home_widget`
- Localization: `flutter_localizations` with ARB files
- Testing: `mocktail` (dev)

---

## 6. Content integrity protocol

1. **No changes to religious text.** Quran, translations and hadith are shown exactly as received. No trimming, no machine translation, no AI summaries, no editing by users.
2. **The source is always visible.** Every ayah or hadith screen shows the translator or source, the version, and a link. A dedicated **Attribution** page lists QuranEnc, HadeethEnc, IslamHouse, Tanzil/KFGQPC and the fonts.
3. **Verified Arabic.** The Arabic Quran text is checked against Tanzil/KFGQPC in CI (all 6,236 ayahs). The bundled DBs are checksum-verified.
4. **Scholar review gate.** Before each release, a qualified person signs off on:
   - the prayer-time defaults
   - the Hijri rule
   - the Zakat logic
   - the dua sources
   - the hadith grade display

   Record each sign-off in `docs/REVIEW_LOG.md`.
5. **Report an error.** A button on every ayah and hadith opens a pre-filled email or form, and also points to QuranEnc's own suggestion system so translation issues reach the translators.
6. **Secrets and keys:** use `--dart-define` and a `.env` file that is not committed. Never commit passwords.
7. **No paywall on content.** This is required by the terms. Avoid ads on Quran and Hadith screens.
8. **Freshness:** weekly version checks for content and a daily refresh of the nisab price, always showing the "as of" time.

---

## 7. Roadmap (phases)

```mermaid
flowchart LR
  P1["Phase 1: Accuracy fixes"] --> P2["Phase 2: Architecture + Settings + l10n"]
  P2 --> P3["Phase 3: Quran"]
  P3 --> P4["Phase 4: Hadith"]
  P4 --> P5["Phase 5: Worship tools + Notifications"]
  P5 --> P6["Phase 6: Library + polish + release"]
```

### Phase 1: Accuracy fixes (B1–B8), highest priority
- [x] Replace the API prayer source with on-device `adhan` calculation. Defaults: BD → Karachi + Hanafi.
- [x] Delete the made-up fallback times. Remove the silent Dhaka fallback and add manual city selection.
- [x] Parse `fasting` correctly (`data.fasting[].time.sahur/iftar`) and add `white_days`.
- [x] Single nisab standard (87.48 g / 612.36 g), show the `updated_at` price date, currency by country.
- [x] Hijri adjustment setting and disclaimer.
- [x] Ordered, localized prayer list. Mark Sunrise as "not a prayer time".
- [x] Reference-comparison tests (§4.1) passing in CI.

### Phase 2: Foundation
- [x] Feature-first restructure, typed models, repositories, removal of the bare `catch (_) {}` blocks, logger.
- [x] Settings screen, Onboarding, Bangla/English localization, Bangla numerals.
- [x] New theme (§8), bottom navigation, Material 3.
- [ ] GitHub Actions: `flutter analyze` (0 warnings), `flutter test`, build APK.

### Phase 3: Quran (features 1–4, 9, 11)
- [x] QuranEnc SQLite download/bundle, `content_versions`, integrity tests, Tanzil cross-check.
- [x] Surah/Juz lists, reader, translation switcher, footnotes, bookmarks, last read, search, Ayah of the day.

### Phase 4: Hadith (features 6, 7)
- [x] Category browser, list, detail screen in the fixed order, search, favourites, offline Bangla pack, Hadith of the day.

### Phase 5: Worship tools (12–20)
- [x] Notifications and adhan, live next-prayer countdown, monthly timetable with PDF export, Ramadan calendar, Zakat calculator, Tasbih, Duas, Hijri calendar, improved Qibla screen.

### Phase 6: Library and release (5, 8, 10, 24, 25)
- [ ] IslamHouse library (books/PDF, audio, video, articles, fatwa), recitation audio, share cards, home widget, Attribution/About.
- [ ] Scholar review sign-off. Accessibility pass. Play Store listing that credits the sources.

---

## 8. Design improvements

| Today | Proposed |
|---|---|
| A single long scrolling page | **Bottom navigation:** Home · Quran · Hadith · Library · More (Prayer timetable, Qibla, Zakat, Tasbih, Duas, Calendar, Settings) |
| Generic blue/indigo gradient | An **Islamic palette:** deep emerald/teal (`#0F5E4F`-ish) with warm gold accents (`#C8A24A`), built with `ColorScheme.fromSeed` (Material 3), plus a subtle geometric pattern in the header. A proper dark mode (the current `white10` cards look washed out). |
| Noto Sans only | **Three fonts:** UI font (Noto Sans Bengali / Hind Siliguri), Quran font (KFGQPC Hafs / Amiri Quran), Arabic hadith font (Amiri / Noto Naskh Arabic). Each size adjustable by the user. |
| Full-screen spinner, repeated snackbars | Skeleton loaders, pull-to-refresh, error states inside each card with a Retry button, and one small "Offline, data as of …" banner |
| Home: unordered cards | **Hero card:** current prayer, *next prayer with live countdown*, Hijri and Gregorian dates, location chip. Below it a horizontal timeline of the 5 prayers, then a quick-action grid (Quran, Hadith, Qibla, Tasbih, Zakat, Duas), Ayah of the day, Hadith of the day, and a "Continue reading" card. |
| Qibla inside a card | Full-screen Qibla with a Kaaba icon on the dial, an accuracy indicator, a calibration hint and haptics |
| Raw API keys in the prayer card | Localized names (ফজর, যোহর, আসর, মাগরিব, এশা), icons, highlighting of the current/next prayer, prohibited times shown inline in a muted colour |
| Title "Islamic Times" | Consistent "Quranic Academy" branding, splash screen, adaptive icon |
| — | Accessibility: semantic labels, support for 200% text scaling, contrast at least 4.5:1, correct RTL for Arabic |

---

## 9. Draft reply to IslamHouse (Bangla)

> **বিষয়: Re: Quranic Academy — অংশীদারিত্ব ও কনটেন্ট ব্যবহারের অনুরোধ**
>
> ওয়া আলাইকুমুস সালাম ওয়া রাহমাতুল্লাহি ওয়া বারাকাতুহ,
>
> প্রিয় ভাই আব্দুল্লাহ রাদমান,
>
> আপনার আন্তরিক বার্তা ও উদার প্রস্তাবের জন্য জাযাকাল্লাহু খাইরান। আমার প্রকল্পের নাম **Quranic Academy** — একটি ফ্রি Flutter মোবাইল অ্যাপ (Android/iOS), যার মূল লক্ষ্য বাংলাভাষী মুসলিমদের জন্য কুরআন, হাদীস, সালাতের সময়, কিবলা ও যাকাতের নির্ভরযোগ্য তথ্য এক জায়গায় দেওয়া। অ্যাপের কনটেন্ট কখনো পেওয়ালের পেছনে থাকবে না।
>
> আমরা যা ব্যবহার করতে চাই:
> 1. **QuranEnc** — `bengali_rwwad` ও ইংরেজি অনুবাদ (SQLite, অফলাইন ব্যবহারের জন্য), প্রতিটি আয়াতে উৎস ও সংস্করণ উল্লেখসহ।
> 2. **HadeethEnc** — বাংলা হাদীস, ব্যাখ্যা, শিক্ষা, মান (grade) ও উৎস (SQLite অফলাইন প্যাকসহ)।
> 3. **IslamHouse** — বাংলা বই, প্রবন্ধ, অডিও ও ভিডিও।
>
> কয়েকটি প্রশ্ন:
> - `bengali_zakaria` (ড. আবু বকর মুহাম্মাদ যাকারিয়া) অনুবাদটি API-তে পাওয়া যায় কিন্তু তালিকায় নেই — এটি কি ব্যবহারযোগ্য/সমর্থিত?
> - বাংলায় কোনো তাফসীর (যেমন আল-মুখতাসার) API বা ডাউনলোডে পাওয়া যাবে কি?
> - অনুমোদিত কুরআন তিলাওয়াতের অডিও উৎস সম্পর্কে আপনাদের কোনো পরামর্শ আছে কি?
> - IslamHouse API-এর জন্য পাবলিক কী ব্যবহার করব, নাকি আলাদা কী প্রয়োজন?
> - উৎস উল্লেখের নির্দিষ্ট কোনো ফরম্যাট/লোগো নির্দেশিকা আছে কি? এবং অনুবাদ আপডেট হলে জানার কোনো উপায় (ওয়েবহুক/মেইলিং লিস্ট) আছে কি?
>
> IslamHouse-এর অংশীদার হতে পারলে আমি আনন্দিত হব, ইনশাআল্লাহ।
>
> জাযাকুমুল্লাহু খাইরান,
> S. M. Tahmidul Islam
> tahmidulislamfahim@gmail.com · https://github.com/tahmidulislamfahim/quranic_academy

---

## 10. Decisions needed from you

1. **Default fiqh settings:** BD default Karachi + **Hanafi**. Confirm, or should the madhab be asked at onboarding?
2. **Quran data:** bundle it in the APK (larger app, works offline right away) or download on first launch (smaller APK)?
3. **Recitation audio source**, after the licence is confirmed.
4. **Who will do the scholar review** before release?
5. **Monetization:** free with no ads is recommended. If ads are added, never on Quran or Hadith screens, and never paywall the content.

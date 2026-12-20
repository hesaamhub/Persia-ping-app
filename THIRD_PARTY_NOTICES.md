# Third-Party Open-Source Notices (`flutter_app/`)

This Android client (`flutter_app/`) is licensed under the **GNU General Public
License v3.0 (GPL-3.0)** (see [`LICENSE`](./LICENSE)). It bundles or links
against the third-party software and font assets listed below.

---

## 1. VPN Tunnel Core

### sing-box (`libbox.aar`)
- **Upstream project:** SagerNet / sing-box
- **Pinned version:** `v1.11.15`
- **Source repository:** <https://github.com/SagerNet/sing-box>
- **License:** GNU General Public License v3.0 or later (`GPL-3.0-or-later`)
- **Copyright:** Copyright (C) SagerNet and sing-box contributors
- **Build tooling:** `github.com/sagernet/gomobile` (`v0.1.4`, BSD-3-Clause)
- **Full license text:** Included verbatim in [`flutter_app/LICENSE`](./LICENSE).

---

## 2. Bundled Fonts

### Vazirmatn
- **Upstream project:** Saber Rastikerdar — Vazirmatn Typeface
- **Source repository:** <https://github.com/rastikerdar/vazirmatn>
- **License:** SIL Open Font License 1.1 (`OFL-1.1`)
- **Full license text:** Included verbatim in [`assets/fonts/OFL-Vazirmatn.txt`](./assets/fonts/OFL-Vazirmatn.txt).

### Plus Jakarta Sans
- **Upstream project:** Tokotype — Plus Jakarta Sans
- **Source repository:** <https://github.com/tokotype/PlusJakartaSans>
- **License:** SIL Open Font License 1.1 (`OFL-1.1`)
- **Full license text:** Included verbatim in [`assets/fonts/OFL-PlusJakartaSans.txt`](./assets/fonts/OFL-PlusJakartaSans.txt).

---

## 3. Flutter & Dart Dependencies (`pubspec.yaml`)

| Package | Version Constraint | License | Upstream |
| :--- | :--- | :--- | :--- |
| `flutter` / `flutter_localizations` / `flutter_test` | Flutter SDK `3.50.2` | BSD-3-Clause | <https://github.com/flutter/flutter> |
| `cupertino_icons` | `^1.0.8` | MIT | <https://pub.dev/packages/cupertino_icons> |
| `http` | `^1.2.2` | BSD-3-Clause | <https://pub.dev/packages/http> |
| `flutter_secure_storage` | `^9.2.2` | BSD-3-Clause | <https://pub.dev/packages/flutter_secure_storage> |
| `shared_preferences` | `^2.3.2` | BSD-3-Clause | <https://pub.dev/packages/shared_preferences> |
| `shared_preferences_android` | `2.4.1` (override) | BSD-3-Clause | <https://pub.dev/packages/shared_preferences_android> |
| `path_provider_android` | `2.2.15` (override) | BSD-3-Clause | <https://pub.dev/packages/path_provider_android> |
| `google_sign_in` | `^6.2.1` | BSD-3-Clause | <https://pub.dev/packages/google_sign_in> |
| `url_launcher` | `^6.3.1` | BSD-3-Clause | <https://pub.dev/packages/url_launcher> |
| `app_links` | `^6.3.2` | BSD-3-Clause | <https://pub.dev/packages/app_links> |
| `flutter_lints` (dev only) | `^5.0.0` | BSD-3-Clause | <https://pub.dev/packages/flutter_lints> |

---

## 4. Android / Kotlin Dependencies (`android/app/build.gradle.kts`)

| Artifact | Version | License | Upstream |
| :--- | :--- | :--- | :--- |
| `libs/libbox.aar` (`SagerNet/sing-box`) | `v1.11.15` | GPL-3.0-or-later | <https://github.com/SagerNet/sing-box> |
| `com.squareup.okhttp3:okhttp` | `4.12.0` | Apache-2.0 | <https://github.com/square/okhttp> |
| `org.jetbrains.kotlinx:kotlinx-coroutines-android` | `1.9.0` | Apache-2.0 | <https://github.com/Kotlin/kotlinx.coroutines> |
| `com.google.android.play:integrity` | `1.4.0` | Android / Google Play Core SDK Terms | <https://developer.android.com/google/play/integrity> |

---

## 5. Summary of License Terms

- **GPL-3.0-or-later**: Complete verbatim license text is provided in [`flutter_app/LICENSE`](./LICENSE).
- **Apache-2.0**: Licensed under the Apache License, Version 2.0 (<https://www.apache.org/licenses/LICENSE-2.0>).
- **BSD-3-Clause**: Redistribution and use in source and binary forms, with or without modification, are permitted provided copyright notices and disclaimers are retained.
- **MIT**: Permission is granted, free of charge, to use, copy, modify, merge, publish, distribute, sublicense, and/or sell copies of the software subject to inclusion of the copyright and permission notice.
- **SIL OFL-1.1**: Complete verbatim font licenses are provided in `assets/fonts/OFL-Vazirmatn.txt` and `assets/fonts/OFL-PlusJakartaSans.txt`.

Full transitive Dart/Flutter package notices are also accessible at runtime inside
the Android app under **Settings -> About & Open-Source Licenses -> View All Package Licenses**.

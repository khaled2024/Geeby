<div align="center">
  <img src="assets/icon/geeby_icon.png" alt="Geeby App Icon" width="110" style="border-radius: 26px;" />
  <h1>Geeby • جيبي</h1>
  <p><strong>Privacy-first Egyptian personal finance &amp; expense tracker for InstaPay and local banks.</strong></p>
  <p>Built with Flutter, Drift (local SQLite), and BLoC. 100% on-device with zero external servers or bank credentials.</p>

  <p>
    <img src="https://img.shields.io/badge/Flutter-3.x-02569B?style=flat-square&logo=flutter&logoColor=white" alt="Flutter" />
    <img src="https://img.shields.io/badge/Dart-3.x-0175C2?style=flat-square&logo=dart&logoColor=white" alt="Dart" />
    <img src="https://img.shields.io/badge/Platform-iOS%20%7C%20Android-111420?style=flat-square" alt="Platforms" />
    <img src="https://img.shields.io/badge/Storage-Local%20SQLite%20(Drift)-0F8A5F?style=flat-square" alt="Local SQLite" />
    <img src="https://img.shields.io/badge/Languages-Arabic%20RTL%20%7C%20English%20LTR-4F5BFF?style=flat-square" alt="Bilingual" />
  </p>
</div>

---

## Screenshots

<div align="center">
  <table>
    <tr>
      <td align="center">
        <img src="docs/screenshots/splash.jpg" alt="Splash Screen" width="230" /><br />
        <sub><strong>Splash Screen</strong></sub>
      </td>
      <td align="center">
        <img src="docs/screenshots/home.jpg" alt="Home Dashboard" width="230" /><br />
        <sub><strong>Home Dashboard</strong></sub>
      </td>
      <td align="center">
        <img src="docs/screenshots/quick_add.jpg" alt="Quick Add & Smart Paste" width="230" /><br />
        <sub><strong>Quick Add &amp; Smart Paste</strong></sub>
      </td>
    </tr>
    <tr>
      <td align="center">
        <img src="docs/screenshots/transactions.jpg" alt="Transactions Activity" width="230" /><br />
        <sub><strong>Transactions &amp; Cashflow</strong></sub>
      </td>
      <td align="center">
        <img src="docs/screenshots/insights.jpg" alt="Insights & Analytics" width="230" /><br />
        <sub><strong>Insights &amp; Analytics</strong></sub>
      </td>
      <td align="center">
        <img src="docs/screenshots/settings.jpg" alt="Settings & Accounts" width="230" /><br />
        <sub><strong>Settings &amp; Personal Vault</strong></sub>
      </td>
    </tr>
  </table>
</div>

---

## Key Features

### Automatic Capture & Egyptian Bank Engine
- **Egyptian Bank & InstaPay Parser:** Parses Arabic and English notifications and SMS messages from InstaPay, CIB, Banque Misr, NBE, QNB, and local wallets, including Arabic-Indic numerals (`٠١٢٣٤٥٦٧٨٩`).
- **Smart Self-Transfer Exclusion:** Recognizes your own accounts (InstaPay IPA handles and card last 4 digits) so moving money between your own accounts never inflates your monthly spending.
- **Cross-Source Deduplication:** Merges duplicate notifications from InstaPay and your bank arriving within 3 minutes into a single clean transaction.
- **iOS & Android Native Sync:**
  - **iOS:** Native `AppIntents` (`LogTransactionIntent`) for background Apple Shortcuts automation, `geeby://` URL scheme, Auto-Clipboard detection, and on-device **Apple Vision OCR** receipt scanning.
  - **Android:** Native `NotificationListenerService` filtering strictly for financial apps and bank SMS with an offline SQLite queue.
- **Needs Review Queue:** Ambiguous alerts without an amount are routed to a review queue for quick 1-tap confirmation and automatic rule learning.

### Everyday Money Management
- **Safe-to-Spend Today:** Calculates your daily spending allowance based on your remaining monthly budget, unpaid commitments, and days left in your custom salary cycle.
- **Bills & Subscriptions:** Track recurring installments (ValU, credit cards, internet, Netflix, rent) with scheduled local reminders 2 days before due dates, automatic cycle reset each new billing month, and instant payment reversal when unchecked.
- **Category Budgets & Proactive Alerts:** Set monthly caps per category with real local notifications when crossing **80%** and **100%** thresholds.
- **Debts & Split ("ليك وعليك"):** Track money owed to you and money you owe friends, settle in one tap, and edit or delete entries anytime.
- **Savings Goals & Gam3eya ("الجمعيات والأهداف"):** Visual progress rings for personal savings goals and monthly rotating savings clubs.
- **Trips & Events (`#Tags`):** Tag transactions with hashtags (e.g. `#سفرية`, `#العيد`) to view total event spending in one place.
- **Multi-Currency FX:** Automatic conversion of USD, EUR, SAR, AED, and GBP transactions to EGP with editable local rates.

### Insights, Privacy & Localization
- **Month History & Analytics:** Browse up to 12 previous billing cycles, switch between 7-Day and Current Cycle area spline charts, inspect interactive category rings, and share an editorial **Monthly Summary**.
- **Full Bilingual Support:** Live switching between **Arabic (RTL)** and **English (LTR)** with automatic currency formatting (`ج.م` / `EGP`), localized dates, and mirrored directional icons.
- **100% Local Privacy:** Optional FaceID / Biometric lock, Privacy Blur mode for amounts, CSV/Excel export, and full JSON local backup.

---

## Tech Stack & Architecture

| Layer | Technology |
| :--- | :--- |
| **Framework** | Flutter (Material 3 + Cupertino iOS polish) |
| **State Management** | `flutter_bloc` (`GeebyCubit` + `GeebyState`) |
| **Local Database** | `drift` (SQLite, type-safe reactive streams) |
| **Charts & Motion** | `fl_chart`, `flutter_animate`, custom 60fps `CustomPainter` scenes |
| **Notifications & Security** | `flutter_local_notifications`, `local_auth`, `shared_preferences` |
| **Native Bridges** | Swift (`AppIntents`, `Vision` OCR) & Kotlin (`NotificationListenerService`) |

```text
lib/
├── core/
│   ├── database/          # Drift SQLite schema, queries & categories catalog
│   ├── deduplication/     # ±3-minute cross-source transaction merger
│   ├── l10n/              # Bilingual AR/EN strings & RTL/LTR directional helpers
│   ├── notifications/     # Local budget threshold & installment reminder service
│   ├── parser/            # Egyptian bank/InstaPay parser & Arabic normalizer
│   ├── platform/          # MethodChannel & EventChannel native ingestion bridge
│   ├── theme/             # Light & Dark themes + typography switcher
│   └── widgets/           # Architectural cards, iOS controls & custom animated scenes
└── features/
    ├── budgets/           # Per-category budget caps
    ├── commitments/       # Installments & subscriptions tracker
    ├── dashboard/         # Home tab & floating bottom navigation shell
    ├── debts/             # Split bills & personal IOUs
    ├── insights/          # Charts, month history & Monthly Summary sheet
    ├── onboarding/        # 4-step clean initial setup
    ├── rules/             # Learned merchant categorization rules
    ├── savings/           # Savings goals & Gam3eya rings
    ├── security/          # FaceID lock, CSV/JSON export & reset
    ├── settings/          # Preferences, accounts, FX rates & interactive setup guides
    ├── splash/            # Animated storytelling launch screen
    ├── tags/              # Trips & events (#Tags) tracker
    └── transactions/      # Cubit, activity feed, Quick Add & detail sheets
```

---

## Getting Started

### Prerequisites
- Flutter SDK `>= 3.x`
- Xcode (for iOS Simulator / device) and/or Android Studio (for Android Emulator / device)

### Installation & Run
```bash
git clone https://github.com/khaled2024/Geeby.git
cd Geeby
flutter pub get
flutter run
```

### Run Analysis & Tests
```bash
flutter analyze
flutter test
```

---

## License

This project is open source and available for personal and educational use.

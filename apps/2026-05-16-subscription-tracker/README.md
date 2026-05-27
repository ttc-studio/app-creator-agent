```markdown
# Subscription Tracker - Your Personal Subscription Manager

![App Category](https://img.shields.io/badge/Category-Finance-blue.svg)
![Flutter Version](https://img.shields.io/badge/Built%20with-Flutter-02569B?logo=flutter)

## Introduction

Subscription Tracker is your essential companion for effortlessly managing all your recurring subscription services. In today's world, where numerous services demand monthly payments, it's easy to lose track of expenses and renewal dates. This app provides a clear overview of your monthly/annual spending, sends timely renewal reminders to prevent unwanted automatic payments, and empowers you to take full control of your financial habits. Say goodbye to forgotten subscriptions and unexpected charges!

## Key Features

*   **Subscription Management:** Easily add new subscription services and manage their details, including name, cost, billing cycle (monthly, annually, etc.), and the next renewal date.
*   **Customizable Renewal Reminders:** Set up advance notifications for upcoming renewals. Customize how many days before (e.g., 3 days, 7 days, 30 days) you wish to be reminded, giving you ample time to decide whether to continue or cancel.
*   **Spending Insights:** Get a clear overview of your financial commitments with monthly and annual subscription spending summaries. Visualize your expenses through intuitive charts and graphs.
*   **Cancellation/Pause Tracking:** Keep a record of subscriptions you've canceled or temporarily paused, ensuring you have a complete history of your service usage and expenditures.

## Getting Started

These instructions will get you a copy of the project up and running on your local machine for development and testing purposes.

### Prerequisites

Ensure you have Flutter SDK installed on your system.
[Flutter Installation Guide](https://flutter.dev/docs/get-started/install)

### Building the Project

1.  **Clone the repository:**
    ```bash
    git clone [YOUR_REPOSITORY_URL_HERE]
    cd subscription-tracker
    ```
    *(Replace `[YOUR_REPOSITORY_URL_HERE]` with the actual URL of your Git repository)*

2.  **Install dependencies:**
    Navigate to the project directory (`subscription-tracker`) and run:
    ```bash
    flutter pub get
    ```

3.  **Run the app (Debug mode):**
    To run the app on an connected device or emulator:
    ```bash
    flutter run
    ```

4.  **Build an APK (Debug mode):**
    To generate a debug APK file:
    ```bash
    flutter build apk --debug
    ```
    The debug APK will be located at `build/app/outputs/flutter-apk/app-debug.apk`.

## AdMob Integration

This app integrates AdMob for monetization. For testing purposes, it uses Google's test ad units. **Before publishing your app to Google Play, you MUST replace these test IDs with your own production AdMob IDs.**

### Current Test AdMob IDs

*   **Test App ID:** `ca-app-pub-3940256099942544~3347511713`
*   **Test Banner ID:** `ca-app-pub-3940256099942544/6300978111`

### How to Replace AdMob IDs

1.  **Obtain your own AdMob IDs:** If you don't have them, create an AdMob account and set up your app and ad units to generate unique App IDs and Ad Unit IDs (Banner, Interstitial, Native, etc.).

2.  **Replace the App ID (Android):**
    *   Open `android/app/src/main/AndroidManifest.xml`.
    *   Locate the `<meta-data>` tag with `android:name="com.google.android.gms.ads.APPLICATION_ID"`.
    *   Replace the `android:value` attribute's content with your *actual AdMob App ID*.

    ```xml
    <!-- Example snippet from AndroidManifest.xml -->
    <manifest ...>
        <application ...>
            <!-- ... other elements ... -->
            <meta-data
                android:name="com.google.android.gms.ads.APPLICATION_ID"
                android:value="YOUR_REAL_ADMOB_APP_ID_HERE"/> <!-- REPLACE THIS LINE -->
        </application>
    </manifest>
    ```

3.  **Replace the Banner ID (Flutter Code):**
    *   Search your Flutter project files (`.dart` files) for the test Banner ID: `ca-app-pub-3940256099942544/6300978111`.
    *   Replace every instance of this test ID with your *actual AdMob Banner Unit ID*. This is typically found where `AdWidget` or `BannerAd` instances are created.

    ```dart
    // Example snippet from a Flutter .dart file
    final BannerAd bannerAd = BannerAd(
      adUnitId: 'YOUR_REAL_ADMOB_BANNER_ID_HERE', // REPLACE THIS LINE
      size: AdSize.banner,
      request: AdRequest(),
      listener: BannerAdListener(),
    );
    ```

**Important:** Always test your AdMob integration with test IDs before using real ones to avoid policy violations.

## Google Play Release Checklist

Before you publish Subscription Tracker to the Google Play Store, make sure you go through this checklist:

1.  **Replace AdMob IDs:** Ensure all test AdMob App and Ad Unit IDs are replaced with your production IDs. (Crucial!)
2.  **App Icon:** Design and add high-resolution app icons according to Google Play specifications.
3.  **Splash Screen (Optional):** If implemented, ensure your splash screen is branded and correctly displayed.
4.  **Privacy Policy:** Create and link a comprehensive Privacy Policy URL in the Google Play Console, especially since the app handles user data (even if locally) and shows ads.
5.  **App Name & Descriptions:** Prepare a compelling App Name, Short Description, and Full Description for your Google Play Store listing.
6.  **Screenshots & Feature Graphic:** Capture engaging screenshots of your app on different devices and create a compelling feature graphic.
7.  **Target API Level:** Ensure your app targets the latest required API level as mandated by Google Play.
8.  **Signing Key:** Generate a release key and sign your app. **DO NOT LOSE YOUR KEYSTORE FILE!**
9.  **Build Release App Bundle/APK:** Build your app in release mode using `flutter build appbundle --release` (recommended) or `flutter build apk --release`.
10. **Thorough Testing:** Test the release build extensively on various devices and Android versions to catch any last-minute bugs.
11. **Google Play Console Setup:** Complete all required information in the Google Play Console (store listing, content rating, pricing & distribution, country availability, etc.).
12. **Review Google Play Policies:** Ensure your app complies with all Google Play Developer Program Policies.

---
```
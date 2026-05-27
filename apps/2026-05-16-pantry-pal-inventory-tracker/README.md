```markdown
# Pantry Pal: Inventory & Expiry Tracker

Your smart companion for managing home food inventory, reducing waste, and inspiring culinary creativity!

## Table of Contents
* [Introduction](#introduction)
* [Key Features](#key-features)
* [How to Build](#how-to-build)
* [AdMob Integration](#admob-integration)
* [Google Play Release Checklist](#google-play-release-checklist)

---

## Introduction

Pantry Pal is a Flutter application designed to help you effortlessly manage your household's food inventory. Say goodbye to forgotten items and food waste! Get timely notifications for products nearing their expiry date, helping you save money and contribute to a more sustainable kitchen. Beyond just tracking, Pantry Pal also sparks your culinary imagination by suggesting recipes based on the ingredients you currently have on hand. Perfect for anyone looking to optimize their kitchen, reduce food waste, and make smarter grocery decisions.

## Key Features

*   **Effortless Item Management:** Easily add, edit, and track food items with details like quantity, expiry date, and storage location.
*   **Expiry Notifications:** Set custom alerts to receive timely notifications for items nearing their expiry date, helping you minimize food waste.
*   **Recipe Suggestions:** Discover new cooking ideas with personalized recipe recommendations based on the ingredients currently in your pantry.
*   **Barcode Scanning:** Quickly add new items to your inventory by simply scanning their barcodes.
*   **Multiple Storage Locations:** Organize your items by various storage areas like the fridge, freezer, pantry, shelves, and more, for easy access and overview.

## How to Build

To get this project up and running on your local machine, follow these steps:

1.  **Prerequisites:**
    *   [Flutter SDK](https://flutter.dev/docs/get-started/install) installed and configured.
    *   An IDE like Android Studio or VS Code with Flutter and Dart plugins.

2.  **Clone the Repository:**
    ```bash
    git clone https://github.com/your-username/pantry-pal-inventory-tracker.git
    cd pantry-pal-inventory-tracker
    ```

3.  **Install Dependencies:**
    ```bash
    flutter pub get
    ```

4.  **Run the App (Development Mode):**
    To run on a connected device or emulator:
    ```bash
    flutter run
    ```

5.  **Build an APK (Debug Mode):**
    To generate a debug APK file:
    ```bash
    flutter build apk --debug
    ```
    The generated APK will be located in `build/app/outputs/flutter-apk/app-debug.apk`.

## AdMob Integration

Pantry Pal uses Google AdMob for monetization. To integrate your own AdMob account, you will need to replace the placeholder test IDs with your actual production AdMob App ID and Ad Unit IDs.

**Current Test IDs (for development and testing purposes):**

*   **Test App ID:** `ca-app-pub-3940256099942544~3347511713`
*   **Test Banner ID:** `ca-app-pub-3940256099942544/6300978111`

**Steps to Replace AdMob IDs:**

1.  **Locate App ID:**
    *   For Android, open `android/app/src/main/AndroidManifest.xml`.
    *   Find the `<meta-data>` tag with `android:name="com.google.android.gms.ads.APPLICATION_ID"`.
    *   Replace `android:value="ca-app-pub-3940256099942544~3347511713"` with your production App ID.
    *   *Note: For iOS, you'd typically find this in `ios/Runner/Info.plist` under `GADApplicationIdentifier`.*

2.  **Locate Banner Ad Unit ID:**
    *   Search for `ca-app-pub-3940256099942544/6300978111` within your Dart code (e.g., in `lib/widgets/ad_banner.dart` or where your `BannerAd` is instantiated).
    *   Replace this test ID with your production banner ad unit ID.

**Important:** Always use your own production AdMob IDs before publishing your app to Google Play to ensure proper ad serving and revenue generation. Using test IDs in a live app will not generate revenue.

## Google Play Release Checklist

Before publishing Pantry Pal to Google Play, ensure you have completed the following steps:

1.  **App Icon:** Design and implement a high-resolution, unique app icon.
2.  **Splash Screen:** Ensure a smooth and branded splash screen experience.
3.  **App Name:** Finalize your app's name (e.g., "Pantry Pal").
4.  **Privacy Policy:** Create and link a privacy policy URL. Google Play requires this.
5.  **Screenshots:** Prepare high-quality screenshots of your app's key features for various device sizes.
6.  **App Description:** Write compelling short and long descriptions for your app store listing.
7.  **App Category:** Select the appropriate category ("Food & Drink" or similar).
8.  **Target API Level:** Ensure your app targets the latest required Android API level.
9.  **Release Signing Key:** Generate a signing key and sign your app for release. **Do NOT use debug keys for release builds.**
10. **Build Release Bundle (AAB):** Generate an Android App Bundle (`.aab`) for upload to Google Play:
    ```bash
    flutter build appbundle --release
    ```
11. **AdMob Production IDs:** **Verify that all AdMob test IDs have been replaced with your production AdMob App ID and Ad Unit IDs.**
12. **Permissions Review:** Check `android/app/src/main/AndroidManifest.xml` for necessary permissions and remove any that are not required.
13. **Thorough Testing:** Conduct extensive testing on various devices and Android versions to ensure stability, performance, and functionality.
14. **Content Rating:** Complete the content rating questionnaire in the Google Play Console.
15. **Pricing & Distribution:** Set your app's pricing (free/paid) and distribution countries.
16. **ProGuard/R8 (Optional but Recommended):** Ensure ProGuard/R8 rules are correctly configured for code shrinking and obfuscation (usually handled automatically by Flutter for release builds).
17. **Beta Testing:** Consider running an open or closed beta test before a full public release.

---
```
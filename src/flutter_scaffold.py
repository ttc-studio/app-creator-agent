"""
Generate a complete Flutter Android project scaffold without requiring `flutter create`.
Binary files (gradle-wrapper.jar, icons) are copied from a donor project on disk.
"""
import os
import shutil
import logging
from pathlib import Path

logger = logging.getLogger(__name__)

# Donor project that has gradle-wrapper.jar and icon assets
_DONOR_CANDIDATES = [
    r"C:\Users\user\AndroidStudioProjects\test28",
    r"C:\Users\user\AndroidStudioProjects\LoveTest",
    r"C:\Users\user\AndroidStudioProjects\MainActivity",
]

_ANDROID_SDK = r"C:\Users\user\AppData\Local\Android\Sdk"


def _find_donor() -> Path | None:
    for candidate in _DONOR_CANDIDATES:
        jar = Path(candidate) / "gradle" / "wrapper" / "gradle-wrapper.jar"
        if jar.exists():
            return Path(candidate)
    return None


def _copy_binary(src: Path, dst: Path) -> bool:
    if not src.exists():
        logger.warning(f"Binary not found: {src}")
        return False
    dst.parent.mkdir(parents=True, exist_ok=True)
    shutil.copy2(src, dst)
    return True


def generate_scaffold(app_path: Path, package_name: str, app_name_ko: str) -> None:
    """Write all Flutter boilerplate files into app_path."""
    pkg_path = "com/appcreator/" + package_name  # e.g. com/appcreator/instant_memo
    app_id = "com.appcreator." + package_name    # e.g. com.appcreator.instant_memo

    donor = _find_donor()

    # ── android/build.gradle ──────────────────────────────────────────────
    (app_path / "android").mkdir(parents=True, exist_ok=True)
    _write(app_path / "android" / "build.gradle", f"""\
buildscript {{
    ext.kotlin_version = '1.9.0'
    repositories {{
        google()
        mavenCentral()
    }}
    dependencies {{
        classpath 'com.android.tools.build:gradle:8.1.0'
        classpath "org.jetbrains.kotlin:kotlin-gradle-plugin:$kotlin_version"
    }}
}}

allprojects {{
    repositories {{
        google()
        mavenCentral()
    }}
}}

rootProject.buildDir = '../build'
subprojects {{
    project.buildDir = "${{rootProject.buildDir}}/${{project.name}}"
    project.evaluationDependsOn(':app')
}}

tasks.register("clean", Delete) {{
    delete rootProject.buildDir
}}
""")

    # ── android/app/build.gradle ──────────────────────────────────────────
    (app_path / "android" / "app").mkdir(parents=True, exist_ok=True)
    _write(app_path / "android" / "app" / "build.gradle", f"""\
def localProperties = new Properties()
def localPropertiesFile = rootProject.file('local.properties')
if (localPropertiesFile.exists()) {{
    localPropertiesFile.withReader('UTF-8') {{ reader -> localProperties.load(reader) }}
}}

def flutterRoot = localProperties.getProperty('flutter.sdk')
if (flutterRoot == null) {{
    throw new GradleException("Flutter SDK not found. Set flutter.sdk in local.properties.")
}}

def flutterVersionCode = localProperties.getProperty('flutter.versionCode') ?: '1'
def flutterVersionName = localProperties.getProperty('flutter.versionName') ?: '1.0'

apply plugin: 'com.android.application'
apply plugin: 'kotlin-android'
apply from: "$flutterRoot/packages/flutter_tools/gradle/flutter.gradle"

android {{
    namespace '{app_id}'
    compileSdkVersion flutter.compileSdkVersion
    ndkVersion flutter.ndkVersion

    compileOptions {{
        sourceCompatibility JavaVersion.VERSION_1_8
        targetCompatibility JavaVersion.VERSION_1_8
    }}
    kotlinOptions {{ jvmTarget = '1.8' }}
    sourceSets {{ main.java.srcDirs += 'src/main/kotlin' }}

    defaultConfig {{
        applicationId '{app_id}'
        minSdkVersion flutter.minSdkVersion
        targetSdkVersion flutter.targetSdkVersion
        versionCode flutterVersionCode.toInteger()
        versionName flutterVersionName
    }}

    buildTypes {{
        release {{ signingConfig signingConfigs.debug }}
    }}
}}

flutter {{ source '../..' }}

dependencies {{
    implementation "org.jetbrains.kotlin:kotlin-stdlib-jdk7:$kotlin_version"
}}
""")

    # ── android/settings.gradle ───────────────────────────────────────────
    _write(app_path / "android" / "settings.gradle", f"""\
include ':app'

def localPropertiesFile = new File(rootProject.projectDir, "local.properties")
def properties = new Properties()
assert localPropertiesFile.exists()
localPropertiesFile.withReader("UTF-8") {{ reader -> properties.load(reader) }}

def flutterSdkPath = properties.getProperty("flutter.sdk")
assert flutterSdkPath != null, "flutter.sdk not set in local.properties"
apply from: "$flutterSdkPath/packages/flutter_tools/gradle/app_plugin_loader.gradle"
""")

    # ── android/gradle.properties ─────────────────────────────────────────
    _write(app_path / "android" / "gradle.properties", """\
org.gradle.jvmargs=-Xmx4G -XX:MaxMetaspaceSize=2G -XX:+HeapDumpOnOutOfMemoryError
android.useAndroidX=true
android.enableJetifier=true
""")

    # ── android/local.properties ──────────────────────────────────────────
    sdk_escaped = _ANDROID_SDK.replace("\\", "\\\\").replace(":", "\\:")
    _write(app_path / "android" / "local.properties", f"""\
sdk.dir={sdk_escaped}
flutter.sdk=C\\:\\\\flutter\\\\flutter
""")

    # ── android/gradle/wrapper/ ───────────────────────────────────────────
    wrapper_dir = app_path / "android" / "gradle" / "wrapper"
    wrapper_dir.mkdir(parents=True, exist_ok=True)

    _write(wrapper_dir / "gradle-wrapper.properties", """\
distributionBase=GRADLE_USER_HOME
distributionPath=wrapper/dists
zipStoreBase=GRADLE_USER_HOME
zipStorePath=wrapper/dists
distributionUrl=https\\://services.gradle.org/distributions/gradle-8.0-all.zip
""")

    # Copy gradle-wrapper.jar from donor
    if donor:
        _copy_binary(
            donor / "gradle" / "wrapper" / "gradle-wrapper.jar",
            wrapper_dir / "gradle-wrapper.jar",
        )
    else:
        logger.warning("gradle-wrapper.jar 소스를 찾지 못했습니다. 수동으로 추가하세요.")

    # ── gradlew / gradlew.bat ─────────────────────────────────────────────
    if donor:
        for f in ("gradlew", "gradlew.bat"):
            _copy_binary(donor / f, app_path / "android" / f)

    # ── mipmap launcher icons + adaptive icon drawables ──────────────────
    if donor:
        donor_res = donor / "app" / "src" / "main" / "res"
        app_res = app_path / "android" / "app" / "src" / "main" / "res"
        for mipmap_dir in ("mipmap-anydpi-v26", "mipmap-hdpi", "mipmap-mdpi",
                           "mipmap-xhdpi", "mipmap-xxhdpi", "mipmap-xxxhdpi"):
            src_dir = donor_res / mipmap_dir
            if src_dir.exists():
                dst_dir = app_res / mipmap_dir
                dst_dir.mkdir(parents=True, exist_ok=True)
                for f in src_dir.iterdir():
                    if "ic_launcher" in f.name:
                        shutil.copy2(f, dst_dir / f.name)
        # adaptive icon XML drawables
        drawable_dst = app_res / "drawable"
        drawable_dst.mkdir(parents=True, exist_ok=True)
        for src_drawable_dir in (donor_res / "drawable", donor_res / "drawable-v24"):
            if src_drawable_dir.exists():
                for f in src_drawable_dir.iterdir():
                    if "ic_launcher" in f.name:
                        shutil.copy2(f, drawable_dst / f.name)

    # ── MainActivity.kt ───────────────────────────────────────────────────
    kt_dir = app_path / "android" / "app" / "src" / "main" / "kotlin" / Path(pkg_path)
    kt_dir.mkdir(parents=True, exist_ok=True)
    _write(kt_dir / "MainActivity.kt", f"""\
package {app_id}

import io.flutter.embedding.android.FlutterActivity

class MainActivity : FlutterActivity()
""")

    # ── res/values/ ───────────────────────────────────────────────────────
    values_dir = app_path / "android" / "app" / "src" / "main" / "res" / "values"
    values_dir.mkdir(parents=True, exist_ok=True)

    _write(values_dir / "strings.xml", f"""\
<?xml version="1.0" encoding="utf-8"?>
<resources>
    <string name="app_name">{app_name_ko}</string>
</resources>
""")

    _write(values_dir / "styles.xml", """\
<?xml version="1.0" encoding="utf-8"?>
<resources>
    <style name="LaunchTheme" parent="@android:style/Theme.Black.NoTitleBar">
        <item name="android:windowBackground">@drawable/launch_background</item>
    </style>
    <style name="NormalTheme" parent="@android:style/Theme.Black.NoTitleBar">
        <item name="android:windowBackground">?android:colorBackground</item>
    </style>
</resources>
""")

    # ── res/drawable/ ─────────────────────────────────────────────────────
    launch_bg = """\
<?xml version="1.0" encoding="utf-8"?>
<layer-list xmlns:android="http://schemas.android.com/apk/res/android">
    <item android:drawable="@android:color/white" />
</layer-list>
"""
    for drawable in ("drawable", "drawable-v21"):
        d = app_path / "android" / "app" / "src" / "main" / "res" / drawable
        d.mkdir(parents=True, exist_ok=True)
        _write(d / "launch_background.xml", launch_bg)

    # ── analysis_options.yaml ─────────────────────────────────────────────
    _write(app_path / "analysis_options.yaml", """\
include: package:flutter_lints/flutter.yaml
""")

    # ── .metadata ────────────────────────────────────────────────────────
    _write(app_path / ".metadata", """\
version:
  revision: "unknown"
  channel: "stable"

project_type: app

migration:
  platforms:
    - platform: android
      create_revision: unknown
      base_revision: unknown
""")

    logger.info(f"Flutter scaffold 생성 완료: {app_path}")


def _write(path: Path, content: str) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(content, encoding="utf-8")

# Build and GitHub Actions guide

## Repository and signing prerequisites

Select the target GitHub repository/account. No remote repository has been chosen or written in this session. Source can be committed to a new empty private repository or an explicitly selected existing repository. Do not overwrite an existing project without checking its tree.

Use Flutter 3.38.5, Android SDK/NDK selected by that Flutter toolchain, Android API 24 minimum, Gradle 8.14, AGP 8.11.1, Java 17 and Kotlin 2.2.20. iOS uses deployment target 15.0 and requires macOS/Xcode/CocoaPods.

## Workflows

| Workflow | Trigger | Result |
|---|---|---|
| `.github/workflows/android.yml` | Push to main/master, PR, manual dispatch | Analyze, pure-domain tests, real host SQLCipher tests, widgets/migrations/backup/security/stress, static offline check; then APK and AAB for non-PR builds |
| `.github/workflows/device-check.yml` | Manual dispatch | Android API 35 emulator integration via Flutter drive; Wi-Fi/mobile data disabled; native key store/SQLCipher correctness; debug-mode report artifact |
| `.github/workflows/ios.yml` | Manual dispatch on macOS 15 | Unsigned iOS release compilation and app artifact |

The emulator job is a debug correctness run, not a release performance benchmark or physical phone. `test_driver/integration_test.dart` writes the returned metadata into `evidence/device-integration.json` on the runner. Real device, reboot, 60 FPS and no-network packet measurements follow the separate device protocol.

## QA APK/AAB

Push the source and open Actions → **MIZON Android**. The default is `qa`, an independently installable application with a debug signing key and a release-mode Flutter build. After success, download the `MIZON-qa-<run>` artifact. It contains the APK, AAB, symbol files and SHA-256 checksums. No generated sample data is included.

A fresh hosted runner may generate a different QA debug key. An old QA install may therefore reject an in-place update; export its backup before removing it. Production uses your stable private key instead.

```sh
flutter build apk --release --flavor qa --obfuscate --split-debug-info=build/symbols
flutter build appbundle --release --flavor qa --obfuscate --split-debug-info=build/symbols
python3 tool/audit_offline.py --built
python3 tool/artifact_checksums.py
```

## Production signing

Store the upload key securely outside this repository. Add these repository secrets:

| Secret | Meaning |
|---|---|
| `MIZON_KEYSTORE_BASE64` | Base64 encoding of your existing upload keystore |
| `MIZON_STORE_PASSWORD` | Keystore password |
| `MIZON_KEY_PASSWORD` | Upload-key password |
| `MIZON_KEY_ALIAS` | Alias inside the keystore |

Dispatch the Android workflow with `distribution=production`. `tool/configure_signing.py` writes permission-restricted local signing files without printing secrets. The production flavor does not fall back to debug signing. Signing files, caches and local SDK paths are excluded from the source package and ignored by git. Keep the symbol files for crash diagnosis; publishing to Google Play is a separate action.

For local signing, create `android/key.properties` on your machine with `storeFile`, `storePassword`, `keyPassword`, `keyAlias`, then use the same commands with `--flavor production`. Never paste private key/password values into issue logs or commit them.

## SQLCipher and verification

The CI helper downloads the publisher's SQLCipher 4.10.0 amalgamation, verifies its hardcoded SHA-512 and builds a Linux host test library. `MIZON_SQLCIPHER_PATH` selects that real library for the host suite. Android and iOS use the pinned plugin's native distributions; a host test cannot establish their ABI/linker correctness.

A normal Dart `sqlite3` installation is not an acceptable encryption substitute. The application fails closed when `PRAGMA cipher_version` is empty. `audit_offline.py --built` also fails if a merged release manifest is absent, instead of reporting a build check that was never run.

## iOS

Run the supplied compile workflow or `flutter build ios --release --no-codesign` on macOS after `flutter pub get`. Signing/team/provisioning and final export-compliance submissions require the owner. No iOS binary or successful Xcode build is claimed from this Linux workspace.

## Reproducibility

Commit `pubspec.lock` and `packages/finance_core/pubspec.lock`. Run `tool/embed_schema.py`, format its Dart output, and ensure it matches the committed generated schema. Run `tool/generate_brand.py` only with the pinned Python requirements if regenerating icons. `tool/generate_notices.py` bundles licenses from the resolved local package graph. Preserve final evidence separately from old diagnostic attempts.

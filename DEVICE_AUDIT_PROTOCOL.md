# Native device acceptance protocol

All entries below are **NOT RUN** until a real result is attached. Emulator debug integration is a separate correctness check and cannot replace these physical release measurements.

| Check | Procedure | Required evidence |
|---|---|---|
| Clean install | Install the checksum-verified release APK in airplane mode | Device model, RAM, API, ABI, build hash; empty onboarding, no demo records |
| SQLCipher | Create a wallet/expense; inspect copied app files under controlled test access; reject wrong key/plain SQLite | Cipher version, encrypted header and successful authorized reopen |
| Keystore/Keychain | Restart app and cold reboot, including first unlock; test unavailable/changed biometrics | Recorded outcomes without exported keys or PINs |
| Offline | Disable all radios, repeat all non-file-provider workflows; capture per-app traffic on a test device | Zero app network requests; final merged manifest and binary permission output |
| Cold startup | Ten force-stop cold starts with release APK | Median/p95 from app launch to usable dashboard; target ≤2 s |
| Save | Measure ≥30 saves at a 100,000+ journal database | Median/p95, target ≤100 ms, ledger/cache integrity afterward |
| Search/report | Measure exact search and monthly summary separately from PDF rendering | Median/p95, ≤200 ms search and ≤300 ms monthly summary; export duration recorded separately |
| Frame pacing | Trace long lists, charts, keypad and import progress | Frame timing/jank trace, 60 FPS target; reduced-animation behavior |
| Low memory | Large images, many attachments, large workbook and full backup | Peak memory, bounded rejection and no data loss on termination |
| Crash recovery | Terminate process during save/import/migration/restore, then relaunch | Previous or fully committed state only; FK, ledger and cache checks |
| Restore | Move password-encrypted backup to a different supported device | All profiles/settings/attachments; new key; wrong password and tampering leave target unchanged |
| Notifications | Deny/allow permission, reboot, battery restrictions, past and future reminders | Inexact schedule behavior, no duplicate catch-up, no amounts leaking on lock screen |
| Privacy | Screenshot option on/off; app switcher, inactive screen and OS backups | Android flags and iOS overlay; backup exclusion verified on each OS |
| Accessibility | TalkBack/VoiceOver, 320 dp, 2× text, contrast, landscape and keyboard | Screen-by-screen result including all editors and long translations |
| Localization | Uzbek Latin/Cyrillic, Russian and English | Native-language proofreading and all permission/report/error surfaces |
| Store build | Production signed APK/AAB and signed iOS build | Stable owner key, signature verification, native dependency/manifest/license review |

Remove only synthetic QA data after testing. Preserve the logs and device/build identifiers; do not record encryption keys, biometric templates or actual user finance data in evidence.

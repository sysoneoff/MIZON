# Security report — 2026-11-29

## Qualification

This is an implementation review plus host-test evidence, not a completed independent penetration test or native release certification. No statement of zero critical/high vulnerabilities is made before the merged release manifests, shipped binaries and real devices are examined.

## Implemented controls

| Area | Control | Evidence boundary |
|---|---|---|
| Database | Real SQLCipher required, random raw 256-bit key, no plaintext fallback, WAL/FULL/FK checks | Real host library, encrypted file header, wrong-key/plain-SQLite rejection and integration tests |
| OS key protection | Android encrypted Keystore-backed storage; iOS device-local Keychain access | Source implemented; device verification pending |
| PIN | 6–12 digits, salted PBKDF2-HMAC-SHA256, 600,000 iterations, length-independent comparison | Correct/wrong PIN and persistent cooldown tests |
| Lockout | Five failures begin exponential 30–3,600 second delays; native monotonic uptime prevents wall-clock bypass; reboot is conservative | Host channel-mock tests; native clock behavior needs devices |
| Biometric access | OS LocalAuthentication, biometric-only, enabled with an app PIN | Native runtime not executed |
| Portable backup | AES-256-GCM, random salt/nonce, authenticated format/work factor, PBKDF2 600,000 | Roundtrip, wrong password, tampering, old-format compatibility and invalid work factor tests |
| Attachments | AES-256-GCM with immutable attachment ID as AAD; SHA-256 verified on read, backup and restore | Host swapping/tampering/full-restore tests |
| Financial integrity | Immutable posted journal/metadata, balanced status transition, scoped composite FK, integer/range guards | Native SQLite integration, rollback, revision, cache rebuild, split and debt tests |
| Screenshot/recent preview | Android FLAG_SECURE option; background preview protection; iOS privacy overlay | Source and widget states only; device screenshots not tested |
| Automatic OS backup | Android allowBackup=false/extraction exclusions; iOS app-support exclusion before DB creation | Source audit; on-device backup attempts pending |
| Logging | No financial payload, password or master-key logging in release application code | Source review; shipped binary audit pending |

The PBKDF2 selection follows the [OWASP Password Storage guidance](https://cheatsheetseries.owasp.org/cheatsheets/Password_Storage_Cheat_Sheet.html). Cipher primitives come from established libraries; MIZON's envelope is a versioned container, not a new cryptographic algorithm.

## Full-device authorization

An unlocked profile cannot use a full backup to read another protected profile. Backup creation and target overwrite require an expiring process-local grant obtained by verifying every protected profile's PIN, including archived profiles. The grant is bound to the complete profile/credential fingerprint and expires against monotonic uptime. Full erase uses the same all-profile approval. The fingerprint is checked again around snapshot creation.

Automatic backup is an explicit persistent approval for the current complete profile/credential set. Adding a profile or changing a PIN invalidates it; the user must reauthorize. Passwords and grants are not printed or shipped in source. OS notification content is generic by default; detailed reminder titles are an explicit preference. Scheduling passes are serialized and check the active profile before native operations. Picker-owned temporary copies are requested to be cleared after imports/exports; native cleanup behavior still needs device verification.

## Portable format

`MIZONB02` contains eight magic/version bytes, four big-endian work-factor bytes, a 16-byte salt, 12-byte nonce, ciphertext and 16-byte GCM tag. Header/work factor/salt are authenticated. Readers bound work factors to 100,000–2,000,000 iterations and cap input size. New writers use 600,000. `MIZONB01` remains readable at its original 310,000 iterations. Legacy PIN metadata upgrades after a successful unlock.

The encrypted payload includes a ZIP manifest of SHA-256 values, all database tables/settings and every attachment. ZIP structure, expansion totals, entry counts, paths and table/column names are checked. Attachment plaintext is authenticated and verified before re-encryption under the target device key. SQL schema/data/status validation and the switch to staged attachment paths form one database transaction; a failed restore preserves the previous database.

PIN verifiers, biometric enrollment and the automatic-backup password are device credentials and are not exported as portable login credentials. The backup password itself grants access to the restored data. Configure target-device security explicitly after transfer. There is no server password reset or recovery key.

## Threat boundaries and remaining work

- One device master key protects the whole database. Profile PINs provide application access control, not independent cryptographic vaults.
- A rooted/jailbroken or already compromised/unlocked OS can defeat application controls. Plaintext necessarily exists in memory while authorized data is displayed or exported.
- Deleting files and vacuuming encrypted SQLite is not a certified forensic wipe of flash storage. The current erase action preserves the protected device master key for the empty database.
- iOS cannot block every screenshot. The implementation obscures inactive/background previews.
- A user-selected OS document provider may expose another app or remote storage. MIZON performs no automatic upload; explicit export destinations are chosen by the user.
- Backup size is capped at 300 MB, import at 20 MB with bounded expansion; large operations still need low-memory-device testing.
- `drift 2.31.0`, `sqlite3 2.9.4` and `sqlcipher_flutter_libs 0.6.8` are deliberately coupled. The newer encryption path documented by Drift differs from this SQLCipher bridge. Keep the lockfile and prove Android/iOS encryption before upgrades. See [Drift encryption documentation](https://drift.simonbinder.eu/platforms/encryption/) and the [publisher package](https://pub.dev/packages/sqlcipher_flutter_libs/versions/0.6.8).
- Third-party Dart/Flutter license notices are bundled. Native Gradle/CocoaPods license review, current dependency advisory review, action SHA pinning, binary inspection and independent security review remain release gates.

## Native acceptance protocol

Run `DEVICE_AUDIT_PROTOCOL.md` on an API 24-class device, a current Android device and a supported iPhone. Test cold-boot key access, failed/changed biometric enrollment, PIN timeout and clock rollback/reboot, screen capture/recent preview, OS backup exclusion, tampered files, interrupted save/restore, and target-device recovery. None of those physical-device results is labelled passed here.

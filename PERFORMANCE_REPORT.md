# Performance report — 2026-11-29

## Scope

These measurements ran on this Linux x86_64 execution host with Flutter 3.38.5 and real **SQLCipher 4.10.0 community**. They are host test/SQL measurements, not Android release or iPhone benchmarks. Shared-runner scheduling, debug/JIT test execution, cache state and storage differ from a user's phone. No physical device or profiler was connected.

## Drift repository stress run

`test/performance_test.dart` seeds 100,001 balanced expense transactions, rebuilds summaries, then saves 15 additional transactions through the real repository. Including the opening balance, the final database has **100,017 transactions**. Ledger integrity, foreign keys, cached balances and expected wallet balance are asserted. Seed plus summary rebuild took **6.347 s**.

| Operation | Median, ms | Empirical P95, ms | Samples |
|---|---:|---:|---:|
| Repository transaction save | 11.302 | 14.375 | 15 |
| Repository title search, first 60 matches | 32.797 | 36.058 | 15 |
| Monthly totals from daily summaries | 0.099 | 0.178 | 15 |
| First 60 transactions | 1.071 | 1.605 | 15 |

Save includes Drift/isolate calls, encrypted SQLite, validation, balanced journal posting, audit data, account-cache updates and affected daily/monthly summary work. Search measures a bounded returned page, not rendering every result. Monthly totals read precomputed ledger-derived summaries; this is not PDF generation or a full-screen render. P95 is the sorted sample at floor(0.95 × (n − 1)); 15 samples provide only a coarse tail estimate. The result file states the exact sample counts.

## Direct encrypted SQL/recovery run

`tool/host_benchmark.py` uses the actual migrated schema and SQLCipher C library. It inserts 100,001 expenses and 30 timed postings: **100,031 transactions**, with seed time **24.089 s**. Direct SQL save excludes Dart/repository aggregate work and must not replace the repository timing above.

| Operation | Median, ms | Empirical P95, ms | Samples |
|---|---:|---:|---:|
| Encrypted SQL save and posting triggers | 0.672 | 0.957 | 30 |
| SQL matching-row count | 50.546 | 70.744 | 30 |
| Daily-summary sum | 0.008 | 0.014 | 30 |
| Prepare/step first row of a 60-row cursor | 0.006 | 0.007 | 30 |
| Account-balance cache lookup | 0.004 | 0.004 | 30 |

The cursor SQL harness steps the first row rather than materializing the whole page; use the repository result for full page retrieval. The second harness also checks ledger balance, foreign keys, encrypted file header, plaintext/wrong-key rejection, a child-process kill during an uncommitted write, and failed DDL rollback. All seven checks passed. This simulates a host process crash, not a phone reboot, power loss or Flutter activity kill.

## Device targets

| Requested target | Qualification |
|---|---|
| Cold start ≤ 2 s | **NOT RUN** |
| Transaction save ≤ 100 ms | Host results above; **NOT DEVICE-VERIFIED** |
| Search ≤ 200 ms | Host results above; **NOT DEVICE-VERIFIED** |
| Monthly report ≤ 300 ms | Summary query measured; complete report/device latency **NOT RUN** |
| 60 FPS | **NOT RUN** |
| ≥ 100,000 transactions | **PASS on encrypted host databases**, not a phone |
| Zero runtime external requests | Static source/permission scan **PASS**; release merged manifest and packet capture **NOT RUN** |

Implemented optimizations include database isolate, WAL/FULL durability, indexed profile/date/status and ledger lookups, keyset pagination, lazy lists, debounced search, scoped Riverpod rebuilds, bounded query cache, coalesced batch invalidation, changed-period aggregation, chart point reduction, image resizing and local assets. The ledger remains authoritative; summaries and cached balances can be rebuilt.

Raw evidence: `evidence/flutter-host-performance.json`, `evidence/flutter-host-performance-log.txt`, `evidence/host-benchmark.json`, `evidence/host-benchmark-log.txt`. Follow `DEVICE_AUDIT_PROTOCOL.md` in release/profile mode on low/mid-range phones before claiming the requested device targets.

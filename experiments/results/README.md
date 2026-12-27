# Smart Task Manager – Experimental Results

These files record the five measured trials used in the MCS4302 project report.

## 1. GET `/tasks` API response latency

Measurements were taken from the Windows development machine using PowerShell against the local FastAPI backend.

| Trial | Latency (ms) |
|---:|---:|
| 1 | 28.63 |
| 2 | 14.34 |
| 3 | 12.67 |
| 4 | 14.06 |
| 5 | 13.18 |
| **Mean** | **16.58** |
| **Minimum** | **12.67** |
| **Maximum** | **28.63** |

## 2. Offline-to-online synchronization duration

Measurements were captured from the Flutter synchronization service using `SYNC_DURATION_SECONDS` around `syncPendingTasks()`.

| Trial | Duration (s) |
|---:|---:|
| 1 | 6.284 |
| 2 | 8.462 |
| 3 | 15.194 |
| 4 | 9.341 |
| 5 | 8.056 |
| **Mean** | **9.467** |
| **Minimum** | **6.284** |
| **Maximum** | **15.194** |

## Measurement notes

- Each metric contains five trials.
- API latency is the local Windows-to-FastAPI HTTP request/response duration.
- Synchronization duration measures `syncPendingTasks()` after it is invoked. It excludes the operating system's delay in detecting restored connectivity.
- These are development-environment measurements, not production-scale benchmarks.
- CPU, memory and network-traffic measurements were not collected and are not reported.

See `performance_measurements.csv` for the trial data in spreadsheet-compatible format.

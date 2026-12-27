# Experiments

This folder contains the measurement dataset, scripts used to repeat or analyze measurements, and the recorded project results.

## Folder structure

- `data/` – trial-level measurements used in the project evaluation.
- `scripts/` – scripts to collect additional API latency measurements and summarize the dataset.
- `results/` – the reported measurements and explanatory notes.

## Recorded dataset

`data/performance_trials.csv` contains the five API latency trials and five offline-to-online synchronization duration trials reported for this project. These values were recorded during development and are not production-scale benchmarks.

The synchronization duration values were captured from the Flutter synchronization service using the `SYNC_DURATION_SECONDS` log around `syncPendingTasks()`. They exclude the operating system's delay before the connectivity-restored event is detected.

## Reproduce the analysis

From the repository root, run:

```powershell
python experiments/scripts/analyze_performance.py
```

The script reads `data/performance_trials.csv` and prints the mean, minimum, and maximum for both metrics. It does not change the dataset.

## Collect a new API latency run

Start the FastAPI backend, then run from the repository root:

```powershell
powershell -ExecutionPolicy Bypass -File experiments/scripts/measure_api_latency.ps1
```

The script sends GET requests to `http://127.0.0.1:8000/tasks` and saves a separate timestamped CSV in `data/`. Use `-BaseUrl` and `-Trials` to change the backend URL and number of requests. New measurements are separate from the previously recorded project dataset.

## Limitations

Only API response latency and offline-to-online synchronization duration were measured. CPU utilization, memory consumption, network traffic, and production-scale performance were not measured.

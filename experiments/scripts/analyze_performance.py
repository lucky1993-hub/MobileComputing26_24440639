"""Summarize the Smart Task Manager performance trial dataset.

Run from any directory with:
    python experiments/scripts/analyze_performance.py

The script reads experiments/data/performance_trials.csv and prints
mean, minimum, and maximum values. It does not modify the source dataset.
"""

from __future__ import annotations

import csv
import statistics
from pathlib import Path


SCRIPT_DIR = Path(__file__).resolve().parent
EXPERIMENTS_DIR = SCRIPT_DIR.parent
DATA_FILE = EXPERIMENTS_DIR / "data" / "performance_trials.csv"


def load_trials(path: Path) -> list[dict[str, float]]:
    if not path.is_file():
        raise FileNotFoundError(f"Measurement data not found: {path}")

    required_columns = {
        "trial",
        "get_tasks_latency_ms",
        "offline_to_online_sync_duration_s",
    }
    trials: list[dict[str, float]] = []

    with path.open("r", newline="", encoding="utf-8-sig") as csv_file:
        reader = csv.DictReader(csv_file)
        actual_columns = set(reader.fieldnames or [])
        missing = required_columns - actual_columns
        if missing:
            raise ValueError(f"CSV is missing required columns: {', '.join(sorted(missing))}")

        for line_number, row in enumerate(reader, start=2):
            try:
                trials.append(
                    {
                        "trial": int(row["trial"]),
                        "api_latency_ms": float(row["get_tasks_latency_ms"]),
                        "sync_duration_s": float(row["offline_to_online_sync_duration_s"]),
                    }
                )
            except (TypeError, ValueError) as exc:
                raise ValueError(f"Invalid measurement on CSV line {line_number}: {exc}") from exc

    if not trials:
        raise ValueError("The measurement CSV contains no trial rows.")

    return trials


def print_summary(label: str, unit: str, values: list[float], decimals: int) -> None:
    print(f"{label} ({unit})")
    print(f"  Trials: {len(values)}")
    print(f"  Mean:   {statistics.mean(values):.{decimals}f}")
    print(f"  Min:    {min(values):.{decimals}f}")
    print(f"  Max:    {max(values):.{decimals}f}")


def main() -> None:
    trials = load_trials(DATA_FILE)
    api_values = [trial["api_latency_ms"] for trial in trials]
    sync_values = [trial["sync_duration_s"] for trial in trials]

    print(f"Dataset: {DATA_FILE}")
    print_summary("GET /tasks response latency", "ms", api_values, 2)
    print_summary("Offline-to-online synchronization duration", "s", sync_values, 3)
    print("\nNote: These are development-environment measurements, not production benchmarks.")


if __name__ == "__main__":
    try:
        main()
    except (FileNotFoundError, ValueError) as error:
        raise SystemExit(f"Error: {error}") from error

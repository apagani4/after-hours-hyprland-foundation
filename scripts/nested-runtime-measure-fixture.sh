#!/usr/bin/env bash
set -euo pipefail

runtime=${1:-}
output=${2:-}
runtime_dev_root=${3:-}
[[ -n "${AH_REVIEW_REPO:-}" && -n "${AH_REVIEW_RUNTIME:-}" ]] || {
    echo 'This fixture must run through scripts/nested-review.sh.' >&2
    exit 5
}
[[ -x "$runtime" && -n "$output" && -n "$runtime_dev_root" ]] || exit 2

export AFTER_HOURS_NOCTALIA_RUNTIME_DEV_ROOT="$runtime_dev_root"
python3 "$AH_REVIEW_REPO/tests/fixtures/nested_session.py" --verify
mkdir -p "$(dirname -- "$output")"
noctalia_pid=
cleanup() {
    kill "$noctalia_pid" 2>/dev/null || true
    wait "$noctalia_pid" 2>/dev/null || true
}
trap cleanup EXIT INT TERM

"$AH_REVIEW_REPO/scripts/nested-noctalia-review.sh" "$runtime" \
    >"$AH_REVIEW_RUNTIME/noctalia-measure.log" 2>&1 &
noctalia_pid=$!
for _ in $(seq 1 80); do
    "$runtime" msg status >/dev/null 2>&1 && break
    sleep 0.25
done

clk_tck=$(getconf CLK_TCK)
printf 'phase\tsample\tcpu_percent_one_logical_core\trss_kib\tpss_kib\n' > "$output"
sample_phase() {
    local phase=$1
    local sample start end elapsed utime1 stime1 utime2 stime2 rss pss
    for sample in $(seq 1 5); do
        read -r utime1 stime1 < <(awk '{print $14, $15}' "/proc/$noctalia_pid/stat")
        start=$(date +%s%N)
        sleep 1
        read -r utime2 stime2 < <(awk '{print $14, $15}' "/proc/$noctalia_pid/stat")
        end=$(date +%s%N)
        elapsed=$((end - start))
        rss=$(awk '/^VmRSS:/ {print $2}' "/proc/$noctalia_pid/status")
        pss=$(awk '/^Pss:/ {print $2}' "/proc/$noctalia_pid/smaps_rollup")
        awk -v phase="$phase" -v sample="$sample" -v ticks="$((utime2 + stime2 - utime1 - stime1))" \
            -v hz="$clk_tck" -v elapsed="$elapsed" -v rss="$rss" -v pss="$pss" \
            'BEGIN { printf "%s\t%d\t%.3f\t%d\t%d\n", phase, sample, (ticks / hz) * 100000000000 / elapsed, rss, pss }' >> "$output"
    done
}

sample_phase idle
python3 "$AH_REVIEW_REPO/tests/fixtures/nested_session.py" --verify
"$runtime" msg panel-toggle 'after-hours/ambient-instrument:spatial_overview' >/dev/null
sleep 1
sample_phase overview_open
python3 "$AH_REVIEW_REPO/tests/fixtures/nested_session.py" --verify
"$runtime" msg panel-toggle 'after-hours/ambient-instrument:spatial_overview' >/dev/null
sleep 1
sample_phase overview_closed
printf 'Runtime measurements written to %s\n' "$output"

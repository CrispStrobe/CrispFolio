# Paired performance regression monitoring

The STUDY-14 scale receipt already measures distinct-work synthetic corpora,
separate first-visible-hit and full-query latency, sidecar size, memory, and
mid-flight cancellation/restart equality. A frozen historical timing receipt
from a different runner is not a valid speed regression gate.

The paired workflow `.github/workflows/study14-scale-regression.yml` runs the
same harness at candidate and pinned baseline commit
`d08452253c260da02eefdd59051c4210e649c29b` on the same runner, using the same
Flutter/Dart release, deterministic seed 42, 9 samples, 100,000 and 1,000,000
tokens. A manually dispatched run can add a 2,000,000-token tier. It is also
scheduled weekly. The emitted artifacts bind both revisions and raw receipt
SHA-256 digests.

The comparator rejects incomplete or incompatible reports, missing tiers,
invalid counts/metrics, mismatched environment, wrong query or corpus size,
failed cancellation, changed result rows or changed exact table/review-key
digests. The comparator does not assume equality merely because each revision
restarts successfully. Intentional output changes require review and a new
versioned baseline rather than silently updating the pinned commit.

Timing and size changes are **advisory** review flags, not statistically
significant results or hard latency service-level guarantees. The current
thresholds are 2x and at least 10 milliseconds for latency, 1.5x and at least
64 MiB for peak RSS, and 1.5x and at least 64 KiB for index size. The paired
run reduces differences in hardware but does not eliminate warm-up, order,
GC, runner load, or OS effects. Peak RSS is process high-water mark, including
earlier tiers; it is not incremental per-tier memory. If flagged, repeat runs
in both orders before changing an algorithm or a performance claim.

`study14-paired-scale` contains baseline, candidate and comparison receipts
when both runs complete. No historical text, passage snippets or private
research data are uploaded. Actual installed-corpus scalability and mobile/web
device latency remain separate evaluations. The 2M tier is opt-in until
runner memory and time are measured.

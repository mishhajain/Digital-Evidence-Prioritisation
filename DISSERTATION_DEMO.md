# Dissertation Demo Guide

## Best Live Demo Option

Use the offline launcher from the project root:

```powershell
powershell -ExecutionPolicy Bypass -File .\run_offline_demo.ps1 -Mode quick -Case both
```

Or just run:

```cmd
.\run_offline_demo.cmd -Mode quick -Case both
```

If you want a fully guided offline launch with no flags, run:

```cmd
.\run_offline_demo.cmd
```

The launcher defaults to `-CrimeType hacking`, so it also exports a hacking-only evidence bundle automatically.

If you want to pick the crime type from a menu instead:

```powershell
powershell -ExecutionPolicy Bypass -File .\run_offline_demo.ps1 -Mode quick -Case both -SelectCrimeType
```

This is the safest presentation path because it:

- runs fully offline
- uses the fine-tuned checkpoint already stored in `checkpoints\hacking_case_bootstrap.pt`
- refreshes the polished Markdown and CSV summaries in `reports\`
- writes one combined briefing file to `reports\offline_demo_summary.md`
- writes a dissertation-ready HTML report to `reports\dissertation_model_report.html`
- writes feature-matrix CSV exports and SVG charts into `reports\`

## If You Want To Re-Score Live

Run one case live from the extracted evidence tree:

```powershell
powershell -ExecutionPolicy Bypass -File .\run_offline_demo.ps1 -Mode score -Scope focused -Case 4dell
```

Or:

```powershell
powershell -ExecutionPolicy Bypass -File .\run_offline_demo.ps1 -Mode score -Scope focused -Case schardt
```

This reruns the fine-tuned model on the strongest suspicious folders and regenerates:

- `results\*_hacking_finetuned_focused.json`
- `reports\*_hacking_finetuned_top25_focused.md`
- `reports\*_hacking_finetuned_top25_focused.csv`
- `reports\offline_demo_summary.md`

If you want the full evidence tree instead, use `-Scope full`.

## If Your Guide Asks How The Model Was Tuned

```powershell
powershell -ExecutionPolicy Bypass -File .\run_offline_demo.ps1 -Mode retrain -Case 4dell
```

That refreshes:

- `checkpoints\hacking_case_bootstrap.pt`
- `checkpoints\hacking_case_bootstrap_metrics.json`

## What To Open During The Demo

Open these files after the run:

- `reports\offline_demo_summary.md`
- `reports\dissertation_model_report.html`
- `reports\4Dell_hacking_finetuned_top25.md`
- `reports\SCHARDT_hacking_finetuned_top25.md`
- `reports\4dell_full_feature_matrix.csv`
- `reports\schardt_full_feature_matrix.csv`
- `reports\crime_exports\4dell_full_hacking\crime_type_summary.md`
- `reports\crime_exports\schardt_full_hacking\crime_type_summary.md`

## Suggested 60-Second Explanation

You can describe it like this:

1. The system ingests extracted forensic files from a disk image.
2. It computes integrity, behavioral, syntactic, and structural features for every file.
3. A fine-tuned PyTorch scorer combines those features with case-brief similarity.
4. File scores are propagated upward into folder confidence scores.
5. The report highlights the most suspicious folders and files for investigator review.
6. The evaluation report also shows precision, recall, accuracy, and validation graphics.

## Important Dissertation Note

This is a workable offline research prototype for demonstration and dissertation evaluation. The current checkpoint is bootstrapped from weak labels on the supplied hacking scenarios, so it is appropriate to present as a case-specific triage model rather than a production-validated forensic classifier.

# Automated Forensic Drive Image Triage

This project is a PyTorch-based framework for automated forensic drive image triage. It ingests either:

- raw drive images through `pytsk3` / The Sleuth Kit-compatible parsing, or
- segmented E01/EWF image sets when `pyewf` is available, or
- split raw DD images such as `SCHARDT.001`, `SCHARDT.002`, ... as one logical image, or
- pre-extracted evidence folders from a mounted image or prior carving step.

The pipeline scores individual files, propagates those scores upward into folder confidence scores, and produces human-readable justifications for flagged folders.

## What Is Included

- Drive-image ingestion for allocated and deleted file recovery
- Feature engineering for the requested integrity, behavioral, syntactic, and structural vectors
- Multimodal scoring with:
  - Legal-BERT-style text encoding via Hugging Face transformers
  - MobileNet-style image encoding via torchvision
  - a lightweight relation-aware GNN for temporal/process-link correlation
- Bottom-up folder aggregation using:

  `S_folder = alpha * max(S_files) + (1 - alpha) * mean(S_files)`

- Integrated Gradients-based structured feature explainability when `captum` is available
- Case-brief similarity scoring for zero-shot adaptation
- JSON output with folder confidence scores and justifications

## Install

```bash
python -m venv .venv
.venv\Scripts\activate
pip install -r requirements.txt
```

## Quick Start

Score a previously extracted evidence tree:

```bash
python -m forensic_triage.cli \
  --extracted-root "C:\evidence\extracted" \
  --case-brief "Looking for stolen design documents, deleted PDFs, and compressed archives exchanged shortly before exfiltration." \
  --keywords secrets,invoice,wire,passport,contract \
  --output-json triage_results.json
```

By default, the CLI also writes a user-friendly PDF summary next to the JSON output. You can override the location with `--output-pdf` or disable it with `--skip-pdf-report`.

Parse a raw drive image and extract files before scoring:

```bash
python -m forensic_triage.cli \
  --image-path "C:\evidence\disk01.img" \
  --extraction-dir "C:\evidence\triage_extract" \
  --case-brief-file case_brief.txt \
  --output-json triage_results.json
```

Test the framework against your hacking-case images:

```bash
python -m forensic_triage.cli \
  --image-path "C:\drive image hacking case\4Dell Latitude CPi.E01" \
  --extraction-dir "C:\Users\mishh\OneDrive\Documents\New project\extracted\4Dell_Latitude_CPi" \
  --case-brief-file "C:\Users\mishh\OneDrive\Documents\New project\case_briefs\hacking_scenario.txt" \
  --keywords hacker,trojan,password,netcat,ftp,exfiltration,log,attack,exploit,credential \
  --output-json "C:\Users\mishh\OneDrive\Documents\New project\results\4Dell_hacking_triage.json"
```

```bash
python -m forensic_triage.cli \
  --image-path "C:\drive image hacking case\SCHARDT.001" \
  --extraction-dir "C:\Users\mishh\OneDrive\Documents\New project\extracted\SCHARDT" \
  --case-brief-file "C:\Users\mishh\OneDrive\Documents\New project\case_briefs\hacking_scenario.txt" \
  --keywords hacker,trojan,password,netcat,ftp,exfiltration,log,attack,exploit,credential \
  --output-json "C:\Users\mishh\OneDrive\Documents\New project\results\SCHARDT_hacking_triage.json"
```

Optional process-link sidecar JSON:

```json
{
  "Users/Alice/Documents/report.docx": "winword.exe",
  "Users/Alice/AppData/Local/Temp/archive.zip": "7z.exe"
}
```

Pass it with `--process-links-json process_links.json`.

## Fine-Tuning

Bootstrap a case-specific checkpoint from the included hacking-case manifest:

```bash
python -m forensic_triage.training \
  --manifest "C:\Users\mishh\OneDrive\Documents\New project\training_manifests\hacking_case_bootstrap.json" \
  --checkpoint-out "C:\Users\mishh\OneDrive\Documents\New project\checkpoints\hacking_case_bootstrap.pt" \
  --metrics-out "C:\Users\mishh\OneDrive\Documents\New project\checkpoints\hacking_case_bootstrap_metrics.json"
```

Run inference with the fine-tuned checkpoint:

```bash
python -m forensic_triage.cli \
  --extracted-root "C:\Users\mishh\OneDrive\Documents\New project\extracted\4Dell_Latitude_CPi\2_NTFS___exFAT_(0x07)" \
  --case-brief-file "C:\Users\mishh\OneDrive\Documents\New project\case_briefs\hacking_scenario.txt" \
  --keywords hacker,trojan,password,netcat,ftp,exfiltration,log,attack,exploit,credential \
  --model-checkpoint "C:\Users\mishh\OneDrive\Documents\New project\checkpoints\hacking_case_bootstrap.pt" \
  --model-score-weight 0.5 \
  --flag-threshold 0.5 \
  --disable-images \
  --disable-graph \
  --output-json "C:\Users\mishh\OneDrive\Documents\New project\results\4Dell_hacking_finetuned.json"
```

Export only the files that match a selected crime type:

```bash
python -m forensic_triage.cli \
  --extracted-root "C:\Users\mishh\OneDrive\Documents\New project\extracted\4Dell_Latitude_CPi\2_NTFS___exFAT_(0x07)" \
  --case-brief-file "C:\Users\mishh\OneDrive\Documents\New project\case_briefs\hacking_scenario.txt" \
  --keywords hacker,trojan,password,netcat,ftp,exfiltration,log,attack,exploit,credential \
  --model-checkpoint "C:\Users\mishh\OneDrive\Documents\New project\checkpoints\hacking_case_bootstrap.pt" \
  --model-score-weight 0.5 \
  --flag-threshold 0.5 \
  --disable-images \
  --disable-graph \
  --crime-type hacking \
  --crime-threshold 0.45 \
  --crime-export-dir "C:\Users\mishh\OneDrive\Documents\New project\reports\crime_exports\4dell_full_hacking" \
  --output-json "C:\Users\mishh\OneDrive\Documents\New project\results\4Dell_hacking_finetuned.json"
```

Train directly from arbitrary evidence images or already extracted evidence roots:

```bash
python -m forensic_triage.train_from_evidence \
  --crime-type insider_theft \
  --case-brief-file "C:\Users\mishh\OneDrive\Documents\New project\case_briefs\data_leakage_scenario.txt" \
  --source "C:\Users\mishh\OneDrive\Documents\New project\datasets\data_leakage_corpus\extracted\2020jimmywilson_e01" \
  --source "C:\Users\mishh\OneDrive\Documents\New project\datasets\data_leakage_corpus\extracted\cfreds_2015_data_leakage_rm_2_e01" \
  --checkpoint-out "C:\Users\mishh\OneDrive\Documents\New project\checkpoints\data_leakage_corpus.pt" \
  --metrics-out "C:\Users\mishh\OneDrive\Documents\New project\checkpoints\data_leakage_corpus_metrics.json" \
  --evaluation-out "C:\Users\mishh\OneDrive\Documents\New project\reports\data_leakage_corpus_evaluation.json" \
  --summary-out "C:\Users\mishh\OneDrive\Documents\New project\reports\data_leakage_corpus_summary.json" \
  --disable-images \
  --disable-graph \
  --positive-threshold 0.15 \
  --negative-threshold 0.05
```

The training command also writes a readable PDF summary by default next to the summary JSON. You can override it with `--summary-pdf` or disable it with `--skip-pdf-report`.

Score a case directly with the trained checkpoint:

```bash
python -m forensic_triage.cli \
  --extracted-root "C:\Users\mishh\OneDrive\Documents\New project\datasets\data_leakage_corpus\extracted\2020jimmywilson_e01" \
  --case-brief-file "C:\Users\mishh\OneDrive\Documents\New project\case_briefs\data_leakage_scenario.txt" \
  --keywords "confidential,secret,internal,customer,payroll,sourcecode,proprietary,export,usb,leak,upload,backup,archive,exfiltration" \
  --model-checkpoint "C:\Users\mishh\OneDrive\Documents\New project\checkpoints\data_leakage_corpus.pt" \
  --model-score-weight 0.5 \
  --flag-threshold 0.2 \
  --disable-images \
  --disable-graph \
  --crime-type insider_theft \
  --crime-threshold 0.15 \
  --crime-export-dir "C:\Users\mishh\OneDrive\Documents\New project\reports\crime_exports\jimmywilson_insider_theft" \
  --output-json "C:\Users\mishh\OneDrive\Documents\New project\results\jimmywilson_insider_theft_triage.json"
```

## Offline Dissertation Demo

Use the included PowerShell launcher when you want a presentation-friendly offline run:

```powershell
powershell -ExecutionPolicy Bypass -File .\run_offline_demo.ps1 -Mode quick -Case both
```

If you want the easiest offline path, just run the launcher with no arguments and choose from the menus:

```cmd
.\run_offline_demo.cmd
```

To choose the crime type from a simple menu:

```powershell
powershell -ExecutionPolicy Bypass -File .\run_offline_demo.ps1 -Mode quick -Case both -SelectCrimeType
```

Modes:

- `quick`: reuse the existing fine-tuned JSON outputs and regenerate the polished reports.
- `score`: rerun the fine-tuned model on the extracted evidence tree and regenerate reports.
- `retrain`: rebuild the fine-tuned checkpoint from the weak-label manifest.
- `full`: retrain the checkpoint and then rerun scoring.

Scopes for `score` / `full`:

- `full`: process the complete extracted evidence tree.
- `focused`: process only the suspicious folders surfaced during training, which is much faster for a live dissertation demo.

Case presets:

- `4dell`
- `schardt`
- `both`

The launcher forces offline mode and writes a combined briefing file to:

`C:\Users\mishh\OneDrive\Documents\New project\reports\offline_demo_summary.md`

By default it also creates a crime-type extraction bundle for the selected profile, such as:

`C:\Users\mishh\OneDrive\Documents\New project\reports\crime_exports\4dell_full_hacking`

It also generates a dissertation-ready evaluation bundle:

- `C:\Users\mishh\OneDrive\Documents\New project\reports\dissertation_model_report.html`
- `C:\Users\mishh\OneDrive\Documents\New project\reports\dissertation_model_report.md`
- `C:\Users\mishh\OneDrive\Documents\New project\reports\4dell_full_feature_matrix.csv`
- `C:\Users\mishh\OneDrive\Documents\New project\reports\schardt_full_feature_matrix.csv`
- `C:\Users\mishh\OneDrive\Documents\New project\reports\dissertation_assets\*.svg`

The dissertation report includes:

- extracted feature coverage grouped by integrity, behavioral, syntactic, and structural signals
- validation accuracy, precision, recall, and F1
- a confusion-matrix graphic
- a training-history graphic
- per-case folder-score and feature-signal graphics
- full feature-matrix CSV exports for both evidence sets
- crime-type-filtered evidence exports with copied files, CSV manifests, JSON summaries, and Markdown summaries

## Output

The JSON output contains:

- per-file scores
- per-folder scores
- flagged folders with human-readable justifications
- top structured feature attributions when available

Example justification:

`92% confidence due to signature mismatches, elevated keyword density, and temporal clustering of deleted PDFs within a 5-minute window.`

## Notes

- `pytsk3` support depends on local platform compatibility.
- `E01` / `EWF` support also requires the `pyewf` / libewf Python bindings.
- Split raw image sets like `SCHARDT.001` + `SCHARDT.002` are auto-detected from the first segment you pass to `--image-path`.
- The raw neural modules are framework code and should be fine-tuned on labeled casework for production deployment.
- `training_manifests/hacking_case_bootstrap.json` is a weak-supervision bootstrap manifest, not a gold-truth annotation set.
- If the prompt's feature count is interpreted strictly as 20, this framework uses all explicitly listed file attributes and appends case-brief cosine similarity as the contextual scalar used during scoring.

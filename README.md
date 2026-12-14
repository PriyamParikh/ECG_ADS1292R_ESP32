# ECG_ADS1292R_ESP32

Design and Engineering Evaluation of a DIY AI-Enabled Single-Lead ECG Screening System for Rural India

A research prototype for local ECG acquisition, signal verification, visualisation, recording and experimental machine-learning screening. The intended research context is resource-constrained primary healthcare in India.

## System architecture

```mermaid
flowchart TD
    A[Surface electrodes] --> B[ADS1292R: PGA and 24-bit ADC]
    B -->|SPI| C[ESP32: 125 samples/s]
    C -->|UART: 230400 baud| D[Python desktop application]
    D --> E[Raw CSV recording]
    D --> F[Acquisition verification]
    D --> G[Causal display filtering and R peaks]
    G --> H[ESP32 LED and buzzer feedback]
    F -->|Verified| I[10 s feature window]
    I --> J[25 descriptors and screening model]
    J --> K[Normal / Moderate / Requires Review]
    F -->|Unverified| L[Withhold screening]
```

## Hardware

| Component | Configuration |
|---|---|
| Analogue front end | ProtoCentral ADS1292R breakout, 24-bit ADC |
| ECG channel | CH2; nominal gain 12 |
| Controller | ESP32-WROOM-32 |
| Acquisition | 125 samples/s |
| Host communication | Wired UART/USB, 230400 baud |
| Feedback | LED and buzzer |
| Mechanical design | 3D-printed enclosure |

The original wiring and firmware instructions are preserved in [the hardware and operation guide](docs/ORIGINAL_README.md). These are research configuration notes, not patient-use instructions.

## Repository layout

```text
app/
  ecg_console/            Desktop UI, DSP, serial protocol, verification
    assets/               Application icons
    ml_training/          Random Forest training source and model artifacts
  recordings/             Six anonymised hardware ECG recordings
  requirements.txt
  run.py
firmware/
  src/main.cpp            ESP32 firmware
  platformio.ini          PlatformIO configuration
data/
  ml_training_features_dataset.csv  2,919 feature vectors
analysis/
  benchmark.py           Recording-separated classifier comparison
docs/
  ORIGINAL_README.md      Original project documentation
  DATA_AVAILABILITY.md    Data release status
  MODEL_NOTES.md          Training and deployment limitations
```

## Software installation (Python 3.13)

From the extracted repository root, run:

```powershell
py -3.13 -m pip install -r app/requirements.txt
py -3.13 app/run.py
```

The commands use the selected Python interpreter directly. Optional original Windows launchers (`start.cmd`, `setup_env.cmd`) create their own environment instead.

Simulation mode can be used for software demonstrations without connecting a person or a physical acquisition device. The app can also replay the included anonymised CSV recordings. This package has not been tested on physical hardware.

## Firmware development

The firmware uses PlatformIO and the Arduino framework for ESP32. From the repository root:

```powershell
py -3.13 -m pip install platformio
py -3.13 -m platformio run -d firmware
```

The original flashing helper is also retained. Use bench equipment only unless the required medical electrical safety and ethics requirements have been satisfied.

## Machine learning and research results

The original Random Forest trainer, feature extractor, inference code and three original model artifacts are included. Only load pickle files from a trusted source. The original trainer uses constructed feature perturbations and random stratified folds; those results do not establish independent clinical validation.

A separate recording-separated comparison of six classifiers is supplied in `analysis/benchmark.py`. It starts from the 417 original feature rows in the released dataset, splits source recording identifiers before generating new perturbations, and exports classifier scores and confusion matrices. The benchmark is distinct from the stored deployment model.

```powershell
py -3.13 analysis/benchmark.py
```

The original training workflow may also be run using `py -3.13 app/ecg_console/ml_training/train_model.py`. It uses the raw recordings available locally; some source recordings used for the original feature dataset are not present in this release. Retraining can therefore yield different model results. See [model notes](docs/MODEL_NOTES.md).

## Data availability

The project owner has authorised sharing the supplied research data. This package includes six anonymised hardware logs (85,129 samples), the original 2,919-row feature dataset (417 hardware-derived and 2,502 generated feature vectors), and the original model artifacts. Recording identifiers and absolute host timestamps were replaced; relative arrival timing, device timestamps, ADC counts, sequence fields and numeric feature values were retained. The dataset contains constructed screening labels, not independently confirmed diagnoses. See [data documentation](docs/DATA_AVAILABILITY.md).

## Research status and safety

This is an experimental engineering prototype, not a certified medical device. The labels are experimental screening categories, not clinical diagnoses or validated risk predictions. A Normal label does not rule out disease. Nominal ADC scaling is not measured amplitude calibration. Electrical isolation, leakage-current testing, reference calibration and independent clinical validation are required before any patient-facing deployment.

## Citation and licensing

Please cite the associated manuscript once its publication details are available. No open-source licence is assigned by this package; the project owners should confirm code and asset rights and choose a licence before public release.

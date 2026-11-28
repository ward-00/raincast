<div align="center">
  <img src="assets/design/logo_border.png" alt="Raincast Logo" width="100" />
  <h1>Raincast</h1>
  <p><strong>30-Day Rainfall Prediction · Powered by On-Device Deep Learning</strong></p>
  <p>
    <a href="https://doi.org/10.33395/sinkron.v10i2.16003">📄 Research Paper</a> ·
    Universitas Pelita Harapan (UPH)
  </p>
</div>

---

## App Preview

<div align="center">
  <table>
    <tr>
      <td align="center">
        <img src="assets/preview/home.png" alt="Home Screen" width="200" /><br/>
        <sub><b>Home</b></sub>
      </td>
      <td align="center">
        <img src="assets/preview/select_dataset.png" alt="Select Dataset" width="200" /><br/>
        <sub><b>Select Dataset</b></sub>
      </td>
      <td align="center">
        <img src="assets/preview/run_forecast.png" alt="30-Day Outlook" width="200" /><br/>
        <sub><b>30-Day Outlook</b></sub>
      </td>
    </tr>
    <tr>
      <td align="center">
        <img src="assets/preview/observed.png" alt="Observed Comparison" width="200" /><br/>
        <sub><b>Observed Comparison</b></sub>
      </td>
      <td align="center">
        <img src="assets/preview/chart.png" alt="Rainfall Chart" width="200" /><br/>
        <sub><b>Rainfall Chart</b></sub>
      </td>
      <td align="center">
        <img src="assets/preview/explainer.png" alt="Forecast Explainer" width="200" /><br/>
        <sub><b>Forecast Explainer</b></sub>
      </td>
    </tr>
  </table>
</div>

---

## About

Raincast is a Flutter mobile application for 30-day rainfall forecasting using on-device TFLite deep learning models. It was developed as part of an internal research initiative at **Universitas Pelita Harapan (UPH)**.

| | |
|---|---|
| **Authors** | Edward Alexandra, Manson Lie, Randy Liminson |
| **Supervisor** | Frans Mikael Sinaga |
| **Research Paper** | [doi.org/10.33395/sinkron.v10i2.16003](https://doi.org/10.33395/sinkron.v10i2.16003) |

---

## Features

- 📂 **Bundled datasets** — daily weather data for Deli Serdang and Medan, selectable in one tap
- 🧠 **Three deep learning models** to choose from:
  - **LSTM** — Long Short-Term Memory (Sequential)
  - **Bi-LSTM** — Bidirectional LSTM
  - **CNN-BiLSTM** — Convolutional + Bidirectional LSTM (Hybrid)
- 🌦️ **Weekly outlook** — rough chance of rain and expected rainy days per week, instead of precise daily mm
- 👀 **Observed comparison** — compare the outlook with observed rainfall, week by week
- 📊 **Interactive chart** with zoom and scroll; forecast days are shaded by chance of rain, with the raw model output available as a toggle
- 💡 **Built-in explainer** — why 30-day rainfall forecasts can't pin down storm days
- 🔒 **Fully on-device** — no internet connection required for inference

---

## How It Works

Each model takes the last **30 days** of weather data (16 features per day) as input and outputs **30 predicted daily rainfall values** in mm. Inference runs fully on-device via TFLite, ensuring privacy and offline availability.

```
Bundled Weather Data (.xlsx)
        │
        ▼
  Feature Extraction (16 features/day × 30 days)
        │
        ▼
  On-Device TFLite Model (LSTM / Bi-LSTM / CNN-BiLSTM)
        │
        ▼
  30-Day Forecast of log(rain + 1)
        │
        ▼
  Chance of Rain per Day → Expected Rainy Days per Week
```

The models output an expected log-rainfall, which converted back to mm is a flat 1–3 mm line. The app reads it as a wetness score instead: dividing by the log-rainfall of a typical wet day (`kWetDayLogRain` in `lib/services/outlook.dart`) gives a rough chance of rain.

---

## Datasets

Datasets live in `assets/datasets/` and are listed in `assets/datasets/datasets.json`:

```json
{
  "datasets": [
    {
      "id": "deli-serdang-rainy-2026",
      "title": "Deli Serdang",
      "subtitle": "Rainy season · Oct 2026",
      "season": "rainy",
      "file": "deli_serdang_rainy_2026.xlsx",
      "inputEnd": "2026-09-30"
    }
  ]
}
```

| Field | Required | Meaning |
|---|---|---|
| `id` | yes | Unique key |
| `title` | yes | Place name on the tile |
| `subtitle` | no | Season and period on the tile |
| `season` | no | `rainy`, `dry` or `transition` (tile icon) |
| `file` | yes | Daily weather data in BMKG `.xlsx` format, or a list of files to merge |
| `inputEnd` | no | Last day the model sees (`YYYY-MM-DD`). Days after it are held back for the observed comparison |

Each dataset needs at least 30 consecutive days up to `inputEnd`, and ideally the 30 days after it. Files are parsed at startup; a missing or malformed file shows its error on the tile.

Missing values (`8888`, `9999`, blank, `-`) are imputed as in training: the value from 1–3 days earlier, otherwise the median of the surrounding 7 days. Days that still can't be filled are dropped, which the app reports as a date gap.

---

## Requirements

- Flutter SDK `^3.11.3`
- Daily weather data in BMKG `.xlsx` format in `assets/datasets/`
- Model and scaler assets in `assets/model/` and `assets/scaler/`

---

## Getting Started

```bash
# Install dependencies
flutter pub get

# Run the app
flutter run
```

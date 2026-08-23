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
        <img src="assets/preview/insert_data.png" alt="Insert Data" width="200" /><br/>
        <sub><b>Insert Data</b></sub>
      </td>
      <td align="center">
        <img src="assets/preview/run_forecast.png" alt="Run Forecast" width="200" /><br/>
        <sub><b>Run Forecast</b></sub>
      </td>
      <td align="center">
        <img src="assets/preview/forecast_detail.png" alt="Forecast Detail" width="200" /><br/>
        <sub><b>Forecast Detail</b></sub>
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

- 📂 **Upload historical weather data** via `.xlsx` file (BMKG format)
- 🧠 **Three deep learning models** to choose from:
  - **LSTM** — Long Short-Term Memory (Sequential)
  - **Bi-LSTM** — Bidirectional LSTM
  - **CNN-BiLSTM** — Convolutional + Bidirectional LSTM (Hybrid)
- 📊 **Interactive chart** with zoom and scroll, overlaying historical data with the 30-day forecast
- 📋 **Forecast data table** — day-by-day breakdown with rainfall category (Dry / Light / Moderate / Heavy)
- 📈 **Summary statistics** — total, average, peak rainfall, and rainy day count
- 🔒 **Fully on-device** — no internet connection required for inference

---

## How It Works

Each model takes the last **30 days** of weather data (16 features per day) as input and outputs **30 predicted daily rainfall values** in mm. Inference runs fully on-device via TFLite, ensuring privacy and offline availability.

```
Historical Data (.xlsx)
        │
        ▼
  Feature Extraction (16 features/day × 30 days)
        │
        ▼
  On-Device TFLite Model (LSTM / Bi-LSTM / CNN-BiLSTM)
        │
        ▼
  30-Day Rainfall Forecast (mm/day)
```

---

## Requirements

- Flutter SDK `^3.11.3`
- A `.xlsx` file with daily weather data in the format provided by **BMKG**
- Model and scaler assets in `assets/model/` and `assets/scaler/`

---

## Getting Started

```bash
# Install dependencies
flutter pub get

# Run the app
flutter run
```

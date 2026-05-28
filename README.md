# Rainfall Forecast

A Flutter mobile application for 30-day rainfall forecasting using on-device TFLite deep learning models. Developed as part of an internal research initiative at Universitas Pelita Harapan (UPH).

**Research paper:** https://doi.org/10.33395/sinkron.v10i2.16003

**Authors:** Edward Alexandra, Manson Lie, Randy Liminson

**Supervisor:** Frans Mikael Sinaga

## Features

- Upload historical weather data via `.xlsx` file
- Run 30-day rainfall forecast using one of three models:
  - **LSTM** — Long Short-Term Memory
  - **Bi-LSTM** — Bidirectional LSTM
  - **CNN-BiLSTM** — Convolutional + Bidirectional LSTM
- Interactive chart with zoom and scroll, showing historical data alongside the forecast
- Forecast summary stats: total, average, and peak rainfall

## How It Works

Each model takes the last 30 days of weather data (16 features per day) as input and outputs 30 predicted daily rainfall values in mm. Inference runs fully on-device via TFLite.

## Requirements

- Flutter SDK `^3.11.3`
- A `.xlsx` file with daily weather data in the format as provided by BMKG.
- Model and scaler assets in `assets/model/` and `assets/scaler/`

## Getting Started

```bash
flutter pub get
flutter run
```

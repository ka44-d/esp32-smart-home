# ESP32 Smart Home

An IoT smart-home system built with an **ESP32**, a **Flutter** mobile application, and **Firebase Realtime Database**. It monitors fire, gas, and distance; controls a light, fan, and servo door; stores readings and commands in the cloud; and presents statistics and statistical risk analysis in the mobile app.

This project was developed for the **IoT in Mobile Technology** course.

## Features

- Flame, MQ-2 gas, and ultrasonic distance sensing.
- Automatic safety rules running locally on the ESP32:
  - Gas forces the ventilation fan and buzzer on, even if the fan is off in the app.
  - Fire or gas activates the buzzer and warning LED.
  - The servo door opens when a person is within an adjustable distance threshold.
- Flutter dashboard with live sensor and device state.
- Mobile control of the light and fan.
- Adjustable door-opening distance and fan hold time after gas clears.
- Firebase history, event, and command logging.
- Statistics for today, the last 7 days, or all stored readings, including current values, daily and weekly averages, and activation counts.
- On-device statistical analysis in Flutter:
  - 0–100 risk score.
  - Poisson-based fire/gas probability estimates for the next 30 and 60 minutes.
  - Z-score anomaly detection.
  - Linear-regression activity trend.
  - The analysis is a probabilistic indication, not a guarantee.

## System Architecture

```text
Flame / MQ-2 / Ultrasonic
            |
            v
          ESP32  <---- controls ----  Firebase Realtime Database
            |                              ^             |
            |---- state/history/events ----|             |
            v                                            v
 Servo / Fan Relay / LED / Buzzer / LCD           Flutter App
```

- The ESP32 publishes live state about every second.
- A timestamped history snapshot is stored every 10 seconds.
- State changes are stored as events.
- The Flutter app writes light, fan, and threshold controls to Firebase.
- App and local-control commands are logged.

## Hardware

- ESP32 development board
- Flame sensor
- MQ-2 gas sensor
- HC-SR04 ultrasonic sensor
- SG90 servo motor
- Single-channel relay module and DC fan
- LED with a 220 Ω resistor
- Buzzer
- Fire and gas warning LEDs
- 16x2 I2C LCD

See [docs/wiring.md](docs/wiring.md) for the pin map and power notes.

## Repository Structure

```text
esp32-smart-home/
├── esp32/
│   └── smart/
│       └── smart.ino
├── flutter_app/
│   ├── android/
│   ├── lib/
│   ├── test/
│   └── pubspec.yaml
└── docs/
    ├── firebase-structure.md
    └── wiring.md
```

## Configuration

Real Wi-Fi credentials, the local API key, and the Firebase database URL are intentionally not included in this repository.

### ESP32

Open `esp32/smart/smart.ino` and replace:

```cpp
const char *SSID = "YOUR_WIFI_NAME";
const char *PASS = "YOUR_WIFI_PASSWORD";
const char *API_KEY = "CHANGE_ME_LOCAL_API_KEY";
const char *DB = "https://YOUR_PROJECT-default-rtdb.REGION.firebasedatabase.app";
```

Then upload the sketch to the ESP32 using the Arduino IDE or another ESP32-compatible toolchain.

### Flutter App

Open `flutter_app/lib/config.dart` and replace the placeholder database URL with your Firebase Realtime Database URL.

```bash
cd flutter_app
flutter pub get
flutter run
```

To build an Android release APK:

```bash
flutter build apk --release
```

> The repository snapshot omits generated binary launcher icons and the Gradle wrapper JAR. If your Flutter setup requires them, regenerate the Android platform files with `flutter create --platforms=android .` inside `flutter_app/` before building.

## Firebase

Create a Firebase Realtime Database and use the structure documented in [docs/firebase-structure.md](docs/firebase-structure.md).

For a production deployment, enable Firebase Authentication and restrictive database rules. Do not leave a real database in public test mode.

## Team

- كمال ايمن محمد كمال خضر
- احمد اكمل رزق ابراهيم
- علي محمود علي محمود
- احمد السيد بدوي سويلم
- محمد ياسر حفني سليم

## Limitations

- Fire and gas readings are boolean values, not measured concentrations or intensities.
- The statistical analysis depends on the amount and quality of stored history.
- Temperature, humidity, light-level, and motion sensors are possible future additions.

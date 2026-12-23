# Silah: Smart Rak'ah Counter

Silah counts rak'ahs with a wearable ESP32 device and shows the count live in a Flutter Android app through Firebase.

**Team:** Hala Kadry Hassn Abomosa, Mazen Alaraby Elmowafy, Shahd Adel Ibrahim Hmayed, Amr Khaled Ibrahim Elkhamisy

## How it works

1. A motion sensor (MPU6050) on the back of the neck measures how far the wearer bends.
2. The ESP32 counts a bend above 60° and waits for the wearer to return below 20°. Three bends (one bow and two prostrations) make one rak'ah.
3. The wrist unit shows progress on an OLED display and confirms events with a buzzer.
4. The device sends its state to Firebase Realtime Database over HTTPS.
5. The app shows the live count, sends commands, and saves prayers, streaks and reports.

![Architecture](docs/images/architecture.png)

## Repository layout

| Folder | Content |
|---|---|
| `app/` | Flutter Android app |
| `app/database.rules.json` | Firebase Realtime Database rules |
| `firmware/Smart_Rakat_Counter_Firebase/` | ESP32 Arduino sketch |
| `firmware/host-test/` | Test that runs the sketch's logic on a computer, without hardware |
| `docs/images/` | Architecture, wiring and flow diagrams |

## Hardware

ESP32 DevKit V1, MPU6050, SSD1306 OLED (128 × 64, I²C), push button, active buzzer and a battery supply.

| Part | Pins |
|---|---|
| MPU6050 and OLED | SDA to GPIO21, SCL to GPIO22, VCC to 3V3, GND |
| Push button | GPIO32 to GND |
| Buzzer | + to GPIO33, − to GND |

![Wiring](docs/images/wiring.png)

## Setup

### 1. Firebase

1. Create a Firebase project and enable **Anonymous** and **Email/Password** sign-in.
2. Create a Realtime Database and publish the rules in `app/database.rules.json`.
3. Register an Android app with the package name `com.silah.rakat_counter`.

### 2. App

1. Replace every `PASTE` value in `app/lib/firebase_options.dart` with the values of your Firebase project. The app shows a setup screen until you do.
2. Run:

```bash
cd app
flutter pub get
flutter test
flutter run
```

The lock file needs Flutter 3.47 or newer.

### 3. Firmware

1. In the Arduino IDE, install the ESP32 board package and these libraries: Adafruit SSD1306, Adafruit GFX, Adafruit MPU6050 and Adafruit Unified Sensor.
2. Open `Smart_Rakat_Counter_Firebase.ino` and set the Wi-Fi name and password, Web API key, database URL and `DEVICE_ID`.
3. Select **ESP32 Dev Module** and upload. Keep the sensor still for about one second after each reset.
4. In the app, sign in with an email account, open **Account**, enter the same device ID and link the device.

Do not commit your real Wi-Fi password or keys.

### Host test

This needs a C++ compiler such as `g++`. It uses synthetic motion and a simulated server, so it checks the program logic and not the accuracy of the real device.

```bash
cd firmware/host-test
g++ -O2 -w -Iinc -DTRACE='"trace.txt"' -DSKETCH='"../Smart_Rakat_Counter_Firebase/Smart_Rakat_Counter_Firebase.ino"' test.cpp -o hosttest
./hosttest
```

## Known limitations

- The firmware reads the gyroscope x-axis (`gyro.x`), but the bend angle needs the y-axis. Counting works in the host test, with a larger angle error.
- The firmware does not handle the app's **stop** command and does not save partial sessions.
- The firmware does not validate the server's TLS certificate.
- The database rules let any signed-in user, including anonymous users, read and write device data. This is acceptable only for a prototype.
- The app supports Android only.

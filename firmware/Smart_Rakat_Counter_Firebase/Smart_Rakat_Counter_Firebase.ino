/*
 * ============================================================
 *  SMART RAKAT COUNTER — ESP32 DevKit V1  +  Firebase (IoT)
 *  Arduino framework via ESP32 Arduino Core
 *
 *  Libraries (Tools → Manage Libraries):
 *    • Adafruit SSD1306
 *    • Adafruit GFX Library
 *    • Adafruit MPU6050
 *    • Adafruit Unified Sensor
 *  (WiFi / HTTPClient / WiFiClientSecure جاهزين مع ESP32 core —
 *   مفيش مكتبة Firebase لازم تتنزل، بنكلم الـ REST API مباشرة)
 *
 *  Wiring:
 *    D22 / GPIO22 (SCL) → MPU6050 SCL + OLED SCL
 *    D21 / GPIO21 (SDA) → MPU6050 SDA + OLED SDA
 *    3V3       → MPU6050 VCC + OLED VCC
 *    GND       → MPU6050 GND + OLED GND
 *    D32 / GPIO32 → Button (other leg → GND)
 *    D33 / GPIO33 → Active buzzer + pin  (– pin → GND)
 *
 *  Architecture:
 *    Core 1 (loop)  : sensor + counting + button + buzzer + OLED
 *    Core 0 (netTask): WiFi + Firebase (never touches I2C, never
 *                      blocks the counting logic)
 * ============================================================
 */

#include <Wire.h>
#include <WiFi.h>
#include <WiFiClientSecure.h>
#include <HTTPClient.h>
#include <Adafruit_GFX.h>
#include <Adafruit_SSD1306.h>
#include <Adafruit_MPU6050.h>
#include <Adafruit_Sensor.h>

/* ──────────────────────────────────────────────
 *  USER CONFIG  ← غيّر دول بس
 * ────────────────────────────────────────────── */
#define WIFI_SSID   "YOUR_WIFI_NAME"
#define WIFI_PASS   "YOUR_WIFI_PASSWORD"

// من Firebase Console → Project settings → General → Web API Key
#define FB_API_KEY  "YOUR_FIREBASE_WEB_API_KEY"
// من Realtime Database (من غير / في الآخر)
#define FB_DB_URL   "https://YOUR-PROJECT-default-rtdb.firebaseio.com"
// اسم الجهاز (لو عندك أكتر من جهاز خلّي كل واحد ليه اسم)
#define DEVICE_ID   "rakat01"

/* ──────────────────────────────────────────────
 *  ENUMS
 * ────────────────────────────────────────────── */
enum BendState  { STANDING,  BENDING                      };
enum BtnEvent   { BTN_NONE,  BTN_SHORT,  BTN_LONG         };
enum BuzPattern { PAT_NONE,  PAT_SHORT,  PAT_DOUBLE, PAT_LONG };

/* ──────────────────────────────────────────────
 *  PINS
 * ────────────────────────────────────────────── */
#define I2C_SDA_PIN  21
#define I2C_SCL_PIN  22
#define BUTTON_PIN   32
#define BUZZER_PIN   33

/* ──────────────────────────────────────────────
 *  CONSTANTS
 * ────────────────────────────────────────────── */
#define BEND_THRESHOLD      60.0f
#define STAND_THRESHOLD     20.0f
#define DEBOUNCE_MS         50UL
#define LONG_PRESS_MS       2000UL
#define BENDS_PER_RAKAT     3
#define BEEP_SHORT_MS       80UL
#define BEEP_DOUBLE_GAP_MS  100UL
#define BEEP_LONG_MS        1500UL

#define LIVE_HEARTBEAT_MS   3000UL   // يبعت الحالة كل 3 ثواني حتى لو مفيش تغيير
#define CMD_POLL_MS         1000UL   // يسأل عن أوامر التطبيق كل ثانية

const uint8_t TARGET_MODES[] = { 2, 3, 4 };
const uint8_t NUM_MODES      = 3;

/* ──────────────────────────────────────────────
 *  OBJECTS
 * ────────────────────────────────────────────── */
Adafruit_SSD1306 display(128, 64, &Wire, -1);
Adafruit_MPU6050 mpu;

/* ──────────────────────────────────────────────
 *  IMU STATE
 * ────────────────────────────────────────────── */
float         cf_pitch    = 0.0f;
float         gyro_off_x  = 0.0f;
unsigned long imu_prev_ms = 0;

/* ──────────────────────────────────────────────
 *  SESSION STATE
 * ────────────────────────────────────────────── */
BendState     bendState      = STANDING;
uint8_t       targetModeIdx  = 0;
uint8_t       currentRakat   = 0;
uint8_t       currentBend    = 0;
bool          sessionActive  = false;
bool          targetReached  = false;
unsigned long sessionStartMs = 0;
unsigned long sessionEndMs   = 0;     // 0 = الجلسة لسه شغالة
uint32_t      sessionId      = 0;

/* ──────────────────────────────────────────────
 *  BUTTON STATE
 * ────────────────────────────────────────────── */
bool          btnPrev     = HIGH;
unsigned long btnChangeMs = 0;
bool          btnWaiting  = false;
unsigned long btnPressMs  = 0;
bool          longFired   = false;

/* ──────────────────────────────────────────────
 *  BUZZER STATE
 * ────────────────────────────────────────────── */
BuzPattern    activePat  = PAT_NONE;
unsigned long patStartMs = 0;
bool          buzOn      = false;

/* ──────────────────────────────────────────────
 *  SHARED BETWEEN CORES (loop <-> netTask)
 * ────────────────────────────────────────────── */
volatile bool     liveDirty        = true;   // loop → net: ابعت الحالة دلوقتي
volatile bool     donePending      = false;  // loop → net: سجّل جلسة مكتملة
volatile uint32_t doneTarget       = 0;
volatile uint32_t doneDuration     = 0;
volatile int      cmdAction        = 0;      // net → loop: 0 none, 1 start, 2 mode
volatile int      cmdTarget        = 0;      // 0 = بدون تغيير
volatile bool     wifiUp           = false;

/* ══════════════════════════════════════════════
 *  IMU FUNCTIONS
 * ══════════════════════════════════════════════ */

void calibrateGyro() {
  const int SAMPLES = 200;
  double sum = 0.0;
  sensors_event_t a, g, temp;
  for (int i = 0; i < SAMPLES; i++) {
    mpu.getEvent(&a, &g, &temp);
    sum += g.gyro.x;
    delay(5);
  }
  gyro_off_x  = (float)(sum / SAMPLES);
  imu_prev_ms = millis();
  cf_pitch    = 0.0f;
}

float getPitch() {
  sensors_event_t a, g, temp;
  mpu.getEvent(&a, &g, &temp);

  float ap = atan2f(-a.acceleration.x, a.acceleration.z)
             * (180.0f / 3.14159265f);

  float gy = (g.gyro.x - gyro_off_x) * (180.0f / 3.14159265f);

  unsigned long now = millis();
  float dt = (float)(now - imu_prev_ms) / 1000.0f;
  imu_prev_ms = now;

  cf_pitch = 0.98f * (cf_pitch + gy * dt) + 0.02f * ap;
  return cf_pitch;
}

/* ══════════════════════════════════════════════
 *  SESSION
 * ══════════════════════════════════════════════ */

void resetSession() {
  currentRakat   = 0;
  currentBend    = 0;
  bendState      = STANDING;
  sessionStartMs = millis();
  sessionEndMs   = 0;
  sessionActive  = true;
  targetReached  = false;
  sessionId++;
  liveDirty      = true;
}

void setTarget(int t) {
  for (uint8_t i = 0; i < NUM_MODES; i++)
    if (TARGET_MODES[i] == t) targetModeIdx = i;
  liveDirty = true;
}

/* ══════════════════════════════════════════════
 *  BUTTON
 * ══════════════════════════════════════════════ */

BtnEvent pollButton() {
  bool cur = digitalRead(BUTTON_PIN);
  unsigned long now = millis();

  if (cur != btnPrev && (now - btnChangeMs) < DEBOUNCE_MS) cur = btnPrev;

  BtnEvent ev = BTN_NONE;

  if (cur != btnPrev) {
    btnChangeMs = now;
    if (cur == LOW) {
      btnPressMs = now;
      btnWaiting = true;
      longFired  = false;
    } else {
      if (btnWaiting && !longFired) ev = BTN_SHORT;
      btnWaiting = false;
    }
    btnPrev = cur;
  }

  if (btnWaiting && !longFired && (now - btnPressMs) >= LONG_PRESS_MS) {
    longFired  = true;
    btnWaiting = false;
    ev = BTN_LONG;
  }
  return ev;
}

/* ══════════════════════════════════════════════
 *  BUZZER
 * ══════════════════════════════════════════════ */

void startPattern(BuzPattern p) {
  activePat  = p;
  patStartMs = millis();
  buzOn      = false;
  digitalWrite(BUZZER_PIN, LOW);
}

void updateBuzzer() {
  if (activePat == PAT_NONE) return;
  unsigned long el = millis() - patStartMs;

  switch (activePat) {

    case PAT_SHORT:
      if (el < BEEP_SHORT_MS) {
        if (!buzOn) { digitalWrite(BUZZER_PIN, HIGH); buzOn = true; }
      } else {
        digitalWrite(BUZZER_PIN, LOW);
        activePat = PAT_NONE;
      }
      break;

    case PAT_DOUBLE: {
      unsigned long p1 = BEEP_SHORT_MS;
      unsigned long p2 = BEEP_SHORT_MS + BEEP_DOUBLE_GAP_MS;
      unsigned long p3 = 2UL * BEEP_SHORT_MS + BEEP_DOUBLE_GAP_MS;
      if      (el < p1) { if (!buzOn) { digitalWrite(BUZZER_PIN, HIGH); buzOn = true;  } }
      else if (el < p2) { if ( buzOn) { digitalWrite(BUZZER_PIN, LOW);  buzOn = false; } }
      else if (el < p3) { if (!buzOn) { digitalWrite(BUZZER_PIN, HIGH); buzOn = true;  } }
      else { digitalWrite(BUZZER_PIN, LOW); activePat = PAT_NONE; }
      break;
    }

    case PAT_LONG:
      if (el < BEEP_LONG_MS) {
        if (!buzOn) { digitalWrite(BUZZER_PIN, HIGH); buzOn = true; }
      } else {
        digitalWrite(BUZZER_PIN, LOW);
        activePat = PAT_NONE;
      }
      break;

    default:
      digitalWrite(BUZZER_PIN, LOW);
      activePat = PAT_NONE;
      break;
  }
}

/* ══════════════════════════════════════════════
 *  DISPLAY
 * ══════════════════════════════════════════════ */

void updateDisplay() {
  display.clearDisplay();
  display.setTextSize(1);
  display.setTextColor(SSD1306_WHITE);

  unsigned long end = sessionEndMs ? sessionEndMs : millis();
  unsigned long ms  = sessionActive ? end - sessionStartMs : 0;
  unsigned long ts  = ms / 1000;
  char t[10];
  snprintf(t, sizeof(t), "%02lu:%02lu:%02lu",
           ts / 3600, (ts % 3600) / 60, ts % 60);

  display.setCursor(0, 0);
  display.print("Time: "); display.print(t);

  display.setCursor(0, 14);
  display.print("Target: ");
  display.print(TARGET_MODES[targetModeIdx]);
  display.print(" Rakats");

  display.setCursor(0, 28);
  display.print("Rakat:  ");
  display.print(currentRakat); display.print(" / ");
  display.print(TARGET_MODES[targetModeIdx]);

  display.setCursor(0, 42);
  display.print("Bend:   ");
  display.print(currentBend); display.print(" / ");
  display.print(BENDS_PER_RAKAT);

  display.setCursor(0, 54);
  if      (targetReached)  display.print("** COMPLETE **");
  else if (!sessionActive) display.print("Select & Hold");
  else                     display.print("In Progress");

  // مؤشر صغير: نقطة = متصل بالإنترنت
  if (wifiUp) display.fillCircle(124, 4, 3, SSD1306_WHITE);

  display.display();
}

/* ══════════════════════════════════════════════
 *  FIREBASE  (REST API — runs on core 0 only)
 * ══════════════════════════════════════════════ */

WiFiClientSecure secureClient;
String        idToken      = "";
String        refreshToken = "";
long          tokenExpiryMs = 0;   // millis() الذي نجدد عنده

// استخراج قيمة من JSON بسيط (نص أو رقم) من غير مكتبة
String jsonRaw(const String& s, const char* key) {
  String k = String("\"") + key + "\"";
  int i = s.indexOf(k);
  if (i < 0) return "";
  i = s.indexOf(':', i + k.length());
  if (i < 0) return "";
  i++;
  int n = s.length();
  while (i < n && (s[i] == ' ' || s[i] == '\n' || s[i] == '\r' || s[i] == '\t')) i++;
  if (i >= n) return "";
  if (s[i] == '"') {
    int j = s.indexOf('"', i + 1);
    if (j < 0) return "";
    return s.substring(i + 1, j);
  }
  int j = i;
  while (j < n && s[j] != ',' && s[j] != '}' && s[j] != ' ' && s[j] != '\n' && s[j] != '\r') j++;
  return s.substring(i, j);
}

void applyTokenResponse(const String& p, const char* idKey,
                        const char* refKey, const char* expKey) {
  idToken      = jsonRaw(p, idKey);
  refreshToken = jsonRaw(p, refKey);
  long exp     = jsonRaw(p, expKey).toInt();
  if (exp < 600) exp = 3600;
  tokenExpiryMs = (long)millis() + (exp - 300) * 1000L;   // نجدد قبلها بـ 5 دقايق
}

// تسجيل دخول مجهول (Anonymous) — من غير إيميل ولا باسورد
bool fbSignIn() {
  HTTPClient http;
  String url = String("https://identitytoolkit.googleapis.com/v1/accounts:signUp?key=") + FB_API_KEY;
  if (!http.begin(secureClient, url)) return false;
  http.addHeader("Content-Type", "application/json");
  http.setTimeout(8000);
  int code = http.POST("{\"returnSecureToken\":true}");
  bool ok = false;
  if (code == 200) {
    applyTokenResponse(http.getString(), "idToken", "refreshToken", "expiresIn");
    ok = idToken.length() > 20;
  } else {
    Serial.print("Firebase signIn failed: "); Serial.println(code);
  }
  http.end();
  return ok;
}

bool fbRefresh() {
  if (refreshToken.length() == 0) return fbSignIn();
  HTTPClient http;
  String url = String("https://securetoken.googleapis.com/v1/token?key=") + FB_API_KEY;
  if (!http.begin(secureClient, url)) return false;
  http.addHeader("Content-Type", "application/x-www-form-urlencoded");
  http.setTimeout(8000);
  int code = http.POST("grant_type=refresh_token&refresh_token=" + refreshToken);
  bool ok = false;
  if (code == 200) {
    applyTokenResponse(http.getString(), "id_token", "refresh_token", "expires_in");
    ok = idToken.length() > 20;
  }
  http.end();
  return ok ? true : fbSignIn();
}

bool ensureToken() {
  if (idToken.length() == 0) return fbSignIn();
  if ((long)millis() - tokenExpiryMs >= 0) return fbRefresh();
  return true;
}

// method: "GET" | "PUT" | "POST"     path: "/live"  ← بتتحط تحت /devices/DEVICE_ID
int fbRequest(const char* method, const String& path, const String& body, String& resp) {
  String url = String(FB_DB_URL) + "/devices/" + DEVICE_ID + path + ".json?auth=" + idToken;
  HTTPClient http;
  http.setReuse(true);
  http.setTimeout(6000);
  if (!http.begin(secureClient, url)) return -1;
  http.addHeader("Content-Type", "application/json");
  int code;
  if      (!strcmp(method, "GET")) code = http.GET();
  else if (!strcmp(method, "POST")) code = http.POST(body);
  else                              code = http.PUT(body);
  if (code > 0) resp = http.getString();
  http.end();
  if (code == 401) idToken = "";      // التوكن اتبطل → هنسجل دخول تاني
  return code;
}

// ابعت الحالة الحالية → /devices/DEVICE_ID/live
bool pushLive() {
  unsigned long end = sessionEndMs ? sessionEndMs : millis();
  unsigned long el  = sessionActive ? (end - sessionStartMs) / 1000 : 0;
  char buf[280];
  snprintf(buf, sizeof(buf),
    "{\"session\":%lu,\"active\":%s,\"done\":%s,\"target\":%u,"
    "\"rakat\":%u,\"bend\":%u,\"elapsed\":%lu,\"uptime\":%lu,"
    "\"ts\":{\".sv\":\"timestamp\"}}",
    (unsigned long)sessionId,
    sessionActive ? "true" : "false",
    targetReached ? "true" : "false",
    TARGET_MODES[targetModeIdx], currentRakat, currentBend,
    el, millis() / 1000UL);
  String resp;
  return fbRequest("PUT", "/live", String(buf), resp) == 200;
}

// سجّل جلسة مكتملة → /devices/DEVICE_ID/sessions/<auto-id>
bool pushSessionLog() {
  char buf[120];
  snprintf(buf, sizeof(buf),
    "{\"target\":%lu,\"duration\":%lu,\"ts\":{\".sv\":\"timestamp\"}}",
    (unsigned long)doneTarget, (unsigned long)doneDuration);
  String resp;
  return fbRequest("POST", "/sessions", String(buf), resp) == 200;
}

// اقرا أوامر التطبيق ← /devices/DEVICE_ID/command
//   {"action":"start","seq":12,"target":3}
long lastSeq    = -1;
bool firstPoll  = true;

void pollCommand() {
  String resp;
  if (fbRequest("GET", "/command", "", resp) != 200) return;
  if (resp == "null" || resp.length() < 5) { firstPoll = false; return; }

  long seq = jsonRaw(resp, "seq").toInt();

  // أول مرة بعد التشغيل: نتجاهل أمر قديم كان متخزن
  if (firstPoll) { lastSeq = seq; firstPoll = false; return; }
  if (seq <= lastSeq) return;
  lastSeq = seq;

  String action = jsonRaw(resp, "action");
  cmdTarget = jsonRaw(resp, "target").toInt();
  if      (action == "start") cmdAction = 1;
  else if (action == "mode")  cmdAction = 2;
}

void netTask(void* arg) {
  secureClient.setInsecure();   // مشروع تعليمي: من غير تحقق من الشهادة
  unsigned long lastLive = 0, lastPoll = 0;

  for (;;) {
    wifiUp = (WiFi.status() == WL_CONNECTED);
    if (!wifiUp) { vTaskDelay(pdMS_TO_TICKS(1000)); continue; }

    if (!ensureToken()) { vTaskDelay(pdMS_TO_TICKS(3000)); continue; }

    // 1) جلسة مكتملة
    if (donePending) {
      if (pushSessionLog()) donePending = false;
    }

    // 2) الحالة الحية
    unsigned long now = millis();
    if (liveDirty || now - lastLive >= LIVE_HEARTBEAT_MS) {
      liveDirty = false;                 // نصفّرها قبل الإرسال عشان أي تغيير جديد يتسجل
      if (pushLive()) lastLive = now;
      else            liveDirty = true;
    }

    // 3) أوامر التطبيق
    if (now - lastPoll >= CMD_POLL_MS) {
      pollCommand();
      lastPoll = now;
    }

    vTaskDelay(pdMS_TO_TICKS(100));
  }
}

/* ══════════════════════════════════════════════
 *  SETUP
 * ══════════════════════════════════════════════ */

void setup() {
  pinMode(BUTTON_PIN, INPUT_PULLUP);
  pinMode(BUZZER_PIN, OUTPUT);
  digitalWrite(BUZZER_PIN, LOW);

  Serial.begin(115200);
  Serial.println("Rakat Counter starting...");

  Wire.begin(I2C_SDA_PIN, I2C_SCL_PIN);

  // OLED
  if (!display.begin(SSD1306_SWITCHCAPVCC, 0x3C)) {
    Serial.println("ERROR: SSD1306 not found!");
    while (true) {
      digitalWrite(BUZZER_PIN, HIGH); delay(200);
      digitalWrite(BUZZER_PIN, LOW);  delay(200);
    }
  }
  display.clearDisplay();
  display.setTextSize(1);
  display.setTextColor(SSD1306_WHITE);
  display.setCursor(10, 25); display.print("Rakat Counter");
  display.setCursor(10, 40); display.print("Initializing...");
  display.display();

  // WiFi: نبدأ الاتصال في الخلفية (من غير انتظار) عشان المعايرة تتم بسرعة
  WiFi.mode(WIFI_STA);
  WiFi.setAutoReconnect(true);
  WiFi.begin(WIFI_SSID, WIFI_PASS);

  // MPU6050
  if (!mpu.begin()) {
    Serial.println("ERROR: MPU6050 not found!");
    while (true) {
      digitalWrite(BUZZER_PIN, HIGH); delay(100);
      digitalWrite(BUZZER_PIN, LOW);  delay(100);
    }
  }
  mpu.setAccelerometerRange(MPU6050_RANGE_2_G);
  mpu.setGyroRange(MPU6050_RANGE_250_DEG);
  mpu.setFilterBandwidth(MPU6050_BAND_10_HZ);

  Serial.println("Calibrating — keep sensor still...");
  calibrateGyro();
  Serial.println("Ready.");

  // شغّل مهمة الإنترنت على Core 0 (بعد المعايرة)
  xTaskCreatePinnedToCore(netTask, "net", 12288, NULL, 1, NULL, 0);

  delay(500);
  updateDisplay();
}

/* ══════════════════════════════════════════════
 *  LOOP
 * ══════════════════════════════════════════════ */

void loop() {
  // 0 — أوامر جاية من التطبيق (Firebase)
  if (cmdAction) {
    int a = cmdAction, t = cmdTarget;
    cmdAction = 0;
    if (a == 1) {                       // Start
      if (t) setTarget(t);
      resetSession();
      startPattern(PAT_SHORT);
      Serial.println("Started from app");
    } else if (a == 2 && !targetReached) {   // Change mode (زي الزرار بالظبط)
      if (t) setTarget(t);
    }
  }

  // 1 — Button
  BtnEvent btn = pollButton();

  if (btn == BTN_SHORT && !targetReached) {
    targetModeIdx = (targetModeIdx + 1) % NUM_MODES;
    liveDirty = true;
    Serial.print("Mode -> "); Serial.println(TARGET_MODES[targetModeIdx]);
  }
  if (btn == BTN_LONG) {
    resetSession();
    startPattern(PAT_SHORT);
    Serial.print("Started — Target: ");
    Serial.print(TARGET_MODES[targetModeIdx]);
    Serial.println(" Rakats");
  }

  // 2 — Pitch
  float pitch = getPitch();

  // 3 — Bend state machine
  if (sessionActive && !targetReached) {
    switch (bendState) {

      case STANDING:
        if (pitch > BEND_THRESHOLD) {
          currentBend++;
          bendState = BENDING;
          liveDirty = true;
          Serial.print("Bend #"); Serial.println(currentBend);

          if (currentBend >= BENDS_PER_RAKAT) {
            currentRakat++;
            currentBend = 0;
            Serial.print("Rakat #"); Serial.println(currentRakat);

            if (currentRakat >= TARGET_MODES[targetModeIdx]) {
              targetReached = true;
              sessionEndMs  = millis();
              // جهّز سجل الجلسة للتطبيق
              doneTarget   = TARGET_MODES[targetModeIdx];
              doneDuration = (sessionEndMs - sessionStartMs) / 1000UL;
              donePending  = true;
              startPattern(PAT_LONG);
              Serial.println("TARGET REACHED!");
            } else {
              startPattern(PAT_DOUBLE);
            }
          } else {
            startPattern(PAT_SHORT);
          }
        }
        break;

      case BENDING:
        if (pitch < STAND_THRESHOLD) {
          bendState = STANDING;
        }
        break;
    }
  }

  // 4 — Buzzer
  updateBuzzer();

  // 5 — Display (~10 fps)
  static unsigned long lastDisp = 0;
  if (millis() - lastDisp >= 100) {
    updateDisplay();
    lastDisp = millis();
  }
}

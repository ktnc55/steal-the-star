#include <Arduino.h>
#include <TFT_eSPI.h>
#include <math.h>
#include "config.h"
#include "gauge_core.h"
#include "obd_can.h"
#include "screen.h"

namespace {
TFT_eSPI tft;
TFT_eSprite canvas(&tft);
gauge::State state;
bool demo = DEMO_AT_START;
bool canOk = false;
uint32_t lastAnswer = 0;

constexpr screen::Limits LIMITS = {BOOST_MIN_BAR,  BOOST_MAX_BAR,  BOOST_WARN_BAR,
                                   COOLANT_MIN_C,  COOLANT_MAX_C,  COOLANT_COLD_C,
                                   COOLANT_WARN_C};

void draw() {
  const uint32_t now = millis();
  const char* status = nullptr;
  if (demo) status = "DEMO";
  else if (!canOk) status = "CAN-FEHLER";
  else if (now - lastAnswer > STALE_MS) status = "KEINE DATEN";
  screen::draw(canvas, state, LIMITS, now, STALE_MS, status);
  canvas.pushSprite(0, 0);
}

void simulate() {
  const uint32_t now = millis();
  const float t = now / 1000.0f;
  state.boostSaturated = false;
  state.boost.set(0.5f + 0.9f * sinf(t * 0.8f) + 0.15f * sinf(t * 2.7f), now);
  state.coolant.set(75.0f + 45.0f * sinf(t * 0.15f), now);
}

void setDemo(bool on) {
  demo = on;
  state = gauge::State();  // keine Demo-Hoechstwerte in die echte Anzeige mitnehmen
  if (demo) obdEnd();
  else canOk = obdBegin();
  lastAnswer = millis();
}

void handleButtons() {
  static bool peakWas = false, demoWas = false, demoDone = false;
  static uint32_t peakAt = 0, demoAt = 0;
  const uint32_t now = millis();

  const bool peak = digitalRead(PIN_BTN_PEAK) == LOW;
  if (peak != peakWas && now - peakAt > 40) {
    peakWas = peak;
    peakAt = now;
    if (peak) { state.boost.resetPeak(); state.coolant.resetPeak(); }
  }

  const bool held = digitalRead(PIN_BTN_DEMO) == LOW;
  if (held && !demoWas) { demoAt = now; demoDone = false; }
  if (held && !demoDone && now - demoAt > 1000) { demoDone = true; setDemo(!demo); }
  demoWas = held;
}

void goToSleep() {
  obdEnd();
  digitalWrite(TFT_BL, LOW);
  digitalWrite(PIN_LCD_POWER, LOW);
  // Taster hat auf dem Board einen externen Pull-up.
  esp_sleep_enable_ext0_wakeup((gpio_num_t)PIN_BTN_PEAK, 0);
  esp_deep_sleep_start();
}
}  // namespace

void setup() {
  pinMode(PIN_LCD_POWER, OUTPUT);
  digitalWrite(PIN_LCD_POWER, HIGH);
  pinMode(PIN_BTN_PEAK, INPUT_PULLUP);
  pinMode(PIN_BTN_DEMO, INPUT_PULLUP);
  Serial.begin(115200);

  tft.init();
  tft.setRotation(3);
  pinMode(TFT_BL, OUTPUT);
  digitalWrite(TFT_BL, HIGH);
  canvas.setColorDepth(16);
  if (!canvas.createSprite(320, 170)) {
    tft.fillScreen(TFT_BLACK);
    tft.drawString("Zu wenig Speicher", 10, 10, 2);
    while (true) delay(1000);
  }
  setDemo(DEMO_AT_START);
}

void loop() {
  handleButtons();
  if (demo) simulate();
  else if (obdPoll(state)) lastAnswer = millis();

  static uint32_t lastDraw = 0;
  if (millis() - lastDraw >= 40) { lastDraw = millis(); draw(); }

  if (!demo && millis() - lastAnswer > SLEEP_AFTER_MS) goToSleep();
  delay(2);
}

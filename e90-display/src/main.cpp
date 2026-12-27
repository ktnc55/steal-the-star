#include <Arduino.h>
#include <TFT_eSPI.h>
#include <math.h>
#include "config.h"
#include "gauge_core.h"
#include "obd_can.h"

namespace {
TFT_eSPI tft;
TFT_eSprite canvas(&tft);
gauge::State state;
bool demo = DEMO_AT_START;
bool canOk = false;
uint32_t lastAnswer = 0;

constexpr uint16_t rgb(uint8_t r, uint8_t g, uint8_t b) {
  return ((r & 0xF8) << 8) | ((g & 0xFC) << 3) | (b >> 3);
}
constexpr uint16_t BG = 0x0000;
constexpr uint16_t ORANGE = rgb(255, 98, 0);
constexpr uint16_t DIM = rgb(150, 58, 0);
constexpr uint16_t TRACK = rgb(44, 18, 0);
constexpr uint16_t COLD = rgb(60, 140, 255);
constexpr uint16_t WARN = rgb(255, 20, 20);
constexpr uint16_t PEAK = 0xFFFF;

void drawRow(int y, const char* label, const char* unit, const gauge::Channel& ch,
             int decimals, float lo, float hi, uint16_t color, bool atLimit) {
  constexpr int X = 8, W = 304;
  const bool ok = ch.fresh(millis(), STALE_MS);
  char buf[24];

  canvas.setTextColor(DIM, BG);
  canvas.setTextDatum(TL_DATUM);
  canvas.drawString(label, X, y, 2);
  if (ch.hasPeak) snprintf(buf, sizeof buf, "MAX %.*f", decimals, ch.peak);
  else strcpy(buf, "MAX --");
  canvas.drawString(buf, X, y + 20, 2);

  if (ok) snprintf(buf, sizeof buf, "%s%.*f", atLimit ? ">" : "", decimals, ch.value);
  else strcpy(buf, "--");
  canvas.setTextColor(ok ? color : DIM, BG);
  canvas.setTextDatum(TR_DATUM);
  canvas.drawString(buf, 268, y, 4);
  canvas.setTextDatum(TL_DATUM);
  canvas.drawString(unit, 276, y + 5, 2);

  const int by = y + 42, bh = 24;
  canvas.fillRect(X, by, W, bh, TRACK);
  if (ok) canvas.fillRect(X, by, gauge::barPixels(ch.value, lo, hi, W), bh, color);
  if (ch.hasPeak) {
    const int px = gauge::barPixels(ch.peak, lo, hi, W - 3);
    canvas.fillRect(X + px, by - 3, 3, bh + 6, PEAK);
  }
}

void draw() {
  canvas.fillSprite(BG);
  const float b = state.boost.value, c = state.coolant.value;
  drawRow(6, "LADEDRUCK", "bar", state.boost, 2, BOOST_MIN_BAR, BOOST_MAX_BAR,
          b >= BOOST_WARN_BAR ? WARN : ORANGE, state.boostSaturated);
  drawRow(90, "WASSER", "C", state.coolant, 0, COOLANT_MIN_C, COOLANT_MAX_C,
          c >= COOLANT_WARN_C ? WARN : (c < COOLANT_COLD_C ? COLD : ORANGE), false);

  const char* status = nullptr;
  if (demo) status = "DEMO";
  else if (!canOk) status = "CAN-FEHLER";
  else if (millis() - lastAnswer > STALE_MS) status = "KEINE DATEN";
  if (status) {
    canvas.setTextDatum(TC_DATUM);
    canvas.setTextColor(BG, ORANGE);
    canvas.drawString(status, 150, 6, 2);
  }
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
    tft.fillScreen(BG);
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

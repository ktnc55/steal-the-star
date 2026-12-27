#pragma once
// Reine Rechenlogik ohne Arduino, damit sie am PC testbar ist.
#include <cstdint>

namespace gauge {

constexpr uint8_t PID_COOLANT = 0x05;
constexpr uint8_t PID_MAP = 0x0B;   // Saugrohrdruck, kPa absolut, max. 255
constexpr uint8_t PID_BARO = 0x33;  // Umgebungsdruck, kPa absolut
constexpr float STANDARD_BARO_KPA = 101.3f;

// Standard-OBD-Anfrage (Service 01) als CAN-Nutzdaten.
inline void buildRequest(uint8_t pid, uint8_t out[8]) {
  out[0] = 2; out[1] = 0x01; out[2] = pid;
  for (int i = 3; i < 8; i++) out[i] = 0;
}

// Liest eine Einzelbyte-Antwort. false, wenn es keine passende Antwort ist.
inline bool parseResponse(uint32_t id, const uint8_t* d, uint8_t dlc,
                          uint8_t& pid, uint8_t& value) {
  if (id != 0x7E8) return false;  // nur Motorsteuergeraet
  if (dlc < 4 || d[0] < 3 || d[0] > 7 || d[1] != 0x41) return false;
  if (d[2] != PID_COOLANT && d[2] != PID_MAP && d[2] != PID_BARO) return false;
  pid = d[2];
  value = d[3];
  return true;
}

inline float coolantC(uint8_t raw) { return float(raw) - 40.0f; }
inline float boostBar(float mapKpa, float baroKpa) { return (mapKpa - baroKpa) / 100.0f; }

// Balkenlaenge in Pixeln, begrenzt auf 0..width.
inline int barPixels(float v, float lo, float hi, int width) {
  if (v <= lo) return 0;
  if (v >= hi) return width;
  return int((v - lo) / (hi - lo) * width + 0.5f);
}

struct Channel {
  float value = 0, peak = 0;
  bool hasValue = false, hasPeak = false;
  uint32_t updatedMs = 0;

  void set(float v, uint32_t now) {
    value = v; hasValue = true; updatedMs = now;
    if (!hasPeak || v > peak) { peak = v; hasPeak = true; }
  }
  bool fresh(uint32_t now, uint32_t maxAge) const {
    return hasValue && uint32_t(now - updatedMs) <= maxAge;
  }
  void resetPeak() { hasPeak = false; }
};

struct State {
  Channel boost, coolant;
  float baroKpa = STANDARD_BARO_KPA;
  bool boostSaturated = false;  // PID 0x0B steht am Anschlag

  void apply(uint8_t pid, uint8_t raw, uint32_t now) {
    if (pid == PID_COOLANT) {
      coolant.set(coolantC(raw), now);
    } else if (pid == PID_BARO) {
      if (raw >= 50 && raw <= 115) baroKpa = raw;  // Unsinn ignorieren
    } else if (pid == PID_MAP) {
      boostSaturated = raw == 255;
      boost.set(boostBar(raw, baroKpa), now);
    }
  }
};

}  // namespace gauge

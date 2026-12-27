// g++ -std=c++17 -Wall -Wextra -Ilib/gauge_core test/test_core/test_core.cpp -o /tmp/t && /tmp/t
#include <cmath>
#include <cstdio>
#include "gauge_core.h"
using namespace gauge;
static int fails = 0;
#define CHECK(c) do { if (!(c)) { printf("FEHLER Zeile %d: %s\n", __LINE__, #c); fails++; } } while (0)
static bool near(float a, float b) { return std::fabs(a - b) < 0.001f; }

int main() {
  uint8_t req[8]; buildRequest(PID_MAP, req);
  CHECK(req[0] == 2 && req[1] == 1 && req[2] == 0x0B && req[7] == 0);

  uint8_t pid = 0, v = 0;
  const uint8_t ok[8] = {3, 0x41, 0x05, 130, 0, 0, 0, 0};
  CHECK(parseResponse(0x7E8, ok, 8, pid, v) && pid == 5 && v == 130);
  CHECK(!parseResponse(0x7E9, ok, 8, pid, v));
  CHECK(!parseResponse(0x7E8, ok, 3, pid, v));
  const uint8_t neg[8] = {3, 0x7F, 0x01, 0x12, 0, 0, 0, 0};
  CHECK(!parseResponse(0x7E8, neg, 8, pid, v));
  const uint8_t multi[8] = {0x10, 0x41, 0x05, 130, 0, 0, 0, 0};
  CHECK(!parseResponse(0x7E8, multi, 8, pid, v));

  State s;
  s.apply(PID_COOLANT, 130, 100); CHECK(near(s.coolant.value, 90));
  s.apply(PID_BARO, 0, 100);      CHECK(near(s.baroKpa, STANDARD_BARO_KPA));
  s.apply(PID_BARO, 95, 100);
  s.apply(PID_MAP, 215, 100);     CHECK(near(s.boost.value, 1.2f));
  s.apply(PID_MAP, 40, 200);      CHECK(near(s.boost.value, -0.55f));
  CHECK(near(s.boost.peak, 1.2f) && !s.boostSaturated);
  s.apply(PID_MAP, 255, 300);     CHECK(s.boostSaturated);
  s.boost.resetPeak(); s.apply(PID_MAP, 40, 400);
  CHECK(near(s.boost.peak, -0.55f));

  CHECK(s.boost.fresh(2400, 2000) && !s.boost.fresh(2401, 2000));
  Channel w; w.set(1, 0xFFFFFF00u); CHECK(w.fresh(0x100, 2000));  // millis-Ueberlauf
  CHECK(barPixels(-1, 0, 2, 300) == 0 && barPixels(1, 0, 2, 300) == 150 && barPixels(9, 0, 2, 300) == 300);

  puts(fails ? "Tests fehlgeschlagen" : "Alle Tests bestanden");
  return fails != 0;
}

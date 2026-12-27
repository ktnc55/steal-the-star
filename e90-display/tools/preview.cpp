// Vorschau am PC, schreibt PPM-Bilder in den angegebenen Ordner:
// g++ -std=c++17 -Ilib/gauge_core -Isrc tools/preview.cpp -o preview && ./preview .
#include <string>
#include <vector>
#include "config.h"
#include "screen.h"
struct Canvas {
  std::vector<uint16_t> px = std::vector<uint16_t>(320 * 170);
  int outside = 0;
  void fillRect(int x, int y, int w, int h, uint16_t c) {
    for (int j = y; j < y + h; j++) for (int i = x; i < x + w; i++)
      if (i < 0 || j < 0 || i >= 320 || j >= 170) outside++; else px[j * 320 + i] = c;
  }
};
int main(int argc, char** argv) {
  const std::string dir = argc > 1 ? argv[1] : ".";
  const screen::Limits l = {BOOST_MIN_BAR, BOOST_MAX_BAR, BOOST_WARN_BAR, COOLANT_MIN_C,
                            COOLANT_MAX_C, COOLANT_COLD_C, COOLANT_WARN_C};
  int bad = 0;
  for (int n = 0; n < 4; n++) {
    gauge::State s; const char* status = nullptr;
    if (n == 0) { s.boost.set(1.48f, 0); s.boost.set(1.12f, 0); s.coolant.set(96, 0); s.coolant.set(92, 0); }
    if (n == 1) { s.boost.set(-0.55f, 0); s.coolant.set(38, 0); status = "DEMO"; }
    if (n == 2) { s.apply(gauge::PID_MAP, 255, 0); s.coolant.set(112, 0); }
    if (n == 3) status = "KEINE DATEN";
    Canvas c; screen::draw(c, s, l, 0, STALE_MS, status); bad += c.outside;
    FILE* f = fopen((dir + "/preview" + char('0' + n) + ".ppm").c_str(), "wb");
    if (!f) return 1;
    fprintf(f, "P6 320 170 255\n");
    for (uint16_t p : c.px) { fputc((p >> 11) << 3, f); fputc(((p >> 5) & 63) << 2, f); fputc((p & 31) << 3, f); }
    fclose(f);
  }
  return bad != 0;
}

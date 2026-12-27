#pragma once
// Zeichnet die Anzeige nur mit Rechtecken, damit ESP32 und PC-Vorschau
// denselben Code nutzen. Canvas braucht: fillRect(x, y, w, h, rgb565).
#include <cstdio>
#include <cstring>
#include "gauge_core.h"

namespace screen {

constexpr uint16_t rgb(uint8_t r, uint8_t g, uint8_t b) {
  return uint16_t(((r & 0xF8) << 8) | ((g & 0xFC) << 3) | (b >> 3));
}
constexpr uint16_t BG = 0;
constexpr uint16_t ORANGE = rgb(255, 130, 30);
constexpr uint16_t DIM = rgb(110, 54, 12);
constexpr uint16_t COLD = rgb(70, 150, 255);
constexpr uint16_t WARN = rgb(255, 30, 20);

struct Glyph { char c; uint8_t w; const char* rows[7]; };
constexpr Glyph FONT[] = {
  {'0',5,{" ### ","#   #","#   #","#   #","#   #","#   #"," ### "}},
  {'1',5,{"  #  "," ##  ","  #  ","  #  ","  #  ","  #  "," ### "}},
  {'2',5,{" ### ","#   #","    #","   # ","  #  "," #   ","#####"}},
  {'3',5,{" ### ","#   #","    #","  ## ","    #","#   #"," ### "}},
  {'4',5,{"   # ","  ## "," # # ","#  # ","#####","   # ","   # "}},
  {'5',5,{"#####","#    ","#### ","    #","    #","#   #"," ### "}},
  {'6',5,{" ### ","#    ","#    ","#### ","#   #","#   #"," ### "}},
  {'7',5,{"#####","    #","   # ","  #  ","  #  ","  #  ","  #  "}},
  {'8',5,{" ### ","#   #","#   #"," ### ","#   #","#   #"," ### "}},
  {'9',5,{" ### ","#   #","#   #"," ####","    #","    #"," ### "}},
  {'.',1,{" "," "," "," "," "," ","#"}},
  {'-',4,{"    ","    ","    ","####","    ","    ","    "}},
  {'>',3,{"   ","#  "," # ","  #"," # ","#  ","   "}},
  {'*',3,{"###","# #","###","   ","   ","   ","   "}},  // Gradzeichen
  {' ',2,{"  ","  ","  ","  ","  ","  ","  "}},
  {'A',5,{" ### ","#   #","#   #","#####","#   #","#   #","#   #"}},
  {'C',5,{" ### ","#   #","#    ","#    ","#    ","#   #"," ### "}},
  {'D',5,{"#### ","#   #","#   #","#   #","#   #","#   #","#### "}},
  {'E',5,{"#####","#    ","#    ","#### ","#    ","#    ","#####"}},
  {'F',5,{"#####","#    ","#    ","#### ","#    ","#    ","#    "}},
  {'H',5,{"#   #","#   #","#   #","#####","#   #","#   #","#   #"}},
  {'I',3,{"###"," # "," # "," # "," # "," # ","###"}},
  {'K',5,{"#   #","#  # ","# #  ","##   ","# #  ","#  # ","#   #"}},
  {'L',5,{"#    ","#    ","#    ","#    ","#    ","#    ","#####"}},
  {'M',5,{"#   #","## ##","# # #","# # #","#   #","#   #","#   #"}},
  {'N',5,{"#   #","##  #","# # #","#  ##","#   #","#   #","#   #"}},
  {'O',5,{" ### ","#   #","#   #","#   #","#   #","#   #"," ### "}},
  {'R',5,{"#### ","#   #","#   #","#### ","# #  ","#  # ","#   #"}},
  {'T',5,{"#####","  #  ","  #  ","  #  ","  #  ","  #  ","  #  "}},
};
constexpr const char* THERMO[9] = {
  "     #     ", "     ###   ", "     #     ", "     ###   ", "     #     ",
  " ## ### ## ", "#  #### # #", "           ", " ## ## ## #"};

inline const Glyph* glyph(char c) {
  for (const Glyph& g : FONT) if (g.c == c) return &g;
  return nullptr;
}
inline int textWidth(const char* s, int scale) {
  int w = 0;
  for (; *s; s++) if (const Glyph* g = glyph(*s)) w += (g->w + 1) * scale;
  return w ? w - scale : 0;
}

template <class C>
void bitmap(C& c, const char* const* rows, int n, int x, int y, int s, uint16_t col) {
  for (int r = 0; r < n; r++)
    for (int i = 0; rows[r][i]; i++)
      if (rows[r][i] == '#') c.fillRect(x + i * s, y + r * s, s, s, col);
}
template <class C>
void text(C& c, const char* str, int x, int y, int s, uint16_t col) {
  for (; *str; str++)
    if (const Glyph* g = glyph(*str)) {
      bitmap(c, g->rows, 7, x, y, s, col);
      x += (g->w + 1) * s;
    }
}

template <class C>
void row(C& c, int y, bool icon, const gauge::Channel& ch, bool fresh, int decimals,
         const char* suffix, float lo, float hi, uint16_t color, bool atLimit) {
  constexpr int X = 8, W = 304, H = 24, S = 5, INNER = W - 8;
  char buf[24];
  int x = X;
  if (icon) { bitmap(c, THERMO, 9, x, y, 4, fresh ? color : DIM); x += 54; }

  if (fresh) snprintf(buf, sizeof buf, "%s%.*f%s", atLimit ? ">" : "", decimals, double(ch.value), suffix);
  else strcpy(buf, "---");
  text(c, buf, x, y, S, fresh ? color : DIM);

  if (ch.hasPeak) snprintf(buf, sizeof buf, "M %.*f", decimals, double(ch.peak));
  else strcpy(buf, "M ---");
  text(c, buf, X + W - textWidth(buf, S), y, S, ch.hasPeak ? ORANGE : DIM);

  const int by = y + 42;
  c.fillRect(X, by, W, H, DIM);
  c.fillRect(X + 2, by + 2, W - 4, H - 4, BG);
  if (fresh) {
    const int w = gauge::barPixels(ch.value, lo, hi, INNER);
    if (w > 0) c.fillRect(X + 4, by + 6, w, H - 12, color);
  }
  if (ch.hasPeak)
    c.fillRect(X + 4 + gauge::barPixels(ch.peak, lo, hi, INNER - 4), by + 3, 4, H - 6, ORANGE);
}

struct Limits {
  float boostMin, boostMax, boostWarn, coolMin, coolMax, coolCold, coolWarn;
};

template <class C>
void draw(C& c, const gauge::State& s, const Limits& l, uint32_t now, uint32_t maxAge,
          const char* status) {
  c.fillRect(0, 0, 320, 170, BG);
  const float b = s.boost.value, t = s.coolant.value;
  row(c, 4, false, s.boost, s.boost.fresh(now, maxAge), 2, "", l.boostMin, l.boostMax,
      b >= l.boostWarn ? WARN : ORANGE, s.boostSaturated);
  row(c, 98, true, s.coolant, s.coolant.fresh(now, maxAge), 0, "*", l.coolMin, l.coolMax,
      t >= l.coolWarn ? WARN : (t < l.coolCold ? COLD : ORANGE), false);
  c.fillRect(8, 82, 304, 2, DIM);
  if (status) {
    const int w = textWidth(status, 2);
    c.fillRect(160 - w / 2 - 8, 75, w + 16, 16, BG);
    text(c, status, 160 - w / 2, 76, 2, ORANGE);
  }
}

}  // namespace screen

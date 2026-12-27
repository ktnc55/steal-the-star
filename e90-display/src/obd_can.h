#pragma once
#include "gauge_core.h"
// Fragt Standard-OBD-Werte ueber D-CAN ab (500 kbit/s, 11 Bit).
bool obdBegin();
// Regelmaessig aufrufen. true, sobald eine gueltige Antwort kam.
bool obdPoll(gauge::State& state);
void obdEnd();

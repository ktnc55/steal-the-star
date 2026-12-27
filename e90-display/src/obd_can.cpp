#include "obd_can.h"
#include <Arduino.h>
#include <driver/twai.h>
#include "config.h"

namespace {
bool running = false;
uint32_t lastRequest = 0, lastBaro = 0;
bool baroAsked = false;
uint8_t step = 0;

uint8_t nextPid(uint32_t now) {
  if (!baroAsked || now - lastBaro > 10000) {
    baroAsked = true;
    lastBaro = now;
    return gauge::PID_BARO;
  }
  // Ladedruck aendert sich schnell, Kuehlmittel langsam.
  step = (step + 1) % 8;
  return step == 0 ? gauge::PID_COOLANT : gauge::PID_MAP;
}
}  // namespace

bool obdBegin() {
  if (running) return true;
  twai_general_config_t g = TWAI_GENERAL_CONFIG_DEFAULT(
      (gpio_num_t)PIN_CAN_TX, (gpio_num_t)PIN_CAN_RX, TWAI_MODE_NORMAL);
  g.rx_queue_len = 32;
  twai_timing_config_t t = TWAI_TIMING_CONFIG_500KBITS();
  // Nur 0x7E8 durchlassen (Standard-ID liegt in den obersten 11 Bit).
  twai_filter_config_t f = {};
  f.acceptance_code = 0x7E8u << 21;
  f.acceptance_mask = ~(0x7FFu << 21);
  f.single_filter = true;
  if (twai_driver_install(&g, &t, &f) != ESP_OK) return false;
  if (twai_start() != ESP_OK) { twai_driver_uninstall(); return false; }
  baroAsked = false;
  running = true;
  return true;
}

void obdEnd() {
  if (!running) return;
  twai_stop();
  twai_driver_uninstall();
  running = false;
}

bool obdPoll(gauge::State& state) {
  if (!running) return false;
  const uint32_t now = millis();

  twai_status_info_t st = {};
  if (twai_get_status_info(&st) == ESP_OK) {
    if (st.state == TWAI_STATE_BUS_OFF) { twai_initiate_recovery(); return false; }
    if (st.state == TWAI_STATE_STOPPED) { twai_start(); return false; }
    if (st.state == TWAI_STATE_RECOVERING) return false;
  }

  bool got = false;
  twai_message_t rx;
  while (twai_receive(&rx, 0) == ESP_OK) {
    uint8_t pid, value;
    if (rx.extd || rx.rtr) continue;
    if (gauge::parseResponse(rx.identifier, rx.data, rx.data_length_code, pid, value)) {
      state.apply(pid, value, now);
      got = true;
    }
  }

  // Hoechstens eine offene Anfrage, damit sich ohne Auto nichts aufstaut.
  if (now - lastRequest >= 60 && st.msgs_to_tx == 0) {
    lastRequest = now;
    twai_message_t tx = {};
    tx.identifier = 0x7DF;
    tx.data_length_code = 8;
    gauge::buildRequest(nextPid(now), tx.data);
    twai_transmit(&tx, 0);
  }
  return got;
}

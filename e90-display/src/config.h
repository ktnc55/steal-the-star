#pragma once
// Alles, was man am ehesten anpassen will.

// true: startet mit simulierten Werten. Fuers Auto auf false stellen.
constexpr bool DEMO_AT_START = true;

// CAN-Transceiver (3,3 V, z. B. SN65HVD230)
constexpr int PIN_CAN_TX = 2;  // -> Transceiver TXD / D
constexpr int PIN_CAN_RX = 1;  // -> Transceiver RXD / R

// LilyGO T-Display-S3
constexpr int PIN_LCD_POWER = 15;
constexpr int PIN_BTN_PEAK = 14;  // kurz: Hoechstwerte loeschen, weckt auch auf
constexpr int PIN_BTN_DEMO = 0;   // 1 s halten: Demo an/aus

// Anzeige. Warnschwellen sind Platzhalter, bis der Motor feststeht.
constexpr float BOOST_MIN_BAR = 0.0f;
constexpr float BOOST_MAX_BAR = 2.0f;
constexpr float BOOST_WARN_BAR = 1.6f;
constexpr float COOLANT_MIN_C = 40.0f;
constexpr float COOLANT_MAX_C = 130.0f;
constexpr float COOLANT_COLD_C = 70.0f;
constexpr float COOLANT_WARN_C = 115.0f;

constexpr unsigned long STALE_MS = 2000;        // danach "--" statt alter Werte
constexpr unsigned long SLEEP_AFTER_MS = 120000; // ohne Antwort vom Auto schlafen

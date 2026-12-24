# Wiring

## Pin Map

| Component | ESP32 GPIO |
|---|---:|
| LCD SDA | 21 |
| LCD SCL | 22 |
| Ultrasonic TRIG | 25 |
| Ultrasonic ECHO | 33 |
| Flame sensor | 32 |
| MQ-2 digital output | 34 |
| Servo signal | 13 |
| Fan relay IN | 26 |
| Light LED | 27 |
| Buzzer | 23 |
| Fire warning LED | 19 |
| Gas warning LED | 18 |

## Notes

- Drive the small light LED from GPIO 27 through a 220 Ω resistor. Do not drive a lamp, LED strip, or other high-current load directly from a GPIO pin.
- Power the relay module from a suitable 5 V supply, such as the ESP32 board's VIN/USB 5 V rail when appropriate for the board and module.
- The relay switches the fan's separate power source; it does not power the fan by itself.
- Connect all grounds together so the ESP32, relay, servo, sensors, and external supply share a common reference.
- Verify battery polarity with a meter or a safe test before connecting it. Do not rely only on wire colour.
- Keep flame testing away from wires, the battery, and flammable materials.
- Do not test the MQ-2 with a real gas leak. Use a safe vapour source in a ventilated area and follow your lab's safety rules.
- Keep the flame sensor away from flame during startup calibration.
- Allow the MQ-2 warm-up period used by the sketch before relying on gas readings.

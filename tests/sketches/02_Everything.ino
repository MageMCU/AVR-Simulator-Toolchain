// The self test's second sketch: every library the site links, the
// external interrupt (WInterrupts), tone, and EEPROM (libatmega328p.a)
#include <Arduino.h>
#include <Wire.h>
#include <SPI.h>
#include <Servo.h>
#include <avr/eeprom.h>

Servo servo;
volatile uint16_t edges = 0;

// Counts the rising edges on pin 2
void onEdge() {
  edges++;
}

void setup() {
  Serial.begin(9600);
  Wire.begin();
  SPI.begin();
  servo.attach(9);
  attachInterrupt(digitalPinToInterrupt(2), onEdge, RISING);
  eeprom_write_byte((uint8_t *)0, 1);
}

void loop() {
  Serial.println(edges);
  tone(8, 440, 100);
  servo.write(map(analogRead(A0), 0, 1023, 0, 180));
  delay(500);
}

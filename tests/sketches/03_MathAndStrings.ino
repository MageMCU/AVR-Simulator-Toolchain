// The self test's third sketch: floating point (libm), String, and
// printf style formatting (libc)
#include <Arduino.h>

void setup() {
  Serial.begin(9600);
  float r = sqrt(2.0) * sin(PI / 4);
  String s = String("r = ") + String(r, 4);
  char buf[24];
  snprintf(buf, sizeof buf, "%d %u", -12, 34u);
  Serial.println(s);
  Serial.println(buf);
}

void loop() {
}

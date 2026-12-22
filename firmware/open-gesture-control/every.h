#pragma once

#include <Arduino.h>

/// True once per interval, for work that runs on its own clock inside loop().
class Every {
 public:
  explicit Every(unsigned long milliseconds) : interval_(milliseconds) {}

  bool due() {
    if (millis() - last_ < interval_) return false;
    last_ = millis();
    return true;
  }

 private:
  unsigned long interval_;
  unsigned long last_ = 0;
};

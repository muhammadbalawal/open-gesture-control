#include <BleKeyboard.h>
#include <RevEng_PAJ7620.h>
#include <Wire.h>

#include "circle_tracker.h"
#include "every.h"

constexpr int kSdaPin = 4;
constexpr int kSclPin = 3;
constexpr unsigned long kQuietAfterClickMs = 1500;
constexpr unsigned long kQuietAfterSwipeMs = 400;

struct Command {
  const char* gesture;
  const char* action;
  const uint8_t* key;
};

const Command kVolumeUp = {"circle_clockwise", "volume_up", KEY_MEDIA_VOLUME_UP};
const Command kVolumeDown = {"circle_anticlockwise", "volume_down", KEY_MEDIA_VOLUME_DOWN};
const Command kNextTrack = {"swipe_right", "next_track", KEY_MEDIA_NEXT_TRACK};
const Command kPreviousTrack = {"swipe_left", "previous_track", KEY_MEDIA_PREVIOUS_TRACK};
const Command kPlayPause = {"wave", "play_pause", KEY_MEDIA_PLAY_PAUSE};

RevEng_PAJ7620 sensor;
BleKeyboard phone("Open Gesture", "balawal", 100);
CircleTracker tracker;
unsigned long quietUntil = 0;

void press(const Command& command) {
  const bool connected = phone.isConnected();
  if (connected) phone.write(command.key);
  Serial.printf("{\"event\":\"gesture\",\"gesture\":\"%s\",\"action\":\"%s\",\"sent\":%s}\n",
                command.gesture, command.action, connected ? "true" : "false");
}

void stayQuietFor(unsigned long milliseconds) { quietUntil = millis() + milliseconds; }

bool isQuiet() { return static_cast<long>(quietUntil - millis()) > 0; }

void followHand() {
  static Every sample(10);
  static Every report(40);
  static bool handInView = false;
  if (!sample.due()) return;

  if (!sensor.isObjectInView()) {
    if (handInView) Serial.println("{\"event\":\"hand_left\"}");
    handInView = false;
    tracker.handLeft();
    return;
  }

  handInView = true;
  const int x = sensor.getObjectCenterX();
  const int y = sensor.getObjectCenterY();
  const int clicks = tracker.add({static_cast<float>(x), static_cast<float>(y)});
  for (int i = 0; i < abs(clicks); i++) press(clicks > 0 ? kVolumeUp : kVolumeDown);
  if (clicks != 0) stayQuietFor(kQuietAfterClickMs);

  if (report.due()) {
    Serial.printf("{\"event\":\"hand\",\"x\":%d,\"y\":%d,\"turned\":%d}\n", x, y,
                  tracker.degreesTurned());
  }
}

/// The sensor faces the driver, so its left is the driver's right.
const Command* commandFor(Gesture gesture) {
  switch (gesture) {
    case GES_LEFT: return &kNextTrack;
    case GES_RIGHT: return &kPreviousTrack;
    case GES_WAVE: return &kPlayPause;
    default: return nullptr;
  }
}

/// Part of a circle looks like a swipe to the sensor, so swipes wait until the circling is over.
void readSwipe() {
  const Command* command = commandFor(sensor.readGesture());
  if (command == nullptr || tracker.isCircling() || isQuiet()) return;
  press(*command);
  stayQuietFor(kQuietAfterSwipeMs);
}

void reportStatus() {
  static Every report(2000);
  if (!report.due()) return;
  Serial.printf("{\"event\":\"status\",\"phone\":%s}\n", phone.isConnected() ? "true" : "false");
}

void setup() {
  Serial.begin(115200);
  phone.begin();
  Wire.begin(kSdaPin, kSclPin);
  while (!sensor.begin(&Wire)) {
    Serial.println("{\"event\":\"sensor_missing\"}");
    delay(1000);
  }
  Wire.setClock(400000);
}

void loop() {
  followHand();
  readSwipe();
  reportStatus();
}

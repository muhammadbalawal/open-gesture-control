#pragma once

#include <math.h>

struct HandPosition {
  float x;
  float y;
};

/// Turns a circling hand into volume clicks.
///
/// It adds up how far the hand's direction of travel turns. One circle is 360 degrees at any speed,
/// at any size and anywhere over the sensor, so the circle's centre never has to be found.
class CircleTracker {
 public:
  /// Takes the next hand position and returns the clicks it completed.
  /// Positive is clockwise as the driver sees it, negative is anticlockwise.
  int add(HandPosition hand) {
    if (stage_ == Stage::kNoHand) {
      last_ = hand;
      stage_ = Stage::kPlaced;
      return 0;
    }

    const float dx = hand.x - last_.x;
    const float dy = hand.y - last_.y;
    if (hypotf(dx, dy) < kStride) return 0;

    const float heading = atan2f(dy, dx);
    const float turn = remainderf(heading - heading_, 2 * kPi);
    last_ = hand;
    heading_ = heading;
    if (stage_ == Stage::kPlaced) {
      stage_ = Stage::kMoving;
      return 0;
    }

    turned_ = fabsf(turn) < kSharpestTurn ? turned_ + kMirror * turn : 0;
    if (stage_ == Stage::kMoving && fabsf(turned_) < kFirstClick) return 0;

    stage_ = Stage::kCircling;
    const int clicks = static_cast<int>(turned_ / kClick);
    turned_ -= clicks * kClick;
    return clicks;
  }

  void handLeft() { *this = CircleTracker(); }

  bool isCircling() const { return stage_ == Stage::kCircling; }

  int degreesTurned() const { return static_cast<int>(turned_ / kDegree); }

 private:
  enum class Stage { kNoHand, kPlaced, kMoving, kCircling };

  static constexpr float kPi = 3.14159265f;
  static constexpr float kDegree = kPi / 180;
  static constexpr float kClick = 120 * kDegree;
  static constexpr float kFirstClick = 2 * kClick;
  static constexpr float kSharpestTurn = 100 * kDegree;
  static constexpr float kStride = 150;
  static constexpr float kMirror = -1;

  Stage stage_ = Stage::kNoHand;
  HandPosition last_{0, 0};
  float heading_ = 0;
  float turned_ = 0;
};

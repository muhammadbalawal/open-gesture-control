#include "../firmware/open-gesture-control/circle_tracker.h"

#include <cstdio>
#include <cstdlib>
#include <fstream>
#include <map>
#include <string>
#include <vector>

using Path = std::vector<HandPosition>;

constexpr int kSamplesPerSecond = 100;
constexpr int kSamplesPerRecordedPoint = 4;
constexpr double kFullTurn = 2 * 3.14159265358979;

int failures = 0;

void expectBetween(const std::string& name, int low, int actual, int high) {
  const bool passed = low <= actual && actual <= high;
  if (!passed) failures++;
  std::printf("%s  %s: %d clicks, expected %d to %d\n", passed ? "ok  " : "FAIL", name.c_str(),
              actual, low, high);
}

int clicksFor(const Path& path) {
  CircleTracker tracker;
  int clicks = 0;
  for (const HandPosition& hand : path) clicks += tracker.add(hand);
  return clicks;
}

/// The driver's clockwise is anticlockwise to a sensor that faces the driver.
Path clockwiseCircles(double circles, double secondsPerCircle, float radius) {
  Path path;
  const int samples = static_cast<int>(circles * secondsPerCircle * kSamplesPerSecond);
  for (int i = 0; i <= samples; i++) {
    const double angle = -kFullTurn * i / (secondsPerCircle * kSamplesPerSecond);
    path.push_back({2000 + radius * static_cast<float>(std::cos(angle)),
                    1200 + radius * static_cast<float>(std::sin(angle))});
  }
  return path;
}

Path mirrored(Path path) {
  for (HandPosition& hand : path) hand.x = 4000 - hand.x;
  return path;
}

/// Recordings hold 25 points a second. The board samples at 100, so the gaps are filled in.
std::map<int, Path> readRecording(const std::string& file) {
  std::ifstream input("tests/recordings/" + file);
  std::string line;
  std::getline(input, line);
  std::map<int, Path> sessions;
  int session;
  HandPosition hand;
  while (std::getline(input, line) &&
         std::sscanf(line.c_str(), "%d,%f,%f", &session, &hand.x, &hand.y) == 3) {
    Path& path = sessions[session];
    if (path.empty()) {
      path.push_back(hand);
      continue;
    }
    const HandPosition from = path.back();
    for (int i = 1; i <= kSamplesPerRecordedPoint; i++) {
      const float t = static_cast<float>(i) / kSamplesPerRecordedPoint;
      path.push_back({from.x + (hand.x - from.x) * t, from.y + (hand.y - from.y) * t});
    }
  }
  return sessions;
}

int main() {
  for (double seconds : {0.3, 0.8, 1.5, 3.0}) {
    const Path path = clockwiseCircles(6, seconds, 600);
    const std::string name = "6 circles at " + std::to_string(seconds).substr(0, 3) + " s each";
    expectBetween(name + ", clockwise", 17, clicksFor(path), 18);
    expectBetween(name + ", anticlockwise", -18, clicksFor(mirrored(path)), -17);
  }
  expectBetween("6 small circles", 17, clicksFor(clockwiseCircles(6, 0.8, 200)), 18);
  expectBetween("half a circle", 0, clicksFor(clockwiseCircles(0.5, 0.8, 600)), 0);
  expectBetween("a hand held still", 0, clicksFor(clockwiseCircles(6, 0.8, 40)), 0);

  CircleTracker tracker;
  for (const HandPosition& hand : clockwiseCircles(2, 0.8, 600)) tracker.add(hand);
  tracker.handLeft();
  int clicksAfterLeaving = 0;
  for (const HandPosition& hand : clockwiseCircles(0.5, 0.8, 600)) {
    clicksAfterLeaving += tracker.add(hand);
  }
  expectBetween("half a circle after the hand left", 0, clicksAfterLeaving, 0);

  const std::map<int, Path> circling = readRecording("anticlockwise.csv");
  expectBetween("recorded hand, anticlockwise", -13, clicksFor(circling.at(0)), -9);

  const std::map<int, Path> others = readRecording("not_circles.csv");
  int falseClicks = 0;
  for (const auto& session : others) falseClicks += std::abs(clicksFor(session.second));
  expectBetween("recorded swipes and stray hands, " + std::to_string(others.size()) + " sessions",
                0, falseClicks, 2);

  std::printf("%d failed\n", failures);
  return failures == 0 ? 0 : 1;
}

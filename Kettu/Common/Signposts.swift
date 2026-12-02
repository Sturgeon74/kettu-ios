import os

/// Intervals Instruments shows under Points of Interest, in every build, for timing a session's
/// opening, its first frame and what each batch of patches costs.
enum Signposts {
  static let session = OSSignposter(subsystem: "com.sturgeon74.kettucustom.ios", category: .pointsOfInterest)
}

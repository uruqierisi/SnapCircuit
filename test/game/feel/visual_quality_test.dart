import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/game/feel/visual_quality.dart';

/// Phase 18F §19 (PERF-004): decoration yields before essential feedback,
/// and only after a sustained miss; it comes back with hysteresis.
void main() {
  const fast = 12000;
  const slow = 40000;

  VisualQuality feed(QualityGovernor g, int micros, int frames) {
    var q = g.quality;
    for (var i = 0; i < frames; i++) {
      q = g.record(micros);
    }
    return q;
  }

  test('smooth frames keep full quality', () {
    final g = QualityGovernor();
    expect(feed(g, fast, 900), VisualQuality.full);
  });

  test('one slow window (a hitch) does not reduce', () {
    final g = QualityGovernor();
    feed(g, slow, 90);
    expect(feed(g, fast, 90), VisualQuality.full);
  });

  test('two slow windows in a row reduce quality', () {
    final g = QualityGovernor();
    expect(feed(g, slow, 90), VisualQuality.full);
    expect(feed(g, slow, 90), VisualQuality.reduced);
  });

  test('half the frames over budget is slow; fewer is not', () {
    final g = QualityGovernor();
    for (var i = 0; i < 180; i++) {
      g.record(i.isEven ? slow : fast);
    }
    expect(g.quality, VisualQuality.reduced);
    final h = QualityGovernor();
    for (var i = 0; i < 900; i++) {
      h.record(i % 3 == 0 ? slow : fast);
    }
    expect(h.quality, VisualQuality.full);
  });

  test('full quality returns only after four healthy windows', () {
    final g = QualityGovernor();
    feed(g, slow, 180);
    expect(feed(g, fast, 270), VisualQuality.reduced);
    expect(feed(g, fast, 90), VisualQuality.full);
  });

  test('a slow window during recovery restarts the count', () {
    final g = QualityGovernor();
    feed(g, slow, 180);
    feed(g, fast, 270);
    feed(g, slow, 90);
    expect(feed(g, fast, 270), VisualQuality.reduced);
    expect(feed(g, fast, 90), VisualQuality.full);
  });
}

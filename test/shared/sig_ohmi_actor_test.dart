import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/shared/signature/sig_mascot_emote.dart';
import 'package:snap_circuit/shared/signature/sig_ohmi_actor.dart';

/// Phase 18C Part 2 §9: Ohmi's expressions follow each act.
void main() {
  test('each act shows its expression', () {
    expect(SigOhmiActor.emoteOf(OhmiAct.discover), MascotEmote.surprised);
    expect(SigOhmiActor.emoteOf(OhmiAct.operate), MascotEmote.focused);
    expect(SigOhmiActor.emoteOf(OhmiAct.think), MascotEmote.thinking);
    expect(SigOhmiActor.emoteOf(OhmiAct.sad), MascotEmote.sad);
    expect(SigOhmiActor.emoteOf(OhmiAct.celebrate), MascotEmote.starstruck);
    expect(SigOhmiActor.emoteOf(OhmiAct.proud), MascotEmote.proud);
    expect(SigOhmiActor.emoteOf(OhmiAct.idle), MascotEmote.happy);
  });
}

import 'dart:math' as math;

import 'package:flutter/painting.dart';
import 'package:snap_circuit/app/theme/concepts/lab_palette.dart';
import 'package:snap_circuit/features/menu/lab/lab_layout.dart';

/// The lab's two original crew robots.
///
/// * The hover drone: a rounded white shell with a cobalt band, a dark
///   visor with two current-blue eyes that blink, an antenna beacon and
///   two thrusters. It bobs beside the reactor.
/// * The rover: an orange maintenance cart on two spoked wheels with a
///   domed head, one scanning eye and a wrench arm. It patrols the floor.
abstract final class LabRobots {
  static void paint(Canvas canvas, LabLayout l, LabPalette lab, double t) {
    _drone(canvas, l, lab, t);
    _rover(canvas, l, lab, t);
  }

  static void _drone(Canvas canvas, LabLayout l, LabPalette lab, double t) {
    final u = l.u * 0.9;
    final bob = math.sin(t * 2.1) * u * 0.28;
    final c = l.drone.translate(math.sin(t * 0.7) * u * 0.25, bob);
    final tilt = math.sin(t * 0.7 + 0.6) * 0.08;
    canvas
      ..save()
      ..translate(c.dx, c.dy)
      ..rotate(tilt);
    // Thruster glow.
    for (final side in [-1.0, 1.0]) {
      final jet = Offset(side * u * 0.85, u * 0.55);
      final flame = 0.7 + 0.3 * math.sin(t * 23 + side);
      canvas
        ..drawOval(
          Rect.fromCenter(
            center: jet.translate(0, u * 0.35),
            width: u * 0.34,
            height: u * 0.75 * flame,
          ),
          Paint()..color = lab.current.withValues(alpha: 0.65),
        )
        ..drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: jet, width: u * 0.45, height: u * 0.4),
            Radius.circular(u * 0.12),
          ),
          Paint()..color = lab.robotShade,
        );
    }
    // Antenna and beacon.
    final beaconOn = (t % 1.6) < 0.8;
    canvas
      ..drawLine(
        Offset(0, -u * 0.8),
        Offset(u * 0.15, -u * 1.35),
        Paint()
          ..color = lab.robotShade
          ..strokeWidth = u * 0.08,
      )
      ..drawCircle(
        Offset(u * 0.15, -u * 1.4),
        u * 0.13,
        Paint()..color = beaconOn ? lab.machine : lab.machineShade,
      );
    // Shell.
    final shell = Rect.fromCenter(
      center: Offset.zero,
      width: u * 2,
      height: u * 1.65,
    );
    canvas
      ..drawRRect(
        RRect.fromRectAndRadius(shell, Radius.circular(u * 0.7)),
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [lab.robotBody, lab.robotShade],
          ).createShader(shell),
      )
      ..drawRect(
        Rect.fromLTWH(shell.left, u * 0.35, shell.width, u * 0.22),
        Paint()..color = lab.tileBlue,
      );
    // Visor and eyes.
    final visor = Rect.fromCenter(
      center: Offset(0, -u * 0.15),
      width: u * 1.45,
      height: u * 0.7,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(visor, Radius.circular(u * 0.32)),
      Paint()..color = lab.robotFace,
    );
    final blink = (t % 4.3) < 0.14;
    final look = math.sin(t * 0.7) * u * 0.12;
    for (final side in [-1.0, 1.0]) {
      final eye = Offset(side * u * 0.33 + look, visor.center.dy);
      canvas
        ..drawCircle(
          eye,
          u * 0.3,
          Paint()..color = lab.current.withValues(alpha: 0.3),
        )
        ..drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: eye,
              width: u * 0.26,
              height: blink ? u * 0.05 : u * 0.32,
            ),
            Radius.circular(u * 0.1),
          ),
          Paint()..color = lab.current,
        );
    }
    canvas.restore();
  }

  static void _rover(Canvas canvas, LabLayout l, LabPalette lab, double t) {
    final u = l.u * 0.95;
    // Patrol with easing: dwell at each end, roll between.
    final phase = math.sin(t * 0.45);
    final x = l.roverLeft + (l.roverRight - l.roverLeft) * (phase + 1) / 2;
    final facing = math.cos(t * 0.45) >= 0 ? 1.0 : -1.0;
    final wheelTurn = x / (u * 0.45);
    final c = Offset(x, l.roverFloor);
    canvas.drawOval(
      Rect.fromCenter(
        center: c.translate(0, u * 0.08),
        width: u * 2.2,
        height: u * 0.3,
      ),
      Paint()..color = lab.frame.withValues(alpha: 0.4),
    );
    canvas
      ..save()
      ..translate(c.dx, c.dy)
      ..scale(facing, 1);
    // Wheels.
    for (final wx in [-u * 0.62, u * 0.62]) {
      final hub = Offset(wx, -u * 0.45);
      canvas
        ..drawCircle(hub, u * 0.45, Paint()..color = lab.robotFace)
        ..drawCircle(hub, u * 0.3, Paint()..color = lab.metal);
      for (var k = 0; k < 3; k++) {
        final a = wheelTurn + k * math.pi * 2 / 3;
        canvas.drawLine(
          hub,
          hub + Offset(math.cos(a), math.sin(a)) * u * 0.28,
          Paint()
            ..color = lab.metalDark
            ..strokeWidth = u * 0.08,
        );
      }
    }
    // Body.
    final body = Rect.fromLTWH(-u * 1.05, -u * 1.75, u * 2.1, u * 1.2);
    canvas
      ..drawRRect(
        RRect.fromRectAndRadius(body, Radius.circular(u * 0.3)),
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [lab.machine, lab.machineShade],
          ).createShader(body),
      )
      ..drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(-u * 0.75, -u * 1.5, u * 0.9, u * 0.62),
          Radius.circular(u * 0.12),
        ),
        Paint()..color = lab.tileWhite,
      );
    // Status lamps on the white panel.
    for (var k = 0; k < 3; k++) {
      final on = ((t * 2.5).floor() % 3) == k;
      canvas.drawCircle(
        Offset(-u * 0.55 + k * u * 0.25, -u * 1.2),
        u * 0.08,
        Paint()..color = on ? lab.lampOn : lab.lampOff,
      );
    }
    // Arm with a wrench, working up and down.
    final lift = math.sin(t * 3.2) * 0.35;
    canvas
      ..save()
      ..translate(u * 0.85, -u * 1.45)
      ..rotate(-0.6 + lift);
    canvas
      ..drawLine(
        Offset.zero,
        Offset(u * 0.9, 0),
        Paint()
          ..color = lab.metalDark
          ..strokeWidth = u * 0.18
          ..strokeCap = StrokeCap.round,
      )
      ..drawCircle(Offset(u * 0.95, 0), u * 0.2, Paint()..color = lab.metal)
      ..drawCircle(
        Offset(u * 1.02, 0),
        u * 0.1,
        Paint()..color = lab.machineShade,
      )
      ..restore();
    // Head dome with one scanning eye.
    final head = Offset(-u * 0.2, -u * 2.05);
    canvas
      ..drawCircle(head, u * 0.5, Paint()..color = lab.robotBody)
      ..drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: head.translate(u * 0.05, 0),
            width: u * 0.8,
            height: u * 0.36,
          ),
          Radius.circular(u * 0.18),
        ),
        Paint()..color = lab.robotFace,
      );
    final scan = math.sin(t * 1.7) * u * 0.2;
    canvas
      ..drawCircle(
        head.translate(u * 0.05 + scan, 0),
        u * 0.22,
        Paint()..color = lab.current.withValues(alpha: 0.35),
      )
      ..drawCircle(
        head.translate(u * 0.05 + scan, 0),
        u * 0.1,
        Paint()..color = lab.current,
      )
      ..restore();
  }
}

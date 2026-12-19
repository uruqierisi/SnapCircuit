# Device artwork inventory (Phase 18C Part 2, §2)

_Generated from `lib/game/progression/device_roster.dart` on 2026-12-19._

## Finding

All 31 device models (30 collectible + the power source) have one
production illustration, `assets/art/devices/<id>.webp` (384×384, D-074),
in one consistent premium style (contact sheet:
`build/evidence/phase18c_part2/host/31_devices/production_contact_sheet.png`).

The flat bulb, square fan, robot head, outlined battery and cartoon mech
in the first Phase 18C host renders were **the vector fallback**
(`SigDeviceArt._drawn`). It is drawn only while `deviceRasters` is not
loaded. The app loads it on the launch screen (`loadArtRasters`), so the
emulator always showed the illustrations. The 18C lab test simply never
loaded them. It does now, and the contact sheet test asserts every raster
is loaded.

A second, real runtime issue: the Discovery Lab drew the device from the
224 px board cache, about 1.7× upscaled on a phone. It now resolves the
full 384 px file (`SigDiscoveryLab`).

No device art was regenerated: all 31 are approved and consistent.
Board-size readability is unchanged (same rasters as Phase 18.3).

## Inventory

| ID | Name | Kind | Production asset | Discovery art | Collection art | Gameplay art | Lab activation | Fallback | Runtime result |
|---|---|---|---|---|---|---|---|---|---|
| source | Power Source | source (not collectible) | `assets/art/devices/source.webp` 384² | full 384 px file | 224 px raster cache (`deviceRasters`) | same cache, board size | battery: charge ring fills 1.4 s, then discharge/recharge cycle | vector `_drawn` only if the raster is not loaded | production raster (contact sheet) |
| lamp | Basic Lamp | original | `assets/art/devices/lamp.webp` 384² | full 384 px file | 224 px raster cache (`deviceRasters`) | same cache, board size | lamp: warm halo, lamp cone | vector `_drawn` only if the raster is not loaded | production raster (contact sheet) |
| robot | Mini Robot | original | `assets/art/devices/robot.webp` 384² | full 384 px file | 224 px raster cache (`deviceRasters`) | same cache, board size | robot: wake stretch, hops, scan beam | vector `_drawn` only if the raster is not loaded | production raster (contact sheet) |
| fan | Cooling Fan | original | `assets/art/devices/fan.webp` 384² | full 384 px file | 224 px raster cache (`deviceRasters`) | same cache, board size | fan: spin-up blade sweeps (1.2 s ease-in), air arcs, hum | vector `_drawn` only if the raster is not loaded | production raster (contact sheet) |
| battery | Energy Battery | original | `assets/art/devices/battery.webp` 384² | full 384 px file | 224 px raster cache (`deviceRasters`) | same cache, board size | battery: charge ring fills 1.4 s, then discharge/recharge cycle | vector `_drawn` only if the raster is not loaded | production raster (contact sheet) |
| neonLamp | Neon Lamp | original | `assets/art/devices/neonLamp.webp` 384² | full 384 px file | 224 px raster cache (`deviceRasters`) | same cache, board size | lamp: warm halo, lamp cone | vector `_drawn` only if the raster is not loaded | production raster (contact sheet) |
| industrialFan | Industrial Fan | original | `assets/art/devices/industrialFan.webp` 384² | full 384 px file | 224 px raster cache (`deviceRasters`) | same cache, board size | fan: spin-up blade sweeps (1.2 s ease-in), air arcs, hum | vector `_drawn` only if the raster is not loaded | production raster (contact sheet) |
| powerCell | Power Cell | original | `assets/art/devices/powerCell.webp` 384² | full 384 px file | 224 px raster cache (`deviceRasters`) | same cache, board size | battery: charge ring fills 1.4 s, then discharge/recharge cycle | vector `_drawn` only if the raster is not loaded | production raster (contact sheet) |
| advancedRobot | Advanced Robot | original | `assets/art/devices/advancedRobot.webp` 384² | full 384 px file | 224 px raster cache (`deviceRasters`) | same cache, board size | robot: wake stretch, hops, scan beam | vector `_drawn` only if the raster is not loaded | production raster (contact sheet) |
| generator | Energy Generator | original | `assets/art/devices/generator.webp` 384² | full 384 px file | 224 px raster cache (`deviceRasters`) | same cache, board size | battery: charge ring fills 1.4 s, then discharge/recharge cycle | vector `_drawn` only if the raster is not loaded | production raster (contact sheet) |
| circuitCore | Circuit Core | original | `assets/art/devices/circuitCore.webp` 384² | full 384 px file | 224 px raster cache (`deviceRasters`) | same cache, board size | battery: charge ring fills 1.4 s, then discharge/recharge cycle | vector `_drawn` only if the raster is not loaded | production raster (contact sheet) |
| chargingStation | Charging Station | expansion, world 1 | `assets/art/devices/chargingStation.webp` 384² | full 384 px file | 224 px raster cache (`deviceRasters`) | same cache, board size | battery: charge ring fills 1.4 s, then discharge/recharge cycle | vector `_drawn` only if the raster is not loaded | production raster (contact sheet) |
| electricMotor | Electric Motor | expansion, world 2 | `assets/art/devices/electricMotor.webp` 384² | full 384 px file | 224 px raster cache (`deviceRasters`) | same cache, board size | fan: spin-up blade sweeps (1.2 s ease-in), air arcs, hum | vector `_drawn` only if the raster is not loaded | production raster (contact sheet) |
| helperDrone | Helper Drone | expansion, world 3 | `assets/art/devices/helperDrone.webp` 384² | full 384 px file | 224 px raster cache (`deviceRasters`) | same cache, board size | robot: wake stretch, hops, scan beam | vector `_drawn` only if the raster is not loaded | production raster (contact sheet) |
| capacitorBank | Capacitor Bank | expansion, world 4 | `assets/art/devices/capacitorBank.webp` 384² | full 384 px file | 224 px raster cache (`deviceRasters`) | same cache, board size | battery: charge ring fills 1.4 s, then discharge/recharge cycle | vector `_drawn` only if the raster is not loaded | production raster (contact sheet) |
| holoSign | Holo Sign | expansion, world 5 | `assets/art/devices/holoSign.webp` 384² | full 384 px file | 224 px raster cache (`deviceRasters`) | same cache, board size | lamp: warm halo, lamp cone | vector `_drawn` only if the raster is not loaded | production raster (contact sheet) |
| teslaCoil | Tesla Coil | expansion, world 6 | `assets/art/devices/teslaCoil.webp` 384² | full 384 px file | 224 px raster cache (`deviceRasters`) | same cache, board size | lamp: warm halo, lamp cone | vector `_drawn` only if the raster is not loaded | production raster (contact sheet) |
| robotArm | Robot Arm | expansion, world 7 | `assets/art/devices/robotArm.webp` 384² | full 384 px file | 224 px raster cache (`deviceRasters`) | same cache, board size | robot: wake stretch, hops, scan beam | vector `_drawn` only if the raster is not loaded | production raster (contact sheet) |
| solarRover | Solar Rover | expansion, world 8 | `assets/art/devices/solarRover.webp` 384² | full 384 px file | 224 px raster cache (`deviceRasters`) | same cache, board size | robot: wake stretch, hops, scan beam | vector `_drawn` only if the raster is not loaded | production raster (contact sheet) |
| plasmaGlobe | Plasma Globe | expansion, world 9 | `assets/art/devices/plasmaGlobe.webp` 384² | full 384 px file | 224 px raster cache (`deviceRasters`) | same cache, board size | lamp: warm halo, lamp cone | vector `_drawn` only if the raster is not loaded | production raster (contact sheet) |
| miningDrill | Mining Drill | expansion, world 10 | `assets/art/devices/miningDrill.webp` 384² | full 384 px file | 224 px raster cache (`deviceRasters`) | same cache, board size | fan: spin-up blade sweeps (1.2 s ease-in), air arcs, hum | vector `_drawn` only if the raster is not loaded | production raster (contact sheet) |
| quantumComputer | Quantum Computer | expansion, world 11 | `assets/art/devices/quantumComputer.webp` 384² | full 384 px file | 224 px raster cache (`deviceRasters`) | same cache, board size | lamp: warm halo, lamp cone | vector `_drawn` only if the raster is not loaded | production raster (contact sheet) |
| windTurbine | Wind Turbine | expansion, world 12 | `assets/art/devices/windTurbine.webp` 384² | full 384 px file | 224 px raster cache (`deviceRasters`) | same cache, board size | fan: spin-up blade sweeps (1.2 s ease-in), air arcs, hum | vector `_drawn` only if the raster is not loaded | production raster (contact sheet) |
| maglevGyro | Maglev Gyro | expansion, world 13 | `assets/art/devices/maglevGyro.webp` 384² | full 384 px file | 224 px raster cache (`deviceRasters`) | same cache, board size | fan: spin-up blade sweeps (1.2 s ease-in), air arcs, hum | vector `_drawn` only if the raster is not loaded | production raster (contact sheet) |
| satellite | Relay Satellite | expansion, world 14 | `assets/art/devices/satellite.webp` 384² | full 384 px file | 224 px raster cache (`deviceRasters`) | same cache, board size | battery: charge ring fills 1.4 s, then discharge/recharge cycle | vector `_drawn` only if the raster is not loaded | production raster (contact sheet) |
| fusionReactor | Fusion Reactor | expansion, world 15 | `assets/art/devices/fusionReactor.webp` 384² | full 384 px file | 224 px raster cache (`deviceRasters`) | same cache, board size | battery: charge ring fills 1.4 s, then discharge/recharge cycle | vector `_drawn` only if the raster is not loaded | production raster (contact sheet) |
| laserEmitter | Precision Laser | expansion, world 16 | `assets/art/devices/laserEmitter.webp` 384² | full 384 px file | 224 px raster cache (`deviceRasters`) | same cache, board size | lamp: warm halo, lamp cone | vector `_drawn` only if the raster is not loaded | production raster (contact sheet) |
| maintenanceMech | Maintenance Mech | expansion, world 17 | `assets/art/devices/maintenanceMech.webp` 384² | full 384 px file | 224 px raster cache (`deviceRasters`) | same cache, board size | robot: wake stretch, hops, scan beam | vector `_drawn` only if the raster is not loaded | production raster (contact sheet) |
| plasmaTurbine | Plasma Turbine | expansion, world 18 | `assets/art/devices/plasmaTurbine.webp` 384² | full 384 px file | 224 px raster cache (`deviceRasters`) | same cache, board size | fan: spin-up blade sweeps (1.2 s ease-in), air arcs, hum | vector `_drawn` only if the raster is not loaded | production raster (contact sheet) |
| starShuttle | Star Shuttle | expansion, world 19 | `assets/art/devices/starShuttle.webp` 384² | full 384 px file | 224 px raster cache (`deviceRasters`) | same cache, board size | robot: wake stretch, hops, scan beam | vector `_drawn` only if the raster is not loaded | production raster (contact sheet) |
| infinityCore | Infinity Core | expansion, world 20 | `assets/art/devices/infinityCore.webp` 384² | full 384 px file | 224 px raster cache (`deviceRasters`) | same cache, board size | battery: charge ring fills 1.4 s, then discharge/recharge cycle | vector `_drawn` only if the raster is not loaded | production raster (contact sheet) |

Limitation: each device is a single raster, so moving parts (fan blades,
robot arms, drill bits) cannot move independently. The lab animates the
whole device plus code-drawn effects. Layered art (body + moving part)
would be needed for true blade rotation; see `PHASE18C_PART2_REMAINING_WORK.md`.

import 'dart:math' as math;

import 'respiration_catalog.dart';
import 'respiration_phil.dart';
import 'respiration_scene.dart';

/// Ce que fait Phil' dans chaque scène, à l'instant [t] (secondes)
/// (fiche, point 2, « Phil' en situation »).
///
/// [still] : « Réduire les animations », scène fixe (un instant choisi
/// par exercice). [calm] : fin de séance, la scène revient apaisée.
SceneState sceneStateAt(RespExercise exercise, double t,
    {bool still = false, bool calm = false}) {
  switch (exercise.id) {
    case 'relax':
      return _relax(still ? 1.0 : t);
    case 'sigh':
      return _sigh(still ? (calm ? 6.5 : 1.0) : t, calm: calm);
    case 'bellows':
      return _bellows(still ? 0.16 * _bellowsLoop : t, still: still);
    case 'square':
      return _square(still ? 5.0 : t, still: still);
    default:
      return _coherence(still ? 0.5 : t);
  }
}

const _tau = 2 * math.pi;

double _smooth(double x) {
  final v = x.clamp(0.0, 1.0);
  return v * v * (3 - 2 * v);
}

/// 0 → 1 entre [a] et [b].
double _ramp(double t, double a, double b) => _smooth((t - a) / (b - a));

/// `coherence`, boucle de 9 s : il respire dans l'eau (monte et descend de
/// 3 en 4,5 s), yeux ouverts puis baissés, souffle de 2 à 3,4 s, grand
/// sourire à 7,6 s.
SceneState _coherence(double time) {
  final t = time % 9.0;
  final rise = 0.5 - 0.5 * math.cos(_tau * t / 9.0);
  final smile = t >= 7.6;
  return SceneState(
    time: time,
    pose: ScenePhilPose(
      dy: -3.0 * rise,
      eyes: smile
          ? SceneEyes.rire
          : t < 4.5
              ? SceneEyes.ouverts
              : SceneEyes.baisses,
      mouth: smile
          ? SceneMouth.sourire
          : t >= 2.0 && t < 3.4
              ? SceneMouth.souffle
              : SceneMouth.contente,
    ),
  );
}

/// `relax`, boucle de 6 s : yeux clos, tête penchée de −5°, souffle de 3 à
/// 5,4 s. La couette monte de 9 quand il inspire.
SceneState _relax(double time) {
  final t = time % 6.0;
  final breath = 0.5 - 0.5 * math.cos(_tau * t / 6.0);
  return SceneState(
    time: time,
    duvetDy: -9.0 * breath,
    pose: ScenePhilPose(
      dy: -2.0 * breath,
      headRotation: -5.0,
      eyes: SceneEyes.clos,
      mouth: t >= 3.0 && t < 5.4
          ? SceneMouth.souffle
          : t >= 0.5 && t < 2.6
              ? SceneMouth.baille
              : SceneMouth.fermee,
    ),
  );
}

/// `sigh`, boucle de 9 s : la mer se calme. [calm] : mer calme, sourire.
SceneState _sigh(double time, {bool calm = false}) {
  final t = calm ? 6.5 + (time % 2.0) * 0.0 : time % 9.0;
  final double n;
  final SceneEyes eyes;
  final SceneMouth mouth;
  var cheeks = 0.0;
  var shake = 0.0;
  if (t < 2.6) {
    n = 1.0;
    eyes = SceneEyes.tristes;
    mouth = SceneMouth.inquiet;
    shake = 2.2 * math.sin(_tau * 7.0 * time);
  } else if (t < 4.2) {
    n = 1.0;
    eyes = SceneEyes.clos;
    mouth = SceneMouth.nez;
    cheeks = _ramp(t, 2.6, 4.2);
  } else if (t < 5.9) {
    n = 1.0 - _ramp(t, 4.2, 5.9);
    eyes = SceneEyes.serres;
    mouth = SceneMouth.souffle;
    cheeks = 1.0 - _ramp(t, 4.2, 4.8);
  } else if (t < 8.5) {
    n = 0.0;
    eyes = t < 7.0 ? SceneEyes.baisses : SceneEyes.ouverts;
    mouth = SceneMouth.sourire;
  } else {
    n = _ramp(t, 8.5, 9.0);
    eyes = SceneEyes.ouverts;
    mouth = SceneMouth.contente;
  }
  // Barque et Phil' ensemble.
  final rot = (1.2 + 6.0 * n) * math.sin(2.4 * time);
  final dy = (2.0 + 7.0 * n) * math.sin(3.1 * time);
  return SceneState(
    time: time,
    storm: n,
    pose: ScenePhilPose(
      dx: shake,
      dy: dy,
      rotation: rot,
      arm: 30.0,
      eyes: eyes,
      mouth: mouth,
      cheeks: cheeks,
    ),
  );
}

const _bellowsLoop = 0.86;

/// `bellows`, boucle de 0,86 s : saute de 66. À l'atterrissage (16 % du
/// temps), il s'écrase à 109 % × 88 % et la toile descend de 7. Bras de
/// 24° à 50°, tête ± 5°, visage qui rit. Les rayons font un tour en 26 s.
SceneState _bellows(double time, {bool still = false}) {
  final u = (time % _bellowsLoop) / _bellowsLoop;
  double dy = 0.0, sx = 1.0, sy = 1.0, toile = 0.0, h = 0.0;
  if (u < 0.16) {
    final s = math.sin(math.pi * u / 0.16);
    sx = 1.0 + 0.09 * s;
    sy = 1.0 - 0.12 * s;
    toile = 7.0 * s;
  } else {
    h = math.sin(math.pi * (u - 0.16) / 0.84);
    dy = -66.0 * h;
  }
  return SceneState(
    time: time,
    raysTurn: still ? 0.0 : time / 26.0,
    trampolineDy: toile,
    pose: ScenePhilPose(
      dy: dy,
      squashX: sx,
      squashY: sy,
      arm: 24.0 + 26.0 * h,
      headRotation: still ? 0.0 : 5.0 * math.sin(_tau * u),
      eyes: SceneEyes.rire,
      mouth: SceneMouth.rire,
    ),
  );
}

/// `square`, boucle de 7 s : endormi, puis s'étire en bâillant (bras à
/// 48° avec un petit tremblement), puis ouvre grand les yeux et sourit.
/// Rideaux ± 1,5° en 6 s. Le réveil sonne (± 9°) une fois toutes les 6,5 s.
SceneState _square(double time, {bool still = false}) {
  final t = time % 7.0;
  double arm = 0.0;
  SceneEyes eyes;
  SceneMouth mouth;
  if (t < 1.5) {
    eyes = SceneEyes.clos;
    mouth = SceneMouth.fermee;
  } else if (t < 3.5) {
    arm = 48.0 * _ramp(t, 1.5, 2.2) + 1.5 * math.sin(_tau * 11.0 * time);
    eyes = SceneEyes.serres;
    mouth = SceneMouth.baille;
  } else {
    arm = 48.0 * (1.0 - _ramp(t, 3.5, 4.2));
    eyes = SceneEyes.grands;
    mouth = SceneMouth.sourire;
  }
  final ring = time % 6.5;
  final alarm = !still && ring < 0.7
      ? 9.0 * math.sin(_tau * 10.0 * ring) * (1.0 - ring / 0.7)
      : 0.0;
  return SceneState(
    time: time,
    curtainDeg: still ? 0.0 : 1.5 * math.sin(_tau * time / 6.0),
    alarmDeg: alarm,
    pose: ScenePhilPose(
      arm: arm,
      dy: t >= 1.5 && t < 3.5 ? -4.0 * _ramp(t, 1.5, 2.2) : 0.0,
      eyes: eyes,
      mouth: mouth,
    ),
  );
}

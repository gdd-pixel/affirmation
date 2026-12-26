import 'respiration_catalog.dart';
import 'respiration_phil.dart';
import 'respiration_scene.dart';

/// Ce que fait Phil' dans chaque scène, à l'instant [t] (secondes)
/// (fiche, point 2, « Phil' en situation »).
///
/// [still] : « Réduire les animations », scène fixe.
SceneState sceneStateAt(RespExercise exercise, double t, {bool still = false}) {
  return switch (exercise.id) {
    'relax' => const SceneState(
        pose: ScenePhilPose(
            eyes: SceneEyes.clos, mouth: SceneMouth.baille, headRotation: -5)),
    'sigh' => const SceneState(
        storm: 1.0,
        pose: ScenePhilPose(
            eyes: SceneEyes.tristes, mouth: SceneMouth.inquiet, arm: 30)),
    'bellows' => const SceneState(
        pose: ScenePhilPose(
            eyes: SceneEyes.rire, mouth: SceneMouth.rire, arm: 24)),
    'square' => const SceneState(
        pose: ScenePhilPose(eyes: SceneEyes.clos, mouth: SceneMouth.baille)),
    _ => const SceneState(
        pose: ScenePhilPose(eyes: SceneEyes.clos, mouth: SceneMouth.contente)),
  };
}

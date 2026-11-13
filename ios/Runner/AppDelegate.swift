import UIKit
import Flutter
import CoreHaptics

@main
@objc class AppDelegate: FlutterAppDelegate {
  private var breathHaptics: BreathHaptics?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    GeneratedPluginRegistrant.register(with: self)
    if let registrar = registrar(forPlugin: "BreathHaptics") {
      breathHaptics = BreathHaptics(messenger: registrar.messenger())
    }
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }
}

/// Vibrations de l'exercice de respiration (canal `philo/breath_haptics`,
/// côté Dart : lib/custom_code/breath_haptics.dart).
///
/// Inspiration : une vibration continue, discrète, dont l'intensité suit le
/// souffle, et par-dessus des chocs ponctuels qui se resserrent (une jauge
/// qui se remplit). L'expiration est silencieuse.
final class BreathHaptics {
  private var engine: CHHapticEngine?
  private var players: [CHHapticAdvancedPatternPlayer] = []

  init(messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(
      name: "philo/breath_haptics", binaryMessenger: messenger)
    channel.setMethodCallHandler { [weak self] call, result in
      guard let self = self else {
        result(false)
        return
      }
      let arguments = call.arguments as? [String: Any]
      let seconds = (arguments?["seconds"] as? Double) ?? 4.0
      switch call.method {
      case "inhale":
        result(self.play { try self.inhalePatterns(seconds) })
      case "talk":
        let intensity = (arguments?["intensity"] as? Double) ?? 0.6
        result(self.talk(seconds: seconds, intensity: intensity))
      case "pattern":
        let events = (arguments?["events"] as? [[String: Double]]) ?? []
        result(self.playPattern(events))
      case "stop":
        self.stop()
        result(nil)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }

  /// Joue des motifs en même temps ; `false` si l'appareil n'a pas de
  /// moteur haptique.
  private func play(_ makePatterns: () throws -> [CHHapticPattern]) -> Bool {
    guard CHHapticEngine.capabilitiesForHardware().supportsHaptics else {
      return false
    }
    do {
      let engine = try startedEngine()
      stop()
      players = try makePatterns().map { try engine.makeAdvancedPlayer(with: $0) }
      for player in players {
        try player.start(atTime: CHHapticTimeImmediate)
      }
      return true
    } catch {
      return false
    }
  }

  /// Petite vibration continue quand Phil' parle (une par syllabe). Joue à
  /// côté des motifs de respiration, sans les arrêter.
  private func talk(seconds: Double, intensity: Double) -> Bool {
    guard CHHapticEngine.capabilitiesForHardware().supportsHaptics else {
      return false
    }
    do {
      let engine = try startedEngine()
      let event = CHHapticEvent(
        eventType: .hapticContinuous,
        parameters: [
          CHHapticEventParameter(
            parameterID: .hapticIntensity, value: Float(intensity)),
          CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.3),
        ],
        relativeTime: 0,
        duration: seconds)
      let player = try engine.makePlayer(
        with: try CHHapticPattern(events: [event], parameters: []))
      try player.start(atTime: CHHapticTimeImmediate)
      return true
    } catch {
      return false
    }
  }

  /// Motif libre envoyé par l'app (`PhilHaptics`) : chaque événement a un
  /// début `time`, une durée `duration` (0 = choc bref), une intensité et un
  /// mordant (`sharpness`). Joue à côté des motifs de respiration.
  private func playPattern(_ events: [[String: Double]]) -> Bool {
    guard CHHapticEngine.capabilitiesForHardware().supportsHaptics,
      !events.isEmpty
    else {
      return false
    }
    do {
      let engine = try startedEngine()
      let hapticEvents = events.map { event -> CHHapticEvent in
        let duration = event["duration"] ?? 0
        let parameters = [
          CHHapticEventParameter(
            parameterID: .hapticIntensity,
            value: Float(event["intensity"] ?? 0.6)),
          CHHapticEventParameter(
            parameterID: .hapticSharpness,
            value: Float(event["sharpness"] ?? 0.3)),
        ]
        return duration > 0
          ? CHHapticEvent(
            eventType: .hapticContinuous, parameters: parameters,
            relativeTime: event["time"] ?? 0, duration: duration)
          : CHHapticEvent(
            eventType: .hapticTransient, parameters: parameters,
            relativeTime: event["time"] ?? 0)
      }
      let player = try engine.makePlayer(
        with: try CHHapticPattern(events: hapticEvents, parameters: []))
      try player.start(atTime: CHHapticTimeImmediate)
      return true
    } catch {
      return false
    }
  }

  private func stop() {
    for player in players {
      try? player.stop(atTime: CHHapticTimeImmediate)
    }
    players = []
  }

  private func startedEngine() throws -> CHHapticEngine {
    if let engine = engine {
      try engine.start()
      return engine
    }
    let engine = try CHHapticEngine()
    engine.playsHapticsOnly = true
    engine.isAutoShutdownEnabled = true
    // Après une interruption (appel, mise en veille), le moteur repart au
    // prochain motif.
    engine.resetHandler = { [weak self] in self?.players = [] }
    try engine.start()
    self.engine = engine
    return engine
  }

  /// Chocs ponctuels calés sur le mouvement du cercle : un choc à chaque
  /// fraction égale de son trajet. Le cercle accélère puis ralentit
  /// (ease-in-out), donc les chocs sont lents au début, rapides au milieu,
  /// lents à la fin. [strength] donne l'intensité selon la position (0 à 1).
  private func ticks(
    count: Int,
    seconds: Double,
    strength: (Double) -> Float
  ) -> [CHHapticEvent] {
    (0..<count).map { index in
      let travelled = Double(index) / Double(count)
      // Instant où le cercle a parcouru `travelled` de son trajet, pour un
      // mouvement (1 - cos πt) / 2.
      let time = acos(1 - 2 * travelled) / Double.pi
      let progress = Double(index) / Double(count - 1)
      return CHHapticEvent(
        eventType: .hapticTransient,
        parameters: [
          CHHapticEventParameter(
            parameterID: .hapticIntensity, value: strength(progress)),
          CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.8),
        ],
        relativeTime: seconds * time)
    }
  }

  /// Inspiration : un fond continu qui enfle, et des chocs de plus en plus
  /// forts, comme des poumons qui se remplissent.
  /// Le fond retombe juste avant un coup net, poumons pleins, pour qu'il se
  /// détache.
  private func inhalePatterns(_ seconds: Double) throws -> [CHHapticPattern] {
    let swell = CHHapticEvent(
      eventType: .hapticContinuous,
      parameters: [
        CHHapticEventParameter(parameterID: .hapticIntensity, value: 1.0),
        CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.15),
      ],
      relativeTime: 0,
      duration: seconds)
    // 9 chocs qui suivent le cercle (le dernier vers 3,1 s pour 4 s), puis
    // un silence et le coup final.
    let filling = ticks(
      count: 9,
      seconds: seconds,
      strength: { Float(0.65 + 0.3 * $0) })
    let full = CHHapticEvent(
      eventType: .hapticTransient,
      parameters: [
        CHHapticEventParameter(parameterID: .hapticIntensity, value: 1.0),
        CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.95),
      ],
      relativeTime: seconds - 0.1)
    let intensity = CHHapticParameterCurve(
      parameterID: .hapticIntensityControl,
      controlPoints: [
        .init(relativeTime: 0, value: 0.1),
        .init(relativeTime: seconds * 0.5, value: 0.35),
        .init(relativeTime: seconds - 0.45, value: 0.6),
        .init(relativeTime: seconds - 0.2, value: 0.0),
        .init(relativeTime: seconds, value: 0.0),
      ],
      relativeTime: 0)
    return [
      try CHHapticPattern(events: [swell], parameterCurves: [intensity]),
      try CHHapticPattern(events: filling + [full], parameters: []),
    ]
  }
}

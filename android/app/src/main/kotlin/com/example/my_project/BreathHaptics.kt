package com.mycompany.affirmation

import android.content.Context
import android.os.Build
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import kotlin.math.max
import kotlin.math.pow
import kotlin.math.roundToInt

/**
 * Vibrations de l'app sur Android (canal `philo/breath_haptics`, côté Dart :
 * lib/custom_code/phil_haptics.dart et breath_haptics.dart).
 *
 * Même contrat que `BreathHaptics` côté iPhone (ios/Runner/AppDelegate.swift) :
 * les motifs (vibrations continues et chocs brefs, avec leur intensité) sont
 * dessinés sur une courbe d'amplitude, jouée par le vibreur. Sans contrôle de
 * l'amplitude (vieux téléphones), on renvoie `false` et l'app prend les
 * vibrations standard.
 */
class BreathHaptics(context: Context, messenger: BinaryMessenger) {
    private val vibrator: Vibrator? =
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            (context.getSystemService(Context.VIBRATOR_MANAGER_SERVICE) as? VibratorManager)
                ?.defaultVibrator
        } else {
            @Suppress("DEPRECATION")
            context.getSystemService(Context.VIBRATOR_SERVICE) as? Vibrator
        }

    init {
        MethodChannel(messenger, "philo/breath_haptics").setMethodCallHandler { call, result ->
            val seconds = (call.argument<Number>("seconds"))?.toDouble() ?: 4.0
            when (call.method) {
                "inhale" -> result.success(play(inhale(seconds)))
                "talk" -> {
                    val intensity = (call.argument<Number>("intensity"))?.toDouble() ?: 0.6
                    result.success(play(Curve(seconds).apply { hold(0.0, seconds, intensity) }))
                }
                "pattern" -> {
                    val events = call.argument<List<Map<String, Number>>>("events").orEmpty()
                    result.success(events.isNotEmpty() && play(pattern(events)))
                }
                "stop" -> {
                    stop()
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
    }

    private val supported: Boolean
        get() = Build.VERSION.SDK_INT >= Build.VERSION_CODES.O &&
            vibrator?.hasVibrator() == true &&
            vibrator.hasAmplitudeControl()

    fun stop() {
        vibrator?.cancel()
    }

    private fun play(curve: Curve): Boolean {
        if (!supported || Build.VERSION.SDK_INT < Build.VERSION_CODES.O) {
            return false
        }
        val (timings, amplitudes) = curve.waveform()
        if (timings.isEmpty()) {
            return false
        }
        return try {
            vibrator!!.vibrate(VibrationEffect.createWaveform(timings, amplitudes, -1))
            true
        } catch (_: Exception) {
            false
        }
    }

    /** Motif libre de `PhilHaptics` : `time`, `duration` (0 = choc bref), `intensity`. */
    private fun pattern(events: List<Map<String, Number>>): Curve {
        val end = events.maxOf {
            (it["time"]?.toDouble() ?: 0.0) + max(it["duration"]?.toDouble() ?: 0.0, TAP)
        }
        return Curve(end).apply {
            for (event in events) {
                val time = event["time"]?.toDouble() ?: 0.0
                val duration = event["duration"]?.toDouble() ?: 0.0
                val intensity = event["intensity"]?.toDouble() ?: 0.6
                if (duration > 0) hold(time, duration, intensity) else tap(time, intensity)
            }
        }
    }

    /**
     * Inspiration : une vibration continue, sans choc, qui monte doucement
     * avec le cercle puis s'arrête poumons pleins. L'expiration est
     * silencieuse (côté Dart).
     */
    private fun inhale(seconds: Double) = Curve(seconds).apply {
        swell(
            listOf(
                0.0 to 0.12,
                seconds - 0.3 to 0.35,
                seconds - 0.29 to 0.0,
                seconds to 0.0,
            ),
        )
    }

    /**
     * Courbe d'intensité (0 à 1) échantillonnée toutes les [STEP_MS] ms. Les
     * éléments se superposent : on garde le plus fort.
     */
    private class Curve(seconds: Double) {
        val samples = DoubleArray(max(1, (seconds * 1000 / STEP_MS).roundToInt() + 1))

        private fun index(time: Double) = (time * 1000 / STEP_MS).roundToInt()

        private fun set(i: Int, value: Double) {
            if (i in samples.indices) samples[i] = max(samples[i], value)
        }

        /** Vibration continue. */
        fun hold(time: Double, duration: Double, intensity: Double) {
            for (i in index(time) until max(index(time + duration), index(time) + 1)) {
                set(i, intensity)
            }
        }

        /** Choc bref. */
        fun tap(time: Double, intensity: Double, duration: Double = TAP) =
            hold(time, duration, intensity)

        /** Fond continu qui suit des points (temps, intensité). */
        fun swell(points: List<Pair<Double, Double>>) {
            for ((a, b) in points.zipWithNext()) {
                for (i in index(a.first) until index(b.first)) {
                    val t = (i * STEP_MS / 1000.0 - a.first) / (b.first - a.first)
                    set(i, a.second + (b.second - a.second) * t)
                }
            }
        }

        /** Segments (durée, amplitude 0 à 255) pour `createWaveform`. */
        fun waveform(): Pair<LongArray, IntArray> {
            val timings = mutableListOf<Long>()
            val amplitudes = mutableListOf<Int>()
            for (value in samples) {
                val amplitude = amplitude(value)
                if (amplitudes.isNotEmpty() && amplitudes.last() == amplitude) {
                    timings[timings.lastIndex] += STEP_MS
                } else {
                    timings += STEP_MS
                    amplitudes += amplitude
                }
            }
            return timings.toLongArray() to amplitudes.toIntArray()
        }

        /**
         * Les vibreurs Android sont peu sensibles aux faibles amplitudes :
         * la courbe relève les intensités douces pour qu'elles se sentent.
         */
        private fun amplitude(value: Double): Int =
            if (value <= 0.02) 0 else (40 + 215 * value.coerceIn(0.0, 1.0).pow(0.8)).roundToInt()
    }

    private companion object {
        const val STEP_MS = 10L

        /** Durée d'un choc bref, en secondes. */
        const val TAP = 0.02

    }
}

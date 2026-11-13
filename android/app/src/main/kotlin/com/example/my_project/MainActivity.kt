package com.mycompany.affirmation

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine

class MainActivity: FlutterActivity() {
    private var haptics: BreathHaptics? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        haptics = BreathHaptics(this, flutterEngine.dartExecutor.binaryMessenger)
    }

    override fun onDestroy() {
        haptics?.stop()
        super.onDestroy()
    }
}

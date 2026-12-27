package id.doit.doit_app

import android.os.Build
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity

class MainActivity : FlutterActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        pakaiRefreshRateTertinggi()
    }

    // Banyak HP 90/120 Hz menahan app yang tidak dikenal di 60 Hz. Minta mode
    // tercepat dengan resolusi yang sama; sistem tetap boleh menurunkannya.
    private fun pakaiRefreshRateTertinggi() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.R) return
        val layar = display ?: return
        val kini = layar.mode
        val tercepat =
            layar.supportedModes
                .filter {
                    it.physicalWidth == kini.physicalWidth &&
                        it.physicalHeight == kini.physicalHeight
                }.maxByOrNull { it.refreshRate } ?: return
        window.attributes =
            window.attributes.apply { preferredDisplayModeId = tercepat.modeId }
    }
}

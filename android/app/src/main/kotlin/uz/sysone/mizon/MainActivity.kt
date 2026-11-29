package uz.sysone.mizon
import android.view.WindowManager
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.util.TimeZone

class MainActivity : FlutterFragmentActivity() {
    private var protect = false
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "uz.sysone.mizon/privacy").setMethodCallHandler { call, result ->
            when(call.method) {
                "protect" -> { protect = call.argument<Boolean>("enabled") == true; secure(protect); result.success(null) }
                "obscure" -> { secure(protect || call.argument<Boolean>("enabled") == true); result.success(null) }
                "timezone" -> result.success(TimeZone.getDefault().id)
                "uptime" -> result.success(android.os.SystemClock.elapsedRealtime())
                "excludeBackup" -> result.success(null)
                else -> result.notImplemented()
            }
        }
    }
    private fun secure(value: Boolean) {
        if (value) window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
        else window.clearFlags(WindowManager.LayoutParams.FLAG_SECURE)
    }
    override fun onPause() { secure(true); super.onPause() }
    override fun onResume() { super.onResume(); secure(protect) }
}

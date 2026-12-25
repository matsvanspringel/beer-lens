package be.thomasmore.beer_lens

import android.Manifest
import android.content.pm.PackageManager
import com.learntoflutter.flutter_embed_unity_android.unity.FakeUnityPlayerActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/**
 * Vraagt cameratoegang voordat Unity start. Vraagt Vuforia ze zelf, dan komt het
 * antwoord bij Flutter terecht en niet bij Unity, en blijft de camera zwart.
 */
class MainActivity : FakeUnityPlayerActivity() {
    private var pendingResult: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "beer_lens/camera")
            .setMethodCallHandler { call, result ->
                if (call.method == "requestPermission") requestCamera(result)
                else result.notImplemented()
            }
    }

    private fun requestCamera(result: MethodChannel.Result) {
        if (checkSelfPermission(Manifest.permission.CAMERA) == PackageManager.PERMISSION_GRANTED) {
            result.success(true)
            return
        }
        pendingResult?.success(false)
        pendingResult = result
        requestPermissions(arrayOf(Manifest.permission.CAMERA), CAMERA_REQUEST)
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode != CAMERA_REQUEST) return
        pendingResult?.success(grantResults.firstOrNull() == PackageManager.PERMISSION_GRANTED)
        pendingResult = null
    }

    private companion object {
        const val CAMERA_REQUEST = 7301
    }
}

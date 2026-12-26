package com.qorvex.qorvex

import android.content.Intent
import android.graphics.Bitmap
import android.graphics.Canvas
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import kotlin.concurrent.thread

class MainActivity : FlutterActivity() {
    private val icons = java.util.concurrent.ConcurrentHashMap<String, ByteArray>()

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "qorvex/apps")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "list" -> thread {
                        try {
                            val apps = list()
                            runOnUiThread { result.success(apps) }
                        } catch (e: Exception) {
                            runOnUiThread { result.error("list", e.message, null) }
                        }
                    }
                    "launch" -> {
                        val i = packageManager.getLaunchIntentForPackage(call.arguments as String)
                        if (i != null) startActivity(i)
                        result.success(i != null)
                    }
                    "pickImage" -> {
                        picking?.success(null)
                        picking = result
                        prefix = call.arguments as? String ?: "wall_"
                        startActivityForResult(
                            Intent(Intent.ACTION_OPEN_DOCUMENT)
                                .addCategory(Intent.CATEGORY_OPENABLE)
                                .setType("image/*"), 41)
                    }
                    "openUrl" -> {
                        val uri = android.net.Uri.parse(call.arguments as String)
                        var opened = false
                        if (uri.scheme == "http" || uri.scheme == "https") {
                            try {
                                startActivity(Intent(Intent.ACTION_VIEW, uri))
                                opened = true
                            } catch (e: android.content.ActivityNotFoundException) {
                            }
                        }
                        result.success(opened)
                    }
                    "battery" -> {
                        val manager = getSystemService(BATTERY_SERVICE) as android.os.BatteryManager
                        result.success(manager.getIntProperty(android.os.BatteryManager.BATTERY_PROPERTY_CAPACITY))
                    }
                    "media" -> {
                        val code = when (call.arguments as String) {
                            "next" -> android.view.KeyEvent.KEYCODE_MEDIA_NEXT
                            "prev" -> android.view.KeyEvent.KEYCODE_MEDIA_PREVIOUS
                            else -> android.view.KeyEvent.KEYCODE_MEDIA_PLAY_PAUSE
                        }
                        val audio = getSystemService(AUDIO_SERVICE) as android.media.AudioManager
                        audio.dispatchMediaKeyEvent(android.view.KeyEvent(android.view.KeyEvent.ACTION_DOWN, code))
                        audio.dispatchMediaKeyEvent(android.view.KeyEvent(android.view.KeyEvent.ACTION_UP, code))
                        result.success(null)
                    }
                    "network" -> {
                        val cm = getSystemService(CONNECTIVITY_SERVICE) as android.net.ConnectivityManager
                        val caps = cm.getNetworkCapabilities(cm.activeNetwork)
                        result.success(when {
                            caps == null -> "none"
                            caps.hasTransport(android.net.NetworkCapabilities.TRANSPORT_WIFI) -> "wifi"
                            else -> "mobile"
                        })
                    }
                    "homeSettings" -> {
                        startActivity(Intent(Settings.ACTION_HOME_SETTINGS))
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private var picking: MethodChannel.Result? = null
    private var prefix = "wall_"

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (requestCode != 41) {
            super.onActivityResult(requestCode, resultCode, data)
            return
        }
        val result = picking ?: return
        picking = null
        val uri = data?.data
        if (resultCode != RESULT_OK || uri == null) {
            result.success(null)
            return
        }
        thread {
            try {
                // Keep a private copy so the wallpaper survives if the photo moves.
                val file = java.io.File(filesDir, "$prefix${System.currentTimeMillis()}")
                contentResolver.openInputStream(uri)!!.use { input ->
                    file.outputStream().use { input.copyTo(it) }
                }
                filesDir.listFiles()
                    ?.filter { prefix == "wall_" && it.name.startsWith("wall_") && it.name != file.name }
                    ?.forEach { it.delete() }
                runOnUiThread { result.success(file.absolutePath) }
            } catch (e: Exception) {
                runOnUiThread { result.error("image", e.message, null) }
            }
        }
    }

    private fun list(): List<Map<String, Any>> {
        val main = Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_LAUNCHER)
        return packageManager.queryIntentActivities(main, 0)
            .distinctBy { it.activityInfo.packageName }
            .filter { it.activityInfo.packageName != packageName }
            .map {
                val png = icons.getOrPut(it.activityInfo.packageName) {
                    val bitmap = Bitmap.createBitmap(128, 128, Bitmap.Config.ARGB_8888)
                    val icon = it.loadIcon(packageManager)
                    icon.setBounds(0, 0, 128, 128)
                    icon.draw(Canvas(bitmap))
                    val out = ByteArrayOutputStream()
                    bitmap.compress(Bitmap.CompressFormat.PNG, 100, out)
                    bitmap.recycle()
                    out.toByteArray()
                }
                mapOf(
                    "name" to it.loadLabel(packageManager).toString(),
                    "package" to it.activityInfo.packageName,
                    "icon" to png,
                    "category" to if (android.os.Build.VERSION.SDK_INT >= 26) it.activityInfo.applicationInfo.category else -1
                )
            }
            .sortedBy { (it["name"] as String).lowercase() }
    }
}

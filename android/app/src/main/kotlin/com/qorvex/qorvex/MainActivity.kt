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
                    "homeSettings" -> {
                        startActivity(Intent(Settings.ACTION_HOME_SETTINGS))
                        result.success(null)
                    }
                    else -> result.notImplemented()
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

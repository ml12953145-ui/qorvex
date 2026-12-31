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
    private var packMap: Map<String, String> = emptyMap()
    private var packLoaded = false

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
                    "iconPacks" -> thread {
                        val packs = iconPacks()
                        runOnUiThread { result.success(packs) }
                    }
                    "setIconPack" -> {
                        val pack = call.arguments as? String
                        getSharedPreferences("qorvex", MODE_PRIVATE).edit()
                            .putString("iconpack", pack).apply()
                        icons.clear()
                        packLoaded = false
                        result.success(null)
                    }
                    "iconPack" -> result.success(
                        getSharedPreferences("qorvex", MODE_PRIVATE)
                            .getString("iconpack", null))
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
                    "nowPlaying" -> result.success(nowPlaying())
                    "mediaSettings" -> {
                        startActivity(Intent("android.settings.ACTION_NOTIFICATION_LISTENER_SETTINGS"))
                        result.success(null)
                    }
                    "openMusic" -> {
                        try {
                            startActivity(Intent.makeMainSelectorActivity(Intent.ACTION_MAIN, Intent.CATEGORY_APP_MUSIC)
                                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
                        } catch (e: android.content.ActivityNotFoundException) {
                        }
                        result.success(null)
                    }
                    "appInfo" -> {
                        startActivity(Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                            android.net.Uri.parse("package:" + call.arguments)))
                        result.success(null)
                    }
                    "uninstall" -> {
                        startActivity(Intent(Intent.ACTION_DELETE, android.net.Uri.parse("package:" + call.arguments)))
                        result.success(null)
                    }
                    "location" -> {
                        locating?.success(null)
                        locating = result
                        requestPermissions(arrayOf(android.Manifest.permission.ACCESS_COARSE_LOCATION), 42)
                    }
                    "isDefault" -> {
                        val home = Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_HOME)
                        val found = packageManager.resolveActivity(home, android.content.pm.PackageManager.MATCH_DEFAULT_ONLY)
                        result.success(found?.activityInfo?.packageName == packageName)
                    }
                    "systemSettings" -> {
                        startActivity(Intent(Settings.ACTION_SETTINGS))
                        result.success(null)
                    }
                    "voice" -> {
                        try {
                            startActivity(Intent("android.speech.action.WEB_SEARCH"))
                        } catch (e: android.content.ActivityNotFoundException) {
                        }
                        result.success(null)
                    }
                    "homeSettings" -> {
                        startActivity(Intent(Settings.ACTION_HOME_SETTINGS))
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    // Icon packs announce themselves through these intents.
    private fun iconPacks(): List<Map<String, String>> {
        val found = linkedMapOf<String, String>()
        val intents = listOf(
            Intent("org.adw.launcher.THEMES"),
            Intent("com.gau.go.launcherex.theme"),
            Intent(Intent.ACTION_MAIN).addCategory("com.anddoes.launcher.THEME"),
            Intent("org.adw.launcher.icons.ACTION_PICK_ICON")
        )
        for (intent in intents) {
            for (info in packageManager.queryIntentActivities(intent, 0)) {
                val pkg = info.activityInfo.packageName
                if (pkg != packageName) {
                    found[pkg] = info.loadLabel(packageManager).toString()
                }
            }
        }
        return found.map { mapOf("package" to it.key, "name" to it.value) }
    }

    // Reads appfilter.xml from the chosen pack: package -> drawable name.
    private fun loadPack(): String? {
        val pack = getSharedPreferences("qorvex", MODE_PRIVATE)
            .getString("iconpack", null) ?: return null
        if (packLoaded) return pack
        packLoaded = true
        packMap = try {
            val res = packageManager.getResourcesForApplication(pack)
            val id = res.getIdentifier("appfilter", "xml", pack)
            if (id == 0) return pack
            val parser = res.getXml(id)
            val map = mutableMapOf<String, String>()
            var event = parser.eventType
            while (event != org.xmlpull.v1.XmlPullParser.END_DOCUMENT) {
                if (event == org.xmlpull.v1.XmlPullParser.START_TAG &&
                    parser.name == "item") {
                    val component = parser.getAttributeValue(null, "component")
                    val drawable = parser.getAttributeValue(null, "drawable")
                    if (component != null && drawable != null) {
                        val pkg = component
                            .removePrefix("ComponentInfo{")
                            .substringBefore("/")
                        map[pkg] = drawable
                    }
                }
                event = parser.next()
            }
            map
        } catch (e: Exception) {
            emptyMap()
        }
        return pack
    }

    private fun packIcon(pack: String, pkg: String): ByteArray? {
        val name = packMap[pkg] ?: return null
        return try {
            val res = packageManager.getResourcesForApplication(pack)
            val id = res.getIdentifier(name, "drawable", pack)
            if (id == 0) return null
            val drawable = res.getDrawable(id, null) ?: return null
            val bitmap = Bitmap.createBitmap(128, 128, Bitmap.Config.ARGB_8888)
            drawable.setBounds(0, 0, 128, 128)
            drawable.draw(Canvas(bitmap))
            val out = ByteArrayOutputStream()
            bitmap.compress(Bitmap.CompressFormat.PNG, 100, out)
            bitmap.recycle()
            out.toByteArray()
        } catch (e: Exception) {
            null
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

    private fun nowPlaying(): Map<String, Any?> {
        val allowed = Settings.Secure.getString(contentResolver, "enabled_notification_listeners")
            ?.contains(packageName) == true
        if (!allowed) return mapOf("access" to false)
        val badges = try {
            MediaListener.instance?.activeNotifications
                ?.filter { it.isClearable }?.map { it.packageName }?.distinct()
        } catch (e: SecurityException) { null } ?: emptyList<String>()
        val info = mutableMapOf<String, Any?>("access" to true, "badges" to badges)
        try {
            val manager = getSystemService(MEDIA_SESSION_SERVICE) as android.media.session.MediaSessionManager
            val sessions = manager.getActiveSessions(android.content.ComponentName(this, MediaListener::class.java))
            val playing = android.media.session.PlaybackState.STATE_PLAYING
            val session = sessions.firstOrNull { it.playbackState?.state == playing } ?: sessions.firstOrNull()
            val data = session?.metadata ?: return info
            info["title"] = data.getString(android.media.MediaMetadata.METADATA_KEY_TITLE)
            info["artist"] = data.getString(android.media.MediaMetadata.METADATA_KEY_ARTIST)
            info["duration"] = data.getLong(android.media.MediaMetadata.METADATA_KEY_DURATION)
            info["position"] = session.playbackState?.position ?: 0L
            info["playing"] = session.playbackState?.state == playing
            val art = data.getBitmap(android.media.MediaMetadata.METADATA_KEY_ALBUM_ART)
                ?: data.getBitmap(android.media.MediaMetadata.METADATA_KEY_ART)
            if (art != null) {
                val out = ByteArrayOutputStream()
                Bitmap.createScaledBitmap(art, 160, 160, true).compress(Bitmap.CompressFormat.PNG, 100, out)
                info["art"] = out.toByteArray()
            }
        } catch (e: SecurityException) {
        }
        return info
    }

    private var locating: MethodChannel.Result? = null

    override fun onRequestPermissionsResult(requestCode: Int, permissions: Array<out String>, grantResults: IntArray) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode != 42) return
        val result = locating ?: return
        locating = null
        if (grantResults.firstOrNull() != android.content.pm.PackageManager.PERMISSION_GRANTED) {
            result.success(null)
            return
        }
        thread {
            var found: Map<String, Any>? = null
            try {
                val manager = getSystemService(LOCATION_SERVICE) as android.location.LocationManager
                val place = manager.getProviders(true)
                    .mapNotNull { manager.getLastKnownLocation(it) }
                    .maxByOrNull { it.time }
                if (place != null) {
                    val city = try {
                        @Suppress("DEPRECATION")
                        android.location.Geocoder(this, java.util.Locale("ar"))
                            .getFromLocation(place.latitude, place.longitude, 1)
                            ?.firstOrNull()?.locality
                    } catch (e: java.io.IOException) { null }
                    found = mapOf("lat" to place.latitude, "lon" to place.longitude, "city" to (city ?: "موقعي"))
                }
            } catch (e: SecurityException) {
            }
            runOnUiThread { result.success(found) }
        }
    }

    override fun onPostResume() {
        super.onPostResume()
        window.navigationBarColor = android.graphics.Color.TRANSPARENT
        if (android.os.Build.VERSION.SDK_INT >= 29) {
            window.isNavigationBarContrastEnforced = false
        }
    }

    private fun list(): List<Map<String, Any>> {
        val pack = loadPack()
        val main = Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_LAUNCHER)
        return packageManager.queryIntentActivities(main, 0)
            .distinctBy { it.activityInfo.packageName }
            .filter { it.activityInfo.packageName != packageName }
            .map {
                val pkg = it.activityInfo.packageName
                val png = icons.getOrPut(pkg) {
                    (if (pack != null) packIcon(pack, pkg) else null) ?: run {
                        val bitmap = Bitmap.createBitmap(128, 128, Bitmap.Config.ARGB_8888)
                        val icon = it.loadIcon(packageManager)
                        icon.setBounds(0, 0, 128, 128)
                        icon.draw(Canvas(bitmap))
                        val out = ByteArrayOutputStream()
                        bitmap.compress(Bitmap.CompressFormat.PNG, 100, out)
                        bitmap.recycle()
                        out.toByteArray()
                    }
                }
                mapOf(
                    "name" to it.loadLabel(packageManager).toString(),
                    "package" to pkg,
                    "icon" to png,
                    "category" to if (android.os.Build.VERSION.SDK_INT >= 26) it.activityInfo.applicationInfo.category else -1
                )
            }
            .sortedBy { (it["name"] as String).lowercase() }
    }
}

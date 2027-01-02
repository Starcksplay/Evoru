package com.adilhanney.saber

import android.Manifest
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat
import androidx.core.content.ContextCompat
import androidx.work.Constraints
import androidx.work.ExistingPeriodicWorkPolicy
import androidx.work.NetworkType
import androidx.work.PeriodicWorkRequestBuilder
import androidx.work.WorkManager
import androidx.work.Worker
import androidx.work.WorkerParameters
import org.json.JSONArray
import org.json.JSONObject
import java.net.HttpURLConnection
import java.net.URL
import java.util.concurrent.TimeUnit

class EvoruUpdateWorker(
    context: Context,
    params: WorkerParameters
) : Worker(context, params) {

    override fun doWork(): Result {
        val prefs = applicationContext.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val enabled = prefs.getBoolean(KEY_NOTIFICATIONS_ENABLED, true)
        if (!enabled) return Result.success()

        val installedVersionName = getInstalledVersionName(applicationContext) ?: return Result.success()
        val installedSemVer = parseSemVer(installedVersionName) ?: return Result.success()

        // A beta build (flag OR "-beta" in its version name) always
        // follows the beta channel; a stable build only when the user
        // enabled "Recibir actualizaciones beta".
        val isBetaBuild = prefs.getBoolean(KEY_IS_BETA_BUILD, false) ||
            installedVersionName.lowercase().contains("-beta")
        val receiveBetaUpdates = prefs.getBoolean(KEY_RECEIVE_BETA_UPDATES, false)
        val useBetaChannel = isBetaBuild || receiveBetaUpdates
        val lastNotifiedTag = prefs.getString(KEY_LAST_NOTIFIED_TAG, "") ?: ""

        return try {
            val endpoint = if (useBetaChannel) ALL_RELEASES_URL else STABLE_RELEASE_URL
            val payload = fetchJson(endpoint) ?: return Result.retry()
            val candidate = selectBestRelease(payload, useBetaChannel) ?: return Result.success()

            if (candidate.version > installedSemVer && candidate.tagName != lastNotifiedTag) {
                if (showUpdateNotification(candidate)) {
                    prefs.edit().putString(KEY_LAST_NOTIFIED_TAG, candidate.tagName).apply()
                }
            }
            Result.success()
        } catch (_: Exception) {
            Result.retry()
        }
    }

    private fun fetchJson(urlString: String): String? {
        val conn = (URL(urlString).openConnection() as HttpURLConnection).apply {
            requestMethod = "GET"
            connectTimeout = 15_000
            readTimeout = 15_000
            setRequestProperty("Accept", "application/vnd.github+json")
            setRequestProperty("User-Agent", "Evoru-Updater")
        }
        return try {
            val code = conn.responseCode
            if (code != HttpURLConnection.HTTP_OK) return null
            conn.inputStream.bufferedReader().use { it.readText() }
        } finally {
            conn.disconnect()
        }
    }

    private fun showUpdateNotification(release: ReleaseCandidate): Boolean {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            val granted = ContextCompat.checkSelfPermission(
                applicationContext,
                Manifest.permission.POST_NOTIFICATIONS
            ) == PackageManager.PERMISSION_GRANTED
            if (!granted) return false
        }

        ensureChannel(applicationContext)

        val tapIntent = Intent(applicationContext, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP
            putExtra(EXTRA_OPEN_UPDATE_DIALOG, true)
        }
        val pendingFlags = PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        val pendingIntent = PendingIntent.getActivity(
            applicationContext,
            NOTIFICATION_ID,
            tapIntent,
            pendingFlags
        )

        val title = if (release.prerelease) {
            "Nueva actualización de Evoru: ${release.tagName} (BETA)"
        } else {
            "Nueva actualización de Evoru: ${release.tagName}"
        }

        val notification = NotificationCompat.Builder(applicationContext, CHANNEL_ID)
            .setSmallIcon(R.mipmap.ic_launcher)
            .setContentTitle(title)
            .setContentText("Tocá para descargar e instalar")
            .setPriority(NotificationCompat.PRIORITY_DEFAULT)
            .setAutoCancel(true)
            .setContentIntent(pendingIntent)
            .build()

        return try {
            NotificationManagerCompat.from(applicationContext)
                .notify(NOTIFICATION_ID, notification)
            true
        } catch (_: SecurityException) {
            // Permission revoked concurrently
            false
        }
    }

    private data class SemVer(
        val major: Int,
        val minor: Int,
        val patch: Int,
        val preRelease: List<String>
    ) : Comparable<SemVer> {
        override fun compareTo(other: SemVer): Int {
            if (major != other.major) return major.compareTo(other.major)
            if (minor != other.minor) return minor.compareTo(other.minor)
            if (patch != other.patch) return patch.compareTo(other.patch)

            if (preRelease.isEmpty() && other.preRelease.isEmpty()) return 0
            if (preRelease.isEmpty()) return 1
            if (other.preRelease.isEmpty()) return -1

            val len = minOf(preRelease.size, other.preRelease.size)
            for (i in 0 until len) {
                val a = preRelease[i]
                val b = other.preRelease[i]
                if (a == b) continue
                val aNum = a.toIntOrNull()
                val bNum = b.toIntOrNull()
                if (aNum != null && bNum != null) return aNum.compareTo(bNum)
                if (aNum != null && bNum == null) return -1
                if (aNum == null && bNum != null) return 1
                return a.compareTo(b)
            }
            return preRelease.size.compareTo(other.preRelease.size)
        }
    }

    private data class ReleaseCandidate(
        val tagName: String,
        val version: SemVer,
        val prerelease: Boolean
    )

    private fun parseSemVer(input: String): SemVer? {
        val regex = Regex("""^[vV]?(\d+)\.(\d+)(?:\.(\d+))?(?:-([0-9A-Za-z.-]+))?(?:\+[0-9A-Za-z.-]+)?$""")
        val m = regex.matchEntire(input.trim()) ?: return null
        val major = m.groupValues[1].toIntOrNull() ?: return null
        val minor = m.groupValues[2].toIntOrNull() ?: return null
        val patch = if (m.groupValues[3].isNotEmpty()) m.groupValues[3].toIntOrNull() ?: return null else 0
        val preRaw = m.groupValues[4]
        val pre = if (preRaw.isNotEmpty()) preRaw.split('.').filter { it.isNotEmpty() } else emptyList()
        return SemVer(major, minor, patch, pre)
    }

    private fun hasEligibleApk(assets: JSONArray?, preferBetaApk: Boolean): Boolean {
        if (assets == null) return false
        val apkNames = mutableListOf<String>()
        for (i in 0 until assets.length()) {
            val item = assets.optJSONObject(i) ?: continue
            val name = item.optString("name", "").trim()
            val url = item.optString("browser_download_url", "").trim()
            if (name.lowercase().endsWith(".apk") && url.isNotEmpty()) {
                apkNames.add(name.lowercase())
            }
        }
        if (apkNames.isEmpty()) return false
        if (preferBetaApk) return true
        return apkNames.any { !it.contains("beta") }
    }

    private fun parseReleaseObject(obj: JSONObject, useBetaChannel: Boolean): ReleaseCandidate? {
        if (obj.optBoolean("draft", false)) return null
        val tagName = obj.optString("tag_name", "").trim()
        val version = parseSemVer(tagName) ?: return null
        val prerelease = obj.optBoolean("prerelease", false) || version.preRelease.isNotEmpty()
        if (!useBetaChannel && prerelease) return null
        if (!hasEligibleApk(obj.optJSONArray("assets"), useBetaChannel)) return null
        return ReleaseCandidate(tagName, version, prerelease)
    }

    private fun selectBestRelease(payload: String, useBetaChannel: Boolean): ReleaseCandidate? {
        val trimmed = payload.trim()
        val candidates = mutableListOf<ReleaseCandidate>()
        if (trimmed.startsWith("{")) {
            parseReleaseObject(JSONObject(trimmed), useBetaChannel)?.let { candidates.add(it) }
        } else if (trimmed.startsWith("[")) {
            val arr = JSONArray(trimmed)
            for (i in 0 until arr.length()) {
                val obj = arr.optJSONObject(i) ?: continue
                parseReleaseObject(obj, useBetaChannel)?.let { candidates.add(it) }
            }
        }
        return candidates.maxByOrNull { it.version }
    }

    private fun getInstalledVersionName(context: Context): String? {
        return try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                context.packageManager.getPackageInfo(
                    context.packageName,
                    PackageManager.PackageInfoFlags.of(0)
                ).versionName
            } else {
                @Suppress("DEPRECATION")
                context.packageManager.getPackageInfo(context.packageName, 0).versionName
            }
        } catch (_: Exception) {
            null
        }
    }

    companion object {
        const val PREFS_NAME = "evoru_updater_prefs"
        const val KEY_IS_BETA_BUILD = "isBetaBuild"
        const val KEY_RECEIVE_BETA_UPDATES = "receiveBetaUpdates"
        const val KEY_NOTIFICATIONS_ENABLED = "notificationsEnabled"
        const val KEY_LAST_NOTIFIED_TAG = "lastNotifiedTag"
        const val KEY_ASKED_NOTIF_PERMISSION = "askedNotifPermission"
        const val CHANNEL_ID = "evoru_updates"
        const val WORK_NAME = "evoru_update_check_periodic"
        const val NOTIFICATION_ID = 41002
        const val EXTRA_OPEN_UPDATE_DIALOG = "open_update_dialog"

        private const val STABLE_RELEASE_URL =
            "https://api.github.com/repos/Starcksplay/Evoru/releases/latest"
        private const val ALL_RELEASES_URL =
            "https://api.github.com/repos/Starcksplay/Evoru/releases?per_page=30"

        fun ensureChannel(context: Context) {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                val manager = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
                val channel = NotificationChannel(
                    CHANNEL_ID,
                    "Actualizaciones de Evoru",
                    NotificationManager.IMPORTANCE_DEFAULT
                ).apply {
                    description = "Notificaciones cuando hay una nueva versión de Evoru disponible"
                }
                manager.createNotificationChannel(channel)
            }
        }

        fun scheduleOrCancel(context: Context, enabled: Boolean) {
            val workManager = WorkManager.getInstance(context)
            if (!enabled) {
                workManager.cancelUniqueWork(WORK_NAME)
                return
            }
            val constraints = Constraints.Builder()
                .setRequiredNetworkType(NetworkType.CONNECTED)
                .build()
            val request = PeriodicWorkRequestBuilder<EvoruUpdateWorker>(6, TimeUnit.HOURS)
                .setConstraints(constraints)
                .build()
            workManager.enqueueUniquePeriodicWork(
                WORK_NAME,
                ExistingPeriodicWorkPolicy.UPDATE,
                request
            )
        }
    }
}

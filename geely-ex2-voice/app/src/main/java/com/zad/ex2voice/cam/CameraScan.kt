package com.zad.ex2voice.cam

import android.app.ActivityManager
import android.content.Context
import android.content.Intent
import android.content.pm.ApplicationInfo
import android.content.pm.PackageManager
import android.hardware.camera2.CameraManager
import android.os.Environment
import java.io.File

/**
 * Read-only survey of how this head unit exposes its cameras (Camera2 reports 0 devices here).
 * Finds the AVM app and lists its components, system services, device nodes and any recorded videos.
 */
object CameraScan {
    private val WORDS = listOf("avm", "360", "camera", "cam", "dvr", "evs", "surround", "pano", "record", "video", "rvc", "apa")

    fun run(ctx: Context): String {
        val sb = StringBuilder()
        fun line(s: String) { sb.append(s).append('\n') }
        val pm = ctx.packageManager

        line("== Camera2 ==")
        try {
            val cm = ctx.getSystemService(Context.CAMERA_SERVICE) as CameraManager
            line("ids: ${cm.cameraIdList.joinToString().ifEmpty { "(none)" }}")
        } catch (t: Throwable) { line("error: $t") }

        line("\n== Launcher apps (label/package match) ==")
        val launch = pm.queryIntentActivities(Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_LAUNCHER), 0)
        val hits = linkedSetOf<String>()
        for (ri in launch) {
            val label = ri.loadLabel(pm).toString()
            val pkg = ri.activityInfo.packageName
            if (WORDS.any { label.lowercase().contains(it) || pkg.lowercase().contains(it) }) {
                line("'$label'  $pkg/${ri.activityInfo.name}")
                hits += pkg
            }
        }
        // packages without a launcher icon but with matching names
        try {
            for (p in pm.getInstalledPackages(0)) {
                val n = p.packageName.lowercase()
                if (listOf("avm", "dvr", "evs", "surround", "pano", "camera").any { it in n }) hits += p.packageName
            }
        } catch (_: Throwable) {}
        line("total installed packages: " + try { pm.getInstalledPackages(0).size } catch (_: Throwable) { -1 })

        for (pkg in hits) {
            line("\n== Package $pkg ==")
            try {
                val flags = PackageManager.GET_SERVICES or PackageManager.GET_PROVIDERS or PackageManager.GET_RECEIVERS or
                    PackageManager.GET_ACTIVITIES or PackageManager.GET_PERMISSIONS or PackageManager.GET_SHARED_LIBRARY_FILES
                val p = pm.getPackageInfo(pkg, flags)
                val ai = p.applicationInfo
                line("version ${p.versionName}  uid ${ai.uid}  sharedUser ${p.sharedUserId}  system ${(ai.flags and ApplicationInfo.FLAG_SYSTEM) != 0}")
                line("apk ${ai.sourceDir}")
                ai.sharedLibraryFiles?.forEach { line("lib $it") }
                p.activities?.forEach { line("activity ${it.name} exported=${it.exported}") }
                p.services?.forEach { line("service ${it.name} exported=${it.exported} perm=${it.permission}") }
                p.providers?.forEach { line("provider ${it.name} auth=${it.authority} exported=${it.exported}") }
                p.receivers?.forEach { line("receiver ${it.name}") }
                p.requestedPermissions?.forEach { line("uses ${it}") }
            } catch (t: Throwable) { line("error: $t") }
        }

        line("\n== System services (matching) ==")
        try {
            val sm = Class.forName("android.os.ServiceManager")
            @Suppress("UNCHECKED_CAST")
            val all = (sm.getMethod("listServices").invoke(null) as Array<String>)
            line("total ${all.size}")
            all.filter { s -> (WORDS + listOf("vehicle", "ecarx", "geely", "flyme", "display", "surface", "car")).any { s.lowercase().contains(it) } }
                .forEach { line(it) }
        } catch (t: Throwable) { line("error: $t") }

        line("\n== Running processes (matching) ==")
        try {
            val am = ctx.getSystemService(Context.ACTIVITY_SERVICE) as ActivityManager
            am.runningAppProcesses?.filter { pr -> WORDS.any { pr.processName.lowercase().contains(it) } }
                ?.forEach { line("${it.processName} pid ${it.pid} uid ${it.uid}") }
        } catch (t: Throwable) { line("error: $t") }

        line("\n== /dev nodes ==")
        try {
            File("/dev").listFiles()?.map { it.name }?.filter { n ->
                listOf("video", "cam", "avm", "evs", "v4l", "csi", "mipi", "vpu", "media", "ion", "dma", "hab", "vdev", "hyp").any { n.lowercase().contains(it) }
            }?.sorted()?.forEach { line(it) }
        } catch (t: Throwable) { line("error: $t") }

        line("\n== Video files / folders ==")
        val roots = mutableListOf<File>(Environment.getExternalStorageDirectory())
        File("/storage").listFiles()?.forEach { if (it.name != "self" && it.name != "emulated") roots += it }
        roots += File("/data/media/0"); roots += File("/mnt/media_rw")
        var found = 0
        fun walk(f: File, depth: Int) {
            if (found > 40 || depth > 4) return
            val kids = try { f.listFiles() } catch (_: Throwable) { null } ?: return
            for (k in kids) {
                val n = k.name.lowercase()
                if (k.isDirectory) {
                    if (listOf("dvr", "avm", "record", "video", "camera", "dcim", "sentry", "event").any { it in n }) {
                        line("dir ${k.absolutePath} (${k.listFiles()?.size ?: "?"} items)"); found++
                    }
                    walk(k, depth + 1)
                } else if (n.endsWith(".mp4") || n.endsWith(".ts") || n.endsWith(".h264") || n.endsWith(".avi") || n.endsWith(".mov")) {
                    line("file ${k.absolutePath} ${k.length() / 1024} KB"); found++
                }
            }
        }
        for (r in roots) { line("root ${r.absolutePath} readable=${r.canRead()}"); walk(r, 0) }

        val out = sb.toString()
        try { File(Environment.getExternalStorageDirectory(), "ex2_camscan.txt").writeText(out) } catch (_: Throwable) {}
        return out
    }
}

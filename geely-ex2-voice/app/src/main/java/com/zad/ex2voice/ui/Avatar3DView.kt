package com.zad.ex2voice.ui

import android.content.Context
import android.util.Log
import android.view.Choreographer
import android.view.TextureView
import android.widget.FrameLayout
import com.google.android.filament.Engine
import com.google.android.filament.EntityManager
import com.google.android.filament.IndirectLight
import com.google.android.filament.LightManager
import com.google.android.filament.android.UiHelper
import com.google.android.filament.utils.ModelViewer
import com.google.android.filament.utils.Utils
import java.io.File
import java.nio.ByteBuffer
import java.nio.ByteOrder

/** Where the avatar model comes from — change here only. */
object AvatarConfig {
    /** Bundled placeholder (assets/avatar/avatar.glb). */
    const val GLB_ASSET = "avatar/avatar.glb"
    /** If this file exists it wins — replace the avatar with `adb push x.glb /sdcard/EX2Voice/avatar.glb`. */
    const val GLB_OVERRIDE = "/sdcard/EX2Voice/avatar.glb"
    const val ANIM_IDLE = "Idle"
    const val ANIM_WAVE = "Wave"
    val MOUTH_TARGETS = listOf("mouthOpen", "jawOpen", "viseme_aa", "Surprised")
    /** Bigger = closer camera. */
    const val FOCAL_LENGTH = 42f
}

/**
 * 3D avatar rendered with Filament over the weather scene (transparent TextureView).
 * Falls back to the drawn [AvatarView] if the model or the renderer fails.
 */
class Avatar3DView(context: Context) : FrameLayout(context) {

    var talking = false
        set(v) { field = v; fallback?.talking = v }
    var waving = false
        set(v) {
            if (v && !field) waveStart = System.nanoTime()
            field = v; fallback?.waving = v
        }

    var status: String = "3D: starting"
        private set

    private var viewer: ModelViewer? = null
    private var fallback: AvatarView? = null
    private var choreographer: Choreographer? = null
    private val startNs = System.nanoTime()
    private var waveStart = 0L
    private var idleIndex = -1
    private var waveIndex = -1
    private var mouth: List<Triple<Int, Int, Int>> = emptyList()   // (renderable instance, target index, target count)

    private val prefs = context.getSharedPreferences("ex2", Context.MODE_PRIVATE)
    private var framesOk = 0

    private val frame = object : Choreographer.FrameCallback {
        override fun doFrame(frameTimeNanos: Long) {
            choreographer?.postFrameCallback(this)
            val mv = viewer ?: return
            try {
                animate(mv, frameTimeNanos)
                mv.render(frameTimeNanos)
                if (++framesOk == 60) prefs.edit().putBoolean(PENDING, false).apply()
            } catch (t: Throwable) {
                Log.w(TAG, "render: $t")
            }
        }
    }

    init {
        try {
            // Crash guard: if a previous launch died before 60 good frames, stay on the fallback.
            if (prefs.getBoolean(PENDING, false)) throw IllegalStateException("disabled after a crash")
            prefs.edit().putBoolean(PENDING, true).commit()
            start3d()
        } catch (t: Throwable) {
            Log.w(TAG, "3D avatar failed, using fallback: $t")
            status = "3D: ${t.message ?: t.javaClass.simpleName} — fallback"
            if (t !is IllegalStateException || t.message != "disabled after a crash") {
                prefs.edit().putBoolean(PENDING, false).apply()   // a caught error is not a crash
            }
            useFallback()
        }
    }

    private fun useFallback() {
        removeAllViews()
        viewer = null
        fallback = AvatarView(context).also { addView(it, LayoutParams(LayoutParams.MATCH_PARENT, LayoutParams.MATCH_PARENT)) }
    }

    private fun readModel(): ByteBuffer? {
        val bytes = try {
            val f = File(AvatarConfig.GLB_OVERRIDE)
            if (f.canRead() && f.length() > 0) f.readBytes().also { status = "3D: ${f.path}" }
            else context.assets.open(AvatarConfig.GLB_ASSET).use { it.readBytes() }.also { status = "3D: bundled" }
        } catch (t: Throwable) {
            Log.w(TAG, "model: $t"); null
        } ?: return null
        return ByteBuffer.allocateDirect(bytes.size).order(ByteOrder.nativeOrder()).put(bytes).also { it.rewind() }
    }

    private fun start3d() {
        Utils.init()
        val tv = TextureView(context).apply { isOpaque = false }
        addView(tv, LayoutParams(LayoutParams.MATCH_PARENT, LayoutParams.MATCH_PARENT))
        val uiHelper = UiHelper(UiHelper.ContextErrorPolicy.DONT_CHECK).apply { isOpaque = false }
        val mv = ModelViewer(tv, Engine.create(), uiHelper, null)
        mv.cameraFocalLength = AvatarConfig.FOCAL_LENGTH
        mv.view.blendMode = com.google.android.filament.View.BlendMode.TRANSLUCENT
        mv.scene.skybox = null
        val opts = mv.renderer.clearOptions
        opts.clear = true
        opts.clearColor = floatArrayOf(0f, 0f, 0f, 0f)
        mv.renderer.clearOptions = opts

        val buffer = readModel() ?: throw IllegalStateException("no model")
        mv.loadModelGlb(buffer)
        mv.transformToUnitCube()
        addLights(mv)
        viewer = mv

        val anim = mv.animator
        if (anim != null) {
            for (i in 0 until anim.animationCount) {
                when (anim.getAnimationName(i)) {
                    AvatarConfig.ANIM_IDLE -> idleIndex = i
                    AvatarConfig.ANIM_WAVE -> waveIndex = i
                }
            }
            if (idleIndex < 0 && anim.animationCount > 0) idleIndex = 0
        }
        findMouth(mv)
        status += " · anims=${anim?.animationCount ?: 0} · mouth=${mouth.size}"
        choreographer = Choreographer.getInstance().also { it.postFrameCallback(frame) }
    }

    /** Soft ambient + a front key light so the model isn't a dark silhouette. */
    private fun addLights(mv: ModelViewer) {
        try {
            val engine = mv.engine
            mv.scene.indirectLight = IndirectLight.Builder()
                .irradiance(1, floatArrayOf(1f, 1f, 1f))
                .intensity(30_000f)
                .build(engine)
            val key = EntityManager.get().create()
            LightManager.Builder(LightManager.Type.DIRECTIONAL)
                .color(1f, 0.97f, 0.92f)
                .intensity(120_000f)
                .direction(0.3f, -0.5f, -1f)
                .castShadows(false)
                .build(engine, key)
            mv.scene.addEntity(key)
        } catch (t: Throwable) {
            Log.w(TAG, "lights: $t")
        }
    }

    private fun findMouth(mv: ModelViewer) {
        val asset = mv.asset ?: return
        val rm = mv.engine.renderableManager
        val found = mutableListOf<Triple<Int, Int, Int>>()
        for (e in asset.renderableEntities) {
            val names = try { asset.getMorphTargetNames(e) } catch (t: Throwable) { null } ?: continue
            if (names.isEmpty()) continue
            val idx = AvatarConfig.MOUTH_TARGETS.asSequence().map { n -> names.indexOf(n) }.firstOrNull { it >= 0 } ?: continue
            val inst = rm.getInstance(e)
            if (inst != 0) found += Triple(inst, idx, names.size)
        }
        mouth = found
    }

    private fun animate(mv: ModelViewer, frameNs: Long) {
        val anim = mv.animator ?: return
        val t = (frameNs - startNs) / 1e9f
        if (waving && waveIndex >= 0) {
            val wt = (frameNs - waveStart) / 1e9f
            anim.applyAnimation(waveIndex, wt % anim.getAnimationDuration(waveIndex))
        } else if (idleIndex >= 0) {
            anim.applyAnimation(idleIndex, t % anim.getAnimationDuration(idleIndex))
        }
        anim.updateBoneMatrices()

        if (mouth.isNotEmpty()) {
            val rm = mv.engine.renderableManager
            val w = if (talking) 0.5f + 0.5f * kotlin.math.sin(t * 22f) else 0f
            for ((inst, idx, count) in mouth) {
                val weights = FloatArray(count)
                weights[idx] = w
                try { rm.setMorphWeights(inst, weights, 0) } catch (_: Throwable) {}
            }
        }
    }

    override fun onDetachedFromWindow() {
        choreographer?.removeFrameCallback(frame)
        super.onDetachedFromWindow()
    }

    override fun onAttachedToWindow() {
        super.onAttachedToWindow()
        if (viewer != null) choreographer?.let { it.removeFrameCallback(frame); it.postFrameCallback(frame) }
    }

    companion object {
        const val TAG = "EX2Avatar"
        private const val PENDING = "avatar3d_pending"

        /** Allow the 3D avatar again after it was disabled by the crash guard. */
        fun reset(context: Context) {
            context.getSharedPreferences("ex2", Context.MODE_PRIVATE).edit().putBoolean(PENDING, false).apply()
        }
    }
}

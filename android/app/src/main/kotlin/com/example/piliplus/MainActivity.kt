package com.example.piliplus

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.res.Configuration
import android.os.Binder
import android.os.Build
import android.os.Bundle
import android.os.Process
import android.view.WindowManager.LayoutParams
import com.ryanheise.audioservice.AudioServiceActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : AudioServiceActivity() {
    private val restartToken = Binder()
    private var focusChannel: MethodChannel? = null
    private val clockChanges = object : BroadcastReceiver() {
        override fun onReceive(context: Context, intent: Intent) {
            focusChannel?.invokeMethod("clockChanged", null)
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        focusChannel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "piliplus/focus_restart",
        )
        focusChannel?.setMethodCallHandler { call, result ->
            when (call.method) {
                "consumeFocusRestart" -> {
                    result.success(intent.getBooleanExtra(FocusRestartActivity.EXTRA_RESTARTED, false))
                    intent.removeExtra(FocusRestartActivity.EXTRA_RESTARTED)
                }
                "restart" -> {
                    try {
                        val restart = Intent(this, FocusRestartActivity::class.java)
                        restart.putExtra(FocusRestartActivity.EXTRA_PID, Process.myPid())
                        restart.putExtras(Bundle().apply {
                            putBinder(FocusRestartActivity.EXTRA_TOKEN, restartToken)
                        })
                        startActivity(restart)
                        result.success(null)
                    } catch (error: RuntimeException) {
                        result.error("restart_failed", error.message, null)
                    }
                }
                else -> result.notImplemented()
            }
        }
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        focusChannel?.setMethodCallHandler(null)
        focusChannel = null
        super.cleanUpFlutterEngine(flutterEngine)
    }

    @Suppress("DEPRECATION")
    override fun onStart() {
        super.onStart()
        val filter = IntentFilter().apply {
            addAction(Intent.ACTION_TIME_CHANGED)
            addAction(Intent.ACTION_TIMEZONE_CHANGED)
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            registerReceiver(clockChanges, filter, Context.RECEIVER_NOT_EXPORTED)
        } else {
            registerReceiver(clockChanges, filter)
        }
    }

    override fun onStop() {
        unregisterReceiver(clockChanges)
        super.onStop()
    }

    override fun onConfigurationChanged(newConfig: Configuration) {
        super.onConfigurationChanged(newConfig)
        if (AndroidHelper.isFoldable) {
            AndroidHelper.ToDart.onConfigurationChanged?.run()
        }
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            window.attributes.layoutInDisplayCutoutMode =
                LayoutParams.LAYOUT_IN_DISPLAY_CUTOUT_MODE_SHORT_EDGES
        }
    }

    override fun onUserLeaveHint() {
        super.onUserLeaveHint()
        AndroidHelper.ToDart.onUserLeaveHint?.run()
    }

    override fun onPictureInPictureModeChanged(isInPictureInPictureMode: Boolean, newConfig: Configuration?) {
        super.onPictureInPictureModeChanged(isInPictureInPictureMode, newConfig)
        AndroidHelper.isPipMode = isInPictureInPictureMode
    }
}

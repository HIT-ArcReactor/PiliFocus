package com.example.piliplus

import android.app.Activity
import android.content.ComponentName
import android.content.Intent
import android.os.Process
import android.os.RemoteException

class FocusRestartActivity : Activity() {
    private var resumed = false
    private var waitingForExit = false
    private var previousProcessExited = false

    override fun onResume() {
        super.onResume()
        resumed = true
        if (previousProcessExited) {
            relaunch()
            return
        }
        if (waitingForExit) return

        val pid = intent.getIntExtra(EXTRA_PID, -1)
        val token = intent.extras?.getBinder(EXTRA_TOKEN)
        if (pid <= 0 || pid == Process.myPid() || token == null) {
            finish()
            return
        }

        waitingForExit = true
        try {
            // Wait for the old Flutter engine and its process to exit before launching the next one.
            token.linkToDeath({ runOnUiThread { relaunch() } }, 0)
            Process.killProcess(pid)
        } catch (_: RemoteException) {
            relaunch()
        }
    }

    override fun onPause() {
        resumed = false
        super.onPause()
    }

    private fun relaunch() {
        previousProcessExited = true
        if (!resumed || isFinishing || isDestroyed) return

        val launch = Intent.makeRestartActivityTask(ComponentName(this, MainActivity::class.java))
        launch.putExtra(EXTRA_RESTARTED, true)
        startActivity(launch)
        finish()
    }

    companion object {
        const val EXTRA_PID = "focus_restart_pid"
        const val EXTRA_TOKEN = "focus_restart_token"
        const val EXTRA_RESTARTED = "focus_restarted"
    }
}

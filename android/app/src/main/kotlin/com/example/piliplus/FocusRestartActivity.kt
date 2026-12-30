package com.example.piliplus

import android.app.Activity
import android.content.ComponentName
import android.content.Intent
import android.os.Bundle
import android.os.Process

// A separate, private process lets the new task start with a fresh Flutter
// engine even when AudioServiceActivity would otherwise reuse the old one.
class FocusRestartActivity : Activity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        val oldPid = intent.getIntExtra("oldPid", -1)
        if (savedInstanceState == null && oldPid > 0 && oldPid != Process.myPid()) {
            Process.killProcess(oldPid)
        }
        startActivity(Intent.makeRestartActivityTask(ComponentName(this, MainActivity::class.java)))
        finish()
    }
}

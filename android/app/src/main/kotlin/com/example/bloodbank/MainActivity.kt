package com.example.bloodbank

import android.app.NotificationChannel
import android.app.NotificationManager
import android.os.Build
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity

class MainActivity : FlutterActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        createAlertsChannel()
    }

    // Android 8+ shows notifications only in a "channel", and the user can
    // mute each channel in Settings. Push messages from the send-push Edge
    // Function name this channel ("reddify_alerts"), and the manifest makes
    // it the default. Creating a channel that already exists does nothing.
    private fun createAlertsChannel() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val channel = NotificationChannel(
            "reddify_alerts",
            "Blood request alerts",
            NotificationManager.IMPORTANCE_HIGH,
        )
        channel.description =
            "New blood requests, emergency alerts and \"Did you donate?\""
        getSystemService(NotificationManager::class.java)
            .createNotificationChannel(channel)
    }
}

package com.example.safeplus_69

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import android.telephony.SmsManager
import android.content.pm.PackageManager
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import android.Manifest

class MainActivity: FlutterActivity() {

    private val CHANNEL = "com.safeplus/sms"
    private val SMS_PERMISSION_CODE = 101

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "sendSMS" -> {
                        val recipients = call.argument<List<String>>("recipients") ?: emptyList()
                        val message = call.argument<String>("message") ?: ""
                        sendSMS(recipients, message)
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun checkSmsPermission(): Boolean {
        return if (ContextCompat.checkSelfPermission(this, Manifest.permission.SEND_SMS)
            != PackageManager.PERMISSION_GRANTED) {
            ActivityCompat.requestPermissions(this, arrayOf(Manifest.permission.SEND_SMS), SMS_PERMISSION_CODE)
            false
        } else true
    }

    private fun sendSMS(recipients: List<String>, message: String) {
        if (!checkSmsPermission()) return

        val smsManager = SmsManager.getDefault()
        for (number in recipients) {
            smsManager.sendTextMessage(number, null, message, null, null)
        }
        println("✅ SMS sent to ${recipients.size} contacts")
    }

    override fun onRequestPermissionsResult(requestCode: Int, permissions: Array<out String>, grantResults: IntArray) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == SMS_PERMISSION_CODE) {
            if (grantResults.isNotEmpty() && grantResults[0] == PackageManager.PERMISSION_GRANTED) {
                println("✅ SEND_SMS permission granted")
            } else {
                println("❌ SEND_SMS permission denied")
            }
        }
    }
}

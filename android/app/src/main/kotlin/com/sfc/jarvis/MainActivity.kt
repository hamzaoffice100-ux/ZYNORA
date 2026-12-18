package com.sfc.jarvis

import android.content.Context
import android.content.Intent
import android.provider.Settings
import android.hardware.camera2.CameraCharacteristics
import android.hardware.camera2.CameraManager
import android.os.Build
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterFragmentActivity() {
    private val channelName = "sfc_jarvis/device"
    private var torchOn = false

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName).setMethodCallHandler { call, result ->
            when (call.method) {
                "toggleFlashlight" -> {
                    try {
                        val enabled = toggleTorch()
                        result.success(enabled)
                    } catch (e: Exception) {
                        result.error("TORCH_ERROR", e.message, null)
                    }
                }
                "vibrate" -> {
                    vibrate(call.argument<Int>("ms") ?: 40)
                    result.success(true)
                }
                "openWifiSettings" -> {
                    val action = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                        Settings.Panel.ACTION_INTERNET_CONNECTIVITY
                    } else {
                        Settings.ACTION_WIFI_SETTINGS
                    }
                    openSettings(action, result)
                }
                "openBluetoothSettings" -> openSettings(Settings.ACTION_BLUETOOTH_SETTINGS, result)
                "openSoundSettings" -> openSettings(Settings.ACTION_SOUND_SETTINGS, result)
                "openDisplaySettings" -> openSettings(Settings.ACTION_DISPLAY_SETTINGS, result)
                "openAppSettings" -> openSettings(Settings.ACTION_APPLICATION_SETTINGS, result)
                "getDeviceInfo" -> result.success(getDeviceInfo())
                "getBatteryStatus" -> result.success(getBatteryStatus())
                else -> result.notImplemented()
            }
        }
    }

    private fun openSettings(action: String, result: MethodChannel.Result) {
        try {
            val intent = Intent(action)
            startActivity(intent)
            result.success(true)
        } catch (e: Exception) {
            result.error("SETTINGS_ERROR", e.message, null)
        }
    }

    private fun getDeviceInfo(): Map<String, Any> {
        return mapOf(
            "manufacturer" to Build.MANUFACTURER,
            "model" to Build.MODEL,
            "androidVersion" to Build.VERSION.RELEASE,
            "sdkInt" to Build.VERSION.SDK_INT
        )
    }

    @Suppress("DEPRECATION")
    private fun getBatteryStatus(): Map<String, Any> {
        val battery = registerReceiver(
            null,
            android.content.IntentFilter(Intent.ACTION_BATTERY_CHANGED)
        )

        val level = battery?.getIntExtra("level", -1) ?: -1
        val scale = battery?.getIntExtra("scale", -1) ?: -1
        val status = battery?.getIntExtra("status", -1) ?: -1

        val percentage = if (level >= 0 && scale > 0) {
            (level * 100) / scale
        } else {
            -1
        }

        val chargingStatus = when (status) {
            2 -> "Charging"
            3 -> "Discharging"
            4 -> "Not charging"
            5 -> "Full"
            else -> "Unknown"
        }

        return mapOf(
            "percentage" to percentage,
            "chargingStatus" to chargingStatus
        )
    }

    private fun toggleTorch(): Boolean {
        val cameraManager = getSystemService(Context.CAMERA_SERVICE) as CameraManager
        val cameraId = cameraManager.cameraIdList.firstOrNull { id ->
            cameraManager.getCameraCharacteristics(id)
                .get(CameraCharacteristics.FLASH_INFO_AVAILABLE) == true
        } ?: throw IllegalStateException("No flash unit available on this device")

        torchOn = !torchOn
        cameraManager.setTorchMode(cameraId, torchOn)
        return torchOn
    }

    @Suppress("DEPRECATION")
    private fun vibrate(ms: Int) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            val vibratorManager = getSystemService(Context.VIBRATOR_MANAGER_SERVICE) as VibratorManager
            vibratorManager.defaultVibrator.vibrate(
                VibrationEffect.createOneShot(ms.toLong(), VibrationEffect.DEFAULT_AMPLITUDE)
            )
        } else {
            val vibrator = getSystemService(Context.VIBRATOR_SERVICE) as Vibrator
            vibrator.vibrate(VibrationEffect.createOneShot(ms.toLong(), VibrationEffect.DEFAULT_AMPLITUDE))
        }
    }
}


package com.example.todoapp

import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {

    companion object {
        private const val CHANNEL = "com.example.todoapp/dynamic_island"
        const val ACTION_ISLAND_CONTROL =
            "com.example.todoapp.DYNAMIC_ISLAND_CONTROL"
        const val EXTRA_ISLAND_ACTION = "island_action"
        const val EXTRA_TASK_ID = "island_task_id"
    }

    private var islandChannel: MethodChannel? = null
    private var pendingIslandAction: HashMap<String, String>? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        queueIslandAction(intent)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        queueIslandAction(intent)
    }

    
private fun queueIslandAction(intent: Intent?) {
    if (intent?.action != ACTION_ISLAND_CONTROL) return

    val action = intent.getStringExtra(EXTRA_ISLAND_ACTION) ?: return
    val taskId = intent.getStringExtra(EXTRA_TASK_ID) ?: ""

    val data = hashMapOf(
        "action" to action,
        "taskId" to taskId
    )

    // Save the action until Flutter can receive it.
    pendingIslandAction = data

    val channel = islandChannel ?: return

    // Transfer ownership to Flutter before sending,
    // preventing duplicate consumption.
    pendingIslandAction = null

    channel.invokeMethod(
        "onIslandAction",
        data,
        object : MethodChannel.Result {

            override fun success(result: Any?) {
                // Flutter received the action.
            }

            override fun error(
                errorCode: String,
                errorMessage: String?,
                errorDetails: Any?
            ) {
                if (pendingIslandAction == null) {
                    pendingIslandAction = data
                }
            }

            override fun notImplemented() {
                if (pendingIslandAction == null) {
                    pendingIslandAction = data
                }
            }
        }
    )
}

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        val channel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            CHANNEL
        )

        islandChannel = channel

        channel.setMethodCallHandler { call, result ->
            when (call.method) {

                "consumePendingIslandAction" -> {
                    val action = pendingIslandAction
                    pendingIslandAction = null
                    result.success(action)
                }

                "hasOverlayPermission" -> {
                    result.success(hasOverlayPermission())
                }

                "openOverlaySettings" -> {
                    try {
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                            val intent = Intent(
                                Settings.ACTION_MANAGE_OVERLAY_PERMISSION,
                                Uri.parse("package:$packageName")
                            )
                            startActivity(intent)
                        }
                        result.success(true)
                    } catch (e: Exception) {
                        result.error(
                            "OVERLAY_SETTINGS_ERROR",
                            e.message,
                            null
                        )
                    }
                }

                "showDemoOverlay" -> {
                    if (!hasOverlayPermission()) {
                        result.error(
                            "NO_OVERLAY_PERMISSION",
                            "Please grant overlay permission first.",
                            null
                        )
                    } else {
                        val task = call.argument<String>("task")
                            ?: "No active task"

                        val taskId = call.argument<String>("taskId") ?: ""

                        val timer = call.argument<String>("timer")
                            ?: "00:00:00"

                        val isRunning =
                            call.argument<Boolean>("isRunning")
                                ?: (task != "No active task")

                        DynamicIslandService.show(
                            this,
                            taskId,
                            task,
                            timer,
                            isRunning,
                            readColors(call)
                        )

                        result.success(true)
                    }
                }

                "updateOverlay",
                "updateOverlayState" -> {
                    if (!hasOverlayPermission()) {
                        result.error(
                            "NO_OVERLAY_PERMISSION",
                            "Overlay permission is not enabled.",
                            null
                        )
                    } else {
                        val task = call.argument<String>("task")
                            ?: "No active task"

                        val taskId = call.argument<String>("taskId") ?: ""

                        val timer = call.argument<String>("timer")
                            ?: "00:00:00"

                        val isRunning =
                            call.argument<Boolean>("isRunning") ?: false

                        DynamicIslandService.updateTimer(
                            this,
                            taskId,
                            task,
                            timer,
                            isRunning
                        )

                        result.success(true)
                    }
                }

                "updateOverlayTheme" -> {
                    if (!hasOverlayPermission()) {
                        result.error(
                            "NO_OVERLAY_PERMISSION",
                            "Overlay permission is not enabled.",
                            null
                        )
                    } else {
                        DynamicIslandService.updateTheme(
                            this,
                            readColors(call)
                        )
                        result.success(true)
                    }
                }

                "hideOverlay" -> {
                    DynamicIslandService.hide(this)
                    result.success(true)
                }

                else -> result.notImplemented()
            }
        }
    }

    private fun readColors(call: MethodCall): HashMap<String, Int> {

        fun getColor(key: String, defaultValue: Int): Int {
            return call.argument<Number>(key)?.toInt() ?: defaultValue
        }

        val accent = getColor("accentColor", 0xFFC96828.toInt())

        return hashMapOf(
            "background" to getColor(
                "backgroundColor",
                0xFF21140F.toInt()
            ),
            "text" to getColor(
                "textColor",
                0xFFF5E6D3.toInt()
            ),
            "icon" to accent,
            "border" to getColor(
                "borderColor",
                0xFF713018.toInt()
            ),
            "glow" to getColor(
                "glowColor",
                0x66C96828
            )
        )
    }

    private fun hasOverlayPermission(): Boolean {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            Settings.canDrawOverlays(this)
        } else {
            true
        }
    }

    override fun onDestroy() {
        islandChannel = null
        super.onDestroy()
    }
}

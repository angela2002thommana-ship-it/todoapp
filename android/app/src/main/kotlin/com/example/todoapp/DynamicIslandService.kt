
package com.example.todoapp

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.graphics.PixelFormat
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.os.Build
import android.os.IBinder
import android.provider.Settings
import android.util.Log
import android.view.Gravity
import android.view.View
import android.view.WindowManager
import android.widget.LinearLayout
import android.widget.TextView

class DynamicIslandService : Service() {

    companion object {
        const val ACTION_SHOW = "com.example.todoapp.SHOW_ISLAND"
        const val ACTION_HIDE = "com.example.todoapp.HIDE_ISLAND"
        const val ACTION_UPDATE_THEME = "com.example.todoapp.UPDATE_ISLAND_THEME"
        const val ACTION_UPDATE_TIMER = "com.example.todoapp.UPDATE_ISLAND_TIMER"

        const val EXTRA_TASK_ID = "task_id"
        const val EXTRA_TASK = "task_name"
        const val EXTRA_TIMER = "timer_text"
        const val EXTRA_RUNNING = "timer_running"

        private const val TAG = "DynamicIsland"

        private const val CHANNEL_ID = "todo_task_timer_channel"
        private const val CHANNEL_NAME = "Task Timer"
        private const val NOTIFICATION_ID = 4101

        private const val DEFAULT_BACKGROUND = 0xFF21140F.toInt()
        private const val DEFAULT_TEXT = 0xFFF5E6D3.toInt()
        private const val DEFAULT_ICON = 0xFFC96828.toInt()
        private const val DEFAULT_BORDER = 0xFF713018.toInt()
        private const val DEFAULT_GLOW = 0x66C96828

        fun show(
            context: Context,
            taskId: String,
            task: String,
            timer: String,
            isRunning: Boolean,
            colors: Map<String, Int>
        ) {
            val intent = Intent(context, DynamicIslandService::class.java).apply {
                action = ACTION_SHOW
                putExtra(EXTRA_TASK_ID, taskId)
                putExtra(EXTRA_TASK, task)
                putExtra(EXTRA_TIMER, timer)
                putExtra(EXTRA_RUNNING, isRunning)
                putColors(colors)
            }
            startServiceCompat(context, intent)
        }

        fun updateTimer(
            context: Context,
            taskId: String,
            task: String,
            timer: String,
            isRunning: Boolean
        ) {
            val intent = Intent(context, DynamicIslandService::class.java).apply {
                action = ACTION_UPDATE_TIMER
                putExtra(EXTRA_TASK_ID, taskId)
                putExtra(EXTRA_TASK, task)
                putExtra(EXTRA_TIMER, timer)
                putExtra(EXTRA_RUNNING, isRunning)
            }
            startServiceCompat(context, intent)
        }

        fun updateTheme(context: Context, colors: Map<String, Int>) {
            val intent = Intent(context, DynamicIslandService::class.java).apply {
                action = ACTION_UPDATE_THEME
                putColors(colors)
            }
            context.startService(intent)
        }

        fun hide(context: Context) {
            val intent = Intent(context, DynamicIslandService::class.java).apply {
                action = ACTION_HIDE
            }
            context.startService(intent)
        }

        private fun startServiceCompat(context: Context, intent: Intent) {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                context.startForegroundService(intent)
            } else {
                context.startService(intent)
            }
        }

        private fun Intent.putColors(colors: Map<String, Int>) {
            putExtra("island_background", colors["background"] ?: DEFAULT_BACKGROUND)
            putExtra("island_text", colors["text"] ?: DEFAULT_TEXT)
            putExtra("island_icon", colors["icon"] ?: DEFAULT_ICON)
            putExtra("island_border", colors["border"] ?: DEFAULT_BORDER)
            putExtra("island_glow", colors["glow"] ?: DEFAULT_GLOW)
        }
    }

    private lateinit var windowManager: WindowManager
    private lateinit var notificationManager: NotificationManager

    private var islandView: View? = null
    private var expanded = false
    private var isForeground = false

    private var taskId = ""
    private var taskName = "No active task"
    private var timerText = "00:00:00"
    private var isTimerRunning = false

    private var lastNotificationState = ""

    private var islandBackground = DEFAULT_BACKGROUND
    private var islandText = DEFAULT_TEXT
    private var islandIcon = DEFAULT_ICON
    private var islandBorder = DEFAULT_BORDER
    private var islandGlow = DEFAULT_GLOW

    private var timerView: TextView? = null
    private var headerTitleView: TextView? = null
    private var expandedTaskView: TextView? = null
    private var statusView: TextView? = null
    private var dotView: TextView? = null
    private var timerControls: LinearLayout? = null

    override fun onCreate() {
        super.onCreate()

        windowManager = getSystemService(WINDOW_SERVICE) as WindowManager
        notificationManager =
            getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager

        createNotificationChannel()
    }

    override fun onStartCommand(
        intent: Intent?,
        flags: Int,
        startId: Int
    ): Int {

        when (intent?.action) {

            ACTION_SHOW -> {
                ensureForegroundStarted()
                readTaskData(intent)
                readColors(intent)
                updateForegroundNotification()

                if (isOverlayAllowed()) {
                    expanded = false
                    showIsland()
                }
            }

            ACTION_UPDATE_TIMER -> {
                ensureForegroundStarted()
                readTaskData(intent)
                updateForegroundNotification()

                if (!isOverlayAllowed()) {
                    Log.w(TAG, "Overlay permission is not enabled.")
                    return START_STICKY
                }

                if (islandView == null) {
                    showIsland(preserveExpanded = true)
                } else {
                    updateVisibleContent()
                }

                Log.d(
                    TAG,
                    "Timer updated: $taskName | $timerText | Running: $isTimerRunning"
                )
            }

            ACTION_UPDATE_THEME -> {
                readColors(intent)

                if (islandView != null) {
                    showIsland(preserveExpanded = true)
                }
            }

            ACTION_HIDE -> {
                removeIsland()
                stopForegroundCompat()
                stopSelf()
                return START_NOT_STICKY
            }
        }

        return START_STICKY
    }

    // --------------------------------------------------
    // FOREGROUND NOTIFICATION
    // --------------------------------------------------

    private fun createNotificationChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                CHANNEL_ID,
                CHANNEL_NAME,
                NotificationManager.IMPORTANCE_LOW
            ).apply {
                description = "Shows your active TodoApp task timer."
                setShowBadge(false)
                lockscreenVisibility = Notification.VISIBILITY_PRIVATE
            }

            notificationManager.createNotificationChannel(channel)
        }
    }

    private fun ensureForegroundStarted() {
        if (isForeground) return

        val notification = buildTimerNotification()

        try {
            startForeground(NOTIFICATION_ID, notification)
            isForeground = true
        } catch (error: Exception) {
            Log.e(TAG, "Unable to start foreground notification", error)
        }
    }

    private fun updateForegroundNotification() {
        if (taskId.isBlank() || taskName == "No active task") {
            stopForegroundCompat()
            return
        }

        val stateKey = "$taskId|$taskName|$isTimerRunning"

        // Avoid sending a notification update every timer second.
        if (stateKey == lastNotificationState && isForeground) {
            return
        }

        try {
            val notification = buildTimerNotification()

            if (!isForeground) {
                startForeground(NOTIFICATION_ID, notification)
                isForeground = true
            } else {
                notificationManager.notify(NOTIFICATION_ID, notification)
            }

            lastNotificationState = stateKey
        } catch (error: Exception) {
            Log.e(TAG, "Unable to update task notification", error)
        }
    }

    private fun buildTimerNotification(): Notification {
        val openIntent = Intent(this, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_CLEAR_TOP or
                Intent.FLAG_ACTIVITY_SINGLE_TOP
        }

        val openPendingIntent = PendingIntent.getActivity(
            this,
            4101,
            openIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(this, CHANNEL_ID)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(this)
        }

        val elapsedMillis = parseTimerMillis(timerText)

        builder
            .setSmallIcon(android.R.drawable.ic_media_play)
            .setContentTitle(
                if (taskId.isBlank()) "TodoApp Task Timer" else taskName
            )
            .setContentText(
                if (isTimerRunning) {
                    "Timer running"
                } else {
                    "Timer paused • $timerText"
                }
            )
            .setSubText("TodoApp")
            .setContentIntent(openPendingIntent)
            .setCategory(Notification.CATEGORY_PROGRESS)
            .setVisibility(Notification.VISIBILITY_PRIVATE)
            .setOngoing(true)
            .setOnlyAlertOnce(true)
            .setShowWhen(isTimerRunning)
            .setUsesChronometer(isTimerRunning)
            .setWhen(
                if (isTimerRunning) {
                    System.currentTimeMillis() - elapsedMillis
                } else {
                    System.currentTimeMillis()
                }
            )

        if (taskId.isNotBlank()) {
            val action = if (isTimerRunning) "pause" else "resume"
            val label = if (isTimerRunning) "Pause" else "Resume"

            builder.addAction(
                if (isTimerRunning) {
                    android.R.drawable.ic_media_pause
                } else {
                    android.R.drawable.ic_media_play
                },
                label,
                createTaskActionPendingIntent(action, 4102)
            )

            builder.addAction(
                android.R.drawable.ic_menu_delete,
                "Complete",
                createTaskActionPendingIntent("complete", 4103)
            )
        }

        return builder.build()
    }

    private fun createTaskActionPendingIntent(
        action: String,
        requestCode: Int
    ): PendingIntent {
        val intent = Intent(this, MainActivity::class.java).apply {
            this.action = MainActivity.ACTION_ISLAND_CONTROL

            putExtra(
                MainActivity.EXTRA_ISLAND_ACTION,
                action
            )

            putExtra(
                MainActivity.EXTRA_TASK_ID,
                taskId
            )

            flags = Intent.FLAG_ACTIVITY_CLEAR_TOP or
                Intent.FLAG_ACTIVITY_SINGLE_TOP
        }

        return PendingIntent.getActivity(
            this,
            requestCode + taskId.hashCode(),
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
    }

    private fun parseTimerMillis(value: String): Long {
        return try {
            val parts = value.split(":")
            if (parts.size != 3) return 0L

            val hours = parts[0].toLong()
            val minutes = parts[1].toLong()
            val seconds = parts[2].toLong()

            ((hours * 3600) + (minutes * 60) + seconds) * 1000L
        } catch (_: Exception) {
            0L
        }
    }

    private fun stopForegroundCompat() {
        if (isForeground) {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
                stopForeground(STOP_FOREGROUND_REMOVE)
            } else {
                @Suppress("DEPRECATION")
                stopForeground(true)
            }

            isForeground = false
        } else {
            notificationManager.cancel(NOTIFICATION_ID)
        }

        lastNotificationState = ""
    }

    // --------------------------------------------------
    // TASK DATA
    // --------------------------------------------------

    private fun readTaskData(intent: Intent) {
        taskId = intent.getStringExtra(EXTRA_TASK_ID) ?: ""

        taskName = intent.getStringExtra(EXTRA_TASK)
            ?.takeIf { it.isNotBlank() }
            ?: "No active task"

        timerText = intent.getStringExtra(EXTRA_TIMER) ?: "00:00:00"

        isTimerRunning = intent.getBooleanExtra(EXTRA_RUNNING, false)
    }

    private fun readColors(intent: Intent) {
        islandBackground =
            intent.getIntExtra("island_background", DEFAULT_BACKGROUND)
        islandText =
            intent.getIntExtra("island_text", DEFAULT_TEXT)
        islandIcon =
            intent.getIntExtra("island_icon", DEFAULT_ICON)
        islandBorder =
            intent.getIntExtra("island_border", DEFAULT_BORDER)
        islandGlow =
            intent.getIntExtra("island_glow", DEFAULT_GLOW)
    }

    private fun isOverlayAllowed(): Boolean {
        return Build.VERSION.SDK_INT < Build.VERSION_CODES.M ||
            Settings.canDrawOverlays(this)
    }

    // --------------------------------------------------
    // OVERLAY LAYOUT
    // --------------------------------------------------

    

private fun createLayoutParams(): WindowManager.LayoutParams {
    val width = if (expanded) {
        val availableWidth = resources.displayMetrics.widthPixels - dp(32)
        minOf(availableWidth, dp(340)).coerceAtLeast(dp(200))
    } else {
        WindowManager.LayoutParams.WRAP_CONTENT
    }

    return WindowManager.LayoutParams(
        width,
        WindowManager.LayoutParams.WRAP_CONTENT,
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY
        } else {
            @Suppress("DEPRECATION")
            WindowManager.LayoutParams.TYPE_PHONE
        },
        WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE or
            WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN,
        PixelFormat.TRANSLUCENT
    ).apply {
       gravity = Gravity.TOP or Gravity.LEFT
y = 0
x = dp(8)}
}
    

    private fun showIsland(preserveExpanded: Boolean = false) {
        if (!preserveExpanded) expanded = false

        removeIsland()

        if (!isOverlayAllowed()) return

        val view = createIslandView()

        try {
            islandView = view
            windowManager.addView(view, createLayoutParams())
            Log.d(TAG, "Island displayed. Expanded: $expanded")
        } catch (error: Exception) {
            Log.e(TAG, "Unable to show island", error)
            islandView = null
            clearViewReferences()
        }
    }

    private fun createIslandView(): View {
        val container = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER
            minimumWidth = dp(if (expanded) 250 else 170)

            setPadding(
                dp(20),
                if (expanded) dp(16) else dp(6),
                dp(20),
                if (expanded) dp(16) else dp(6)
            )

            background = roundedBackground()
            elevation = dp(12).toFloat()
            isClickable = true
            isFocusable = false

            contentDescription = if (expanded) {
                "Dynamic Island expanded. Tap to collapse."
            } else {
                "Dynamic Island collapsed. Tap to expand."
            }

            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                outlineSpotShadowColor = islandGlow
                outlineAmbientShadowColor = islandGlow
            }
        }

        val header = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER_VERTICAL
        }

        dotView = TextView(this).apply {
            text = if (isTimerRunning) "●" else "○"
            textSize = 11f
            setTextColor(islandIcon)
        }

        headerTitleView = TextView(this).apply {
            text = if (expanded) taskName else "MY TODO"
            textSize = 12f
            typeface = Typeface.DEFAULT_BOLD
            setTextColor(islandText)
            maxWidth = dp(145)
            maxLines = 1
            setPadding(dp(8), 0, dp(12), 0)
        }

        timerView = TextView(this).apply {
            text = timerText
            textSize = 15f
            typeface = Typeface.create("sans-serif-medium", Typeface.BOLD)
            setTextColor(islandIcon)
            maxLines = 1
        }

        header.addView(dotView)
        header.addView(headerTitleView)
        header.addView(timerView)
        container.addView(header)

        if (expanded) {
            val divider = View(this).apply {
                setBackgroundColor(islandBorder)
            }

            container.addView(
                divider,
                LinearLayout.LayoutParams(
                    LinearLayout.LayoutParams.MATCH_PARENT,
                    dp(1)
                ).apply {
                    topMargin = dp(12)
                    bottomMargin = dp(12)
                }
            )

            val label = TextView(this).apply {
                text = "CURRENTLY FOCUSING ON"
                textSize = 10f
                setTextColor(islandText)
            }

            expandedTaskView = TextView(this).apply {
                text = taskName
                textSize = 17f
                typeface = Typeface.DEFAULT_BOLD
                setTextColor(islandText)
                setPadding(0, dp(5), 0, dp(10))
            }

            statusView = TextView(this).apply {
                text = getTimerStatus()
                textSize = 12f
                setTextColor(islandIcon)
            }

            container.addView(label)
            container.addView(expandedTaskView)
            container.addView(statusView)

            addTimerControls(container)
        }

        container.setOnClickListener {
            toggleExpanded()
        }

        header.setOnClickListener {
            container.performClick()
        }

        return container
    }

    private fun addTimerControls(container: LinearLayout) {
        val row = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER
            setPadding(0, dp(14), 0, 0)
        }

        val hasTask = taskId.isNotBlank() && taskName != "No active task"

        if (isTimerRunning) {
            addActionButton(row, "Ⅱ Pause", "pause", hasTask)
        } else {
            addActionButton(row, "▶ Resume", "resume", hasTask)
        }

        addActionButton(row, "↻ Reset", "reset", hasTask)
        addActionButton(row, "✓ Done", "complete", hasTask)

        timerControls = row
        container.addView(row)
    }

    private fun addActionButton(
        row: LinearLayout,
        label: String,
        action: String,
        enabled: Boolean
    ) {
        val button = TextView(this).apply {
            text = label
            textSize = 11f
            typeface = Typeface.DEFAULT_BOLD
            gravity = Gravity.CENTER
            setTextColor(if (enabled) islandText else 0xFF777777.toInt())
            setPadding(dp(8), dp(10), dp(8), dp(10))

            background = GradientDrawable().apply {
                shape = GradientDrawable.RECTANGLE
                cornerRadius = dp(14).toFloat()
                setColor(if (enabled) islandBorder else 0x33222222)
            }

            isClickable = enabled
            isFocusable = false

            setOnClickListener {
                if (enabled) {
                    sendIslandAction(action)
                }
            }
        }

        val params = LinearLayout.LayoutParams(
            0,
            LinearLayout.LayoutParams.WRAP_CONTENT,
            1f
        ).apply {
            marginStart = dp(3)
            marginEnd = dp(3)
        }

        row.addView(button, params)
    }

    private fun sendIslandAction(action: String) {
        if (taskId.isBlank()) {
            Log.w(TAG, "Cannot send $action: task ID is empty.")
            return
        }

        val intent = Intent(this, MainActivity::class.java).apply {
            this.action = MainActivity.ACTION_ISLAND_CONTROL

            putExtra(
                MainActivity.EXTRA_ISLAND_ACTION,
                action
            )

            putExtra(
                MainActivity.EXTRA_TASK_ID,
                taskId
            )

            flags = Intent.FLAG_ACTIVITY_CLEAR_TOP or
                Intent.FLAG_ACTIVITY_SINGLE_TOP
        }

        val requestCode = 31 * taskId.hashCode() + action.hashCode()

        val pendingIntent = PendingIntent.getActivity(
            this,
            requestCode,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        try {
            pendingIntent.send()
            Log.d(TAG, "Island action sent: $action for task $taskId")
        } catch (error: PendingIntent.CanceledException) {
            Log.e(TAG, "Unable to send island action", error)
        }
    }

    private fun toggleExpanded() {
        if (islandView == null) return

        expanded = !expanded
        Log.d(TAG, "Pill tapped. Expanded: $expanded")
        rebuildIslandWithAnimation()
    }

    private fun rebuildIslandWithAnimation() {
        if (!isOverlayAllowed()) return

        val oldView = islandView ?: return

        try {
            windowManager.removeViewImmediate(oldView)
        } catch (error: Exception) {
            Log.w(TAG, "Could not remove old island view", error)
        }

        islandView = null
        clearViewReferences()

        val newView = createIslandView().apply {
            alpha = 0f
            scaleX = 0.94f
            scaleY = 0.94f
        }

        try {
            islandView = newView
            windowManager.addView(newView, createLayoutParams())

            newView.animate()
                .alpha(1f)
                .scaleX(1f)
                .scaleY(1f)
                .setDuration(250)
                .start()

            Log.d(TAG, "Island rebuilt. Expanded: $expanded")
        } catch (error: Exception) {
            Log.e(TAG, "Unable to expand or collapse island", error)
            islandView = null
            clearViewReferences()
        }
    }

   
private fun updateVisibleContent() {
    if (islandView == null) {
        showIsland(preserveExpanded = true)
        return
    }

    // Update the timer without recreating the overlay.
    timerView?.text = timerText

    // Update the compact and expanded titles.
    headerTitleView?.text = if (expanded) taskName else "MY TODO"
    expandedTaskView?.text = taskName

    // Update running/paused indicators.
    dotView?.text = if (isTimerRunning) "●" else "○"
    statusView?.text = getTimerStatus()

    // Refresh the action labels and enabled states.
    timerControls?.let { row ->
        row.removeAllViews()

        val hasTask = taskId.isNotBlank() &&
            taskName != "No active task"

        if (isTimerRunning) {
            addActionButton(row, "Ⅱ Pause", "pause", hasTask)
        } else {
            addActionButton(row, "▶ Resume", "resume", hasTask)
        }

        addActionButton(row, "↻ Reset", "reset", hasTask)
        addActionButton(row, "✓ Done", "complete", hasTask)
    }
}

    private fun getTimerStatus(): String {
        return when {
            taskName == "No active task" -> "No active task"
            isTimerRunning -> "●  Timer active"
            else -> "Ⅱ  Timer paused"
        }
    }

    private fun roundedBackground(): GradientDrawable {
        return GradientDrawable().apply {
            shape = GradientDrawable.RECTANGLE
            setColor(islandBackground)
            cornerRadius = dp(35).toFloat()
            setStroke(dp(1), islandBorder)
        }
    }

    private fun dp(value: Int): Int {
        return (value * resources.displayMetrics.density).toInt()
    }

    private fun clearViewReferences() {
        timerView = null
        headerTitleView = null
        expandedTaskView = null
        statusView = null
        dotView = null
        timerControls = null
    }

    private fun removeIsland() {
        islandView?.let {
            try {
                windowManager.removeViewImmediate(it)
            } catch (error: Exception) {
                Log.w(TAG, "Island view was already removed", error)
            }
        }

        islandView = null
        clearViewReferences()
    }

    override fun onDestroy() {
        removeIsland()
        super.onDestroy()
    }

    override fun onBind(intent: Intent?): IBinder? = null
}


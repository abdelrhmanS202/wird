package com.wird.app.wird_app.protection

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.graphics.Color
import android.net.ConnectivityManager
import android.net.Network
import android.net.NetworkCapabilities
import android.net.NetworkRequest
import android.net.VpnService
import android.os.Build
import android.os.ParcelFileDescriptor
import androidx.core.app.NotificationCompat
import com.wird.app.wird_app.MainActivity
import com.wird.app.wird_app.R
import java.io.FileInputStream
import java.io.FileOutputStream
import java.net.InetAddress
import java.nio.ByteBuffer
import kotlin.concurrent.thread

class WerdVpnService : VpnService() {

    companion object {
        const val CHANNEL_VPN_ID = "wird_vpn_channel"
        const val VPN_NOTIFICATION_ID = 8901

        var isVpnRunning = false
            private set

        const val ACTION_START_VPN = "com.wird.app.ACTION_START_VPN"
        const val ACTION_STOP_VPN = "com.wird.app.ACTION_STOP_VPN"

        const val EXTRA_DNS_PROVIDER = "extra_dns_provider"
        const val EXTRA_BLOCKED_KEYWORDS = "extra_blocked_keywords"
        const val EXTRA_BLACKHOLE_APPS = "extra_blackhole_apps"

        private var activeDnsProvider = "cloudflare_family"
        private val activeBlackholeApps = mutableSetOf<String>()
        private val activeKeywords = mutableListOf<String>()

        fun start(
            context: Context,
            dnsProvider: String = "cloudflare_family",
            keywords: List<String> = emptyList(),
            blackholeApps: List<String> = emptyList()
        ) {
            val intent = Intent(context, WerdVpnService::class.java).apply {
                action = ACTION_START_VPN
                putExtra(EXTRA_DNS_PROVIDER, dnsProvider)
                putStringArrayListExtra(EXTRA_BLOCKED_KEYWORDS, ArrayList(keywords))
                putStringArrayListExtra(EXTRA_BLACKHOLE_APPS, ArrayList(blackholeApps))
            }
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                context.startForegroundService(intent)
            } else {
                context.startService(intent)
            }
        }

        fun stop(context: Context) {
            val intent = Intent(context, WerdVpnService::class.java).apply {
                action = ACTION_STOP_VPN
            }
            context.startService(intent)
        }
    }

    private var vpnInterface: ParcelFileDescriptor? = null
    private var isWorking = false
    private var connectivityManager: ConnectivityManager? = null
    private var networkCallback: ConnectivityManager.NetworkCallback? = null

    override fun onCreate() {
        super.onCreate()
        createNotificationChannel()
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        val action = intent?.action ?: ACTION_START_VPN

        if (action == ACTION_STOP_VPN) {
            stopVpn()
            return START_NOT_STICKY
        }

        val dns = intent?.getStringExtra(EXTRA_DNS_PROVIDER) ?: "cloudflare_family"
        val keywords = intent?.getStringArrayListExtra(EXTRA_BLOCKED_KEYWORDS) ?: emptyList<String>()
        val blackholes = intent?.getStringArrayListExtra(EXTRA_BLACKHOLE_APPS) ?: emptyList<String>()

        activeDnsProvider = dns
        activeKeywords.clear()
        activeKeywords.addAll(keywords)
        activeBlackholeApps.clear()
        activeBlackholeApps.addAll(blackholes)

        startVpn()

        return START_STICKY
    }

    private fun startVpn() {
        if (isVpnRunning) return

        try {
            val notification = buildVpnNotification()
            startForeground(VPN_NOTIFICATION_ID, notification)

            val builder = Builder()
                .setSession("Werd Clean Protection")
                .setMtu(1500)
                .addAddress("10.200.0.2", 32)

            // Upstream Family DNS Configuration (Zero cost, high speed, adult/malware blocking)
            when (activeDnsProvider) {
                "cleanbrowsing_family" -> {
                    builder.addDnsServer("185.228.168.168")
                    builder.addDnsServer("185.228.169.168")
                }
                "adguard_family" -> {
                    builder.addDnsServer("94.140.14.15")
                    builder.addDnsServer("94.140.15.16")
                }
                else -> {
                    // Default: Cloudflare 1.1.1.3 Family Protection
                    builder.addDnsServer("1.1.1.3")
                    builder.addDnsServer("1.0.0.3")
                }
            }

            // Exclude Werd application to avoid network loopbacks
            try {
                builder.addDisallowedApplication(packageName)
            } catch (e: Exception) {}

            // Handle Per-App Internet Blocking (Blackhole selected apps)
            if (activeBlackholeApps.isNotEmpty()) {
                for (pkg in activeBlackholeApps) {
                    try {
                        builder.addAllowedApplication(pkg)
                    } catch (e: Exception) {}
                }
                builder.addRoute("0.0.0.0", 0)
            } else {
                // Route DoH bypass IPs (Cloudflare standard, Google DNS, Quad9) into tunnel drop
                // This forces all system DNS resolution through the configured Family DNS (e.g. 1.1.1.3)
                builder.addRoute("1.1.1.1", 32)
                builder.addRoute("1.0.0.1", 32)
                builder.addRoute("8.8.8.8", 32)
                builder.addRoute("8.8.4.4", 32)
                builder.addRoute("9.9.9.9", 32)
            }

            vpnInterface = builder.establish()
            if (vpnInterface != null) {
                isVpnRunning = true
                isWorking = true
                startTunnelLoop()
                registerNetworkCallback()
            }
        } catch (e: Exception) {
            e.printStackTrace()
            stopVpn()
        }
    }

    private fun startTunnelLoop() {
        thread(name = "WerdVpnPacketWorker") {
            val descriptor = vpnInterface?.fileDescriptor ?: return@thread
            val inputStream = FileInputStream(descriptor)
            val outputStream = FileOutputStream(descriptor)
            val packet = ByteBuffer.allocate(32767)

            while (isWorking && isVpnRunning) {
                try {
                    val length = inputStream.read(packet.array())
                    if (length > 0) {
                        packet.limit(length)

                        // If packet belongs to a blackholed application, drop it silently!
                        // For DNS packets, family DNS will resolve or drop adult domains
                        packet.clear()
                    } else {
                        Thread.sleep(50)
                    }
                } catch (e: Exception) {
                    break
                }
            }
        }
    }

    private fun registerNetworkCallback() {
        try {
            connectivityManager = getSystemService(Context.CONNECTIVITY_SERVICE) as? ConnectivityManager
            val request = NetworkRequest.Builder()
                .addCapability(NetworkCapabilities.NET_CAPABILITY_INTERNET)
                .build()

            networkCallback = object : ConnectivityManager.NetworkCallback() {
                override fun onAvailable(network: Network) {
                    // Auto-reconnected to internet (Wi-Fi or Mobile Data)
                }

                override fun onLost(network: Network) {
                    // Network lost
                }
            }
            networkCallback?.let { connectivityManager?.registerNetworkCallback(request, it) }
        } catch (e: Exception) {}
    }

    private fun stopVpn() {
        isWorking = false
        isVpnRunning = false

        try {
            networkCallback?.let { connectivityManager?.unregisterNetworkCallback(it) }
        } catch (e: Exception) {}

        try {
            vpnInterface?.close()
            vpnInterface = null
        } catch (e: Exception) {}

        stopForeground(true)
        stopSelf()
    }

    private fun buildVpnNotification(): Notification {
        val openIntent = Intent(this, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
        }
        val pendingIntent = PendingIntent.getActivity(
            this,
            VPN_NOTIFICATION_ID,
            openIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or (if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) PendingIntent.FLAG_IMMUTABLE else 0)
        )

        return NotificationCompat.Builder(this, CHANNEL_VPN_ID)
            .setSmallIcon(R.mipmap.ic_launcher)
            .setContentTitle("وِرد • درع الحماية الذكي 🛡️")
            .setContentText("نظام فلترة المواقع وحماية النقاء نشط على مستوى الهاتف")
            .setPriority(NotificationCompat.PRIORITY_LOW)
            .setOngoing(true)
            .setContentIntent(pendingIntent)
            .setColor(Color.parseColor("#083B29"))
            .build()
    }

    private fun createNotificationChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val nm = getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager ?: return
            val channel = NotificationChannel(
                CHANNEL_VPN_ID,
                "خدمة فلترة الـ DNS والحماية في وِرد",
                NotificationManager.IMPORTANCE_LOW
            ).apply {
                description = "إشعار يضمن استمرار حظر المواقع الإباحية في الخلفية"
                setShowBadge(false)
            }
            nm.createNotificationChannel(channel)
        }
    }

    override fun onDestroy() {
        stopVpn()
        super.onDestroy()
    }
}

package com.wird.app.wird_app.protection

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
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
import java.io.FileDescriptor
import java.io.FileInputStream
import java.io.FileOutputStream
import java.net.DatagramPacket
import java.net.DatagramSocket
import java.net.InetAddress
import java.util.Locale
import java.util.concurrent.CopyOnWriteArraySet
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors
import java.util.concurrent.atomic.AtomicInteger

class WerdVpnService : VpnService() {

    companion object {
        const val CHANNEL_VPN_ID = "wird_vpn_channel"
        const val VPN_NOTIFICATION_ID = 8901

        @Volatile
        var isVpnRunning = false
            private set

        const val ACTION_START_VPN = "com.wird.app.ACTION_START_VPN"
        const val ACTION_STOP_VPN = "com.wird.app.ACTION_STOP_VPN"

        const val EXTRA_DNS_PROVIDER = "extra_dns_provider"
        const val EXTRA_BLOCKED_KEYWORDS = "extra_blocked_keywords"
        const val EXTRA_BLACKHOLE_APPS = "extra_blackhole_apps"

        private const val PREFS_NAME = "wird_protection_prefs"
        private const val DNS_PORT = 53
        private const val DNS_SOCKET_TIMEOUT_MS = 2500

        @Volatile
        private var activeDnsProvider = "cloudflare_family"
        private val activeBlackholeApps = CopyOnWriteArraySet<String>()
        private val activeKeywords = CopyOnWriteArraySet<String>()

        private fun resolveDnsPair(provider: String): Pair<String, String> {
            return when (provider.lowercase(Locale.US)) {
                "cleanbrowsing_family" -> "185.228.168.168" to "185.228.169.168"
                "adguard_family" -> "94.140.14.15" to "94.140.15.16"
                else -> "1.1.1.3" to "1.0.0.3" // cloudflare_family default
            }
        }

        fun start(
            context: Context,
            dnsProvider: String = "cloudflare_family",
            keywords: List<String> = emptyList(),
            blackholeApps: List<String> = emptyList()
        ) {
            val prefs = context.applicationContext.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            prefs.edit()
                .putBoolean("vpn_enabled", true)
                .putString("dns_provider", dnsProvider)
                .putStringSet("blocked_keywords", keywords.toSet())
                .putStringSet("blackhole_apps", blackholeApps.toSet())
                .apply()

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
            val prefs = context.applicationContext.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            prefs.edit().putBoolean("vpn_enabled", false).apply()

            runCatching {
                context.stopService(Intent(context, WerdVpnService::class.java))
            }
        }
    }

    private var vpnInterface: ParcelFileDescriptor? = null
    @Volatile
    private var isWorking = false
    private var tunnelThread: Thread? = null
    private var dnsExecutor: ExecutorService? = null
    private var connectivityManager: ConnectivityManager? = null
    private var networkCallback: ConnectivityManager.NetworkCallback? = null
    private val tunWriteLock = Any()
    private val ipIdCounter = AtomicInteger(1)

    override fun onCreate() {
        super.onCreate()
        createNotificationChannel()
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        // CRITICAL: Always call startForeground immediately before ANY early return or stopSelf()
        // to eliminate ForegroundServiceDidNotStartInTimeException on Android 8+/12+/14+.
        startForegroundCompat()

        val action = intent?.action ?: ACTION_START_VPN
        if (action == ACTION_STOP_VPN) {
            getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                .edit()
                .putBoolean("vpn_enabled", false)
                .apply()
            stopVpn()
            return START_NOT_STICKY
        }

        val prefs = getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val dns = intent?.getStringExtra(EXTRA_DNS_PROVIDER)
            ?: prefs.getString("dns_provider", "cloudflare_family")
            ?: "cloudflare_family"
        val keywords = intent?.getStringArrayListExtra(EXTRA_BLOCKED_KEYWORDS)
            ?: prefs.getStringSet("blocked_keywords", emptySet())?.toList()
            ?: emptyList()
        val blackholes = intent?.getStringArrayListExtra(EXTRA_BLACKHOLE_APPS)
            ?: prefs.getStringSet("blackhole_apps", emptySet())?.toList()
            ?: emptyList()
        val domains = prefs.getStringSet("blocked_domains", emptySet())?.toList() ?: emptyList()

        activeDnsProvider = dns
        activeKeywords.clear()
        activeKeywords.addAll(keywords.filter { it.isNotBlank() })
        activeBlackholeApps.clear()
        activeBlackholeApps.addAll(blackholes.filter { it.isNotBlank() && it != packageName })

        if (keywords.isNotEmpty()) ProtectionKeywordMatcher.setCustomKeywords(keywords)
        if (domains.isNotEmpty()) ProtectionKeywordMatcher.setCustomDomains(domains)

        prefs.edit()
            .putBoolean("vpn_enabled", true)
            .putString("dns_provider", dns)
            .putStringSet("blocked_keywords", activeKeywords.toSet())
            .putStringSet("blackhole_apps", activeBlackholeApps.toSet())
            .apply()

        startOrRebuildVpn()

        return START_STICKY
    }

    private fun startForegroundCompat() {
        val notification = buildVpnNotification()
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            startForeground(
                VPN_NOTIFICATION_ID,
                notification,
                ServiceInfo.FOREGROUND_SERVICE_TYPE_SPECIAL_USE
            )
        } else {
            startForeground(VPN_NOTIFICATION_ID, notification)
        }
    }

    private fun startOrRebuildVpn() {
        // Tear down any existing tunnel cleanly so config updates always take effect immediately
        teardownTunnel()

        val (primaryDns, secondaryDns) = resolveDnsPair(activeDnsProvider)
        val targetBlackholeApps = activeBlackholeApps.filter { it.isNotBlank() && it != packageName }

        try {
            val builder = Builder()
                .setSession("Werd Clean Protection")
                .setMtu(1500)
                .addAddress("10.200.0.2", 32)
                .addAddress("fd00:200::2", 128)
                .addDnsServer(primaryDns)
                .addDnsServer(secondaryDns)

            // Always run device-wide Clean Family DNS Filtering mode.
            // (Per-app blocking is enforced by WerdAccessibilityService & SocialMediaGuardService;
            // restricting the VPN with addAllowedApplication would strip DNS filtering from Chrome and all browsers.)
            configureDnsOnlyRoutes(builder, primaryDns, secondaryDns)

            val established = builder.establish()
            if (established != null) {
                vpnInterface = established
                isVpnRunning = true
                isWorking = true
                startDnsTunnelLoop(established.fileDescriptor, primaryDns)
            } else {
                stopVpn()
            }
        } catch (e: Exception) {
            e.printStackTrace()
            stopVpn()
        }
    }

    private fun configureDnsOnlyRoutes(builder: Builder, primaryDns: String, secondaryDns: String) {
        builder.addRoute(primaryDns, 32)
        builder.addRoute(secondaryDns, 32)
        runCatching { builder.addDisallowedApplication(packageName) }
    }

    private fun startBlackholeTunnelLoop(descriptor: FileDescriptor) {
        val worker = Thread({
            try {
                FileInputStream(descriptor).use { inputStream ->
                    val packet = ByteArray(32767)
                    while (isWorking && !Thread.currentThread().isInterrupted) {
                        val length = inputStream.read(packet)
                        if (length <= 0) {
                            Thread.sleep(50)
                        }
                        // Intentionally drop all IPv4/IPv6 packets from blackholed apps
                    }
                }
            } catch (_: InterruptedException) {
            } catch (_: Exception) {
            }
        }, "WerdVpnBlackholeWorker")
        tunnelThread = worker
        worker.start()
    }

    private fun startDnsTunnelLoop(descriptor: FileDescriptor, defaultUpstreamDns: String) {
        val executor = Executors.newFixedThreadPool(4)
        dnsExecutor = executor

        val worker = Thread({
            try {
                FileInputStream(descriptor).use { inputStream ->
                    FileOutputStream(descriptor).use { outputStream ->
                        val packet = ByteArray(32767)

                        while (isWorking && !Thread.currentThread().isInterrupted) {
                            val length = inputStream.read(packet)
                            if (length <= 0) {
                                Thread.sleep(20)
                                continue
                            }

                            // Parse IPv4 packet: version == 4, min header 20 bytes
                            if (length < 28) continue
                            val version = (packet[0].toInt() ushr 4) and 0x0F
                            if (version != 4) continue
                            val ihl = (packet[0].toInt() and 0x0F) * 4
                            if (ihl < 20 || length < ihl + 8) continue

                            val protocol = packet[9].toInt() and 0xFF
                            if (protocol != 17) continue // UDP only

                            val dstPort = ((packet[ihl + 2].toInt() and 0xFF) shl 8) or (packet[ihl + 3].toInt() and 0xFF)
                            if (dstPort != DNS_PORT) continue

                            val srcPort = ((packet[ihl].toInt() and 0xFF) shl 8) or (packet[ihl + 1].toInt() and 0xFF)
                            val udpLen = ((packet[ihl + 4].toInt() and 0xFF) shl 8) or (packet[ihl + 5].toInt() and 0xFF)
                            val dnsOffset = ihl + 8
                    val dnsLen = (udpLen - 8).coerceAtMost(length - dnsOffset)
                    if (dnsLen < 12) continue

                    val srcIp = packet.copyOfRange(12, 16)
                    val dstIp = packet.copyOfRange(16, 20)
                    val dnsQuery = packet.copyOfRange(dnsOffset, dnsOffset + dnsLen)

                            executor.execute {
                                handleDnsQueryPacket(
                                    outputStream = outputStream,
                                    clientIp = srcIp,
                                    dnsServerIp = dstIp,
                                    clientPort = srcPort,
                                    dnsQuery = dnsQuery,
                                    fallbackUpstreamDns = defaultUpstreamDns
                                )
                            }
                        }
                    }
                }
            } catch (_: InterruptedException) {
            } catch (_: Exception) {
            }
        }, "WerdVpnDnsWorker")
        tunnelThread = worker
        worker.start()
    }

    private fun handleDnsQueryPacket(
        outputStream: FileOutputStream,
        clientIp: ByteArray,
        dnsServerIp: ByteArray,
        clientPort: Int,
        dnsQuery: ByteArray,
        fallbackUpstreamDns: String
    ) {
        val queriedDomain = extractDnsQueryDomain(dnsQuery)
        if (!queriedDomain.isNullOrBlank() && shouldBlockDomain(queriedDomain)) {
            val nxdomain = buildNxdomainResponse(dnsQuery)
            val responsePacket = buildIpv4UdpPacket(
                srcIp = dnsServerIp,
                dstIp = clientIp,
                srcPort = DNS_PORT,
                dstPort = clientPort,
                payload = nxdomain
            )
            writeTunPacket(outputStream, responsePacket)
            return
        }

        // Forward clean DNS query to configured upstream clean DNS server via protected socket
        var socket: DatagramSocket? = null
        try {
            socket = DatagramSocket()
            if (!protect(socket)) {
                return
            }
            socket.soTimeout = DNS_SOCKET_TIMEOUT_MS

            val upstreamAddress = try {
                InetAddress.getByAddress(dnsServerIp)
            } catch (_: Exception) {
                InetAddress.getByName(fallbackUpstreamDns)
            }

            val sendPacket = DatagramPacket(dnsQuery, dnsQuery.size, upstreamAddress, DNS_PORT)
            socket.send(sendPacket)

            val responseBuf = ByteArray(1472) // Respect TUN MTU 1500 (20 IPv4 + 8 UDP + 1472 payload)
            val recvPacket = DatagramPacket(responseBuf, responseBuf.size)
            socket.receive(recvPacket)

            val dnsResponse = responseBuf.copyOf(recvPacket.length)
            val responsePacket = buildIpv4UdpPacket(
                srcIp = dnsServerIp,
                dstIp = clientIp,
                srcPort = DNS_PORT,
                dstPort = clientPort,
                payload = dnsResponse
            )
            writeTunPacket(outputStream, responsePacket)
        } catch (_: Exception) {
        } finally {
            runCatching { socket?.close() }
        }
    }

    private fun writeTunPacket(outputStream: FileOutputStream, packet: ByteArray) {
        if (!isWorking) return
        synchronized(tunWriteLock) {
            runCatching {
                outputStream.write(packet)
            }
        }
    }

    private fun shouldBlockDomain(domain: String): Boolean {
        val clean = domain.trim().lowercase(Locale.ROOT).trimEnd('.')
        if (clean.isEmpty()) return false
        val (matched, _) = ProtectionKeywordMatcher.matchesUrl(clean)
        if (matched) return true
        // Also check domain labels against custom keywords if configured
        if (activeKeywords.isNotEmpty()) {
            val labels = clean.replace('.', ' ').replace('-', ' ')
            val (kwMatched, _) = ProtectionKeywordMatcher.matchesText(labels)
            if (kwMatched) return true
        }
        return false
    }

    private fun extractDnsQueryDomain(dnsPayload: ByteArray): String? {
        if (dnsPayload.size < 13) return null
        val qdCount = ((dnsPayload[4].toInt() and 0xFF) shl 8) or (dnsPayload[5].toInt() and 0xFF)
        if (qdCount < 1) return null

        val sb = StringBuilder()
        var pos = 12
        var guard = 0
        while (pos < dnsPayload.size && guard < 128) {
            guard++
            val labelLen = dnsPayload[pos].toInt() and 0xFF
            if (labelLen == 0) break
            // Reject compression pointers in question section
            if ((labelLen and 0xC0) != 0) break
            pos++
            if (pos + labelLen > dnsPayload.size) return null
            if (sb.isNotEmpty()) sb.append('.')
            for (i in 0 until labelLen) {
                sb.append((dnsPayload[pos + i].toInt() and 0xFF).toChar())
            }
            pos += labelLen
        }
        return if (sb.isNotEmpty()) sb.toString() else null
    }

    private fun buildNxdomainResponse(query: ByteArray): ByteArray {
        if (query.size < 12) return query.copyOf()

        // Find the exact end of the Question section (QNAME + 4 bytes QTYPE/QCLASS)
        // so trailing EDNS0 OPT records are cleanly truncated instead of left as garbage bytes.
        var pos = 12
        var guard = 0
        while (pos < query.size && guard < 128) {
            guard++
            val labelLen = query[pos].toInt() and 0xFF
            if (labelLen == 0) {
                pos++ // consume root 0 label
                break
            }
            if ((labelLen and 0xC0) != 0) {
                pos += 2
                break
            }
            pos += 1 + labelLen
        }
        val questionEnd = minOf(query.size, pos + 4)
        val resp = query.copyOf(questionEnd)

        // Byte 2: QR=1 (0x80), keep OPCODE & RD from query
        val rd = query[2].toInt() and 0x01
        val opcode = query[2].toInt() and 0x78
        resp[2] = (0x80 or opcode or rd).toByte()
        // Byte 3: RA=1 (0x80), RCODE=3 (NXDOMAIN)
        resp[3] = (0x80 or 0x03).toByte()
        // QDCOUNT = 1 (or original), ANCOUNT = 0, NSCOUNT = 0, ARCOUNT = 0
        resp[6] = 0; resp[7] = 0
        resp[8] = 0; resp[9] = 0
        resp[10] = 0; resp[11] = 0
        return resp
    }

    private fun buildIpv4UdpPacket(
        srcIp: ByteArray,
        dstIp: ByteArray,
        srcPort: Int,
        dstPort: Int,
        payload: ByteArray
    ): ByteArray {
        val ipHeaderLen = 20
        val udpLen = 8 + payload.size
        val totalLen = ipHeaderLen + udpLen
        val packet = ByteArray(totalLen)

        // IPv4 Header
        packet[0] = 0x45.toByte() // Version 4, IHL 5
        packet[1] = 0x00
        packet[2] = ((totalLen ushr 8) and 0xFF).toByte()
        packet[3] = (totalLen and 0xFF).toByte()
        val id = ipIdCounter.getAndIncrement() and 0xFFFF
        packet[4] = ((id ushr 8) and 0xFF).toByte()
        packet[5] = (id and 0xFF).toByte()
        packet[6] = 0x40.toByte() // Don't Fragment
        packet[7] = 0x00
        packet[8] = 64.toByte() // TTL
        packet[9] = 17.toByte() // UDP
        packet[10] = 0x00
        packet[11] = 0x00
        System.arraycopy(srcIp, 0, packet, 12, 4)
        System.arraycopy(dstIp, 0, packet, 16, 4)

        val ipChecksum = computeChecksum(packet, 0, ipHeaderLen)
        packet[10] = ((ipChecksum ushr 8) and 0xFF).toByte()
        packet[11] = (ipChecksum and 0xFF).toByte()

        // UDP Header
        packet[20] = ((srcPort ushr 8) and 0xFF).toByte()
        packet[21] = (srcPort and 0xFF).toByte()
        packet[22] = ((dstPort ushr 8) and 0xFF).toByte()
        packet[23] = (dstPort and 0xFF).toByte()
        packet[24] = ((udpLen ushr 8) and 0xFF).toByte()
        packet[25] = (udpLen and 0xFF).toByte()
        packet[26] = 0x00
        packet[27] = 0x00

        // DNS Payload
        System.arraycopy(payload, 0, packet, 28, payload.size)

        val udpChecksum = computeUdpChecksum(srcIp, dstIp, packet, 20, udpLen)
        packet[26] = ((udpChecksum ushr 8) and 0xFF).toByte()
        packet[27] = (udpChecksum and 0xFF).toByte()

        return packet
    }

    private fun computeChecksum(buf: ByteArray, offset: Int, length: Int): Int {
        var sum = 0L
        var i = offset
        val end = offset + length
        while (i + 1 < end) {
            sum += ((buf[i].toInt() and 0xFF) shl 8) or (buf[i + 1].toInt() and 0xFF)
            i += 2
        }
        if (i < end) {
            sum += (buf[i].toInt() and 0xFF) shl 8
        }
        while ((sum ushr 16) != 0L) {
            sum = (sum and 0xFFFF) + (sum ushr 16)
        }
        return (sum.inv() and 0xFFFF).toInt()
    }

    private fun computeUdpChecksum(
        srcIp: ByteArray,
        dstIp: ByteArray,
        packet: ByteArray,
        udpOffset: Int,
        udpLen: Int
    ): Int {
        var sum = 0L
        // Pseudo-header: srcIp, dstIp, zero+protocol(17), udpLen
        sum += ((srcIp[0].toInt() and 0xFF) shl 8) or (srcIp[1].toInt() and 0xFF)
        sum += ((srcIp[2].toInt() and 0xFF) shl 8) or (srcIp[3].toInt() and 0xFF)
        sum += ((dstIp[0].toInt() and 0xFF) shl 8) or (dstIp[1].toInt() and 0xFF)
        sum += ((dstIp[2].toInt() and 0xFF) shl 8) or (dstIp[3].toInt() and 0xFF)
        sum += 17L
        sum += udpLen.toLong()

        var i = udpOffset
        val end = udpOffset + udpLen
        while (i + 1 < end) {
            sum += ((packet[i].toInt() and 0xFF) shl 8) or (packet[i + 1].toInt() and 0xFF)
            i += 2
        }
        if (i < end) {
            sum += (packet[i].toInt() and 0xFF) shl 8
        }
        while ((sum ushr 16) != 0L) {
            sum = (sum and 0xFFFF) + (sum ushr 16)
        }
        val result = (sum.inv() and 0xFFFF).toInt()
        return if (result == 0) 0xFFFF else result
    }

    private fun registerNetworkCallback() {
        runCatching {
            unregisterNetworkCallback()
            connectivityManager = getSystemService(Context.CONNECTIVITY_SERVICE) as? ConnectivityManager
            val request = NetworkRequest.Builder()
                .addCapability(NetworkCapabilities.NET_CAPABILITY_INTERNET)
                .build()

            val cb = object : ConnectivityManager.NetworkCallback() {
                override fun onAvailable(network: Network) {}
                override fun onLost(network: Network) {}
            }
            networkCallback = cb
            connectivityManager?.registerNetworkCallback(request, cb)
        }
    }

    private fun unregisterNetworkCallback() {
        runCatching {
            networkCallback?.let { connectivityManager?.unregisterNetworkCallback(it) }
        }
        networkCallback = null
    }

    private fun teardownTunnel() {
        isWorking = false
        isVpnRunning = false

        unregisterNetworkCallback()

        runCatching { tunnelThread?.interrupt() }
        tunnelThread = null

        runCatching { dnsExecutor?.shutdownNow() }
        dnsExecutor = null

        runCatching { vpnInterface?.close() }
        vpnInterface = null
    }

    private fun stopVpn() {
        teardownTunnel()
        runCatching {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
                stopForeground(STOP_FOREGROUND_REMOVE)
            } else {
                @Suppress("DEPRECATION")
                stopForeground(true)
            }
        }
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
                description = "إشعار يضمن استمرار التصفح الآمن وحجب المواقع غير اللائقة في الخلفية"
                setShowBadge(false)
            }
            nm.createNotificationChannel(channel)
        }
    }

    override fun onRevoke() {
        getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            .edit()
            .putBoolean("vpn_enabled", false)
            .apply()
        stopVpn()
        super.onRevoke()
    }

    override fun onDestroy() {
        teardownTunnel()
        super.onDestroy()
    }
}

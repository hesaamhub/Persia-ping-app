package com.persiaping.app

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Intent
import android.net.ConnectivityManager
import android.net.IpPrefix
import android.net.Network
import android.net.NetworkCapabilities
import android.net.NetworkRequest
import android.net.VpnService
import android.os.Build
import android.os.ParcelFileDescriptor
import android.os.Process
import android.system.OsConstants
import io.nekohasekai.libbox.BoxService
import io.nekohasekai.libbox.InterfaceUpdateListener
import io.nekohasekai.libbox.Libbox
import io.nekohasekai.libbox.NetworkInterfaceIterator
import io.nekohasekai.libbox.Notification as LibboxNotification
import io.nekohasekai.libbox.PlatformInterface
import io.nekohasekai.libbox.SetupOptions
import io.nekohasekai.libbox.StringIterator
import io.nekohasekai.libbox.TunOptions
import io.nekohasekai.libbox.WIFIState
import io.nekohasekai.libbox.NetworkInterface as LibboxNetworkInterface
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.cancel
import kotlinx.coroutines.launch
import org.json.JSONObject
import java.io.File
import java.net.Inet6Address
import java.net.InetAddress
import java.net.InetSocketAddress
import java.net.InterfaceAddress
import java.net.NetworkInterface
import java.util.concurrent.CopyOnWriteArrayList
import java.util.concurrent.atomic.AtomicBoolean

/**
 * Fail-closed Android VpnService backed by official SagerNet/sing-box (libbox v1.11.15).
 *
 * Contract:
 * - Never marks the VPN as connected unless `attachCore(configJson)` validates the sing-box
 *   config, starts `BoxService`, and sing-box itself opens and attaches to a live TUN fd via
 *   `PlatformInterface.openTun`.
 * - On any failure, tears down the core + TUN, clears `isRunning`, stops the foreground service,
 *   and emits an explicit `error` event with `errorCode` and `errorMessage` back to Flutter.
 */
class PersiaVpnService : VpnService(), PlatformInterface {
    companion object {
        const val ACTION_CONNECT = "com.persiaping.app.VPN_CONNECT"
        const val ACTION_DISCONNECT = "com.persiaping.app.VPN_DISCONNECT"
        const val ACTION_MARK_VERIFIED = "com.persiaping.app.VPN_MARK_VERIFIED"
        const val EXTRA_SERVER_NAME = "server_name"
        const val EXTRA_CONFIG_JSON = "config_json"

        private const val CHANNEL_ID = "persia_ping_vpn_channel"
        private const val NOTIFICATION_ID = 1001

        @Volatile
        var isRunning: Boolean = false
            private set

        @Volatile
        var currentState: String = "disconnected"
            private set

        @Volatile
        var currentServerName: String = ""
            private set

        @Volatile
        var connectedSinceMs: Long = 0L
            private set

        @Volatile
        var lastErrorCode: String? = null
            private set

        @Volatile
        var lastErrorMessage: String? = null
            private set

        /**
         * Most recent sing-box log line that looks like an error. Start failures used to
         * only surface the last line, and runtime failures (e.g. the handshake never
         * completing) surfaced nothing at all, which left "tunnel up but no traffic"
         * with no diagnosis at all.
         */
        @Volatile
        internal var lastCoreLogLine: String? = null

        @Volatile
        private var libboxInitialized: Boolean = false

        private val stateListeners = CopyOnWriteArrayList<(Map<String, Any?>) -> Unit>()

        fun addStateListener(listener: (Map<String, Any?>) -> Unit) {
            stateListeners.add(listener)
        }

        fun removeStateListener(listener: (Map<String, Any?>) -> Unit) {
            stateListeners.remove(listener)
        }

        fun getCoreVersion(): String {
            return runCatching { Libbox.version() }.getOrElse { "unavailable" }
        }

        fun currentSnapshot(): Map<String, Any?> = mapOf(
            "state" to currentState,
            "connected" to (currentState == "connected" && isRunning),
            "serverName" to currentServerName,
            "connectedSinceMs" to connectedSinceMs,
            "coreVersion" to getCoreVersion(),
            "errorCode" to lastErrorCode,
            "errorMessage" to lastErrorMessage,
            "coreLogHint" to lastCoreLogLine
        )
    }

    private val serviceScope = CoroutineScope(SupervisorJob() + Dispatchers.IO)
    private val starting = AtomicBoolean(false)

    @Volatile
    private var tunInterface: ParcelFileDescriptor? = null

    @Volatile
    private var boxService: BoxService? = null

    @Volatile
    private var defaultInterfaceCallback: ConnectivityManager.NetworkCallback? = null

    @Volatile
    private var defaultInterfaceListener: InterfaceUpdateListener? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        when (intent?.action) {
            ACTION_DISCONNECT -> {
                stopTunnel(emitDisconnected = true)
                stopSelf()
                return START_NOT_STICKY
            }
            ACTION_MARK_VERIFIED -> {
                if (isRunning && currentState == "connected") {
                    val serverName = intent?.getStringExtra(EXTRA_SERVER_NAME)
                        ?.takeIf { it.isNotBlank() } ?: currentServerName
                    updateNotification("متصل به $serverName")
                }
                return START_NOT_STICKY
            }
            ACTION_CONNECT -> {
                val serverName = intent.getStringExtra(EXTRA_SERVER_NAME)?.takeIf { it.isNotBlank() }
                    ?: "Persia Ping"
                val configJson = intent.getStringExtra(EXTRA_CONFIG_JSON)

                if (configJson.isNullOrBlank()) {
                    failClosed(
                        code = "EMPTY_CONFIG",
                        message = "Tunnel configuration is empty; no proxy outbound provided."
                    )
                    return START_NOT_STICKY
                }

                createNotificationChannel()
                startForeground(NOTIFICATION_ID, buildNotification("در حال اتصال به $serverName..."))
                serviceScope.launch {
                    startTunnel(serverName = serverName, configJson = configJson)
                }
                // Not sticky: Android restarting a dead tunnel on its own is how the
                // app ended up "connecting" forever after the user cancelled.
                return START_NOT_STICKY
            }
        }
        return START_NOT_STICKY
    }

    override fun onRevoke() {
        failClosed(
            code = "VPN_REVOKED",
            message = "Android revoked VPN permission for Persia Ping."
        )
        super.onRevoke()
    }

    override fun onDestroy() {
        stopTunnel(emitDisconnected = currentState != "error")
        serviceScope.cancel()
        super.onDestroy()
    }

    private fun startTunnel(serverName: String, configJson: String) {
        if (!starting.compareAndSet(false, true)) {
            return
        }
        try {
            stopTunnel(emitDisconnected = false)
            lastErrorCode = null
            lastErrorMessage = null
            lastCoreLogLine = null
            currentServerName = serverName
            emitState(state = "connecting", errorCode = null, errorMessage = null)

            // Validate VPN permission is actually active before touching sing-box
            if (prepare(this) != null) {
                throw VpnStartupException(
                    "VPN_PERMISSION_MISSING",
                    "Android VPN consent is required before starting the tunnel."
                )
            }

            // Attach and start the real sing-box core (libbox). This method opens TUN via
            // PlatformInterface.openTun() and starts packet forwarding.
            val startedService = attachCore(configJson)

            // Fail closed if sing-box started without actually attaching to a TUN descriptor
            val activeTun = tunInterface
            if (activeTun == null || activeTun.fd < 0) {
                runCatching { startedService.close() }
                throw VpnStartupException(
                    "TUN_NOT_ATTACHED",
                    "sing-box core started without opening a live TUN interface."
                )
            }

            boxService = startedService
            isRunning = true
            connectedSinceMs = System.currentTimeMillis()
            updateNotification("در حال بررسی اتصال به $serverName…")
            emitState(state = "connected", errorCode = null, errorMessage = null)
        } catch (ex: VpnStartupException) {
            failClosed(code = ex.errorCode, message = ex.message ?: ex.errorCode)
        } catch (t: Throwable) {
            val detail = buildString {
                append(t.message ?: t.javaClass.simpleName)
                val coreHint = lastCoreLogLine
                if (!coreHint.isNullOrBlank() && !contains(coreHint)) {
                    append(" | core: ")
                    append(coreHint)
                }
            }
            failClosed(code = "CORE_START_FAILED", message = detail)
        } finally {
            starting.set(false)
        }
    }

    /**
     * Validates the sing-box JSON configuration, initializes libbox paths, creates a real
     * `io.nekohasekai.libbox.BoxService`, and starts packet forwarding.
     */
    private fun attachCore(configJson: String): BoxService {
        validateOutboundPresence(configJson)
        try {
            ensureLibboxSetup()
        } catch (e: UnsatisfiedLinkError) {
            throw VpnStartupException(
                "VPN_CORE_UNAVAILABLE",
                "sing-box native library (libbox.aar) is missing or failed to load: ${e.message ?: e.javaClass.simpleName}"
            )
        } catch (e: NoClassDefFoundError) {
            throw VpnStartupException(
                "VPN_CORE_UNAVAILABLE",
                "sing-box native library (libbox.aar) classes are unavailable: ${e.message ?: e.javaClass.simpleName}"
            )
        } catch (e: Throwable) {
            throw VpnStartupException(
                "CORE_INIT_FAILED",
                "Failed to initialize sing-box environment: ${e.message ?: e.javaClass.simpleName}"
            )
        }

        try {
            Libbox.checkConfig(configJson)
        } catch (e: UnsatisfiedLinkError) {
            throw VpnStartupException(
                "VPN_CORE_UNAVAILABLE",
                "sing-box native library (libbox.aar) failed to load during config check: ${e.message ?: e.javaClass.simpleName}"
            )
        } catch (e: NoClassDefFoundError) {
            throw VpnStartupException(
                "VPN_CORE_UNAVAILABLE",
                "sing-box native library (libbox.aar) classes are unavailable: ${e.message ?: e.javaClass.simpleName}"
            )
        } catch (e: Throwable) {
            throw VpnStartupException(
                "INVALID_SINGBOX_CONFIG",
                "sing-box config validation failed: ${e.message ?: e.javaClass.simpleName}"
            )
        }

        val service = try {
            Libbox.newService(configJson, this)
        } catch (e: UnsatisfiedLinkError) {
            throw VpnStartupException(
                "VPN_CORE_UNAVAILABLE",
                "sing-box native library (libbox.aar) is unavailable: ${e.message ?: e.javaClass.simpleName}"
            )
        } catch (e: NoClassDefFoundError) {
            throw VpnStartupException(
                "VPN_CORE_UNAVAILABLE",
                "sing-box native library (libbox.aar) classes are unavailable: ${e.message ?: e.javaClass.simpleName}"
            )
        } catch (e: Throwable) {
            throw VpnStartupException(
                "CORE_INIT_FAILED",
                "Failed to initialize sing-box service: ${e.message ?: e.javaClass.simpleName}"
            )
        }

        try {
            service.start()
        } catch (e: UnsatisfiedLinkError) {
            runCatching { service.close() }
            throw VpnStartupException(
                "VPN_CORE_UNAVAILABLE",
                "sing-box native library (libbox.aar) failed while starting: ${e.message ?: e.javaClass.simpleName}"
            )
        } catch (e: Throwable) {
            runCatching { service.close() }
            throw VpnStartupException(
                "CORE_START_FAILED",
                "Failed to start sing-box tunnel: ${e.message ?: e.javaClass.simpleName}"
            )
        }

        return service
    }

    private fun validateOutboundPresence(configJson: String) {
        val root = try {
            JSONObject(configJson)
        } catch (e: Exception) {
            throw VpnStartupException("INVALID_JSON", "Tunnel configuration is not valid JSON.")
        }

        var hasRealProxy = false
        val outbounds = root.optJSONArray("outbounds")
        if (outbounds != null) {
            for (i in 0 until outbounds.length()) {
                val item = outbounds.optJSONObject(i) ?: continue
                val type = item.optString("type", "").lowercase()
                if (type.isNotBlank() && type !in setOf("direct", "block", "dns", "selector", "urltest")) {
                    hasRealProxy = true
                    break
                }
            }
        }
        val endpoints = root.optJSONArray("endpoints")
        if (!hasRealProxy && endpoints != null && endpoints.length() > 0) {
            hasRealProxy = true
        }
        if (!hasRealProxy) {
            throw VpnStartupException(
                "NO_PROXY_OUTBOUND",
                "Configuration contains no real VPN proxy outbound or endpoint."
            )
        }
    }

    private fun ensureLibboxSetup() {
        if (libboxInitialized) return
        synchronized(Companion) {
            if (libboxInitialized) return
            val baseDir = File(filesDir, "sing-box").apply { mkdirs() }
            val workingDir = File(baseDir, "working").apply { mkdirs() }
            val tempDir = File(cacheDir, "sing-box-tmp").apply { mkdirs() }
            val options = SetupOptions().apply {
                basePath = baseDir.absolutePath
                workingPath = workingDir.absolutePath
                tempPath = tempDir.absolutePath
                fixAndroidStack = true
            }
            Libbox.setup(options)
            libboxInitialized = true
        }
    }

    private fun failClosed(code: String, message: String) {
        stopTunnel(emitDisconnected = false)
        lastErrorCode = code
        lastErrorMessage = message
        emitState(state = "error", errorCode = code, errorMessage = message)
        stopSelf()
    }

    private fun stopTunnel(emitDisconnected: Boolean) {
        isRunning = false
        connectedSinceMs = 0L

        unregisterDefaultInterfaceCallback()

        val svc = boxService
        boxService = null
        if (svc != null) {
            runCatching { svc.close() }
        }

        val tun = tunInterface
        tunInterface = null
        if (tun != null) {
            runCatching { tun.close() }
        }

        currentServerName = ""
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
            stopForeground(STOP_FOREGROUND_REMOVE)
        } else {
            @Suppress("DEPRECATION")
            stopForeground(true)
        }
        // Explicitly clear the status-bar entry as well; some Android skins can
        // retain an ongoing notification briefly after stopForeground(REMOVE).
        getSystemService(NotificationManager::class.java)?.cancel(NOTIFICATION_ID)

        if (emitDisconnected) {
            lastErrorCode = null
            lastErrorMessage = null
            emitState(state = "disconnected", errorCode = null, errorMessage = null)
        }
    }

    /** Called by MainActivity when the tunnel is up but carries no traffic. */
    fun attachRuntimeErrorDetail(base: String): String {
        val hint = lastCoreLogLine
        return if (hint.isNullOrBlank() || base.contains(hint)) base else "$base | core: $hint"
    }

    private fun emitState(state: String, errorCode: String?, errorMessage: String?) {
        currentState = state
        val payload = mapOf(
            "state" to state,
            "connected" to (state == "connected" && isRunning),
            "serverName" to currentServerName,
            "connectedSinceMs" to connectedSinceMs,
            "coreVersion" to getCoreVersion(),
            "errorCode" to errorCode,
            "errorMessage" to errorMessage
        )
        for (listener in stateListeners) {
            runCatching { listener.invoke(payload) }
        }
    }

    // ==================== libbox v1.11.15 PlatformInterface ====================

    override fun usePlatformAutoDetectInterfaceControl(): Boolean = true

    override fun autoDetectInterfaceControl(fd: Int) {
        if (!protect(fd)) {
            throw IllegalStateException("PROTECT_FD_FAILED: unable to protect outbound socket fd=$fd")
        }
    }

    override fun openTun(options: TunOptions): Int {
        if (prepare(this) != null) {
            throw IllegalStateException("VPN_PERMISSION_MISSING: VpnService.prepare() returned non-null")
        }

        val builder = Builder()
            .setSession("Persia Ping")
            .setMtu(if (options.mtu > 0) options.mtu else 1400)

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            builder.setMetered(false)
        }

        var hasInet4 = false
        val inet4Addr = options.inet4Address
        while (inet4Addr.hasNext()) {
            val prefix = inet4Addr.next()
            builder.addAddress(prefix.address(), prefix.prefix())
            hasInet4 = true
        }

        var hasInet6 = false
        val inet6Addr = options.inet6Address
        while (inet6Addr.hasNext()) {
            val prefix = inet6Addr.next()
            builder.addAddress(prefix.address(), prefix.prefix())
            hasInet6 = true
        }

        if (options.autoRoute) {
            runCatching { options.dnsServerAddress?.value }
                .getOrNull()
                ?.takeIf { it.isNotBlank() }
                ?.let { builder.addDnsServer(it) }

            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                val v4Routes = options.inet4RouteAddress
                if (v4Routes.hasNext()) {
                    while (v4Routes.hasNext()) {
                        val p = v4Routes.next()
                        builder.addRoute(IpPrefix(InetAddress.getByName(p.address()), p.prefix()))
                    }
                } else if (hasInet4) {
                    builder.addRoute("0.0.0.0", 0)
                }

                val v6Routes = options.inet6RouteAddress
                if (v6Routes.hasNext()) {
                    while (v6Routes.hasNext()) {
                        val p = v6Routes.next()
                        builder.addRoute(IpPrefix(InetAddress.getByName(p.address()), p.prefix()))
                    }
                } else if (hasInet6) {
                    builder.addRoute("::", 0)
                }

                val v4Excludes = options.inet4RouteExcludeAddress
                while (v4Excludes.hasNext()) {
                    val p = v4Excludes.next()
                    builder.excludeRoute(IpPrefix(InetAddress.getByName(p.address()), p.prefix()))
                }
                val v6Excludes = options.inet6RouteExcludeAddress
                while (v6Excludes.hasNext()) {
                    val p = v6Excludes.next()
                    builder.excludeRoute(IpPrefix(InetAddress.getByName(p.address()), p.prefix()))
                }
            } else {
                val v4Range = options.inet4RouteRange
                if (v4Range.hasNext()) {
                    while (v4Range.hasNext()) {
                        val p = v4Range.next()
                        builder.addRoute(p.address(), p.prefix())
                    }
                } else if (hasInet4) {
                    builder.addRoute("0.0.0.0", 0)
                }

                val v6Range = options.inet6RouteRange
                if (v6Range.hasNext()) {
                    while (v6Range.hasNext()) {
                        val p = v6Range.next()
                        builder.addRoute(p.address(), p.prefix())
                    }
                } else if (hasInet6) {
                    builder.addRoute("::", 0)
                }
            }

            val includePackages = options.includePackage
            if (includePackages.hasNext()) {
                while (includePackages.hasNext()) {
                    val pkg = includePackages.next()
                    if (pkg != packageName) {
                        runCatching { builder.addAllowedApplication(pkg) }
                    }
                }
            } else {
                // The app stays INSIDE the tunnel. Excluding it would make every in-app
                // request bypass the TUN, so nothing the app does could ever prove the
                // tunnel works, and a dead tunnel would still look green. Control-plane
                // traffic is instead pinned to the `direct` outbound by a sing-box domain
                // rule for the API host (see SingboxConfigBuilder), so the app keeps
                // working while user traffic is genuinely proxied.
                val excludePackages = options.excludePackage
                while (excludePackages.hasNext()) {
                    val pkg = excludePackages.next()
                    runCatching { builder.addDisallowedApplication(pkg) }
                }
            }
        }

        val pfd = builder.establish()
            ?: throw IllegalStateException("TUN_ESTABLISH_FAILED: VpnService.Builder.establish() returned null")

        tunInterface = pfd
        return pfd.fd
    }

    override fun writeLog(message: String) {
        // Keep the newest line that looks like a problem. WARN is included because
        // sing-box reports failed dials/handshakes there, not only as ERROR.
        val trimmed = message.trim()
        if (trimmed.isEmpty()) return
        if (trimmed.contains("ERROR", ignoreCase = true) ||
            trimmed.contains("FATAL", ignoreCase = true) ||
            trimmed.contains("WARN", ignoreCase = true)
        ) {
            // Preserve a short diagnostic window rather than only the final
            // fragment; libbox often emits the useful cause immediately before
            // a generic tunnel teardown line.
            val previous = lastCoreLogLine.orEmpty()
            lastCoreLogLine = (if (previous.isEmpty()) trimmed else "$previous\n$trimmed").takeLast(1200)
            android.util.Log.w("PersiaPingSingbox", trimmed.take(600))
        }
    }

    override fun useProcFS(): Boolean = Build.VERSION.SDK_INT < Build.VERSION_CODES.Q

    override fun findConnectionOwner(
        ipProtocol: Int,
        sourceAddress: String,
        sourcePort: Int,
        destinationAddress: String,
        destinationPort: Int
    ): Int {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) {
            return Process.INVALID_UID
        }
        val cm = getSystemService(ConnectivityManager::class.java)
            ?: throw IllegalStateException("ConnectivityManager unavailable")
        val uid = cm.getConnectionOwnerUid(
            ipProtocol,
            InetSocketAddress(sourceAddress, sourcePort),
            InetSocketAddress(destinationAddress, destinationPort)
        )
        if (uid == Process.INVALID_UID) {
            throw IllegalStateException("Connection owner UID not found")
        }
        return uid
    }

    override fun packageNameByUid(uid: Int): String {
        val packages = packageManager.getPackagesForUid(uid)
        return packages?.firstOrNull() ?: ""
    }

    override fun uidByPackageName(packageName: String): Int {
        return packageManager.getPackageUid(packageName, 0)
    }

    override fun startDefaultInterfaceMonitor(listener: InterfaceUpdateListener) {
        unregisterDefaultInterfaceCallback()
        defaultInterfaceListener = listener
        val cm = getSystemService(ConnectivityManager::class.java) ?: return

        fun notifyNetwork(network: Network?) {
            if (network == null) {
                listener.updateDefaultInterface("", -1, false, false)
                return
            }
            val lp = cm.getLinkProperties(network) ?: return
            val caps = cm.getNetworkCapabilities(network)
            val ifName = lp.interfaceName ?: return
            val ifIndex = runCatching { NetworkInterface.getByName(ifName)?.index ?: -1 }
                .getOrDefault(-1)
            if (ifIndex < 0) return
            val isExpensive = caps?.hasCapability(NetworkCapabilities.NET_CAPABILITY_NOT_METERED) == false
            listener.updateDefaultInterface(ifName, ifIndex, isExpensive, false)
        }

        fun physicalNetwork(): Network? {
            val active = cm.activeNetwork
            val activeCaps = active?.let { cm.getNetworkCapabilities(it) }
            if (active != null && activeCaps?.hasTransport(NetworkCapabilities.TRANSPORT_VPN) != true) return active
            return cm.allNetworks.asSequence()
                .filter { network ->
                    val caps = cm.getNetworkCapabilities(network)
                    caps?.hasCapability(NetworkCapabilities.NET_CAPABILITY_INTERNET) == true &&
                        caps.hasTransport(NetworkCapabilities.TRANSPORT_VPN).not()
                }
                .sortedByDescending { network ->
                    cm.getNetworkCapabilities(network)?.hasCapability(NetworkCapabilities.NET_CAPABILITY_VALIDATED) == true
                }
                .firstOrNull()
        }

        // Seed only from a physical interface; activeNetwork may be our own TUN.
        runCatching { notifyNetwork(physicalNetwork()) }

        val request = NetworkRequest.Builder()
            .addCapability(NetworkCapabilities.NET_CAPABILITY_INTERNET)
            .addCapability(NetworkCapabilities.NET_CAPABILITY_NOT_VPN)
            .build()

        val callback = object : ConnectivityManager.NetworkCallback() {
            override fun onAvailable(network: Network) {
                runCatching { notifyNetwork(network) }
                runCatching { boxService?.resetNetwork() }
            }

            override fun onLinkPropertiesChanged(
                network: Network,
                linkProperties: android.net.LinkProperties
            ) {
                runCatching { notifyNetwork(network) }
            }

            override fun onLost(network: Network) {
                runCatching { notifyNetwork(physicalNetwork()) }
                runCatching { boxService?.resetNetwork() }
            }
        }
        defaultInterfaceCallback = callback
        runCatching { cm.registerNetworkCallback(request, callback) }
    }

    override fun closeDefaultInterfaceMonitor(listener: InterfaceUpdateListener) {
        unregisterDefaultInterfaceCallback()
    }

    private fun unregisterDefaultInterfaceCallback() {
        val cb = defaultInterfaceCallback
        defaultInterfaceCallback = null
        defaultInterfaceListener = null
        if (cb != null) {
            val cm = getSystemService(ConnectivityManager::class.java)
            runCatching { cm?.unregisterNetworkCallback(cb) }
        }
    }

    override fun getInterfaces(): NetworkInterfaceIterator {
        val cm = getSystemService(ConnectivityManager::class.java)
        val systemIfaces = runCatching {
            NetworkInterface.getNetworkInterfaces()?.toList() ?: emptyList()
        }.getOrDefault(emptyList())

        val result = mutableListOf<LibboxNetworkInterface>()
        val networks = cm?.allNetworks ?: emptyArray()
        for (network in networks) {
            val lp = cm?.getLinkProperties(network) ?: continue
            val caps = cm.getNetworkCapabilities(network) ?: continue
            if (caps.hasTransport(NetworkCapabilities.TRANSPORT_VPN)) continue
            val name = lp.interfaceName ?: continue
            val sysIface = systemIfaces.firstOrNull { it.name == name } ?: continue

            val boxIface = LibboxNetworkInterface().apply {
                this.name = name
                this.index = sysIface.index
                this.mtu = runCatching { sysIface.mtu }.getOrDefault(1500)
                this.dnsServer = SimpleStringIterator(
                    lp.dnsServers.mapNotNull { it.hostAddress }
                )
                this.addresses = SimpleStringIterator(
                    sysIface.interfaceAddresses.mapNotNull { it.toCidrString() }
                )
                this.type = when {
                    caps.hasTransport(NetworkCapabilities.TRANSPORT_WIFI) -> Libbox.InterfaceTypeWIFI
                    caps.hasTransport(NetworkCapabilities.TRANSPORT_CELLULAR) -> Libbox.InterfaceTypeCellular
                    caps.hasTransport(NetworkCapabilities.TRANSPORT_ETHERNET) -> Libbox.InterfaceTypeEthernet
                    else -> Libbox.InterfaceTypeOther
                }
                this.metered = !caps.hasCapability(NetworkCapabilities.NET_CAPABILITY_NOT_METERED)

                var dumpFlags = 0
                if (runCatching { sysIface.isUp }.getOrDefault(false)) {
                    dumpFlags = dumpFlags or OsConstants.IFF_UP
                }
                if (runCatching { sysIface.isLoopback }.getOrDefault(false)) {
                    dumpFlags = dumpFlags or OsConstants.IFF_LOOPBACK
                }
                if (runCatching { sysIface.isPointToPoint }.getOrDefault(false)) {
                    dumpFlags = dumpFlags or OsConstants.IFF_POINTOPOINT
                }
                if (runCatching { sysIface.supportsMulticast() }.getOrDefault(false)) {
                    dumpFlags = dumpFlags or OsConstants.IFF_MULTICAST
                }
                this.flags = dumpFlags
            }
            result.add(boxIface)
        }
        return SimpleNetworkInterfaceIterator(result)
    }

    override fun underNetworkExtension(): Boolean = false

    override fun includeAllNetworks(): Boolean = false

    override fun readWIFIState(): WIFIState? = null

    override fun clearDNSCache() {
        // Handled natively by Android network stack
    }

    override fun sendNotification(notification: LibboxNotification) {
        // Persia Ping manages its own foreground VPN notification
    }

    // ==================== Notification & Helpers ====================

    private fun createNotificationChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                CHANNEL_ID,
                "Persia Ping VPN",
                NotificationManager.IMPORTANCE_LOW
            ).apply {
                description = "Active Persia Ping VPN protection status"
            }
            val nm = getSystemService(NotificationManager::class.java)
            nm?.createNotificationChannel(channel)
        }
    }

    private fun buildNotification(statusText: String): Notification {
        val openIntent = Intent(this, MainActivity::class.java)
        val pendingFlags = PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT
        val contentIntent = PendingIntent.getActivity(this, 0, openIntent, pendingFlags)

        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(this, CHANNEL_ID)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(this)
        }

        return builder
            .setContentTitle("Persia Ping VPN")
            .setContentText(statusText)
            .setSmallIcon(android.R.drawable.ic_lock_lock)
            .setOnlyAlertOnce(true)
            .setOngoing(true)
            .setContentIntent(contentIntent)
            .build()
    }

    private fun updateNotification(statusText: String) {
        val nm = getSystemService(NotificationManager::class.java) ?: return
        nm.notify(NOTIFICATION_ID, buildNotification(statusText))
    }

    private fun InterfaceAddress.toCidrString(): String? {
        val host = address?.hostAddress ?: return null
        val clean = if (address is Inet6Address) host.substringBefore('%') else host
        return "$clean/$networkPrefixLength"
    }

    private class VpnStartupException(
        val errorCode: String,
        message: String
    ) : Exception(message)

    private class SimpleStringIterator(items: List<String>) : StringIterator {
        private val list = items
        private var index = 0
        override fun len(): Int = list.size
        override fun hasNext(): Boolean = index < list.size
        override fun next(): String = list[index++]
    }

    private class SimpleNetworkInterfaceIterator(
        private val items: List<LibboxNetworkInterface>
    ) : NetworkInterfaceIterator {
        private var index = 0
        override fun hasNext(): Boolean = index < items.size
        override fun next(): LibboxNetworkInterface = items[index++]
    }
}

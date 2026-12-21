package com.persiaping.app

import android.app.Activity
import android.content.Intent
import android.net.VpnService
import android.os.Build
import android.os.Debug
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import com.google.android.play.core.integrity.IntegrityManagerFactory
import com.google.android.play.core.integrity.IntegrityTokenRequest
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import okhttp3.CertificatePinner
import okhttp3.Dns
import okhttp3.Headers
import okhttp3.MediaType.Companion.toMediaType
import okhttp3.OkHttpClient
import okhttp3.Request
import okhttp3.RequestBody.Companion.toRequestBody
import java.io.File
import java.net.InetAddress
import java.net.URI
import java.net.UnknownHostException
import java.util.concurrent.Executors
import java.util.concurrent.TimeUnit
import java.util.concurrent.atomic.AtomicBoolean

class MainActivity : FlutterActivity() {
    companion object {
        private const val CHANNEL = "com.persiaping.app/native"
        private const val VPN_EVENTS_CHANNEL = "com.persiaping.app/vpn_events"
        private const val VPN_PERMISSION_REQUEST_CODE = 4201
        private const val CONNECT_TIMEOUT_MS = 15_000L
    }

    private val mainHandler = Handler(Looper.getMainLooper())
    private val ioExecutor = Executors.newCachedThreadPool()

    private var pendingVpnResult: MethodChannel.Result? = null
    private var pendingVpnArgs: Map<String, Any?>? = null
    private var vpnEventSink: EventChannel.EventSink? = null
    private var streamListener: ((Map<String, Any?>) -> Unit)? = null

    /**
     * DNS-over-HTTPS endpoints tried only when the system resolver cannot answer.
     *
     * The API host is a DDNS name that Iranian carriers frequently refuse to resolve
     * (NXDOMAIN / filtered), even though the host itself answers over HTTPS and the proxy
     * servers (IP literals) are reachable. That is exactly the report: with another VPN on
     * resolution succeeds; without one, "Unable to resolve host".
     *
     * The endpoints are IP literals on purpose — resolving dns.google would need the very
     * resolver that just failed. Cloudflare and Google both serve certificates with their
     * resolver IPs in the SAN list, so SNI/hostname verification still passes, and the
     * certificate is validated normally (these hosts are not pinned).
     */
    private val dohEndpoints = listOf(
        "https://1.1.1.1/dns-query",
        "https://8.8.8.8/resolve",
        "https://9.9.9.9:5053/dns-query",
    )

    private val bootstrapDns: Dns = object : Dns {
        override fun lookup(hostname: String): List<InetAddress> {
            val systemAnswers = try {
                InetAddress.getAllByName(hostname).toList()
            } catch (systemError: UnknownHostException) {
                val viaDoh = lookupViaDoh(hostname)
                if (viaDoh.isNotEmpty()) return viaDoh
                throw systemError
            }
            // Some filtered carrier resolvers return synthetic RFC1918 answers instead
            // of NXDOMAIN. Treat those as poisoned for public proxy hostnames and retry DoH.
            if (systemAnswers.isNotEmpty() && systemAnswers.all { isPrivateOrSynthetic(it) }) {
                val viaDoh = lookupViaDoh(hostname)
                if (viaDoh.isNotEmpty()) return viaDoh
            }
            return systemAnswers
        }
    }

    private fun isPrivateOrSynthetic(address: InetAddress): Boolean {
        if (address.isAnyLocalAddress || address.isLoopbackAddress || address.isLinkLocalAddress || address.isSiteLocalAddress) return true
        val bytes = address.address
        if (bytes.size == 4) {
            val a = bytes[0].toInt() and 0xff
            val b = bytes[1].toInt() and 0xff
            return a == 10 || a == 127 || (a == 169 && b == 254) ||
                (a == 172 && b in 16..31) || (a == 192 && b == 168) ||
                (a == 100 && b in 64..127)
        }
        return false
    }

    private fun lookupViaDoh(hostname: String): List<InetAddress> {
        val dohClient = OkHttpClient.Builder()
            .connectTimeout(5, TimeUnit.SECONDS)
            .readTimeout(5, TimeUnit.SECONDS)
            .callTimeout(6, TimeUnit.SECONDS)
            .followRedirects(true)
            .followSslRedirects(true)
            .build()
        val encoded = java.net.URLEncoder.encode(hostname, "UTF-8")
        for (endpoint in dohEndpoints) {
            try {
                val request = Request.Builder()
                    .url("$endpoint?name=$encoded&type=A")
                    .header("Accept", "application/dns-json")
                    .get()
                    .build()
                dohClient.newCall(request).execute().use { response ->
                    if (!response.isSuccessful) return@use
                    val addresses = parseDohAddresses(response.body?.string().orEmpty())
                    if (addresses.isNotEmpty()) return addresses
                }
            } catch (_: Exception) {
                // try the next resolver
            }
        }
        return emptyList()
    }

    private fun parseDohAddresses(payload: String): List<InetAddress> {
        // Google, Cloudflare and Quad9 JSON replies share one shape:
        // {"Status":0,"Answer":[{"name":"...","type":1,"TTL":60,"data":"1.2.3.4"}]}
        if (!payload.contains("\"type\"")) return emptyList()
        val addresses = mutableListOf<InetAddress>()
        for (match in Regex("\"data\"\\s*:\\s*\"([0-9a-fA-F.:]+)\"").findAll(payload)) {
            val literal = match.groupValues[1]
            if (!literal.contains('.') && !literal.contains(':')) continue
            try {
                addresses.add(InetAddress.getByName(literal))
            } catch (_: UnknownHostException) {
                // ignore malformed answer
            }
        }
        return addresses
    }

    private val httpClient: OkHttpClient by lazy {
        val builder = OkHttpClient.Builder()
            .connectTimeout(20, TimeUnit.SECONDS)
            .readTimeout(25, TimeUnit.SECONDS)
            .writeTimeout(25, TimeUnit.SECONDS)
            .dns(bootstrapDns)

        // Pinning is scoped to the API host only. The exit-IP echoes (ipify, icanhazip,
        // ifconfig.me) go through this same client and are fronted by different CAs,
        // so a global pin set would fail them and make a healthy tunnel look degraded.
        if (!BuildConfig.DEBUG) {
            val apiDomain = BuildConfig.API_DOMAIN.trim()
            val pins = BuildConfig.SPKI_PINS
                .split(",")
                .map { it.trim() }
                .filter { it.isNotEmpty() }
                .map { if (it.startsWith("sha256/")) it else "sha256/$it" }

            if (apiDomain.isEmpty() || pins.size < 2) {
                // A pinning misconfiguration must never take the whole client down:
                // the app can still work over TLS with normal certificate validation,
                // and BuildConfig values are verified at build time by Gradle.
                android.util.Log.e("PersiaPing", "Pinning skipped: API_DOMAIN or SPKI_PINS missing")
            } else {
                val pinnerBuilder = CertificatePinner.Builder()
                for (pin in pins) {
                    pinnerBuilder.add(apiDomain, pin)
                }
                builder.certificatePinner(pinnerBuilder.build())
            }
        }
        builder.build()
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        EventChannel(flutterEngine.dartExecutor.binaryMessenger, VPN_EVENTS_CHANNEL)
            .setStreamHandler(object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    vpnEventSink = events
                    val listener: (Map<String, Any?>) -> Unit = { payload ->
                        mainHandler.post { vpnEventSink?.success(payload) }
                    }
                    streamListener = listener
                    PersiaVpnService.addStateListener(listener)
                    mainHandler.post { events?.success(PersiaVpnService.currentSnapshot()) }
                }

                override fun onCancel(arguments: Any?) {
                    streamListener?.let { PersiaVpnService.removeStateListener(it) }
                    streamListener = null
                    vpnEventSink = null
                }
            })

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "httpRequest" -> handleHttpRequest(call.arguments as? Map<*, *>, result)
                    "downloadBytes" -> handleDownloadBytes(call.arguments as? Map<*, *>, result)
                    "requestIntegrityToken" -> {
                        val nonce = call.argument<String>("nonce") ?: ""
                        requestIntegrityToken(nonce, result)
                    }
                    "getRiskSignals" -> result.success(collectRiskSignals())
                    "getHardwareDeviceId" -> result.success(hardwareDeviceId())
                    "getAppVersion" -> result.success(
                        mapOf(
                            "versionName" to BuildConfig.VERSION_NAME,
                            "versionCode" to BuildConfig.VERSION_CODE,
                            "isDebug" to BuildConfig.DEBUG,
                            "pinningEnabled" to !BuildConfig.DEBUG,
                            "coreEngine" to "sing-box",
                            "coreVersion" to PersiaVpnService.getCoreVersion()
                        )
                    )
                    "connectVpn" -> {
                        @Suppress("UNCHECKED_CAST")
                        val args = (call.arguments as? Map<String, Any?>) ?: emptyMap()
                        prepareAndConnectVpn(args, result)
                    }
                    "disconnectVpn" -> {
                        val intent = Intent(this, PersiaVpnService::class.java).apply {
                            action = PersiaVpnService.ACTION_DISCONNECT
                        }
                        startService(intent)
                        result.success(mapOf("connected" to false, "state" to "disconnected"))
                    }
                    "markVpnVerified" -> {
                        if (PersiaVpnService.isRunning) {
                            val intent = Intent(this, PersiaVpnService::class.java).apply {
                                action = PersiaVpnService.ACTION_MARK_VERIFIED
                                putExtra(
                                    PersiaVpnService.EXTRA_SERVER_NAME,
                                    call.argument<String>("serverName") ?: ""
                                )
                            }
                            startService(intent)
                        }
                        result.success(null)
                    }
                    "getVpnStatus" -> result.success(PersiaVpnService.currentSnapshot())
                    else -> result.notImplemented()
                }
            }
    }

    /**
     * Stable per-device identifier that survives an app reinstall.
     *
     * The app used to keep its device id in secure storage, which Android wipes on
     * uninstall — so reinstalling the same phone looked like a brand new device and
     * hit the device cap. ANDROID_ID (Settings.Secure) is per app-signing-key +
     * user + device, not a hardware serial, and is unchanged across reinstalls.
     */
    private fun hardwareDeviceId(): String? {
        return runCatching {
            Settings.Secure.getString(contentResolver, Settings.Secure.ANDROID_ID)
                ?.takeIf { it.isNotBlank() }
        }.getOrNull()
    }

    private fun handleHttpRequest(args: Map<*, *>?, result: MethodChannel.Result) {
        if (args == null) {
            result.error("INVALID_ARGS", "Missing HTTP request arguments", null)
            return
        }
        val method = (args["method"] as? String ?: "GET").uppercase()
        val url = args["url"] as? String ?: run {
            result.error("INVALID_URL", "Missing URL", null)
            return
        }
        val body = args["body"] as? String
        val headersMap = (args["headers"] as? Map<*, *>)?.entries?.associate {
            it.key.toString() to (it.value?.toString() ?: "")
        } ?: emptyMap()

        ioExecutor.execute {
            try {
                val parsed = URI(url)
                if (!BuildConfig.DEBUG && parsed.scheme?.lowercase() != "https") {
                    runOnUiThread {
                        result.error("INSECURE_SCHEME", "Release builds require HTTPS", null)
                    }
                    return@execute
                }

                val headersBuilder = Headers.Builder()
                headersMap.forEach { (k, v) -> headersBuilder.add(k, v) }

                val reqBuilder = Request.Builder()
                    .url(url)
                    .headers(headersBuilder.build())

                if (method == "POST" || method == "PUT" || method == "PATCH") {
                    val mediaType = "application/json; charset=utf-8".toMediaType()
                    reqBuilder.method(method, (body ?: "{}").toRequestBody(mediaType))
                } else if (method == "DELETE") {
                    if (body != null) {
                        val mediaType = "application/json; charset=utf-8".toMediaType()
                        reqBuilder.delete(body.toRequestBody(mediaType))
                    } else {
                        reqBuilder.delete()
                    }
                } else {
                    reqBuilder.get()
                }

                httpClient.newCall(reqBuilder.build()).execute().use { response ->
                    val responseBody = response.body?.string() ?: ""
                    val payload = mapOf(
                        "statusCode" to response.code,
                        "body" to responseBody
                    )
                    runOnUiThread { result.success(payload) }
                }
            } catch (e: Exception) {
                runOnUiThread {
                    result.error("HTTP_ERROR", e.message ?: "Network error", e.javaClass.simpleName)
                }
            }
        }
    }

    private fun handleDownloadBytes(args: Map<*, *>?, result: MethodChannel.Result) {
        val url = args?.get("url") as? String ?: run {
            result.error("INVALID_URL", "Missing URL", null)
            return
        }
        val headersMap = (args["headers"] as? Map<*, *>)?.entries?.associate {
            it.key.toString() to (it.value?.toString() ?: "")
        } ?: emptyMap()

        ioExecutor.execute {
            try {
                val parsed = URI(url)
                if (!BuildConfig.DEBUG && parsed.scheme?.lowercase() != "https") {
                    runOnUiThread {
                        result.error("INSECURE_SCHEME", "Release builds require HTTPS", null)
                    }
                    return@execute
                }
                val headersBuilder = Headers.Builder()
                headersMap.forEach { (k, v) -> headersBuilder.add(k, v) }
                val request = Request.Builder()
                    .url(url)
                    .headers(headersBuilder.build())
                    .get()
                    .build()

                httpClient.newCall(request).execute().use { response ->
                    var totalBytes = 0L
                    val stream = response.body?.byteStream()
                    if (stream != null) {
                        val buffer = ByteArray(16384)
                        while (true) {
                            val read = stream.read(buffer)
                            if (read <= 0) break
                            totalBytes += read
                        }
                    }
                    val payload = mapOf(
                        "statusCode" to response.code,
                        "bytes" to totalBytes
                    )
                    runOnUiThread { result.success(payload) }
                }
            } catch (e: Exception) {
                runOnUiThread {
                    result.error("HTTP_ERROR", e.message ?: "Download error", e.javaClass.simpleName)
                }
            }
        }
    }

    private fun requestIntegrityToken(nonce: String, result: MethodChannel.Result) {
        if (nonce.isBlank()) {
            result.success(mapOf("available" to false, "token" to null, "reason" to "empty_nonce"))
            return
        }
        try {
            val manager = IntegrityManagerFactory.create(applicationContext)
            val request = IntegrityTokenRequest.builder()
                .setNonce(nonce)
                .build()
            manager.requestIntegrityToken(request)
                .addOnSuccessListener { response ->
                    result.success(
                        mapOf(
                            "available" to true,
                            "token" to response.token(),
                            "reason" to "ok"
                        )
                    )
                }
                .addOnFailureListener { err ->
                    result.success(
                        mapOf(
                            "available" to false,
                            "token" to null,
                            "reason" to (err.message ?: err.javaClass.simpleName)
                        )
                    )
                }
        } catch (e: Exception) {
            result.success(
                mapOf(
                    "available" to false,
                    "token" to null,
                    "reason" to (e.message ?: "integrity_unavailable")
                )
            )
        }
    }

    private fun collectRiskSignals(): Map<String, Boolean> {
        val suPaths = listOf(
            "/system/bin/su",
            "/system/xbin/su",
            "/sbin/su",
            "/system/app/Superuser.apk",
            "/data/local/xbin/su"
        )
        val rooted = suPaths.any { File(it).exists() } ||
            (Build.TAGS?.contains("test-keys") == true)
        val emulator = Build.FINGERPRINT.startsWith("generic") ||
            Build.FINGERPRINT.lowercase().contains("vbox") ||
            Build.MODEL.contains("Emulator") ||
            Build.MODEL.contains("Android SDK built for x86") ||
            Build.MANUFACTURER.contains("Genymotion") ||
            Build.HARDWARE.contains("ranchu") ||
            Build.HARDWARE.contains("goldfish")
        val adbEnabled = try {
            Settings.Global.getInt(contentResolver, Settings.Global.ADB_ENABLED, 0) == 1
        } catch (_: Exception) {
            false
        }
        val debuggerAttached = Debug.isDebuggerConnected() || Debug.waitingForDebugger() || adbEnabled
        val hookingDetected = listOf(
            "/data/local/tmp/frida-server",
            "/system/framework/XposedBridge.jar",
            "/sbin/.magisk"
        ).any { File(it).exists() }

        return mapOf(
            "is_rooted" to rooted,
            "is_emulator" to emulator,
            "is_debugger_attached" to debuggerAttached,
            "is_hooking_detected" to hookingDetected
        )
    }

    private fun prepareAndConnectVpn(args: Map<String, Any?>, result: MethodChannel.Result) {
        val configJson = args["configJson"] as? String
        if (configJson.isNullOrBlank()) {
            result.success(
                mapOf(
                    "connected" to false,
                    "state" to "error",
                    "errorCode" to "EMPTY_CONFIG",
                    "errorMessage" to "No sing-box tunnel configuration was provided."
                )
            )
            return
        }

        val intent = VpnService.prepare(this)
        if (intent != null) {
            pendingVpnResult = result
            pendingVpnArgs = args
            @Suppress("DEPRECATION")
            startActivityForResult(intent, VPN_PERMISSION_REQUEST_CODE)
        } else {
            startVpnAndAwaitRealOutcome(args, result)
        }
    }

    @Deprecated("Deprecated in Java")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode == VPN_PERMISSION_REQUEST_CODE) {
            val cb = pendingVpnResult
            val args = pendingVpnArgs ?: emptyMap()
            pendingVpnResult = null
            pendingVpnArgs = null
            if (resultCode == Activity.RESULT_OK && cb != null) {
                startVpnAndAwaitRealOutcome(args, cb)
            } else {
                cb?.success(
                    mapOf(
                        "connected" to false,
                        "state" to "error",
                        "denied" to true,
                        "errorCode" to "VPN_PERMISSION_DENIED",
                        "errorMessage" to "VPN permission was declined by the user."
                    )
                )
            }
        }
    }

    private fun startVpnAndAwaitRealOutcome(
        args: Map<String, Any?>,
        result: MethodChannel.Result
    ) {
        val completed = AtomicBoolean(false)
        lateinit var oneShotListener: (Map<String, Any?>) -> Unit

        val timeoutRunnable = Runnable {
            if (completed.compareAndSet(false, true)) {
                PersiaVpnService.removeStateListener(oneShotListener)
                val stopIntent = Intent(this, PersiaVpnService::class.java).apply {
                    action = PersiaVpnService.ACTION_DISCONNECT
                }
                runCatching { startService(stopIntent) }
                result.success(
                    mapOf(
                        "connected" to false,
                        "state" to "error",
                        "errorCode" to "CONNECT_TIMEOUT",
                        "errorMessage" to "Timed out waiting for sing-box tunnel startup."
                    )
                )
            }
        }

        oneShotListener = { payload ->
            val state = payload["state"] as? String
            if (state == "connected" || state == "error") {
                if (completed.compareAndSet(false, true)) {
                    mainHandler.removeCallbacks(timeoutRunnable)
                    PersiaVpnService.removeStateListener(oneShotListener)
                    mainHandler.post { result.success(payload) }
                }
            }
        }

        PersiaVpnService.addStateListener(oneShotListener)
        mainHandler.postDelayed(timeoutRunnable, CONNECT_TIMEOUT_MS)

        val serviceIntent = Intent(this, PersiaVpnService::class.java).apply {
            action = PersiaVpnService.ACTION_CONNECT
            putExtra(PersiaVpnService.EXTRA_SERVER_NAME, args["serverName"] as? String ?: "Persia Ping")
            putExtra(PersiaVpnService.EXTRA_CONFIG_JSON, args["configJson"] as? String ?: "")
        }
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                startForegroundService(serviceIntent)
            } else {
                startService(serviceIntent)
            }
        } catch (e: Exception) {
            if (completed.compareAndSet(false, true)) {
                mainHandler.removeCallbacks(timeoutRunnable)
                PersiaVpnService.removeStateListener(oneShotListener)
                result.success(
                    mapOf(
                        "connected" to false,
                        "state" to "error",
                        "errorCode" to "SERVICE_START_FAILED",
                        "errorMessage" to (e.message ?: "Failed to start foreground VPN service")
                    )
                )
            }
        }
    }

    override fun onDestroy() {
        streamListener?.let { PersiaVpnService.removeStateListener(it) }
        streamListener = null
        super.onDestroy()
    }
}

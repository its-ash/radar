package com.itsash.airscope

import android.content.Intent
import android.location.LocationManager
import android.net.wifi.WifiManager
import android.os.Build
import android.provider.Settings
import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import java.net.InetAddress
import java.util.concurrent.Executors

class MainActivity : FlutterActivity() {
    private var scanHandler: ScanStreamHandler? = null
    private var connectionHandler: ConnectionStreamHandler? = null
    private val io = Executors.newFixedThreadPool(32)
    private var lock: WifiManager.MulticastLock? = null
    private val nsdBrowsers = mutableSetOf<NsdBrowser>()

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val messenger = flutterEngine.dartExecutor.binaryMessenger
        val wifi = WifiReader(applicationContext)

        MethodChannel(messenger, "$CHANNEL/wifi").setMethodCallHandler { call, result ->
            when (call.method) {
                "isWifiEnabled" -> result.success(wifi.wifiManager.isWifiEnabled)
                "isLocationEnabled" -> result.success(isLocationEnabled())
                "startScan" -> result.success(wifi.startScan())
                "scanResults" -> result.success(wifi.scanResults())
                "openLocationSettings" -> {
                    startActivity(Intent(Settings.ACTION_LOCATION_SOURCE_SETTINGS))
                    result.success(null)
                }
                "openWifiSettings" -> {
                    startActivity(Intent(Settings.ACTION_WIFI_SETTINGS))
                    result.success(null)
                }
                "keepScreenOn" -> {
                    if (call.arguments as? Boolean == true) {
                        window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                    } else {
                        window.clearFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                    }
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }

        MethodChannel(messenger, "$CHANNEL/net").setMethodCallHandler { call, result ->
            when (call.method) {
                "networkInfo" -> io.execute {
                    val m = try { NetInfoReader.read(this)?.toMap() } catch (_: Exception) { null }
                    runOnUiThread { result.success(m) }
                }
                "multicast" -> {
                    setMulticast(call.arguments as? Boolean ?: false)
                    result.success(null)
                }
                "ping" -> {
                    val ip = call.argument<String>("ip")
                    val timeout = call.argument<Int>("timeout") ?: 400
                    io.execute {
                        var ms = -1.0
                        try {
                            val t0 = System.nanoTime()
                            if (InetAddress.getByName(ip).isReachable(timeout)) {
                                ms = (System.nanoTime() - t0) / 1_000_000.0
                            }
                        } catch (_: Exception) {
                        }
                        runOnUiThread { result.success(ms) }
                    }
                }
                "nsd" -> {
                    val types = call.argument<List<String>>("types") ?: emptyList()
                    val duration = (call.argument<Int>("duration") ?: 5000).toLong()
                    val browser = NsdBrowser(this)
                    nsdBrowsers.add(browser)
                    browser.browse(types, duration) { hits ->
                        nsdBrowsers.remove(browser)
                        result.success(hits)
                    }
                }
                "watch" -> {
                    NetWatch.configure(
                        this,
                        call.argument<Boolean>("enabled") ?: false,
                        call.argument<Int>("interval") ?: 60,
                        call.argument<String>("key") ?: "",
                        call.argument<List<String>>("known") ?: emptyList(),
                    )
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }

        scanHandler?.onCancel(null)
        connectionHandler?.onCancel(null)
        val scan = ScanStreamHandler(applicationContext, wifi).also { scanHandler = it }
        val connection = ConnectionStreamHandler(wifi).also { connectionHandler = it }
        EventChannel(messenger, "$CHANNEL/scan").setStreamHandler(scan)
        EventChannel(messenger, "$CHANNEL/connection").setStreamHandler(connection)
    }

    @Suppress("DEPRECATION")
    private fun setMulticast(on: Boolean) {
        try {
            if (on) {
                if (lock == null) {
                    val wm = applicationContext.getSystemService(WIFI_SERVICE) as WifiManager
                    lock = wm.createMulticastLock("radar").apply { setReferenceCounted(false) }
                }
                lock?.acquire()
            } else {
                lock?.release()
            }
        } catch (_: Exception) {
        }
    }

    override fun onDestroy() {
        scanHandler?.onCancel(null)
        connectionHandler?.onCancel(null)
        scanHandler = null
        connectionHandler = null
        for (browser in nsdBrowsers.toList()) {
            browser.stop()
        }
        nsdBrowsers.clear()
        io.shutdownNow()
        setMulticast(false)
        super.onDestroy()
    }

    private fun isLocationEnabled(): Boolean {
        val lm = getSystemService(LOCATION_SERVICE) as LocationManager
        return if (Build.VERSION.SDK_INT >= 28) {
            lm.isLocationEnabled
        } else {
            @Suppress("DEPRECATION")
            lm.isProviderEnabled(LocationManager.GPS_PROVIDER) ||
                lm.isProviderEnabled(LocationManager.NETWORK_PROVIDER)
        }
    }

    private companion object {
        const val CHANNEL = "com.itsash.airscope"
    }
}

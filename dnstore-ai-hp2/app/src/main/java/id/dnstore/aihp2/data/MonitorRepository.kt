package id.dnstore.aihp2.data

import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import java.io.IOException
import java.net.HttpURLConnection
import java.net.InetSocketAddress
import java.net.Socket
import java.net.URL

data class CheckResult(
    val name: String,
    val ok: Boolean,
    val detail: String,
    val latencyMs: Long = 0
)

data class HostStats(
    val uptime: String = "-",
    val load: String = "-",
    val memory: String = "-",
    val disk: String = "-",
    val raw: String = ""
)

/** TCP / HTTP probes + SSH-based host stats. All checks run on demand; no polling in background unless the user enables auto-refresh. */
class MonitorRepository(private val settings: AppSettings) {

    private val ssh = SshRepository(settings)

    fun tcpCheck(name: String, host: String, port: Int, timeoutMs: Int = 3000): CheckResult {
        val start = System.currentTimeMillis()
        return try {
            Socket().use { s ->
                s.connect(InetSocketAddress(host, port), timeoutMs)
            }
            CheckResult(name, true, "$host:$port terbuka", System.currentTimeMillis() - start)
        } catch (e: IOException) {
            CheckResult(name, false, "$host:$port tidak menjawab: ${e.message}", System.currentTimeMillis() - start)
        }
    }

    fun httpCheck(name: String, url: String, timeoutMs: Int = 8000): CheckResult {
        val start = System.currentTimeMillis()
        return try {
            val conn = (URL(url).openConnection() as HttpURLConnection).apply {
                connectTimeout = timeoutMs
                readTimeout = timeoutMs
                requestMethod = "GET"
                instanceFollowRedirects = false
            }
            val code = conn.responseCode
            conn.disconnect()
            // ttyd answers 401 (needs Basic auth) — that still proves the tunnel is alive.
            val ok = code in 200..499
            CheckResult(name, ok, "HTTP $code", System.currentTimeMillis() - start)
        } catch (e: IOException) {
            CheckResult(name, false, "Tidak menjawab: ${e.message}", System.currentTimeMillis() - start)
        }
    }

    suspend fun hostStats(): Result<HostStats> = withContext(Dispatchers.IO) {
        ssh.exec(ssh.termuxTarget(), "uptime; echo ---; free -m | head -n 2; echo ---; df -h ~ | tail -n 1")
            .map { raw ->
                val parts = raw.split("---")
                HostStats(
                    uptime = parts.getOrNull(0)?.trim().orEmpty(),
                    memory = parts.getOrNull(1)?.trim()?.replace("\n", " ") ?: "-",
                    disk = parts.getOrNull(2)?.trim() ?: "-",
                    raw = raw
                )
            }
    }

    /** One full sweep: SSH ports, tunnel domains. Run on refresh. */
    suspend fun sweep(): List<CheckResult> = withContext(Dispatchers.IO) {
        val host = settings.hp1Host
        listOf(
            tcpCheck("SSH Termux 8022", host, 8022),
            tcpCheck("SSH Ubuntu 2222", host, 2222),
            httpCheck("hp.dnstoreid.app", "https://hp.dnstoreid.app/"),
            httpCheck("hermes-hp.dnstoreid.app", "https://hermes-hp.dnstoreid.app/api/health"),
            httpCheck("rout-hp.dnstoreid.app", "https://rout-hp.dnstoreid.app/"),
            httpCheck("cmd-hp.dnstoreid.app", "https://cmd-hp.dnstoreid.app/")
        )
    }
}

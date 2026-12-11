package id.dnstore.aihp2.ui.monitor

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.material3.Button
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.unit.dp
import id.dnstore.aihp2.data.CheckResult
import id.dnstore.aihp2.data.HostStats
import id.dnstore.aihp2.data.MonitorRepository
import id.dnstore.aihp2.ui.components.GradientHeader
import id.dnstore.aihp2.ui.components.ShimmerBar
import id.dnstore.aihp2.ui.components.StatusCard
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch

/** Monitoring tab: TCP + HTTP sweep, host stats via SSH, auto-refresh optional. */
@Composable
fun MonitorScreen() {
    val context = LocalContext.current
    val repo = remember { MonitorRepository(id.dnstore.aihp2.data.AppSettings(context)) }
    val settings = remember { id.dnstore.aihp2.data.AppSettings(context) }
    val scope = rememberCoroutineScope()

    var checks by remember { mutableStateOf<List<CheckResult>>(emptyList()) }
    var stats by remember { mutableStateOf<HostStats?>(null) }
    var loading by remember { mutableStateOf(false) }
    var lastRun by remember { mutableStateOf("") }

    fun refresh() {
        scope.launch {
            loading = true
            checks = repo.sweep()
            repo.hostStats().onSuccess { stats = it }.onFailure { stats = null }
            lastRun = java.text.SimpleDateFormat("HH:mm:ss", java.util.Locale("id")).format(java.util.Date())
            loading = false
        }
    }

    LaunchedEffect(Unit) { refresh() }

    // Auto-refresh ringan sesuai pengaturan (default 30 dtk). Berhenti saat layar ditinggal — LaunchedEffect ini ikut lifecycle composable.
    val autoSec = settings.autoRefreshMonitorSec
    LaunchedEffect(autoSec) {
        if (autoSec > 0) {
            while (true) {
                delay(autoSec * 1000L)
                refresh()
            }
        }
    }

    Column(Modifier.fillMaxSize()) {
        GradientHeader("Monitoring HP 1", "Status VPS, tunnel, dan host — diperbarui tiap refresh")
        LazyColumn(
            Modifier.fillMaxSize().padding(16.dp),
            verticalArrangement = Arrangement.spacedBy(12.dp)
        ) {
            item {
                Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                    Button(onClick = ::refresh, enabled = !loading, modifier = Modifier.weight(1f)) {
                        Text(if (loading) "Mengecek…" else "Refresh Sekarang")
                    }
                    OutlinedButton(onClick = { checks = emptyList(); stats = null }, modifier = Modifier.weight(1f)) {
                        Text("Reset")
                    }
                }
                if (lastRun.isNotBlank()) {
                    Spacer(Modifier.height(6.dp))
                    Text("Terakhir dicek: $lastRun • Host: ${settings.hp1Host}", style = MaterialTheme.typography.labelMedium)
                }
            }
            if (loading && checks.isEmpty()) {
                item { ShimmerBar() }
                item { ShimmerBar() }
                item { ShimmerBar() }
            }
            items(checks) { c ->
                StatusCard(
                    title = c.name,
                    value = if (c.ok) "Online" else "Offline",
                    detail = "${c.detail} • ${c.latencyMs} ms",
                    ok = c.ok
                )
            }
            item {
                Text("Statistik host (via SSH Termux)", style = MaterialTheme.typography.titleLarge)
            }
            item {
                StatusCard(
                    title = "Uptime & Load",
                    value = stats?.uptime?.take(60) ?: "-",
                    detail = stats?.raw?.take(300) ?: "Belum ada data — refresh dulu.",
                    ok = stats?.uptime?.isNotBlank()
                )
            }
            item {
                StatusCard(
                    title = "Memori",
                    value = stats?.memory ?: "-",
                    detail = "free -m di HP 1",
                    ok = null
                )
            }
            item {
                StatusCard(
                    title = "Disk",
                    value = stats?.disk ?: "-",
                    detail = "df -h di HP 1",
                    ok = null
                )
            }
            item {
                Text(
                    "Catatan: HTTP 401 di hp.dnstoreid.app itu NORMAL — ttyd minta login web. " +
                        "Yang penting tunnel-nya menjawab, bukan kode 200.",
                    style = MaterialTheme.typography.bodyMedium,
                    color = MaterialTheme.colorScheme.onSurfaceVariant
                )
            }
        }
    }
}

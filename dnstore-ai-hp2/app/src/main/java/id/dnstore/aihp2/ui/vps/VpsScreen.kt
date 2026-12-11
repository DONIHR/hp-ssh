package id.dnstore.aihp2.ui.vps

import android.content.ClipData
import android.content.ClipboardManager
import android.content.Context
import android.content.Intent
import android.net.Uri
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.material3.Button
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.unit.dp
import id.dnstore.aihp2.data.AppSettings
import id.dnstore.aihp2.ui.components.GradientHeader
import id.dnstore.aihp2.ui.components.StatusCard

/** VPS tab — panel kontrol HP 1 (diadaptasi dari proyek hp-vps-app HP 1). */
@Composable
fun VpsScreen() {
    val context = LocalContext.current
    val settings = remember { AppSettings(context) }
    var note by remember { mutableStateOf("") }

    fun copyTermiusCommand() {
        val text = "Host: ${settings.hp1Host}  Port: 8022  User: ${settings.termuxUser}"
        val cm = context.getSystemService(Context.CLIPBOARD_SERVICE) as ClipboardManager
        cm.setPrimaryClip(ClipData.newPlainText("Termius HP 1", text))
        note = "Perintah Termius disalin: $text"
    }

    fun openTermux() {
        val intent = context.packageManager.getLaunchIntentForPackage("com.termux")
        if (intent != null) context.startActivity(intent)
        else note = "Termux belum terinstall di HP ini — tab ini untuk HP 1, jalankan dari HP 1 atau lewat Terminal."
    }

    fun runStartVpsViaTermuxApi() {
        // Termux:API RUN_COMMAND — hanya berfungsi di HP 1 yang punya Termux:API.
        val intent = Intent("com.termux.RUN_COMMAND").apply {
            setClassName("com.termux.api", "com.termux.api.RunCommandService")
            putExtra("com.termux.execute.command", "bash ~/start-vps.sh")
            putExtra("com.termux.execute.background", false)
        }
        try {
            context.startService(intent)
            note = "Perintah start-vps dikirim ke Termux:API (hanya jalan di HP 1)."
        } catch (_: Exception) {
            note = "Termux:API tidak ditemukan di HP ini. Jalankan manual di HP 1: bash ~/start-vps.sh"
        }
    }

    Column(Modifier.fillMaxSize()) {
        GradientHeader("VPS HP 1", "Panel kontrol server HP 1 — domain hp.dnstoreid.app")
        LazyColumn(
            Modifier.fillMaxSize().padding(16.dp),
            verticalArrangement = Arrangement.spacedBy(12.dp)
        ) {
            item {
                StatusCard(
                    title = "HP 1 — Termux SSH",
                    value = settings.hp1Host,
                    detail = "Port 8022 • user ${settings.termuxUser} • via Tailscale",
                    ok = true
                )
            }
            item {
                StatusCard(
                    title = "HP 1 — Ubuntu SSH",
                    value = "Port 2222",
                    detail = "User ${settings.ubuntuUser} • di dalam Termux (proot)",
                    ok = true
                )
            }
            item {
                StatusCard(
                    title = "Domain",
                    value = "hp.dnstoreid.app",
                    detail = "Terminal web (ttyd) via Cloudflare Tunnel — bukan SSH Termius",
                    ok = true
                )
            }
            item {
                Button(onClick = ::openTermux, modifier = Modifier.fillMaxWidth()) {
                    Text("Buka Termux")
                }
            }
            item {
                Button(onClick = ::runStartVpsViaTermuxApi, modifier = Modifier.fillMaxWidth()) {
                    Text("Jalankan Start VPS (Termux:API)")
                }
            }
            item {
                OutlinedButton(onClick = ::copyTermiusCommand, modifier = Modifier.fillMaxWidth()) {
                    Text("Salin Perintah Termius")
                }
            }
            item {
                OutlinedButton(
                    onClick = {
                        context.startActivity(Intent(Intent.ACTION_VIEW, Uri.parse("https://hp.dnstoreid.app/")))
                    },
                    modifier = Modifier.fillMaxWidth()
                ) { Text("Buka hp.dnstoreid.app di Browser") }
            }
            item {
                if (note.isNotBlank()) Text(note, style = MaterialTheme.typography.bodyMedium)
                Spacer(Modifier.height(8.dp))
                Text(
                    "Panduan singkat: HP 1 dan HP 2 harus sama-sama login Tailscale. " +
                        "Di HP 2, Termius pakai IP Tailscale HP 1 port 8022. " +
                        "Kalau HP 1 restart, jalankan bash ~/start-vps.sh di Termux HP 1.",
                    style = MaterialTheme.typography.bodyMedium,
                    color = MaterialTheme.colorScheme.onSurfaceVariant
                )
            }
        }
    }
}

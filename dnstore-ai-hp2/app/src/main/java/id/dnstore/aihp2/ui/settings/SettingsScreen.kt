package id.dnstore.aihp2.ui.settings

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.material3.Button
import androidx.compose.material3.FilterChip
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.Slider
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.input.KeyboardType
import androidx.compose.ui.text.input.PasswordVisualTransformation
import androidx.compose.ui.unit.dp
import id.dnstore.aihp2.data.AppSettings
import id.dnstore.aihp2.ui.components.GradientHeader

/** Settings tab — provider, host, appearance, data, about, guides. */
@Composable
fun SettingsScreen(
    onOpenProvider: () -> Unit,
    onClearHistory: () -> Unit,
    darkMode: String,
    onDarkModeChange: (String) -> Unit
) {
    val context = LocalContext.current
    val settings = remember { AppSettings(context) }

    var hp1Host by remember { mutableStateOf(settings.hp1Host) }
    var termuxUser by remember { mutableStateOf(settings.termuxUser) }
    var termuxPass by remember { mutableStateOf(settings.termuxPassword) }
    var ubuntuUser by remember { mutableStateOf(settings.ubuntuUser) }
    var ubuntuPass by remember { mutableStateOf(settings.ubuntuPassword) }
    var fontScale by remember { mutableStateOf(settings.fontScale) }
    var saved by remember { mutableStateOf("") }

    Column(Modifier.fillMaxSize()) {
        GradientHeader("Pengaturan", "Semua kendali Dnstore AI di satu tempat")
        LazyColumn(
            Modifier.fillMaxSize().padding(16.dp),
            verticalArrangement = Arrangement.spacedBy(14.dp)
        ) {
            item {
                Text("Provider AI", style = MaterialTheme.typography.titleLarge)
                Spacer(Modifier.height(6.dp))
                Button(onClick = onOpenProvider, modifier = Modifier.fillMaxWidth()) {
                    Text("Buka Pengaturan Provider AI")
                }
            }
            item {
                Text("Host HP 1", style = MaterialTheme.typography.titleLarge)
                OutlinedTextField(
                    value = hp1Host, onValueChange = { hp1Host = it },
                    label = { Text("IP Tailscale HP 1") }, modifier = Modifier.fillMaxWidth(), singleLine = true
                )
                OutlinedTextField(
                    value = termuxUser, onValueChange = { termuxUser = it },
                    label = { Text("User Termux") }, modifier = Modifier.fillMaxWidth(), singleLine = true
                )
                OutlinedTextField(
                    value = termuxPass, onValueChange = { termuxPass = it },
                    label = { Text("Password Termux") }, modifier = Modifier.fillMaxWidth(), singleLine = true,
                    visualTransformation = PasswordVisualTransformation(),
                    keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Password)
                )
                OutlinedTextField(
                    value = ubuntuUser, onValueChange = { ubuntuUser = it },
                    label = { Text("User Ubuntu") }, modifier = Modifier.fillMaxWidth(), singleLine = true
                )
                OutlinedTextField(
                    value = ubuntuPass, onValueChange = { ubuntuPass = it },
                    label = { Text("Password Ubuntu") }, modifier = Modifier.fillMaxWidth(), singleLine = true,
                    visualTransformation = PasswordVisualTransformation(),
                    keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Password)
                )
                Spacer(Modifier.height(8.dp))
                Button(
                    onClick = {
                        settings.hp1Host = hp1Host
                        settings.termuxUser = termuxUser
                        settings.termuxPassword = termuxPass
                        settings.ubuntuUser = ubuntuUser
                        settings.ubuntuPassword = ubuntuPass
                        saved = "Host HP 1 tersimpan (lokal, terenkripsi untuk password)."
                    },
                    modifier = Modifier.fillMaxWidth()
                ) { Text("Simpan Host HP 1") }
                if (saved.isNotBlank()) Text(saved, style = MaterialTheme.typography.bodyMedium)
            }
            item {
                Text("Tampilan", style = MaterialTheme.typography.titleLarge)
                Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                    for ((label, value) in listOf("Sistem" to "system", "Gelap" to "dark", "Terang" to "light")) {
                        FilterChip(
                            selected = darkMode == value,
                            onClick = { onDarkModeChange(value) },
                            label = { Text(label) }
                        )
                    }
                }
                Text("Ukuran font: ${String.format("%.1f", fontScale)}x", style = MaterialTheme.typography.bodyMedium)
                Slider(
                    value = fontScale,
                    onValueChange = { fontScale = it; settings.fontScale = it },
                    valueRange = 0.85f..1.3f, steps = 4
                )
            }
            item {
                Text("Data", style = MaterialTheme.typography.titleLarge)
                OutlinedButton(
                    onClick = onClearHistory,
                    modifier = Modifier.fillMaxWidth()
                ) { Text("Hapus Riwayat Chat") }
            }
            item {
                Text("Panduan Tailscale + Termius", style = MaterialTheme.typography.titleLarge)
                Text(
                    "1) Install Tailscale di HP 1 dan HP 2, login akun yang sama.\n" +
                        "2) Di Termux HP 1 jalankan installer, lalu sshd di port 8022.\n" +
                        "3) Di HP 2, Termius: host = IP Tailscale HP 1, port 8022, user Termux.\n" +
                        "4) Domain hp.dnstoreid.app hanya untuk terminal web di browser, " +
                        "bukan untuk Termius langsung.",
                    style = MaterialTheme.typography.bodyMedium
                )
            }
            item {
                Text("Tentang Dnstore AI v1.0.0", style = MaterialTheme.typography.titleLarge)
                Text(
                    "Dnstore AI adalah client di HP 2. Server tetap HP 1 lewat Tailscale; " +
                        "tanpa Tailscale + sshd HP 1, Terminal dan Monitoring tidak jalan. " +
                        "Tanpa API key provider sendiri, AI Agent tidak jalan. " +
                        "Key dan password hanya tersimpan di HP 2 ini, terenkripsi. " +
                        "Tidak ada server Muse atau Meta di belakang app ini — nama dan " +
                        "tampilan dibuat sendiri, terinspirasi Material 3 Expressive dan " +
                        "percakapan ala aplikasi chat modern, bukan tiruan merek apa pun.",
                    style = MaterialTheme.typography.bodyMedium,
                    color = MaterialTheme.colorScheme.onSurfaceVariant
                )
                Spacer(Modifier.height(24.dp))
            }
        }
    }
}

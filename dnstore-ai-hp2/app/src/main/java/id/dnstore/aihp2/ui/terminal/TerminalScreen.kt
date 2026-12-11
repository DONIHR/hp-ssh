package id.dnstore.aihp2.ui.terminal

import androidx.compose.foundation.background
import androidx.compose.foundation.horizontalScroll
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.Button
import androidx.compose.material3.FilterChip
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.unit.dp
import id.dnstore.aihp2.ui.components.GradientHeader

/** Terminal tab — SSH client ke HP 1 via sshj. Bukan emulator PTY penuh: satu perintah = satu exec channel, output ditampilkan di log. */
@Composable
fun TerminalScreen(viewModel: TerminalViewModel) {
    val log by viewModel.log.collectAsState()
    val busy by viewModel.busy.collectAsState()
    val target by viewModel.target.collectAsState()
    var input by remember { mutableStateOf("") }
    val scroll = rememberScrollState()

    Column(Modifier.fillMaxSize()) {
        GradientHeader("Terminal HP 1", "SSH langsung ke HP 1 lewat Tailscale")
        Column(Modifier.padding(16.dp)) {
            Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                FilterChip(
                    selected = target == "termux",
                    onClick = { viewModel.setTarget("termux") },
                    label = { Text("Termux :8022") }
                )
                FilterChip(
                    selected = target == "ubuntu",
                    onClick = { viewModel.setTarget("ubuntu") },
                    label = { Text("Ubuntu :2222") }
                )
            }
            Spacer(Modifier.height(8.dp))
            Text(
                "Target: " + if (target == "termux") "Termux (u0_a322) — port 8022"
                else "Ubuntu (doni) — port 2222, lewat Termux",
                style = MaterialTheme.typography.bodyMedium
            )
            Text(
                "Fingerprint host ditampilkan di log pertama kali. Password SSH " +
                    "diambil dari Pengaturan dan tidak pernah ditulis di layar.",
                style = MaterialTheme.typography.labelMedium,
                color = MaterialTheme.colorScheme.onSurfaceVariant
            )
            Spacer(Modifier.height(10.dp))
            Column(
                Modifier
                    .fillMaxWidth()
                    .weight(1f)
                    .background(Color(0xFF0B0B18), RoundedCornerShape(20.dp))
                    .verticalScroll(scroll)
                    .padding(14.dp)
            ) {
                Text(
                    if (log.isBlank()) "\$ — ketik perintah di bawah, atau pakai tombol cepat." else log,
                    color = Color(0xFFD6F5C8),
                    fontFamily = FontFamily.Monospace,
                    style = MaterialTheme.typography.bodyMedium
                )
            }
            Spacer(Modifier.height(10.dp))
            Row(horizontalArrangement = Arrangement.spacedBy(6.dp), modifier = Modifier.horizontalScroll(rememberScrollState())) {
                for (cmd in viewModel.quickCommands) {
                    OutlinedButton(onClick = { viewModel.run(cmd) }, enabled = !busy) {
                        Text(cmd, fontFamily = FontFamily.Monospace)
                    }
                }
            }
            Spacer(Modifier.height(10.dp))
            Row {
                OutlinedTextField(
                    value = input, onValueChange = { input = it },
                    placeholder = { Text("perintah…") },
                    modifier = Modifier.weight(1f), singleLine = true,
                    shape = RoundedCornerShape(28.dp)
                )
                Spacer(Modifier.height(0.dp))
                Button(
                    onClick = { viewModel.run(input); input = "" },
                    enabled = !busy && input.isNotBlank(),
                    modifier = Modifier.padding(start = 8.dp)
                ) { Text(if (busy) "…" else "Jalan") }
            }
            Spacer(Modifier.height(8.dp))
            OutlinedButton(onClick = { viewModel.clearLog() }, modifier = Modifier.fillMaxWidth()) {
                Text("Bersihkan Log")
            }
        }
    }
}

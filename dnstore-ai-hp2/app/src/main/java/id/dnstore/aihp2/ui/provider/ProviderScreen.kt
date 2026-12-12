package id.dnstore.aihp2.ui.provider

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
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.material3.Button
import androidx.compose.material3.Card
import androidx.compose.material3.CardDefaults
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.Switch
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.input.KeyboardType
import androidx.compose.ui.text.input.PasswordVisualTransformation
import androidx.compose.ui.unit.dp
import id.dnstore.aihp2.data.AiRepository
import id.dnstore.aihp2.data.AppSettings
import id.dnstore.aihp2.data.ModelInfo
import id.dnstore.aihp2.ui.components.GradientHeader
import kotlinx.coroutines.launch
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

/** Provider AI settings: base URL + key (local only) + pull models + auto-refresh. */
@Composable
fun ProviderScreen(onBack: () -> Unit) {
    val context = LocalContext.current
    val settings = remember { AppSettings(context) }
    val repo = remember { AiRepository(settings) }
    val scope = rememberCoroutineScope()

    var baseUrl by remember { mutableStateOf(settings.baseUrl) }
    var apiKey by remember { mutableStateOf(settings.apiKey) }
    var models by remember { mutableStateOf(settings.modelIds().map { ModelInfo(it) }) }
    var selected by remember { mutableStateOf(settings.selectedModel) }
    var loading by remember { mutableStateOf(false) }
    var message by remember { mutableStateOf("") }
    var autoRefresh by remember { mutableStateOf(settings.autoRefreshModels) }

    fun pullModels() {
        scope.launch {
            loading = true
            message = ""
            settings.baseUrl = baseUrl
            settings.apiKey = apiKey
            repo.fetchModels()
                .onSuccess { list ->
                    models = list
                    val newCount = list.count { it.isNew }
                    message = if (newCount > 0) "Berhasil: ${list.size} model, $newCount BARU."
                    else "Berhasil: ${list.size} model."
                    if (selected.isBlank() && list.isNotEmpty()) selected = list.first().id
                }
                .onFailure { message = it.message ?: "Gagal tarik model." }
            loading = false
        }
    }

    // Auto tarik model saat layar dibuka, dan hanya bila auto-refresh aktif.
    LaunchedEffect(Unit) {
        if (autoRefresh && apiKey.isNotBlank()) pullModels()
    }

    Column(Modifier.fillMaxSize()) {
        GradientHeader("Provider AI", "Isi base URL + key provider kamu sendiri")
        LazyColumn(
            Modifier.fillMaxSize().padding(16.dp),
            verticalArrangement = Arrangement.spacedBy(12.dp)
        ) {
            item {
                Text(
                    "Dnstore AI tidak punya server AI sendiri. Jawaban datang dari " +
                        "provider OpenAI-compatible yang kamu isi — misalnya OpenRouter, " +
                        "OpenAI, Groq, atau server lokal. Key hanya tersimpan di HP 2 ini.",
                    style = MaterialTheme.typography.bodyMedium
                )
            }
            item {
                OutlinedTextField(
                    value = baseUrl, onValueChange = { baseUrl = it },
                    label = { Text("Base URL") }, placeholder = { Text("https://api.openrouter.ai/v1") },
                    modifier = Modifier.fillMaxWidth(), singleLine = true
                )
            }
            item {
                OutlinedTextField(
                    value = apiKey, onValueChange = { apiKey = it },
                    label = { Text("API Key") }, placeholder = { Text("sk-…") },
                    modifier = Modifier.fillMaxWidth(), singleLine = true,
                    visualTransformation = PasswordVisualTransformation(),
                    keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Password)
                )
            }
            item {
                Row(verticalAlignment = Alignment.CenterVertically) {
                    Text("Auto tarik model baru", modifier = Modifier.weight(1f))
                    Switch(
                        checked = autoRefresh,
                        onCheckedChange = {
                            autoRefresh = it
                            settings.autoRefreshModels = it
                        }
                    )
                }
            }
            item {
                Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                    Button(
                        onClick = {
                            settings.baseUrl = baseUrl
                            settings.apiKey = apiKey
                            message = "Tersimpan di HP ini."
                        },
                        modifier = Modifier.weight(1f)
                    ) { Text("Simpan") }
                    OutlinedButton(onClick = ::pullModels, enabled = !loading, modifier = Modifier.weight(1f)) {
                        Text("Tarik Model")
                    }
                }
                if (loading) {
                    Spacer(Modifier.height(8.dp))
                    CircularProgressIndicator()
                }
                if (message.isNotBlank()) {
                    Spacer(Modifier.height(8.dp))
                    Text(message, style = MaterialTheme.typography.bodyMedium)
                }
                if (settings.lastModelFetchMs > 0) {
                    Text(
                        "Terakhir ditarik: " + SimpleDateFormat("dd MMM HH:mm", Locale("id"))
                            .format(Date(settings.lastModelFetchMs)),
                        style = MaterialTheme.typography.labelMedium
                    )
                }
            }
            item { Text("Model tersedia", style = MaterialTheme.typography.titleLarge) }
            items(models) { model ->
                Card(
                    modifier = Modifier.fillMaxWidth(),
                    colors = CardDefaults.cardColors(
                        containerColor = if (model.id == selected)
                            MaterialTheme.colorScheme.primaryContainer
                        else MaterialTheme.colorScheme.surfaceVariant
                    ),
                    onClick = {
                        selected = model.id
                        settings.selectedModel = model.id
                    }
                ) {
                    Row(Modifier.padding(14.dp), verticalAlignment = Alignment.CenterVertically) {
                        Text(model.id, modifier = Modifier.weight(1f), style = MaterialTheme.typography.bodyLarge)
                        if (model.isNew) {
                            Text(
                                "BARU", color = MaterialTheme.colorScheme.primary,
                                style = MaterialTheme.typography.labelLarge
                            )
                        }
                        if (model.id == selected) Text("  ✓", style = MaterialTheme.typography.titleMedium)
                    }
                }
            }
            item {
                OutlinedButton(onClick = onBack, modifier = Modifier.fillMaxWidth()) {
                    Text("Kembali ke Chat")
                }
            }
        }
    }
}

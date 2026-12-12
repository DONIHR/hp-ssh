package id.dnstore.aihp2.ui.chat

import android.content.ClipData
import android.content.ClipboardManager
import android.content.Context
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.lazy.rememberLazyListState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.ContentCopy
import androidx.compose.material.icons.filled.Send
import androidx.compose.material.icons.filled.Stop
import androidx.compose.material3.Button
import androidx.compose.material3.Card
import androidx.compose.material3.CardDefaults
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.unit.dp
import id.dnstore.aihp2.data.ChatMessage
import id.dnstore.aihp2.ui.components.GradientHeader
import id.dnstore.aihp2.ui.components.ShimmerBar
import id.dnstore.aihp2.ui.theme.DnGradient

/**
 * Chat tab — the main agent surface. Deliberately conversation-shaped
 * (like a messaging app, not a dashboard), with a custom avatar mark
 * instead of a generic robot icon. This is Dnstore AI's own flow, not a
 * copy of any other assistant app.
 */
@Composable
fun ChatScreen(viewModel: ChatViewModel, onOpenProvider: () -> Unit) {
    val state by viewModel.state.collectAsState()
    val context = LocalContext.current
    var input by remember { mutableStateOf("") }
    val listState = rememberLazyListState()

    LaunchedEffect(state.messages.size, state.streamingText) {
        val total = state.messages.size + if (state.streamingText.isNotBlank()) 1 else 0
        if (total > 0) listState.animateScrollToItem(maxOf(0, total - 1))
    }

    Column(Modifier.fillMaxSize()) {
        GradientHeader("Dnstore AI", "Perintah apa hari ini, doni?  •  ${viewModel.providerSummary}")
        if (state.messages.isEmpty() && state.streamingText.isBlank()) {
            Column(
                Modifier.fillMaxWidth().padding(20.dp),
                horizontalAlignment = Alignment.CenterHorizontally
            ) {
                Box(
                    Modifier.size(72.dp).clip(CircleShape)
                        .background(Brush.linearGradient(DnGradient)),
                    contentAlignment = Alignment.Center
                ) { Text("✦", style = MaterialTheme.typography.displayMedium, color = Color.White) }
                Spacer(Modifier.height(12.dp))
                Text("Halo, saya Dnstore AI.", style = MaterialTheme.typography.titleLarge)
                Text(
                    "Tulis perintah — saya jawab lewat provider AI yang kamu isi sendiri. " +
                        "Saya juga bisa bantu perintah VPS lewat tab Terminal.",
                    style = MaterialTheme.typography.bodyMedium,
                    color = MaterialTheme.colorScheme.onSurfaceVariant
                )
                Spacer(Modifier.height(12.dp))
                Button(onClick = onOpenProvider) { Text("Atur Provider AI") }
            }
        }
        LazyColumn(
            state = listState,
            modifier = Modifier.weight(1f).fillMaxWidth().padding(horizontal = 12.dp),
            verticalArrangement = Arrangement.spacedBy(10.dp)
        ) {
            items(state.messages) { msg -> ChatBubble(msg, context) }
            if (state.streamingText.isNotBlank()) {
                item { ChatBubble(ChatMessage("assistant", state.streamingText), context) }
            }
            if (state.isLoading && state.streamingText.isBlank()) {
                item { ShimmerBar(Modifier.padding(vertical = 8.dp)) }
            }
        }
        state.error?.let { err ->
            Card(
                modifier = Modifier.fillMaxWidth().padding(12.dp),
                colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.errorContainer)
            ) {
                Row(Modifier.padding(12.dp), verticalAlignment = Alignment.CenterVertically) {
                    Text(err, style = MaterialTheme.typography.bodyMedium, modifier = Modifier.weight(1f))
                    IconButton(onClick = { viewModel.dismissError() }) { Text("✕") }
                }
            }
        }
        Row(
            Modifier.fillMaxWidth().padding(12.dp),
            verticalAlignment = Alignment.CenterVertically
        ) {
            OutlinedTextField(
                value = input,
                onValueChange = { input = it },
                placeholder = { Text("Tulis perintah…") },
                modifier = Modifier.weight(1f),
                shape = RoundedCornerShape(28.dp),
                maxLines = 4
            )
            Spacer(Modifier.width(8.dp))
            if (state.isLoading) {
                IconButton(
                    onClick = { viewModel.stop() },
                    modifier = Modifier.clip(CircleShape).background(MaterialTheme.colorScheme.error)
                ) { Icon(Icons.Filled.Stop, contentDescription = "Berhenti", tint = Color.White) }
            } else {
                IconButton(
                    onClick = { viewModel.send(input); input = "" },
                    modifier = Modifier.clip(CircleShape).background(Brush.linearGradient(DnGradient))
                ) { Icon(Icons.Filled.Send, contentDescription = "Kirim", tint = Color.White) }
            }
        }
    }
}

@Composable
private fun ChatBubble(msg: ChatMessage, context: Context) {
    val isUser = msg.role == "user"
    Row(
        Modifier.fillMaxWidth(),
        horizontalArrangement = if (isUser) Arrangement.End else Arrangement.Start
    ) {
        Card(
            shape = RoundedCornerShape(24.dp),
            colors = CardDefaults.cardColors(
                containerColor = if (isUser) MaterialTheme.colorScheme.primary
                else MaterialTheme.colorScheme.surfaceVariant
            ),
            modifier = Modifier.fillMaxWidth(0.85f)
        ) {
            Column(Modifier.padding(14.dp)) {
                Text(
                    msg.content,
                    style = MaterialTheme.typography.bodyLarge,
                    color = if (isUser) MaterialTheme.colorScheme.onPrimary
                    else MaterialTheme.colorScheme.onSurface
                )
                if (!isUser) {
                    Row {
                        Spacer(Modifier.weight(1f))
                        IconButton(onClick = {
                            val cm = context.getSystemService(Context.CLIPBOARD_SERVICE) as ClipboardManager
                            cm.setPrimaryClip(ClipData.newPlainText("Dnstore AI", msg.content))
                        }, modifier = Modifier.size(28.dp)) {
                            Icon(Icons.Filled.ContentCopy, contentDescription = "Salin", modifier = Modifier.size(16.dp))
                        }
                    }
                }
            }
        }
    }
}

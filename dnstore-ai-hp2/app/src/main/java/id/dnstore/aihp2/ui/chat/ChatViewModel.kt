package id.dnstore.aihp2.ui.chat

import android.app.Application
import androidx.lifecycle.AndroidViewModel
import androidx.lifecycle.viewModelScope
import id.dnstore.aihp2.data.AiRepository
import id.dnstore.aihp2.data.AppSettings
import id.dnstore.aihp2.data.ChatMessage
import kotlinx.coroutines.Job
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.update
import kotlinx.coroutines.launch
import org.json.JSONArray
import org.json.JSONObject

data class ChatUiState(
    val messages: List<ChatMessage> = emptyList(),
    val isLoading: Boolean = false,
    val streamingText: String = "",
    val error: String? = null
)

/** Chat agent ViewModel. History is stored locally on HP 2 only. */
class ChatViewModel(app: Application) : AndroidViewModel(app) {
    private val settings = AppSettings(app)
    private val repo = AiRepository(settings)

    private val _state = MutableStateFlow(ChatUiState())
    val state: StateFlow<ChatUiState> = _state.asStateFlow()

    private var sendJob: Job? = null

    init {
        _state.update { it.copy(messages = loadHistory()) }
    }

    private fun loadHistory(): List<ChatMessage> = try {
        val arr = JSONArray(settings.chatHistoryJson)
        List(arr.length()) { i ->
            val o = arr.getJSONObject(i)
            ChatMessage(o.optString("role"), o.optString("content"))
        }
    } catch (_: Exception) { emptyList() }

    private fun saveHistory(messages: List<ChatMessage>) {
        val arr = JSONArray()
        for (m in messages.takeLast(100)) {
            arr.put(JSONObject().put("role", m.role).put("content", m.content))
        }
        settings.chatHistoryJson = arr.toString()
    }

    fun send(text: String) {
        val prompt = text.trim()
        if (prompt.isBlank() || _state.value.isLoading) return
        val updated = _state.value.messages + ChatMessage("user", prompt)
        _state.update { it.copy(messages = updated, isLoading = true, streamingText = "", error = null) }
        saveHistory(updated)
        sendJob = viewModelScope.launch {
            val result = repo.chatStreaming(updated) { partial ->
                _state.update { it.copy(streamingText = partial) }
            }
            result.onSuccess { answer ->
                val final = _state.value.messages + ChatMessage("assistant", answer)
                _state.update { it.copy(messages = final, isLoading = false, streamingText = "") }
                saveHistory(final)
            }.onFailure { e ->
                _state.update { it.copy(isLoading = false, streamingText = "", error = e.message) }
            }
        }
    }

    fun stop() {
        sendJob?.cancel()
        _state.update { it.copy(isLoading = false, streamingText = "") }
    }

    fun clearHistory() {
        settings.clearChatHistory()
        _state.update { it.copy(messages = emptyList(), error = null) }
    }

    fun dismissError() {
        _state.update { it.copy(error = null) }
    }

    val providerSummary: String
        get() = "${settings.baseUrl} • ${settings.selectedModel.ifBlank { "model belum dipilih" }}"
}

package id.dnstore.aihp2.data

import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import okhttp3.MediaType.Companion.toMediaType
import okhttp3.OkHttpClient
import okhttp3.Request
import okhttp3.RequestBody.Companion.toRequestBody
import org.json.JSONArray
import org.json.JSONObject
import java.util.concurrent.TimeUnit

data class ChatMessage(val role: String, val content: String)

data class ModelInfo(val id: String, val isNew: Boolean = false)

/**
 * OpenAI-compatible chat + models client. Works with any provider that
 * speaks /chat/completions and /models (OpenRouter, OpenAI, Groq, local
 * Ollama/OpenAI-compatible servers, …). The API key is only ever sent to
 * the base URL the user typed — nowhere else.
 */
class AiRepository(private val settings: AppSettings) {

    private val client: OkHttpClient = OkHttpClient.Builder()
        .connectTimeout(30, TimeUnit.SECONDS)
        .readTimeout(300, TimeUnit.SECONDS)
        .writeTimeout(30, TimeUnit.SECONDS)
        .build()

    private fun baseUrl(): String = settings.baseUrl.trimEnd('/')

    /** GET {baseUrl}/models. Returns (models, newly-seen-ids). */
    suspend fun fetchModels(): Result<List<ModelInfo>> = withContext(Dispatchers.IO) {
        runCatching {
            val key = settings.apiKey
            if (key.isBlank()) error("API key masih kosong — isi dulu di Pengaturan Provider.")
            val req = Request.Builder()
                .url("${baseUrl()}/models")
                .addHeader("Authorization", "Bearer $key")
                .addHeader("Accept", "application/json")
                .get()
                .build()
            client.newCall(req).execute().use { resp ->
                val body = resp.body?.string().orEmpty()
                if (!resp.isSuccessful) {
                    val msg = runCatching { JSONObject(body).optString("error") }.getOrNull()
                    error("Tarik model gagal (${resp.code}): ${msg?.takeIf { it.isNotBlank() } ?: body.take(200)}")
                }
                val ids = mutableListOf<String>()
                val data = JSONObject(body).optJSONArray("data")
                if (data != null) {
                    for (i in 0 until data.length()) {
                        data.optJSONObject(i)?.optString("id")?.takeIf { it.isNotBlank() }?.let(ids::add)
                    }
                }
                ids.sort()
                val known = settings.knownModelIds()
                val infos = ids.map { ModelInfo(it, it !in known) }
                settings.modelsJson = JSONArray(ids).toString()
                settings.knownModelIdsJson = JSONArray(ids).toString()
                settings.lastModelFetchMs = System.currentTimeMillis()
                if (settings.selectedModel.isBlank() && ids.isNotEmpty()) {
                    settings.selectedModel = ids.first()
                }
                infos
            }
        }
    }

    /**
     * POST {baseUrl}/chat/completions with stream=true, emitting the growing
     * answer text through [onPartial]. Returns the final full text.
     */
    suspend fun chatStreaming(
        history: List<ChatMessage>,
        onPartial: (String) -> Unit
    ): Result<String> = withContext(Dispatchers.IO) {
        runCatching {
            val key = settings.apiKey
            if (key.isBlank()) error("API key masih kosong — isi dulu di Pengaturan Provider.")
            val model = settings.selectedModel.ifBlank { error("Model belum dipilih — tarik model dulu.") }
            val messages = JSONArray()
            for (m in history) {
                messages.put(JSONObject().put("role", m.role).put("content", m.content))
            }
            val payload = JSONObject()
                .put("model", model)
                .put("messages", messages)
                .put("stream", true)
                .put("temperature", 0.7)
            val req = Request.Builder()
                .url("${baseUrl()}/chat/completions")
                .addHeader("Authorization", "Bearer $key")
                .addHeader("Content-Type", "application/json")
                .addHeader("Accept", "text/event-stream")
                .post(payload.toString().toRequestBody("application/json".toMediaType()))
                .build()
            val full = StringBuilder()
            client.newCall(req).execute().use { resp ->
                if (!resp.isSuccessful) {
                    val body = resp.body?.string().orEmpty()
                    error("Chat gagal (${resp.code}): ${body.take(300)}")
                }
                val source = resp.body?.source()
                    ?: error("Tidak ada isi jawaban dari provider.")
                while (!source.exhausted()) {
                    val line = source.readUtf8Line() ?: break
                    if (!line.startsWith("data:")) continue
                    val data = line.removePrefix("data:").trim()
                    if (data == "[DONE]") break
                    val delta = runCatching {
                        JSONObject(data)
                            .optJSONArray("choices")
                            ?.optJSONObject(0)
                            ?.optJSONObject("delta")
                            ?.optString("content").orEmpty()
                    }.getOrDefault("")
                    if (delta.isNotEmpty()) {
                        full.append(delta)
                        onPartial(full.toString())
                    }
                }
            }
            if (full.isEmpty()) error("Provider mengembalikan jawaban kosong.")
            full.toString()
        }
    }
}

package id.dnstore.aihp2.data

import android.content.Context
import android.content.SharedPreferences
import androidx.security.crypto.EncryptedSharedPreferences
import androidx.security.crypto.MasterKey
import org.json.JSONArray

/**
 * Local settings. Secrets (AI API key, SSH password) live ONLY on this
 * phone, in EncryptedSharedPreferences when available. Nothing is hard-coded
 * and nothing is sent anywhere except to the provider / host the user typed.
 */
class AppSettings(context: Context) {

    private val prefs: SharedPreferences = try {
        val masterKey = MasterKey.Builder(context)
            .setKeyScheme(MasterKey.KeyScheme.AES256_GCM)
            .build()
        EncryptedSharedPreferences.create(
            context, "dnstore_ai_secure", masterKey,
            EncryptedSharedPreferences.PrefKeyEncryptionScheme.AES256_SIV,
            EncryptedSharedPreferences.PrefValueEncryptionScheme.AES256_GCM
        )
    } catch (_: Exception) {
        context.getSharedPreferences("dnstore_ai_secure", Context.MODE_PRIVATE)
    }

    private val plain: SharedPreferences =
        context.getSharedPreferences("dnstore_ai_prefs", Context.MODE_PRIVATE)

    // --- AI provider (OpenAI-compatible) ---
    var baseUrl: String
        get() = plain.getString("base_url", "https://api.openrouter.ai/v1") ?: "https://api.openrouter.ai/v1"
        set(v) { plain.edit().putString("base_url", v.trimEnd('/')).apply() }

    var apiKey: String
        get() = prefs.getString("api_key", "") ?: ""
        set(v) { prefs.edit().putString("api_key", v.trim()).apply() }

    var selectedModel: String
        get() = plain.getString("model", "") ?: ""
        set(v) { plain.edit().putString("model", v).apply() }

    var modelsJson: String
        get() = plain.getString("models_json", "[]") ?: "[]"
        set(v) { plain.edit().putString("models_json", v).apply() }

    /** IDs that were already known the last time models were pulled. */
    var knownModelIdsJson: String
        get() = plain.getString("known_models_json", "[]") ?: "[]"
        set(v) { plain.edit().putString("known_models_json", v).apply() }

    var lastModelFetchMs: Long
        get() = plain.getLong("last_model_fetch_ms", 0L)
        set(v) { plain.edit().putLong("last_model_fetch_ms", v).apply() }

    fun modelIds(): List<String> = try {
        val arr = JSONArray(modelsJson)
        List(arr.length()) { arr.getString(it) }
    } catch (_: Exception) { emptyList() }

    fun knownModelIds(): Set<String> = try {
        val arr = JSONArray(knownModelIdsJson)
        (0 until arr.length()).map { arr.getString(it) }.toSet()
    } catch (_: Exception) { emptySet() }

    // --- HP 1 host (defaults match the real, already-online HP 1) ---
    var hp1Host: String
        get() = plain.getString("hp1_host", "100.66.114.60") ?: "100.66.114.60"
        set(v) { plain.edit().putString("hp1_host", v.trim()).apply() }

    var termuxUser: String
        get() = plain.getString("termux_user", "u0_a322") ?: "u0_a322"
        set(v) { plain.edit().putString("termux_user", v.trim()).apply() }

    var termuxPassword: String
        get() = prefs.getString("termux_password", "") ?: ""
        set(v) { prefs.edit().putString("termux_password", v).apply() }

    var ubuntuUser: String
        get() = plain.getString("ubuntu_user", "doni") ?: "doni"
        set(v) { plain.edit().putString("ubuntu_user", v.trim()).apply() }

    var ubuntuPassword: String
        get() = prefs.getString("ubuntu_password", "") ?: ""
        set(v) { prefs.edit().putString("ubuntu_password", v).apply() }

    // --- Appearance / behaviour ---
    var darkMode: String // "system" | "dark" | "light"
        get() = plain.getString("dark_mode", "system") ?: "system"
        set(v) { plain.edit().putString("dark_mode", v).apply() }

    var fontScale: Float
        get() = plain.getFloat("font_scale", 1f)
        set(v) { plain.edit().putFloat("font_scale", v).apply() }

    var autoRefreshModels: Boolean
        get() = plain.getBoolean("auto_refresh_models", true)
        set(v) { plain.edit().putBoolean("auto_refresh_models", v).apply() }

    var autoRefreshMonitorSec: Int
        get() = plain.getInt("auto_refresh_monitor_sec", 30)
        set(v) { plain.edit().putInt("auto_refresh_monitor_sec", v).apply() }

    fun clearChatHistory() {
        plain.edit().remove("chat_history_json").apply()
    }

    var chatHistoryJson: String
        get() = plain.getString("chat_history_json", "[]") ?: "[]"
        set(v) { plain.edit().putString("chat_history_json", v).apply() }
}

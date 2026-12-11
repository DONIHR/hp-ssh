package id.dnstore.aihp2.ui.terminal

import android.app.Application
import androidx.lifecycle.AndroidViewModel
import androidx.lifecycle.viewModelScope
import id.dnstore.aihp2.data.AppSettings
import id.dnstore.aihp2.data.SshRepository
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.update
import kotlinx.coroutines.launch

/** Terminal tab state: one sshj exec per command, output appended to a scrollable log. */
class TerminalViewModel(app: Application) : AndroidViewModel(app) {
    private val settings = AppSettings(app)
    private val repo = SshRepository(settings)

    private val _log = MutableStateFlow("")
    val log: StateFlow<String> = _log.asStateFlow()

    private val _busy = MutableStateFlow(false)
    val busy: StateFlow<Boolean> = _busy.asStateFlow()

    // "termux" | "ubuntu"
    private val _target = MutableStateFlow("termux")
    val target: StateFlow<String> = _target.asStateFlow()

    val quickCommands = listOf("whoami", "uptime", "df -h ~ | tail -n 1", "free -m | head -n 2", "ps aux --sort=-%cpu | head -n 8")

    fun setTarget(t: String) { _target.value = t }

    fun run(command: String) {
        val cmd = command.trim()
        if (cmd.isBlank() || _busy.value) return
        val tgt = if (_target.value == "ubuntu") repo.ubuntuTarget() else repo.termuxTarget()
        _busy.value = true
        append("$ ${tgt.user}@${tgt.host}:${tgt.port} # $cmd\n")
        viewModelScope.launch {
            repo.exec(tgt, cmd)
                .onSuccess { append("$it\n") }
                .onFailure { append("ERROR: ${it.message}\n") }
            _busy.value = false
        }
    }

    fun clearLog() { _log.value = "" }

    private fun append(text: String) {
        _log.update { (it + text).takeLast(60_000) }
    }
}

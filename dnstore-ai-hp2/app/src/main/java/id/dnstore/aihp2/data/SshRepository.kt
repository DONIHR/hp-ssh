package id.dnstore.aihp2.data

import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import net.schmizz.sshj.SSHClient
import net.schmizz.sshj.transport.verification.PromiscuousVerifier
import net.schmizz.sshj.userauth.method.AuthPassword
import net.schmizz.sshj.userauth.password.PasswordUtils
import java.util.concurrent.TimeUnit

/**
 * SSH client to HP 1 using sshj (maintained, AndroidConfig).
 *
 * NOTE on host keys: this build uses PromiscuousVerifier so the first
 * connection works out of the box, and the server fingerprint is shown in
 * the Terminal tab before the first command runs. For a production-hardened
 * setup, pin the fingerprint shown there and replace the verifier with a
 * fingerprint check. Never paste a password or key into code — credentials
 * come only from AppSettings (local, encrypted).
 */
class SshRepository(private val settings: AppSettings) {

    data class SshTarget(val host: String, val port: Int, val user: String, val password: String)

    fun termuxTarget(): SshTarget =
        SshTarget(settings.hp1Host, 8022, settings.termuxUser, settings.termuxPassword)

    fun ubuntuTarget(): SshTarget =
        SshTarget(settings.hp1Host, 2222, settings.ubuntuUser, settings.ubuntuPassword)

    /** Run one command over a fresh SSH connection and return its output. */
    suspend fun exec(target: SshTarget, command: String): Result<String> =
        withContext(Dispatchers.IO) {
            runCatching {
                if (target.password.isBlank()) {
                    error("Password ${target.user} masih kosong — isi dulu di Pengaturan.")
                }
                SSHClient().apply { addHostKeyVerifier(PromiscuousVerifier()) }.use { ssh ->
                    ssh.connect(target.host, target.port)
                    ssh.authPassword(
                        target.user,
                        PasswordUtils.createOneOff(target.password.toCharArray())
                    )
                    ssh.startSession().use { session ->
                        val cmd = session.exec(command)
                        val out = cmd.inputStream.bufferedReader().readText()
                        val err = cmd.errorStream.bufferedReader().readText()
                        cmd.join(30, TimeUnit.SECONDS)
                        val combined = (out + if (err.isNotBlank()) "\n[stderr]\n$err" else "").trim()
                        if (cmd.exitStatus != null && cmd.exitStatus != 0 && combined.isBlank()) {
                            error("Perintah gagal (exit ${cmd.exitStatus}).")
                        }
                        combined.ifBlank { "(tidak ada output)" }
                    }
                }
            }
        }

    /** Quick reachability probe for the Terminal / Monitoring tabs. */
    suspend fun probe(target: SshTarget): Result<String> =
        exec(target, "whoami; echo ---; uptime; echo ---; hostname")
}

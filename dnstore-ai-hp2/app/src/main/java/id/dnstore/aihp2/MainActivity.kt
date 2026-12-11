package id.dnstore.aihp2

import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import androidx.compose.animation.AnimatedContent
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.animation.slideInHorizontally
import androidx.compose.animation.slideOutHorizontally
import androidx.compose.animation.togetherWith
import androidx.compose.foundation.isSystemInDarkTheme
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.padding
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.Chat
import androidx.compose.material.icons.filled.Language
import androidx.compose.material.icons.filled.MonitorHeart
import androidx.compose.material.icons.filled.Settings
import androidx.compose.material.icons.filled.Storage
import androidx.compose.material.icons.filled.Terminal
import androidx.compose.material3.Icon
import androidx.compose.material3.NavigationBar
import androidx.compose.material3.NavigationBarItem
import androidx.compose.material3.Scaffold
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.lifecycle.viewmodel.compose.viewModel
import id.dnstore.aihp2.data.AppSettings
import id.dnstore.aihp2.ui.browser.CloudBrowserScreen
import id.dnstore.aihp2.ui.chat.ChatScreen
import id.dnstore.aihp2.ui.chat.ChatViewModel
import id.dnstore.aihp2.ui.monitor.MonitorScreen
import id.dnstore.aihp2.ui.provider.ProviderScreen
import id.dnstore.aihp2.ui.settings.SettingsScreen
import id.dnstore.aihp2.ui.terminal.TerminalScreen
import id.dnstore.aihp2.ui.terminal.TerminalViewModel
import id.dnstore.aihp2.ui.theme.DnstoreAITheme
import id.dnstore.aihp2.ui.vps.VpsScreen

private enum class Tab(val label: String, val icon: ImageVector) {
    CHAT("Chat", Icons.Filled.Chat),
    TERMINAL("Terminal", Icons.Filled.Terminal),
    MONITOR("Monitor", Icons.Filled.MonitorHeart),
    BROWSER("Browser", Icons.Filled.Language),
    VPS("VPS", Icons.Filled.Storage),
    SETTINGS("Pengaturan", Icons.Filled.Settings)
}

/**
 * Dnstore AI — HP 2 client.
 * Bottom navigation with springy AnimatedContent transitions (Material 3
 * Expressive motion). Provider screen is a full-screen overlay opened from
 * Chat / Settings, not a bottom tab.
 */
class MainActivity : ComponentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        enableEdgeToEdge()
        setContent {
            val settings = remember { AppSettings(applicationContext) }
            var darkMode by remember { mutableStateOf(settings.darkMode) }
            val dark = when (darkMode) {
                "dark" -> true
                "light" -> false
                else -> isSystemInDarkTheme()
            }
            DnstoreAITheme(dark = dark) {
                DnstoreApp(
                    darkMode = darkMode,
                    onDarkModeChange = {
                        darkMode = it
                        settings.darkMode = it
                    }
                )
            }
        }
    }
}

@Composable
private fun DnstoreApp(darkMode: String, onDarkModeChange: (String) -> Unit) {
    var tab by remember { mutableStateOf(Tab.CHAT) }
    var showProvider by remember { mutableStateOf(false) }
    val chatViewModel: ChatViewModel = viewModel()
    val terminalViewModel: TerminalViewModel = viewModel()

    if (showProvider) {
        ProviderScreen(onBack = { showProvider = false })
        return
    }

    Scaffold(
        modifier = Modifier.fillMaxSize(),
        bottomBar = {
            NavigationBar {
                for (t in Tab.values()) {
                    NavigationBarItem(
                        selected = tab == t,
                        onClick = { tab = t },
                        icon = { Icon(t.icon, contentDescription = t.label) },
                        label = { Text(t.label) }
                    )
                }
            }
        }
    ) { padding ->
        AnimatedContent(
            targetState = tab,
            transitionSpec = {
                (slideInHorizontally { it / 3 } + fadeIn()) togetherWith
                    (slideOutHorizontally { -it / 3 } + fadeOut())
            },
            label = "tabTransition",
            modifier = Modifier.fillMaxSize().padding(padding)
        ) { current ->
            when (current) {
                Tab.CHAT -> ChatScreen(chatViewModel, onOpenProvider = { showProvider = true })
                Tab.TERMINAL -> TerminalScreen(terminalViewModel)
                Tab.MONITOR -> MonitorScreen()
                Tab.BROWSER -> CloudBrowserScreen()
                Tab.VPS -> VpsScreen()
                Tab.SETTINGS -> SettingsScreen(
                    onOpenProvider = { showProvider = true },
                    onClearHistory = { chatViewModel.clearHistory() },
                    darkMode = darkMode,
                    onDarkModeChange = onDarkModeChange
                )
            }
        }
    }
}

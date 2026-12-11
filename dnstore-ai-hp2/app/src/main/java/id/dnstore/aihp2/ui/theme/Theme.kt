package id.dnstore.aihp2.ui.theme

import androidx.compose.foundation.isSystemInDarkTheme
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.darkColorScheme
import androidx.compose.material3.lightColorScheme
import androidx.compose.runtime.Composable
import androidx.compose.ui.graphics.Color

private val DarkScheme = darkColorScheme(
    primary = DnIndigoLight,
    onPrimary = Color(0xFF140F3A),
    primaryContainer = DnIndigo,
    onPrimaryContainer = Color.White,
    secondary = DnCyan,
    tertiary = DnAmber,
    background = DnDarkBg,
    surface = DnDarkSurface,
    surfaceVariant = DnDarkSurfaceHigh,
    onBackground = DnDarkText,
    onSurface = DnDarkText,
    error = DnRed
)

private val LightScheme = lightColorScheme(
    primary = DnIndigo,
    onPrimary = Color.White,
    primaryContainer = Color(0xFFE2DEFF),
    onPrimaryContainer = Color(0xFF1B1445),
    secondary = Color(0xFF0E7490),
    tertiary = Color(0xFFB45309),
    background = DnLightBg,
    surface = DnLightSurface,
    surfaceVariant = DnLightSurfaceHigh,
    onBackground = DnLightText,
    onSurface = DnLightText,
    error = Color(0xFFDC2626)
)

/** Dnstore AI theme. `dark` follows the user setting (system / light / dark). */
@Composable
fun DnstoreAITheme(
    dark: Boolean = isSystemInDarkTheme(),
    content: @Composable () -> Unit
) {
    MaterialTheme(
        colorScheme = if (dark) DarkScheme else LightScheme,
        typography = DnstoreTypography,
        content = content
    )
}

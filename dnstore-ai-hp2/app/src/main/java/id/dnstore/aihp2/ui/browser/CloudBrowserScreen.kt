package id.dnstore.aihp2.ui.browser

import android.content.Intent
import android.net.Uri
import android.webkit.WebChromeClient
import android.webkit.WebView
import android.webkit.WebViewClient
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Button
import androidx.compose.material3.FilterChip
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.unit.dp
import androidx.compose.ui.viewinterop.AndroidView
import id.dnstore.aihp2.ui.components.GradientHeader

/** Cloud Browser tab — WebView ke web terminal HP 1 (ttyd via Cloudflare Tunnel). */
@Composable
fun CloudBrowserScreen() {
    val context = LocalContext.current
    var url by remember { mutableStateOf("https://hp.dnstoreid.app/") }
    var webView by remember { mutableStateOf<WebView?>(null) }

    val shortcuts = listOf(
        "HP 1 Terminal" to "https://hp.dnstoreid.app/",
        "Hermes" to "https://hermes-hp.dnstoreid.app/",
        "Rout" to "https://rout-hp.dnstoreid.app/",
        "Cmd" to "https://cmd-hp.dnstoreid.app/"
    )

    Column(Modifier.fillMaxSize()) {
        GradientHeader("Cloud Browser", "Terminal web HP 1 — lewat Tunnel Cloudflare")
        Column(Modifier.padding(horizontal = 16.dp, vertical = 10.dp)) {
            Text(
                "Ini membuka web terminal HP 1 (ttyd). Login web-nya dari file di HP 1 — " +
                    "app ini tidak menyimpan password web itu.",
                style = MaterialTheme.typography.bodyMedium
            )
            Row(horizontalArrangement = Arrangement.spacedBy(6.dp), modifier = Modifier.padding(top = 10.dp)) {
                for ((label, link) in shortcuts) {
                    FilterChip(
                        selected = url == link,
                        onClick = { url = link; webView?.loadUrl(link) },
                        label = { Text(label) }
                    )
                }
            }
            Row(horizontalArrangement = Arrangement.spacedBy(8.dp), modifier = Modifier.padding(top = 8.dp)) {
                OutlinedButton(onClick = { webView?.goBack() }) { Text("←") }
                OutlinedButton(onClick = { webView?.goForward() }) { Text("→") }
                OutlinedButton(onClick = { webView?.reload() }) { Text("Muat Ulang") }
                Button(onClick = {
                    context.startActivity(Intent(Intent.ACTION_VIEW, Uri.parse(url)))
                }) { Text("Buka di Browser") }
            }
        }
        AndroidView(
            factory = { ctx ->
                WebView(ctx).apply {
                    webViewClient = WebViewClient()
                    webChromeClient = WebChromeClient()
                    settings.javaScriptEnabled = true
                    settings.domStorageEnabled = true
                    settings.allowFileAccess = false
                    loadUrl(url)
                    webView = this
                }
            },
            update = { view ->
                if (view.url != url) view.loadUrl(url)
            },
            modifier = Modifier.fillMaxWidth().weight(1f)
        )
    }
}

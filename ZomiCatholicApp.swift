import SwiftUI
import WebKit
import Observation
import UniformTypeIdentifiers

@main
struct ZomiCatholicApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}

// Serve the original website at a stable local origin so root-relative assets
// and localStorage work without a server or an internet connection.
final class BundledSiteHandler: NSObject, WKURLSchemeHandler {
    func webView(_ webView: WKWebView, start urlSchemeTask: any WKURLSchemeTask) {
        guard let url = urlSchemeTask.request.url,
              url.host == "app",
              let root = Bundle.main.resourceURL?.appendingPathComponent("Web") else {
            urlSchemeTask.didFailWithError(URLError(.badURL))
            return
        }
        let path = url.path == "/" ? "index.html" : String(url.path.dropFirst())
        let file = root.appendingPathComponent(path).standardizedFileURL
        guard file.path.hasPrefix(root.standardizedFileURL.path + "/") else {
            urlSchemeTask.didFailWithError(URLError(.noPermissionsToReadFile))
            return
        }
        do {
            let data = try Data(contentsOf: file)
            let mime: String
            switch file.pathExtension {
            case "js": mime = "application/javascript"
            case "css": mime = "text/css"
            case "html": mime = "text/html"
            default: mime = UTType(filenameExtension: file.pathExtension)?.preferredMIMEType ?? "application/octet-stream"
            }
            let response = URLResponse(url: url, mimeType: mime, expectedContentLength: data.count, textEncodingName: mime.hasPrefix("text/") ? "utf-8" : nil)
            urlSchemeTask.didReceive(response)
            urlSchemeTask.didReceive(data)
            urlSchemeTask.didFinish()
        } catch {
            urlSchemeTask.didFailWithError(error)
        }
    }

    func webView(_ webView: WKWebView, stop urlSchemeTask: any WKURLSchemeTask) {
        // Requests complete synchronously; there is no outstanding work to cancel.
    }
}

@MainActor
@Observable
final class BrowserModel: NSObject, WKNavigationDelegate {
    let webView: WKWebView
    private(set) var isLoading = true
    private(set) var errorMessage: String?

    override init() {
        let configuration = WKWebViewConfiguration()
        configuration.websiteDataStore = .default()
        configuration.setURLSchemeHandler(BundledSiteHandler(), forURLScheme: "hymnal")
        webView = WKWebView(frame: .zero, configuration: configuration)
        super.init()
        webView.navigationDelegate = self
        webView.isOpaque = false
        webView.backgroundColor = UIColor(red: 247/255, green: 245/255, blue: 238/255, alpha: 1)
        webView.scrollView.contentInsetAdjustmentBehavior = .never
        retry()
    }

    func retry() {
        guard let url = URL(string: "hymnal://app/") else { return }
        errorMessage = nil
        isLoading = true
        webView.load(URLRequest(url: url))
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        isLoading = false
    }

    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        handle(error)
    }

    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        handle(error)
    }

    private func handle(_ error: Error) {
        guard (error as NSError).code != NSURLErrorCancelled else { return }
        isLoading = false
        errorMessage = error.localizedDescription
    }

    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
        isLoading = false
        errorMessage = "The page closed unexpectedly. Please try again."
    }

    func webView(
        _ webView: WKWebView,
        decidePolicyFor navigationAction: WKNavigationAction,
        decisionHandler: @escaping (WKNavigationActionPolicy) -> Void
    ) {
        guard let url = navigationAction.request.url else {
            decisionHandler(.cancel)
            return
        }
        if url.scheme == "hymnal", url.host == "app" {
            decisionHandler(.allow)
        } else {
            decisionHandler(.cancel)
            if ["https", "http", "mailto", "tel"].contains(url.scheme?.lowercased() ?? "") {
                UIApplication.shared.open(url)
            }
        }
    }
}

struct HymnalWebView: UIViewRepresentable {
    let model: BrowserModel

    func makeUIView(context: Context) -> WKWebView {
        model.webView
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {}
}

struct ContentView: View {
    @State private var browser = BrowserModel()

    var body: some View {
        ZStack {
            Color(red: 247/255, green: 245/255, blue: 238/255)
                .ignoresSafeArea()
            HymnalWebView(model: browser)
            if let errorMessage = browser.errorMessage {
                ContentUnavailableView {
                    Label("Unable to Open Hymnal", systemImage: "book.closed")
                } description: {
                    Text(errorMessage)
                } actions: {
                    Button("Try Again", action: browser.retry)
                        .buttonStyle(.borderedProminent)
                }
                .background(.background)
            } else if browser.isLoading {
                ProgressView("Opening hymnal…")
                    .padding()
                    .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))
            }
        }
        .preferredColorScheme(.light)
    }
}

#Preview {
    ContentView()
}

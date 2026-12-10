import SwiftUI
import WebKit
import Combine

class YoutubePlayerController: NSObject, ObservableObject {
    var objectWillChange = PassthroughSubject<Void, Never>()
    var webView: WKWebView?

    func setSpeed(_ rate: Double) {
        let js = "document.querySelector('video').playbackRate = \(rate);"
        webView?.evaluateJavaScript(js, completionHandler: nil)
    }

    func getCurrentTime(completion: @escaping (Double) -> Void) {
        webView?.evaluateJavaScript("document.querySelector('video').currentTime") { result, _ in
            completion(result as? Double ?? 0)
        }
    }

    func seek(to time: Double) {
        let js = "document.querySelector('video').currentTime = \(time);"
        webView?.evaluateJavaScript(js, completionHandler: nil)
    }
}

struct YoutubePlayerView: UIViewRepresentable {
    let urlString: String
    var controller: YoutubePlayerController

    func makeCoordinator() -> Coordinator {
        Coordinator(controller: controller)
    }

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.allowsInlineMediaPlayback = true
        config.mediaTypesRequiringUserActionForPlayback = []
        config.websiteDataStore = WKWebsiteDataStore.default()

        let webView = WKWebView(frame: .zero, configuration: config)
        webView.navigationDelegate = context.coordinator
        webView.customUserAgent = "Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.0 Mobile/15E148 Safari/604.1"

        controller.webView = webView
        return webView
    }

    func updateUIView(_ webView: WKWebView, context: Context) {
        guard let url = URL(string: urlString) else { return }
        if webView.url?.absoluteString == urlString { return }
        var request = URLRequest(url: url)
        request.setValue("https://m.youtube.com", forHTTPHeaderField: "Referer")
        webView.load(request)
    }

    class Coordinator: NSObject, WKNavigationDelegate {
        var controller: YoutubePlayerController

        init(controller: YoutubePlayerController) {
            self.controller = controller
        }

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                let js = """
                var videos = document.querySelectorAll('video');
                videos.forEach(function(v) {
                    v.setAttribute('playsinline', '');
                    v.setAttribute('webkit-playsinline', '');
                });
                """
                webView.evaluateJavaScript(js, completionHandler: nil)
            }
        }
    }
}

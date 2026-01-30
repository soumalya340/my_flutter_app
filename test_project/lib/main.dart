import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Platform-specific initialization for Android
  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
    await InAppWebViewController.setWebContentsDebuggingEnabled(kDebugMode);
  }

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Flutter Browser',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primarySwatch: Colors.blue,
        useMaterial3: true,
      ),
      home: const BrowserScreen(),
    );
  }
}

class BrowserScreen extends StatefulWidget {
  const BrowserScreen({super.key});

  @override
  State<BrowserScreen> createState() => _BrowserScreenState();
}

class _BrowserScreenState extends State<BrowserScreen> {
  final GlobalKey webViewKey = GlobalKey();
  InAppWebViewController? webViewController;
  late TextEditingController _urlController;
  double _progress = 0;
  bool _isLoading = true;
  String _currentUrl = 'https://www.google.com';

  @override
  void initState() {
    super.initState();
    _urlController = TextEditingController(text: _currentUrl);
  }

  @override
  void dispose() {
    _urlController.dispose();
    super.dispose();
  }

  void _loadUrl(String url) {
    String finalUrl = url.trim();

    // Check if it's a valid URL
    if (Uri.tryParse(finalUrl)?.hasScheme ?? false) {
      webViewController?.loadUrl(
        urlRequest: URLRequest(url: WebUri(finalUrl)),
      );
    } else if (finalUrl.contains('.') && !finalUrl.contains(' ')) {
      // Looks like a domain without scheme
      webViewController?.loadUrl(
        urlRequest: URLRequest(url: WebUri('https://$finalUrl')),
      );
    } else {
      // Treat as search query
      final searchQuery = Uri.encodeComponent(finalUrl);
      webViewController?.loadUrl(
        urlRequest: URLRequest(
          url: WebUri('https://www.google.com/search?q=$searchQuery'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Flutter Browser'),
        elevation: 2,
        actions: [
          // Back button
          IconButton(
            icon: const Icon(Icons.arrow_back_ios),
            tooltip: 'Go Back',
            onPressed: () async {
              if (await webViewController?.canGoBack() ?? false) {
                webViewController?.goBack();
              } else {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('No previous page'),
                      duration: Duration(seconds: 1),
                    ),
                  );
                }
              }
            },
          ),
          // Forward button
          IconButton(
            icon: const Icon(Icons.arrow_forward_ios),
            tooltip: 'Go Forward',
            onPressed: () async {
              if (await webViewController?.canGoForward() ?? false) {
                webViewController?.goForward();
              } else {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('No next page'),
                      duration: Duration(seconds: 1),
                    ),
                  );
                }
              }
            },
          ),
          // Refresh button
          IconButton(
            icon: _isLoading
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.refresh),
            tooltip: 'Refresh',
            onPressed: () {
              webViewController?.reload();
            },
          ),
          // Home button
          IconButton(
            icon: const Icon(Icons.home),
            tooltip: 'Home',
            onPressed: () {
              _urlController.text = 'https://www.google.com';
              _loadUrl('https://www.google.com');
            },
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            // URL Input Field
            Container(
              padding: const EdgeInsets.all(8.0),
              color: Colors.grey[100],
              child: TextField(
                controller: _urlController,
                keyboardType: TextInputType.url,
                textInputAction: TextInputAction.go,
                decoration: InputDecoration(
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(25),
                    borderSide: BorderSide.none,
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  hintText: 'Enter URL or search query',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: IconButton(
                    icon: const Icon(Icons.clear),
                    onPressed: () {
                      _urlController.clear();
                    },
                  ),
                ),
                onSubmitted: (url) {
                  _loadUrl(url);
                },
              ),
            ),

            // Progress Indicator
            if (_progress < 1.0)
              LinearProgressIndicator(
                value: _progress,
                backgroundColor: Colors.grey[300],
                valueColor: const AlwaysStoppedAnimation<Color>(Colors.blue),
              ),

            // WebView
            Expanded(
              child: InAppWebView(
                key: webViewKey,
                initialUrlRequest: URLRequest(url: WebUri(_currentUrl)),
                initialSettings: InAppWebViewSettings(
                  javaScriptEnabled: true,
                  domStorageEnabled: true,
                  supportZoom: true,
                  builtInZoomControls: true,
                  displayZoomControls: false,
                  useWideViewPort: true,
                  loadWithOverviewMode: true,
                  mediaPlaybackRequiresUserGesture: false,
                  allowsInlineMediaPlayback: true,
                  mixedContentMode: MixedContentMode.MIXED_CONTENT_ALWAYS_allow,
                ),
                onWebViewCreated: (controller) {
                  webViewController = controller;
                },
                onLoadStart: (controller, url) {
                  setState(() {
                    _isLoading = true;
                    if (url != null) {
                      _currentUrl = url.toString();
                      _urlController.text = _currentUrl;
                    }
                  });
                },
                onLoadStop: (controller, url) async {
                  setState(() {
                    _isLoading = false;
                    if (url != null) {
                      _currentUrl = url.toString();
                      _urlController.text = _currentUrl;
                    }
                  });
                },
                onProgressChanged: (controller, progress) {
                  setState(() {
                    _progress = progress / 100;
                    if (progress == 100) {
                      _isLoading = false;
                    }
                  });
                },
                onLoadError: (controller, url, code, message) {
                  setState(() {
                    _isLoading = false;
                  });
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Error: $message'),
                      backgroundColor: Colors.red,
                    ),
                  );
                },
                onLoadHttpError: (controller, url, statusCode, description) {
                  setState(() {
                    _isLoading = false;
                  });
                },
                onUpdateVisitedHistory: (controller, url, androidIsReload) {
                  if (url != null) {
                    setState(() {
                      _currentUrl = url.toString();
                      _urlController.text = _currentUrl;
                    });
                  }
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
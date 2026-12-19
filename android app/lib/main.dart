import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:url_launcher/url_launcher.dart';

const String _siteUrl = 'https://fidelarcia09.github.io/cubared/';
const String _siteHost = 'fidelarcia09.github.io';
const Color _blue = Color(0xFF1769C2);
const Color _navy = Color(0xFF123B70);
const Color _paper = Color(0xFFF5F7FA);

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: _paper,
    statusBarIconBrightness: Brightness.dark,
    systemNavigationBarColor: _paper,
    systemNavigationBarIconBrightness: Brightness.dark,
  ));
  runApp(const CubaRedMobileApp());
}

class CubaRedMobileApp extends StatelessWidget {
  const CubaRedMobileApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'CubaRed',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: _paper,
        colorScheme: ColorScheme.fromSeed(seedColor: _blue),
      ),
      home: const CubaRedWebApp(),
    );
  }
}

class CubaRedWebApp extends StatefulWidget {
  const CubaRedWebApp({super.key});

  @override
  State<CubaRedWebApp> createState() => _CubaRedWebAppState();
}

class _CubaRedWebAppState extends State<CubaRedWebApp> {
  InAppWebViewController? _controller;
  bool _loading = true;
  bool _failed = false;
  int _progress = 0;

  late final InAppWebViewSettings _settings = InAppWebViewSettings(
    javaScriptEnabled: true,
    domStorageEnabled: true,
    databaseEnabled: true,
    supportZoom: false,
    useShouldOverrideUrlLoading: true,
    allowsInlineMediaPlayback: true,
    mediaPlaybackRequiresUserGesture: true,
    allowsBackForwardNavigationGestures: true,
    cacheEnabled: true,
  );

  bool _isCubaRedUrl(WebUri uri) {
    final path = uri.path;
    return uri.scheme == 'https' &&
        uri.host.toLowerCase() == _siteHost &&
        (path == '/cubared' || path.startsWith('/cubared/'));
  }

  Future<NavigationActionPolicy> _handleNavigation(
    InAppWebViewController controller,
    NavigationAction action,
  ) async {
    final target = action.request.url;
    if (target == null) return NavigationActionPolicy.CANCEL;

    if (_isCubaRedUrl(target) ||
        target.scheme == 'about' ||
        target.scheme == 'blob' ||
        target.scheme == 'data') {
      return NavigationActionPolicy.ALLOW;
    }

    final uri = Uri.tryParse(target.toString());
    if (uri != null &&
        (uri.scheme == 'https' ||
            uri.scheme == 'http' ||
            uri.scheme == 'mailto' ||
            uri.scheme == 'tel')) {
      try {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } catch (_) {
        // Keep the app stable if no external handler is available.
      }
    }
    return NavigationActionPolicy.CANCEL;
  }

  Future<void> _retry() async {
    setState(() {
      _failed = false;
      _loading = true;
      _progress = 0;
    });
    final controller = _controller;
    if (controller == null) {
      await Future<void>.delayed(const Duration(milliseconds: 250));
      if (mounted) {
        await _retry();
      }
      return;
    }
    await controller.loadUrl(
      urlRequest: URLRequest(url: WebUri(_siteUrl)),
    );
  }

  Future<void> _handleBack() async {
    final controller = _controller;
    if (controller != null && await controller.canGoBack()) {
      await controller.goBack();
    } else {
      await SystemNavigator.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope<Object?>(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) _handleBack();
      },
      child: Scaffold(
        backgroundColor: _paper,
        body: SafeArea(
          child: Stack(
            fit: StackFit.expand,
            children: [
              InAppWebView(
                initialUrlRequest: URLRequest(url: WebUri(_siteUrl)),
                initialSettings: _settings,
                onWebViewCreated: (controller) {
                  _controller = controller;
                },
                onLoadStart: (controller, url) {
                  if (!mounted) return;
                  setState(() {
                    _loading = true;
                    _failed = false;
                    _progress = 0;
                  });
                },
                onProgressChanged: (controller, progress) {
                  if (!mounted) return;
                  setState(() => _progress = progress);
                },
                onLoadStop: (controller, url) {
                  if (!mounted) return;
                  setState(() {
                    _loading = false;
                    _failed = false;
                    _progress = 100;
                  });
                },
                onReceivedError: (controller, request, error) {
                  if (request.isForMainFrame == true && mounted) {
                    setState(() {
                      _loading = false;
                      _failed = true;
                    });
                  }
                },
                shouldOverrideUrlLoading: _handleNavigation,
              ),
              if (_loading && !_failed)
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: LinearProgressIndicator(
                    value: _progress == 0 ? null : _progress / 100,
                    minHeight: 2,
                    color: _blue,
                    backgroundColor: const Color(0xFFE2EAF3),
                  ),
                ),
              if (_failed)
                _ConnectionError(onRetry: _retry),
            ],
          ),
        ),
      ),
    );
  }
}

class _ConnectionError extends StatelessWidget {
  const _ConnectionError({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: _paper,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 66,
                height: 66,
                decoration: BoxDecoration(
                  color: _navy,
                  borderRadius: BorderRadius.circular(20),
                ),
                alignment: Alignment.center,
                child: const Text(
                  'CR',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 21,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'No pudimos conectar con CubaRed',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Color(0xFF182332),
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Comprueba tu conexión a Internet y vuelve a intentarlo.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Color(0xFF788596),
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh),
                label: const Text('Reintentar'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

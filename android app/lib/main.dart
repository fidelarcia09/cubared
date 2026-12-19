import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';

const String _siteUrl = 'https://fidelarcia09.github.io/cubared/';
const String _siteHost = 'fidelarcia09.github.io';
const Color _blue = Color(0xFF1769C2);
const Color _navy = Color(0xFF123B70);
const Color _paper = Color(0xFFF5F7FA);

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.dark,
    systemNavigationBarColor: _paper,
    systemNavigationBarIconBrightness: Brightness.dark,
    systemNavigationBarDividerColor: Colors.transparent,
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
  late final WebViewController _controller;
  bool _loading = true;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(_paper)
      ..enableZoom(false)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageFinished: (_) async {
            if (!mounted) return;
            setState(() {
              _loading = false;
              _failed = false;
            });
          },
          onWebResourceError: (error) {
            if (error.isForMainFrame == true && mounted) {
              setState(() {
                _loading = false;
                _failed = true;
              });
            }
          },
          onNavigationRequest: _handleNavigation,
        ),
      )
      ..loadRequest(Uri.parse(_siteUrl));
  }

  NavigationDecision _handleNavigation(NavigationRequest request) {
    final uri = Uri.tryParse(request.url);
    if (uri == null) return NavigationDecision.prevent;

    if (uri.scheme == 'https' && uri.host.toLowerCase() == _siteHost) {
      return NavigationDecision.navigate;
    }
    if (uri.scheme == 'about' || uri.scheme == 'blob' || uri.scheme == 'data') {
      return NavigationDecision.navigate;
    }
    if (uri.scheme == 'https' ||
        uri.scheme == 'http' ||
        uri.scheme == 'mailto' ||
        uri.scheme == 'tel') {
      launchUrl(uri, mode: LaunchMode.externalApplication)
          .catchError((_) => false);
    }
    return NavigationDecision.prevent;
  }

  Future<void> _retry() async {
    if (!mounted) return;
    setState(() {
      _failed = false;
      _loading = true;
    });
    await _controller.loadRequest(Uri.parse(_siteUrl));
  }

  Future<void> _handleBack() async {
    if (await _controller.canGoBack()) {
      await _controller.goBack();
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
        // Edge-to-edge: the website controls its own safe-area spacing.
        // Wrapping the WebView in SafeArea added a second top inset on Android.
        body: Stack(
          fit: StackFit.expand,
          children: [
            WebViewWidget(controller: _controller),
            if (_loading && !_failed)
              const _NativeLaunchCover(),
            if (_failed) _ConnectionError(onRetry: _retry),
          ],
        ),
      ),
    );
  }
}

class _NativeLaunchCover extends StatelessWidget {
  const _NativeLaunchCover();

  @override
  Widget build(BuildContext context) {
    return const ColoredBox(
      color: _paper,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _CubaRedMark(size: 76),
            SizedBox(height: 14),
            Text(
              'CubaRed',
              style: TextStyle(
                color: _navy,
                fontSize: 25,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.8,
              ),
            ),
            SizedBox(height: 18),
            SizedBox(
              width: 34,
              height: 3,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: _blue,
                  borderRadius: BorderRadius.all(Radius.circular(9)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CubaRedMark extends StatelessWidget {
  const _CubaRedMark({this.size = 32});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: _navy,
        borderRadius: BorderRadius.circular(size * .29),
        boxShadow: const [
          BoxShadow(color: Color(0x24123B70), blurRadius: 16, offset: Offset(0, 7)),
        ],
      ),
      child: Center(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            _markBar(size * .105, size * .34, Colors.white),
            SizedBox(width: size * .055),
            _markBar(size * .105, size * .55, const Color(0xFFD62839)),
            SizedBox(width: size * .055),
            _markBar(size * .105, size * .25, Colors.white),
          ],
        ),
      ),
    );
  }

  Widget _markBar(double width, double height, Color color) => Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(width),
        ),
      );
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
              const _CubaRedMark(size: 66),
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
                style: TextStyle(color: Color(0xFF788596), height: 1.5),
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

import 'dart:io' show Platform;
import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

class ReactWebViewScreen extends StatefulWidget {
  const ReactWebViewScreen({super.key});

  @override
  State<ReactWebViewScreen> createState() => _ReactWebViewScreenState();
}

class _ReactWebViewScreenState extends State<ReactWebViewScreen> {
  late final WebViewController _controller;
  bool _isLoading = true;

  static String get _reactUrl {
    final host = Platform.isAndroid ? '10.0.2.2' : 'localhost';
    return 'http://$host:5173';
  }

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(NavigationDelegate(
        onPageStarted: (_) => setState(() => _isLoading = true),
        onPageFinished: (_) => setState(() => _isLoading = false),
        onWebResourceError: (error) {
          setState(() => _isLoading = false);
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  'Failed to load React app: ${error.description}\n'
                  'Make sure Vite is running on port 5173.',
                ),
                duration: const Duration(seconds: 5),
              ),
            );
          }
        },
      ))
      ..loadRequest(Uri.parse(_reactUrl));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('React SDK'),
        backgroundColor: const Color(0xFF2D8CFF),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () => _controller.reload(),
            tooltip: 'Reload',
          ),
        ],
      ),
      body: Stack(
        children: [
          WebViewWidget(controller: _controller),
          if (_isLoading) const Center(child: CircularProgressIndicator()),
        ],
      ),
    );
  }
}

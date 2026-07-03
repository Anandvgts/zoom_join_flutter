import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:webview_flutter/webview_flutter.dart';

class ZoomLocalhostWebViewScreen extends StatefulWidget {
  const ZoomLocalhostWebViewScreen({super.key});

  @override
  State<ZoomLocalhostWebViewScreen> createState() =>
      _ZoomLocalhostWebViewScreenState();
}

class _ZoomLocalhostWebViewScreenState
    extends State<ZoomLocalhostWebViewScreen> {
  late final WebViewController _controller;
  bool _isLoading = true;

  // localhost works for both emulator and real device when adb reverse is active:
  //   adb reverse tcp:5174 tcp:5174
  static const String _url =
      'http://localhost:5174?name=anbu&email=anbu6801%40gmail.com&role=0';

  Future<void> _requestPermissions() async {
    await [Permission.camera, Permission.microphone].request();
  }

  @override
  void initState() {
    super.initState();
    _controller = WebViewController(
      onPermissionRequest: (request) => request.grant(),
    )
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
                  'Failed to load: ${error.description}\n'
                  'Run: adb reverse tcp:5174 tcp:5174\n'
                  'Then start: cd meetingsdk-react-sample && bun dev',
                ),
                duration: const Duration(seconds: 6),
              ),
            );
          }
        },
      ));

    _requestPermissions().then((_) => _controller.loadRequest(Uri.parse(_url)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Zoom Localhost'),
        backgroundColor: const Color(0xFF10B981),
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
          SafeArea(
            top: false,
            bottom: true,
            child: WebViewWidget(controller: _controller),
          ),
          if (_isLoading) const Center(child: CircularProgressIndicator()),
        ],
      ),
    );
  }
}

import 'dart:convert';
import 'dart:math';
import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:flutter_zoom_videosdk/native/zoom_videosdk.dart';
import 'package:flutter_zoom_videosdk/native/zoom_videosdk_event_listener.dart';
import 'meeting_screen.dart';

class JoinMeetingScreen extends StatefulWidget {
  const JoinMeetingScreen({super.key});

  @override
  State<JoinMeetingScreen> createState() => _JoinMeetingScreenState();
}

class _JoinMeetingScreenState extends State<JoinMeetingScreen> {
  // Replace with your Video SDK credentials from marketplace.zoom.us
  // Create a "Video SDK" app type (NOT Meeting SDK).
  static const _sdkKey = 'E3TwYHXDRW609lCstw0rQ';
  static const _sdkSecret = 'hMYdmpIcNV3A6hwBTpLc5YF9ouJ0Ozgp';

  final _zoom = ZoomVideoSdk();

  final _sessionNameController = TextEditingController();
  final _passwordController = TextEditingController();
  final _displayNameController = TextEditingController(text: 'Guest');

  bool _isJoining = false;
  bool _sdkInitialized = false;
  String? _statusMessage;

  String _buildJwt(String sessionName) {
    final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    final exp = now + 7200;

    String b64url(String s) =>
        base64Url.encode(utf8.encode(s)).replaceAll('=', '');

    final header = b64url('{"alg":"HS256","typ":"JWT"}');
    const chars =
        'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789';
    final rng = Random();
    final userIdentity =
        List.generate(10, (_) => chars[rng.nextInt(chars.length)]).join();

    final payload = b64url(jsonEncode({
      'app_key': _sdkKey,
      'version': 1,
      'user_identity': userIdentity,
      'role_type': 1,
      'tpc': sessionName,
      'iat': now,
      'exp': exp,
      'cloud_recording_option': 0,
    }));

    final signingInput = '$header.$payload';
    final hmac = Hmac(sha256, utf8.encode(_sdkSecret));
    final sig = hmac.convert(utf8.encode(signingInput));
    final sigB64 = base64Url.encode(sig.bytes).replaceAll('=', '');

    final token = '$signingInput.$sigB64';
    debugPrint('🔑 JWT: $token');
    return token;
  }

  @override
  void initState() {
    super.initState();
    _initSdk();
  }

  @override
  void dispose() {
    _sessionNameController.dispose();
    _passwordController.dispose();
    _displayNameController.dispose();
    super.dispose();
  }

  Future<void> _initSdk() async {
    try {
      await _zoom.initSdk(InitConfig(domain: 'zoom.us', enableLog: true));
      if (mounted) setState(() => _sdkInitialized = true);
    } catch (e) {
      if (mounted) setState(() => _statusMessage = 'SDK init failed: $e');
    }
  }

  Future<void> _joinSession() async {
    final sessionName = _sessionNameController.text.trim();
    final password = _passwordController.text.trim();
    final displayName = _displayNameController.text.trim().isEmpty
        ? 'Guest'
        : _displayNameController.text.trim();

    if (sessionName.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a session name')),
      );
      return;
    }

    setState(() {
      _isJoining = true;
      _statusMessage = null;
    });

    final eventListener = ZoomVideoSdkEventListener();

    eventListener.addListener(EventType.onSessionJoin, (_) {
      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const MeetingScreen()),
        );
      }
    });

    eventListener.addListener(EventType.onError, (data) {
      if (mounted) {
        final errorType = (data as Map?)?['errorType'] ?? 'Unknown error';
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $errorType')),
        );
        setState(() => _isJoining = false);
      }
    });

    try {
      await _zoom.joinSession(JoinSessionConfig(
        sessionName: sessionName,
        sessionPassword: password,
        token: _buildJwt(sessionName),
        userName: displayName,
        audioOptions: {'connect': true, 'mute': false},
        videoOptions: {'localVideoOn': true},
      ));
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to join: $e')),
        );
        setState(() => _isJoining = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 16),
              Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: const Color(0xFF2D8CFF),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(Icons.videocam_rounded,
                        color: Colors.white, size: 26),
                  ),
                  const SizedBox(width: 14),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Join Session',
                        style: theme.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        'GeriCare Video Consultation',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              if (_statusMessage != null) ...[
                const SizedBox(height: 12),
                Text(
                  _statusMessage!,
                  style:
                      TextStyle(color: theme.colorScheme.error, fontSize: 12),
                ),
              ],
              const SizedBox(height: 40),
              Text('Your Name',
                  style: theme.textTheme.labelLarge
                      ?.copyWith(fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              TextField(
                controller: _displayNameController,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  hintText: 'Guest',
                  prefixIcon: Icon(Icons.person_outline_rounded),
                ),
              ),
              const SizedBox(height: 20),
              Text('Session Name',
                  style: theme.textTheme.labelLarge
                      ?.copyWith(fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              TextField(
                controller: _sessionNameController,
                decoration: const InputDecoration(
                  hintText: 'e.g. doctor-patient-room-1',
                  prefixIcon: Icon(Icons.tag_rounded),
                ),
                onSubmitted: (_) => _joinSession(),
              ),
              const SizedBox(height: 20),
              Text('Session Password',
                  style: theme.textTheme.labelLarge
                      ?.copyWith(fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              TextField(
                controller: _passwordController,
                decoration: const InputDecoration(
                  hintText: 'Optional',
                  prefixIcon: Icon(Icons.lock_outline_rounded),
                ),
                onSubmitted: (_) => _joinSession(),
              ),
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: FilledButton(
                  onPressed:
                      (_isJoining || !_sdkInitialized) ? null : _joinSession,
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF2D8CFF),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: _isJoining
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: Colors.white,
                          ),
                        )
                      : const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.videocam_rounded, size: 22),
                            SizedBox(width: 8),
                            Text(
                              'Join Session',
                              style: TextStyle(
                                  fontSize: 16, fontWeight: FontWeight.w600),
                            ),
                          ],
                        ),
                ),
              ),
              const Spacer(),
              Center(
                child: Text(
                  _sdkInitialized
                      ? 'Zoom Video SDK ready'
                      : 'Initializing SDK...',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

class JoinMeetingScreen extends StatefulWidget {
  const JoinMeetingScreen({super.key});

  @override
  State<JoinMeetingScreen> createState() => _JoinMeetingScreenState();
}

class _JoinMeetingScreenState extends State<JoinMeetingScreen> {
  final _meetingIdController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isJoining = false;

  @override
  void dispose() {
    _meetingIdController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _joinMeeting() async {
    final meetingId = _meetingIdController.text.trim().replaceAll(' ', '').replaceAll('-', '');
    final password = _passwordController.text.trim();

    if (meetingId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a meeting ID')),
      );
      return;
    }

    setState(() => _isJoining = true);

    try {
      // Try Zoom deep link first (opens Zoom app if installed)
      final deepLink = Uri.parse(
        'zoomus://zoom.us/join?confno=$meetingId${password.isNotEmpty ? '&pwd=$password' : ''}',
      );

      bool launched = false;
      if (await canLaunchUrl(deepLink)) {
        launched = await launchUrl(deepLink, mode: LaunchMode.externalApplication);
      }

      // Fallback: open web browser
      if (!launched) {
        final webUrl = Uri.parse(
          'https://zoom.us/j/$meetingId${password.isNotEmpty ? '?pwd=$password' : ''}',
        );
        await launchUrl(webUrl, mode: LaunchMode.externalApplication);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not open Zoom: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isJoining = false);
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
              // Header
              Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: const Color(0xFF2D8CFF),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(Icons.videocam_rounded, color: Colors.white, size: 26),
                  ),
                  const SizedBox(width: 14),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Join Meeting',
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

              const SizedBox(height: 40),

              // Meeting ID field
              Text(
                'Meeting ID',
                style: theme.textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _meetingIdController,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: const InputDecoration(
                  hintText: '123 4567 8910',
                  prefixIcon: Icon(Icons.tag_rounded),
                ),
                onSubmitted: (_) => _joinMeeting(),
              ),

              const SizedBox(height: 20),

              // Passcode field
              Text(
                'Passcode',
                style: theme.textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _passwordController,
                obscureText: false,
                decoration: const InputDecoration(
                  hintText: 'Enter passcode',
                  prefixIcon: Icon(Icons.lock_outline_rounded),
                ),
                onSubmitted: (_) => _joinMeeting(),
              ),

              const SizedBox(height: 32),

              // Join button
              SizedBox(
                width: double.infinity,
                height: 52,
                child: FilledButton(
                  onPressed: _isJoining ? null : _joinMeeting,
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
                              'Join Meeting',
                              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                            ),
                          ],
                        ),
                ),
              ),

              const Spacer(),

              // Note
              Center(
                child: Text(
                  'Opens Zoom app if installed,\notherwise opens in browser',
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

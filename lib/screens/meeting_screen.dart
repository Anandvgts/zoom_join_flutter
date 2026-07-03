import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:flutter_zoom_videosdk/flutter_zoom_view.dart' as zoom_view;
import 'package:flutter_zoom_videosdk/native/zoom_videosdk.dart';
import 'package:flutter_zoom_videosdk/native/zoom_videosdk_event_listener.dart';
import 'package:flutter_zoom_videosdk/native/zoom_videosdk_user.dart';

class MeetingScreen extends StatefulWidget {
  const MeetingScreen({super.key});

  @override
  State<MeetingScreen> createState() => _MeetingScreenState();
}

class _MeetingScreenState extends State<MeetingScreen> {
  final _zoom = ZoomVideoSdk();
  final _eventListener = ZoomVideoSdkEventListener();
  final List<StreamSubscription> _subs = [];

  ZoomVideoSdkUser? _fullScreenUser;
  List<ZoomVideoSdkUser> _users = [];
  bool _isMuted    = true;
  bool _isVideoOn  = false;

  @override
  void initState() {
    super.initState();
    _setupListeners();
  }

  void _setupListeners() {
    _subs.add(_eventListener.addListener(EventType.onSessionJoin, (data) async {
      data = data as Map;
      final myUser = ZoomVideoSdkUser.fromJson(jsonDecode(data['sessionUser']));
      final remotes = await _zoom.session.getRemoteUsers() ?? [];
      final muted = await myUser.audioStatus?.isMuted() ?? true;
      final videoOn = await myUser.videoStatus?.isOn() ?? false;
      if (mounted) {
        setState(() {
          _fullScreenUser = myUser;
          _users         = [myUser, ...remotes];
          _isMuted       = muted;
          _isVideoOn     = videoOn;
        });
      }
    }));

    _subs.add(_eventListener.addListener(EventType.onSessionLeave, (_) {
      if (mounted) Navigator.pop(context);
    }));

    _subs.add(_eventListener.addListener(EventType.onUserJoin, (data) async {
      data = data as Map;
      final myUser = await _zoom.session.getMySelf();
      final remoteListJson = jsonDecode(data['remoteUsers']) as List;
      final remotes = remoteListJson.map((j) => ZoomVideoSdkUser.fromJson(j)).toList();
      if (mounted) setState(() => _users = [if (myUser != null) myUser, ...remotes]);
    }));

    _subs.add(_eventListener.addListener(EventType.onUserLeave, (data) async {
      final myUser = await _zoom.session.getMySelf();
      final remotes = await _zoom.session.getRemoteUsers() ?? [];
      if (mounted) setState(() => _users = [if (myUser != null) myUser, ...remotes]);
    }));

    _subs.add(_eventListener.addListener(EventType.onUserVideoStatusChanged, (data) async {
      data = data as Map;
      final myUser = await _zoom.session.getMySelf();
      if (myUser == null) return;
      final changed = (jsonDecode(data['changedUsers']) as List)
          .map((j) => ZoomVideoSdkUser.fromJson(j)).toList();
      for (final u in changed) {
        if (u.userId == myUser.userId) {
          final on = await myUser.videoStatus?.isOn() ?? false;
          if (mounted) setState(() => _isVideoOn = on);
        }
      }
    }));

    _subs.add(_eventListener.addListener(EventType.onUserAudioStatusChanged, (data) async {
      data = data as Map;
      final myUser = await _zoom.session.getMySelf();
      if (myUser == null) return;
      final changed = (jsonDecode(data['changedUsers']) as List)
          .map((j) => ZoomVideoSdkUser.fromJson(j)).toList();
      for (final u in changed) {
        if (u.userId == myUser.userId) {
          final muted = await myUser.audioStatus?.isMuted() ?? true;
          if (mounted) setState(() => _isMuted = muted);
        }
      }
    }));
  }

  Future<void> _toggleMute() async {
    final myUser = await _zoom.session.getMySelf();
    if (myUser == null) return;
    if (_isMuted) {
      await _zoom.audioHelper.unMuteAudio(myUser.userId);
    } else {
      await _zoom.audioHelper.muteAudio(myUser.userId);
    }
  }

  Future<void> _toggleVideo() async {
    if (_isVideoOn) {
      await _zoom.videoHelper.stopVideo();
    } else {
      await _zoom.videoHelper.startVideo();
    }
  }

  Future<void> _leaveSession() async {
    await _zoom.leaveSession(false);
  }

  @override
  void dispose() {
    for (final s in _subs) {
      s.cancel();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // Full-screen active speaker
          if (_fullScreenUser != null)
            Positioned.fill(
              child: _VideoTile(
                user: _fullScreenUser!,
                fullScreen: true,
              ),
            )
          else
            const Center(
              child: Text(
                'Connecting...',
                style: TextStyle(color: Colors.white, fontSize: 18),
              ),
            ),

          // Small thumbnails row at bottom-left
          if (_users.length > 1)
            Positioned(
              left: 0,
              right: 0,
              bottom: 100,
              height: 110,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                itemCount: _users.length,
                itemBuilder: (ctx, i) => GestureDetector(
                  onTap: () => setState(() => _fullScreenUser = _users[i]),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: _VideoTile(user: _users[i], fullScreen: false),
                  ),
                ),
              ),
            ),

          // Bottom controls
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Container(
              height: 96,
              color: Colors.black.withValues(alpha: 0.6),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _ControlButton(
                    icon: _isMuted ? Icons.mic_off_rounded : Icons.mic_rounded,
                    label: _isMuted ? 'Unmute' : 'Mute',
                    onTap: _toggleMute,
                  ),
                  _ControlButton(
                    icon: _isVideoOn ? Icons.videocam_rounded : Icons.videocam_off_rounded,
                    label: _isVideoOn ? 'Stop Video' : 'Start Video',
                    onTap: _toggleVideo,
                  ),
                  _ControlButton(
                    icon: Icons.call_end_rounded,
                    label: 'Leave',
                    color: Colors.red,
                    onTap: _leaveSession,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// Video tile — uses flutter_hooks internally (HookWidget)
class _VideoTile extends zoom_view.ZoomView {
  const _VideoTile({
    required ZoomVideoSdkUser super.user,
    required super.fullScreen,
  }) : super(
          sharing: false,
          preview: false,
          focused: false,
          hasMultiCamera: false,
          isPiPView: false,
          multiCameraIndex: '0',
          videoAspect: VideoAspect.PanAndScan,
          resolution: VideoResolution.Resolution360,
        );

  @override
  Widget build(BuildContext context) {
    final isVideoOn = useState(false);

    useEffect(() {
      Future<void>.microtask(() async {
        if (!context.mounted || user == null) return;
        final on = await user!.videoStatus?.isOn() ?? false;
        if (context.mounted) isVideoOn.value = on;
      });
      return null;
    }, [user]);

    final Map<String, dynamic> params = {
      'userId':           user?.userId ?? '',
      'sharing':          sharing,
      'preview':          preview,
      'focused':          focused,
      'hasMultiCamera':   hasMultiCamera,
      'isPiPView':        isPiPView,
      'videoAspect':      videoAspect,
      'fullScreen':       fullScreen,
    };

    if (fullScreen) {
      if (isVideoOn.value || sharing || preview) {
        return SizedBox(
          width: double.infinity,
          height: double.infinity,
          child: zoom_view.View(key: Key('full-${user?.userId}'), creationParams: params),
        );
      } else {
        return Container(
          color: const Color(0xFF232323),
          child: Center(
            child: Text(
              user?.userName ?? '',
              style: const TextStyle(color: Colors.white, fontSize: 18),
            ),
          ),
        );
      }
    } else {
      return Container(
        width: 110,
        height: 110,
        decoration: BoxDecoration(
          color: const Color(0xFF232323),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: const Color(0xFF666666)),
        ),
        child: isVideoOn.value || sharing
            ? zoom_view.View(key: Key('thumb-${user?.userId}'), creationParams: params)
            : Center(
                child: Text(
                  user?.userName ?? '',
                  style: const TextStyle(color: Colors.white, fontSize: 11),
                  textAlign: TextAlign.center,
                ),
              ),
      );
    }
  }
}

class _ControlButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color color;

  const _ControlButton({
    required this.icon,
    required this.label,
    required this.onTap,
    this.color = Colors.white,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: color == Colors.red ? Colors.red : Colors.white24,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: Colors.white, size: 26),
          ),
          const SizedBox(height: 6),
          Text(label, style: const TextStyle(color: Colors.white, fontSize: 11)),
        ],
      ),
    );
  }
}

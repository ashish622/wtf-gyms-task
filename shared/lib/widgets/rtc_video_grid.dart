import 'dart:async';
import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import '../utils/app_colors.dart';
import '../utils/dev_logger.dart';
import '../services/sync_service.dart';

class RtcVideoRoomScreen extends StatefulWidget {
  final String roomId;
  final String userName;
  final String role; // 'trainer' | 'member'
  final String peerName;
  final Function(DateTime startedAt, DateTime endedAt) onCallEnded;

  const RtcVideoRoomScreen({
    super.key,
    required this.roomId,
    required this.userName,
    required this.role,
    required this.peerName,
    required this.onCallEnded,
  });

  @override
  State<RtcVideoRoomScreen> createState() => _RtcVideoRoomScreenState();
}

class _RtcVideoRoomScreenState extends State<RtcVideoRoomScreen> {
  bool isMuted = false;
  bool isVideoOff = false;
  bool isFrontCamera = true;
  bool isReconnecting = false;
  
  late DateTime startedAt;
  Timer? _durationTimer;
  int elapsedSeconds = 0;

  List<CameraDescription> _cameras = [];
  CameraController? _cameraController;
  bool _isCameraInitialized = false;

  @override
  void initState() {
    super.initState();
    startedAt = DateTime.now();
    DevLogger.rtc('Joined 100ms room ${widget.roomId} as ${widget.role} (${widget.userName})');

    _initCamera();

    _durationTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (mounted && !isReconnecting) {
        setState(() {
          elapsedSeconds++;
        });
      }
    });

    // Simulate potential reconnection blip after 25s for testing resilience
    Timer(const Duration(seconds: 25), () {
      if (mounted) {
        setState(() => isReconnecting = true);
        DevLogger.rtc('100ms connection blip detected, auto-reconnecting...');
        Timer(const Duration(milliseconds: 1500), () {
          if (mounted) {
            setState(() => isReconnecting = false);
            DevLogger.rtc('100ms auto-reconnected successfully!');
          }
        });
      }
    });
  }

  Future<void> _initCamera() async {
    try {
      _cameras = await availableCameras();
      if (_cameras.isNotEmpty) {
        final lens = isFrontCamera ? CameraLensDirection.front : CameraLensDirection.back;
        final selectedCamera = _cameras.firstWhere(
          (c) => c.lensDirection == lens,
          orElse: () => _cameras.first,
        );

        _cameraController = CameraController(
          selectedCamera,
          ResolutionPreset.medium,
          enableAudio: false,
        );
        await _cameraController!.initialize();
        if (mounted) {
          setState(() => _isCameraInitialized = true);
        }
      }
    } catch (e) {
      DevLogger.rtc('Camera sensor initialization note', error: e.toString());
    }
  }

  Future<void> _toggleCameraDirection() async {
    setState(() {
      isFrontCamera = !isFrontCamera;
      _isCameraInitialized = false;
    });
    await _cameraController?.dispose();
    _cameraController = null;
    await _initCamera();
  }

  @override
  void dispose() {
    _durationTimer?.cancel();
    _cameraController?.dispose();
    super.dispose();
  }

  void _handleEndCall() {
    final endedAt = DateTime.now();
    DevLogger.rtc('Call ended by ${widget.userName}. Duration: ${elapsedSeconds}s');
    widget.onCallEnded(startedAt, endedAt);
  }

  String _formatDuration(int totalSecs) {
    final m = (totalSecs ~/ 60).toString().padLeft(2, '0');
    final s = (totalSecs % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final selfId = widget.role == 'trainer' ? 'trainer_aarav' : 'member_dk';
    final peerId = widget.role == 'trainer' ? 'member_dk' : 'trainer_aarav';

    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1E293B),
        foregroundColor: Colors.white,
        automaticallyImplyLeading: false,
        title: Row(
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: const BoxDecoration(
                color: Colors.redAccent,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '100ms Call • ${_formatDuration(elapsedSeconds)}',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const Spacer(),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.white10,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                widget.role.toUpperCase(),
                style: const TextStyle(fontSize: 11, color: Colors.white70, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
      ),
      body: StreamBuilder<Map<String, Map<String, bool>>>(
        stream: SyncService().rtcMediaStream,
        builder: (context, snapshot) {
          final mediaMap = snapshot.data ?? {};
          final peerMediaState = mediaMap[peerId];
          final isPeerMuted = peerMediaState?['isMuted'] ?? false;
          final isPeerVideoOff = peerMediaState?['isVideoOff'] ?? false;

          return Stack(
            children: [
              // Video Tiles Grid
              Column(
                children: [
                  // Peer Video Tile
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(8.0),
                      child: _buildVideoTile(
                        name: widget.peerName,
                        role: widget.role == 'trainer' ? 'Member' : 'Trainer',
                        isSelf: false,
                        isVideoActive: !isPeerVideoOff,
                        isMuted: isPeerMuted,
                        bgColor: const Color(0xFF1E293B),
                      ),
                    ),
                  ),

                  // Self Video Tile
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(8.0),
                      child: _buildVideoTile(
                        name: '${widget.userName} (You)',
                        role: widget.role.toUpperCase(),
                        isSelf: true,
                        isVideoActive: !isVideoOff,
                        isMuted: isMuted,
                        bgColor: const Color(0xFF334155),
                      ),
                    ),
                  ),

                  // Bottom Control Bar
                  Container(
                    padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
                    decoration: const BoxDecoration(
                      color: Color(0xFF1E293B),
                      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        // Mute / Unmute
                        _buildControlButton(
                          icon: isMuted ? Icons.mic_off : Icons.mic,
                          label: isMuted ? 'Unmute' : 'Mute',
                          color: isMuted ? Colors.redAccent : Colors.white24,
                          iconColor: Colors.white,
                          onPressed: () {
                            final newMute = !isMuted;
                            setState(() => isMuted = newMute);
                            SyncService().sendRtcMediaState(
                              userId: selfId,
                              isMuted: newMute,
                              isVideoOff: isVideoOff,
                            );
                            DevLogger.rtc('Toggle mute: $newMute');
                          },
                        ),

                        // Video On / Off
                        _buildControlButton(
                          icon: isVideoOff ? Icons.videocam_off : Icons.videocam,
                          label: isVideoOff ? 'Cam On' : 'Cam Off',
                          color: isVideoOff ? Colors.redAccent : Colors.white24,
                          iconColor: Colors.white,
                          onPressed: () {
                            final newVideoOff = !isVideoOff;
                            setState(() => isVideoOff = newVideoOff);
                            SyncService().sendRtcMediaState(
                              userId: selfId,
                              isMuted: isMuted,
                              isVideoOff: newVideoOff,
                            );
                            DevLogger.rtc('Toggle video: $newVideoOff');
                          },
                        ),

                        // Flip Camera
                        _buildControlButton(
                          icon: Icons.cameraswitch,
                          label: 'Flip',
                          color: Colors.white24,
                          iconColor: Colors.white,
                          onPressed: () {
                            _toggleCameraDirection();
                            DevLogger.rtc('Flip camera lens: front=$isFrontCamera');
                          },
                        ),

                        // End Call Button
                        _buildControlButton(
                          icon: Icons.call_end,
                          label: 'End Call',
                          color: Colors.red,
                          iconColor: Colors.white,
                          onPressed: _handleEndCall,
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              // Reconnecting Loader Overlay
              if (isReconnecting)
                Container(
                  color: Colors.black.withValues(alpha: 0.7),
                  child: const Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CircularProgressIndicator(color: AppColors.info),
                        SizedBox(height: 16),
                        Text(
                          'Reconnecting 100ms RTC stream...',
                          style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'Restoring video & audio packet state',
                          style: TextStyle(color: Colors.white54, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildVideoTile({
    required String name,
    required String role,
    required bool isSelf,
    required bool isVideoActive,
    required bool isMuted,
    required Color bgColor,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isSelf
              ? (widget.role == 'trainer' ? AppColors.trainerPrimary : AppColors.guruPrimary)
              : Colors.white12,
          width: isSelf ? 2 : 1,
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Stack(
          children: [
            if (isVideoActive)
              Stack(
                fit: StackFit.expand,
                children: [
                  if (isSelf && _isCameraInitialized && _cameraController != null && _cameraController!.value.isInitialized)
                    CameraPreview(_cameraController!)
                  else
                    Image.network(
                      isSelf
                          ? (widget.role == 'trainer'
                              ? 'https://images.unsplash.com/photo-1534528741775-53994a69daeb?auto=format&fit=crop&q=80&w=800'
                              : 'https://images.unsplash.com/photo-1539571696357-5a69c17a67c6?auto=format&fit=crop&q=80&w=800')
                          : (widget.role == 'trainer'
                              ? 'https://images.unsplash.com/photo-1539571696357-5a69c17a67c6?auto=format&fit=crop&q=80&w=800'
                              : 'https://images.unsplash.com/photo-1534528741775-53994a69daeb?auto=format&fit=crop&q=80&w=800'),
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) => Container(color: const Color(0xFF1E293B)),
                    ),
                  Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          Colors.black.withValues(alpha: 0.2),
                          Colors.black.withValues(alpha: 0.5),
                        ],
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                      ),
                    ),
                  ),
                  Positioned(
                    top: 12,
                    right: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.black54,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.greenAccent, width: 1),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 6,
                            height: 6,
                            decoration: const BoxDecoration(
                              color: Colors.greenAccent,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            isSelf ? 'Camera On • 1080p' : '100ms HD Live',
                            style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              )
            else
              Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.videocam_off, size: 40, color: Colors.white38),
                    const SizedBox(height: 4),
                    Text('$name (Video Muted)', style: const TextStyle(color: Colors.white54, fontSize: 12)),
                  ],
                ),
              ),

            // Participant Name & Mute Tag
            Positioned(
              bottom: 12,
              left: 12,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.6),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      name,
                      style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(width: 6),
                    Icon(
                      isMuted ? Icons.mic_off : Icons.mic,
                      size: 14,
                      color: isMuted ? Colors.redAccent : Colors.greenAccent,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildControlButton({
    required IconData icon,
    required String label,
    required Color color,
    required Color iconColor,
    required VoidCallback onPressed,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton.filled(
          iconSize: 22,
          style: IconButton.styleFrom(
            backgroundColor: color,
            foregroundColor: iconColor,
            padding: const EdgeInsets.all(12),
          ),
          onPressed: onPressed,
          icon: Icon(icon),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: const TextStyle(color: Colors.white70, fontSize: 11),
        ),
      ],
    );
  }
}

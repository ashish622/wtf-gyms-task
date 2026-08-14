import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import '../utils/app_colors.dart';
import '../utils/dev_logger.dart';

class PreJoinDeviceCheckModal extends StatefulWidget {
  final String userName;
  final String role;
  final VoidCallback onJoin;

  const PreJoinDeviceCheckModal({
    super.key,
    required this.userName,
    required this.role,
    required this.onJoin,
  });

  static void show(BuildContext context, {
    required String userName,
    required String role,
    required VoidCallback onJoin,
  }) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => PreJoinDeviceCheckModal(
        userName: userName,
        role: role,
        onJoin: onJoin,
      ),
    );
  }

  @override
  State<PreJoinDeviceCheckModal> createState() => _PreJoinDeviceCheckModalState();
}

class _PreJoinDeviceCheckModalState extends State<PreJoinDeviceCheckModal> {
  bool isMicOn = true;
  bool isCameraOn = true;

  @override
  void initState() {
    super.initState();
    _requestPermissions();
  }

  Future<void> _requestPermissions() async {
    try {
      final cameraStatus = await Permission.camera.request();
      final micStatus = await Permission.microphone.request();
      DevLogger.rtc('Requested permissions - Camera: $cameraStatus, Mic: $micStatus');

      if (!mounted) return;

      final isCameraDenied = cameraStatus.isDenied || cameraStatus.isPermanentlyDenied;
      final isMicDenied = micStatus.isDenied || micStatus.isPermanentlyDenied;

      if (isCameraDenied || isMicDenied) {
        final isPermanentlyDenied = cameraStatus.isPermanentlyDenied || micStatus.isPermanentlyDenied;

        showDialog(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: const Row(
              children: [
                Icon(Icons.videocam_off, color: AppColors.error),
                SizedBox(width: 8),
                Text('Permissions Required'),
              ],
            ),
            content: Text(
              isPermanentlyDenied
                  ? 'Camera and Microphone permissions are permanently denied. Please enable them in your device settings to participate in 100ms video calls.'
                  : 'Camera and Microphone access are needed for 100ms video calls.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('Cancel'),
              ),
              if (isPermanentlyDenied)
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(backgroundColor: AppColors.guruPrimary),
                  onPressed: () {
                    Navigator.pop(dialogContext);
                    openAppSettings();
                  },
                  icon: const Icon(Icons.settings, size: 16),
                  label: const Text('Open Settings'),
                )
              else
                ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: AppColors.guruPrimary),
                  onPressed: () {
                    Navigator.pop(dialogContext);
                    _requestPermissions();
                  },
                  child: const Text('Grant Access'),
                ),
            ],
          ),
        );
      }
    } catch (e) {
      DevLogger.rtc('Permission request error', error: e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey.shade300,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 16),

          const Text(
            'Ready to join? Check mic and camera.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 6),

          Text(
            'Joining as ${widget.role.toUpperCase()} • ${widget.userName}',
            style: const TextStyle(
              fontSize: 14,
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 20),

          // Camera preview box
          Container(
            height: 200,
            width: double.infinity,
            decoration: BoxDecoration(
              color: Colors.black87,
              borderRadius: BorderRadius.circular(16),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Stack(
                children: [
                  if (isCameraOn)
                    Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: widget.role == 'trainer'
                                  ? AppColors.trainerPrimary.withValues(alpha: 0.2)
                                  : AppColors.guruPrimary.withValues(alpha: 0.2),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.videocam,
                              size: 40,
                              color: widget.role == 'trainer' ? AppColors.trainerPrimary : AppColors.guruPrimary,
                            ),
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'Camera Preview Active',
                            style: TextStyle(color: Colors.white70, fontSize: 13),
                          ),
                        ],
                      ),
                    )
                  else
                    const Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.videocam_off, size: 40, color: Colors.redAccent),
                          SizedBox(height: 8),
                          Text('Camera Off', style: TextStyle(color: Colors.white54, fontSize: 13)),
                        ],
                      ),
                    ),

                  Positioned(
                    bottom: 12,
                    left: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.black54,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        widget.userName,
                        style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),

          // Device Toggles
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton.filled(
                iconSize: 24,
                style: IconButton.styleFrom(
                  backgroundColor: isMicOn ? Colors.grey.shade200 : Colors.red.shade100,
                  foregroundColor: isMicOn ? Colors.black87 : Colors.red,
                  padding: const EdgeInsets.all(14),
                ),
                onPressed: () => setState(() => isMicOn = !isMicOn),
                icon: Icon(isMicOn ? Icons.mic : Icons.mic_off),
              ),
              const SizedBox(width: 24),
              IconButton.filled(
                iconSize: 24,
                style: IconButton.styleFrom(
                  backgroundColor: isCameraOn ? Colors.grey.shade200 : Colors.red.shade100,
                  foregroundColor: isCameraOn ? Colors.black87 : Colors.red,
                  padding: const EdgeInsets.all(14),
                ),
                onPressed: () => setState(() => isCameraOn = !isCameraOn),
                icon: Icon(isCameraOn ? Icons.videocam : Icons.videocam_off),
              ),
            ],
          ),
          const SizedBox(height: 24),

          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: widget.role == 'trainer' ? AppColors.trainerPrimary : AppColors.guruPrimary,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: () {
                Navigator.pop(context);
                widget.onJoin();
              },
              icon: const Icon(Icons.video_call),
              label: const Text('Join Call Now', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ),
    );
  }
}

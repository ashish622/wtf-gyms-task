import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../utils/dev_logger.dart';
import '../utils/app_colors.dart';
import '../services/sync_service.dart';

class DevPanelFab extends StatelessWidget {
  const DevPanelFab({super.key});

  @override
  Widget build(BuildContext context) {
    return Positioned(
      bottom: 80,
      right: 16,
      child: FloatingActionButton.small(
        heroTag: 'dev_panel_fab_${context.hashCode}',
        backgroundColor: Colors.black87,
        foregroundColor: Colors.white,
        onPressed: () => DevPanelModal.show(context),
        child: const Icon(Icons.more_vert, size: 20),
      ),
    );
  }
}

class DevPanelModal extends StatefulWidget {
  const DevPanelModal({super.key});

  static void show(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => const DevPanelModal(),
    );
  }

  @override
  State<DevPanelModal> createState() => _DevPanelModalState();
}

class _DevPanelModalState extends State<DevPanelModal> {
  late TextEditingController _hostController;

  @override
  void initState() {
    super.initState();
    _hostController = TextEditingController(text: SyncService().serverHost);
  }

  @override
  void dispose() {
    _hostController.dispose();
    super.dispose();
  }
  @override
  Widget build(BuildContext context) {
    final logs = DevLogger.logs.take(20).toList();

    return Container(
      height: MediaQuery.of(context).size.height * 0.75,
      decoration: const BoxDecoration(
        color: Color(0xFF1E293B), // Dark slate background
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        children: [
          // Header
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              children: [
                const Icon(Icons.bug_report, color: AppColors.warning),
                const SizedBox(width: 8),
                const Text(
                  'WTF DevPanel & Observability',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.close, color: Colors.white70),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),
          const Divider(color: Colors.white24, height: 1),

          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                // Env & Build Info Card
                _buildInfoCard(
                  title: 'Environment & Secrets (Masked)',
                  items: {
                    'Build': 'WTF Gyms AI-Native v1.0.0 (Dart 3.12)',
                    '100ms Access Key': '669a1b92********2f10',
                    '100ms Secret': 'dev_secret_key_********',
                    'Active Base URL': SyncService().baseUrl,
                    'Local Sync': 'WebSocket / Broadcast Stream',
                  },
                ),
                const SizedBox(height: 16),

                // Server Host Configuration Card
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.black26,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.white12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Server Host IP (For Real Physical Device Sync)',
                        style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Currently connecting to: ${SyncService().baseUrl}',
                        style: const TextStyle(color: Colors.greenAccent, fontSize: 12),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _hostController,
                              style: const TextStyle(color: Colors.white, fontSize: 13),
                              decoration: const InputDecoration(
                                hintText: 'e.g. 192.168.1.27 or localhost',
                                hintStyle: TextStyle(color: Colors.white38),
                                isDense: true,
                                contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(backgroundColor: AppColors.guruPrimary),
                            onPressed: () {
                              SyncService().setCustomHost(_hostController.text);
                              setState(() {});
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text('Server host set to ${SyncService().baseUrl}')),
                              );
                            },
                            child: const Text('Connect'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Actions
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.blueGrey.shade800,
                          foregroundColor: Colors.white,
                        ),
                        onPressed: () {
                          final logText = logs.map((e) => e.toString()).join('\n');
                          Clipboard.setData(ClipboardData(text: logText));
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Copied last 20 logs to clipboard!')),
                          );
                        },
                        icon: const Icon(Icons.copy, size: 16),
                        label: const Text('Copy Logs'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.redAccent,
                          side: const BorderSide(color: Colors.redAccent),
                        ),
                        onPressed: () {
                          DevLogger.clear();
                          setState(() {});
                        },
                        icon: const Icon(Icons.delete_outline, size: 16),
                        label: const Text('Clear Logs'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Clear Cache Button
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red.shade900,
                      foregroundColor: Colors.white,
                    ),
                    onPressed: () async {
                      await SyncService().clearAllCaches();
                      if (context.mounted) {
                        setState(() {});
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Cleared all device & server caches!')),
                        );
                      }
                    },
                    icon: const Icon(Icons.cleaning_services, size: 16),
                    label: const Text('Clear All Local & Server Caches'),
                  ),
                ),
                const SizedBox(height: 16),

                const Text(
                  'Structured Log Feed (Last 20)',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),

                if (logs.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(20),
                    child: Center(
                      child: Text(
                        'No logs recorded yet.',
                        style: TextStyle(color: Colors.white38),
                      ),
                    ),
                  )
                else
                  ...logs.map((log) => _buildLogTile(log)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoCard({required String title, required Map<String, String> items}) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF0F172A),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: AppColors.info,
              fontSize: 13,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          ...items.entries.map(
            (e) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Row(
                children: [
                  Text('${e.key}: ', style: const TextStyle(color: Colors.white54, fontSize: 12)),
                  Expanded(
                    child: Text(
                      e.value,
                      style: const TextStyle(color: Colors.white, fontSize: 12, fontFamily: 'monospace'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLogTile(LogEntry log) {
    Color tagColor = Colors.grey;
    if (log.tag.contains('CHAT')) tagColor = Colors.lightBlueAccent;
    if (log.tag.contains('RTC')) tagColor = Colors.amberAccent;
    if (log.tag.contains('SCHEDULE')) tagColor = Colors.greenAccent;
    if (log.tag.contains('AUTH')) tagColor = Colors.purpleAccent;

    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFF0F172A),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: tagColor.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  log.tag,
                  style: TextStyle(
                    color: tagColor,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const Spacer(),
              Text(
                "${log.timestamp.hour.toString().padLeft(2, '0')}:${log.timestamp.minute.toString().padLeft(2, '0')}:${log.timestamp.second.toString().padLeft(2, '0')}",
                style: const TextStyle(color: Colors.white38, fontSize: 11),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            log.message,
            style: const TextStyle(color: Colors.white70, fontSize: 12, fontFamily: 'monospace'),
          ),
          if (log.error != null) ...[
            const SizedBox(height: 2),
            Text(
              'ERR: ${log.error}',
              style: const TextStyle(color: Colors.redAccent, fontSize: 11, fontFamily: 'monospace'),
            ),
          ],
        ],
      ),
    );
  }
}

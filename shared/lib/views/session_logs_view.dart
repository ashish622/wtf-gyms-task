import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:share_plus/share_plus.dart';
import '../models/user_model.dart';
import '../models/session_log_model.dart';
import '../cubits/session_log_cubit.dart';
import '../utils/app_colors.dart';
import '../utils/date_formatter.dart';

class SessionLogsView extends StatefulWidget {
  final UserModel user;
  const SessionLogsView({super.key, required this.user});

  @override
  State<SessionLogsView> createState() => _SessionLogsViewState();
}

class _SessionLogsViewState extends State<SessionLogsView> {
  final List<String> filterChips = const ['All', 'Last 7 days', 'This Month'];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Session Logs & Insights'),
      ),
      body: Column(
        children: [
          // Filter Chips Row
          Container(
            height: 50,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: BlocBuilder<SessionLogCubit, SessionLogState>(
              builder: (context, state) {
                return ListView(
                  scrollDirection: Axis.horizontal,
                  children: filterChips.map((chip) {
                    final isSelected = state.activeFilter == chip;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        selectedColor: widget.user.isTrainer ? AppColors.trainerPrimary : AppColors.guruPrimary,
                        backgroundColor: AppColors.surfaceVariant,
                        label: Text(
                          chip,
                          style: TextStyle(
                            color: isSelected ? Colors.white : AppColors.textPrimary,
                            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                          ),
                        ),
                        selected: isSelected,
                        onSelected: (val) {
                          if (val) {
                            context.read<SessionLogCubit>().setFilter(chip);
                          }
                        },
                      ),
                    );
                  }).toList(),
                );
              },
            ),
          ),

          Expanded(
            child: BlocBuilder<SessionLogCubit, SessionLogState>(
              builder: (context, state) {
                if (state.logs.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.history_outlined, size: 64, color: Colors.grey.shade400),
                        const SizedBox(height: 12),
                        const Text(
                          'No sessions logged yet.',
                          style: TextStyle(color: AppColors.textMuted, fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Schedule your first call to populate your log.',
                          style: TextStyle(color: AppColors.textMuted, fontSize: 14),
                        ),
                        const SizedBox(height: 20),
                        ElevatedButton.icon(
                          onPressed: () => Navigator.pop(context),
                          icon: const Icon(Icons.calendar_month),
                          label: const Text('Schedule your first call'),
                        ),
                      ],
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: state.logs.length,
                  itemBuilder: (context, index) {
                    final log = state.logs[index];
                    return _buildLogCard(context, log);
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLogCard(BuildContext context, SessionLogModel log) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        contentPadding: const EdgeInsets.all(12),
        leading: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: widget.user.isTrainer
                ? AppColors.trainerPrimary.withValues(alpha: 0.1)
                : AppColors.guruPrimary.withValues(alpha: 0.1),
            shape: BoxShape.circle,
          ),
          child: Icon(
            Icons.videocam,
            color: widget.user.isTrainer ? AppColors.trainerPrimary : AppColors.guruPrimary,
          ),
        ),
        title: Row(
          children: [
            Text(
              DateFormatter.formatDate(log.startedAt),
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
            ),
            const Spacer(),
            if (log.rating != null)
              Row(
                children: List.generate(
                  log.rating!,
                  (i) => const Icon(Icons.star, color: Colors.amber, size: 14),
                ),
              ),
          ],
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Text(
              'Duration: ${DateFormatter.formatDuration(log.durationSec)}',
              style: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
            ),
            if (log.trainerNotes?.isNotEmpty ?? false) ...[
              const SizedBox(height: 2),
              Text(
                'Trainer Notes: "${log.trainerNotes}"',
                style: const TextStyle(color: AppColors.textPrimary, fontSize: 12, fontStyle: FontStyle.italic),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ],
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => _showDetailModal(context, log),
      ),
    );
  }

  void _showDetailModal(BuildContext context, SessionLogModel log) {
    final exportSummary = context.read<SessionLogCubit>().getExportSummary(log);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        padding: const EdgeInsets.all(24),
        decoration: const BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),

            Row(
              children: [
                const Text(
                  '100ms Session Detail',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.share_outlined),
                  onPressed: () {
                    Share.share(exportSummary);
                  },
                ),
              ],
            ),
            const Divider(),
            const SizedBox(height: 8),

            _detailRow('Date & Time', DateFormatter.formatFullDateTime(log.startedAt)),
            _detailRow('Duration', DateFormatter.formatDuration(log.durationSec)),
            if (log.rating != null)
              _detailRow('Rating Given', '${log.rating} / 5 Stars ⭐'),
            _detailRow('Member Notes', log.memberNotes?.isNotEmpty ?? false ? log.memberNotes! : 'None'),
            _detailRow('Trainer Notes', log.trainerNotes?.isNotEmpty ?? false ? log.trainerNotes! : 'None'),

            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Close'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.textSecondary, fontSize: 13),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(color: AppColors.textPrimary, fontSize: 14),
            ),
          ),
        ],
      ),
    );
  }
}

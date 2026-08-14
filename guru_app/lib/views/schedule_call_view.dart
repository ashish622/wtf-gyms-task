import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:shared/shared.dart';

class ScheduleCallView extends StatefulWidget {
  final UserModel user;
  const ScheduleCallView({super.key, required this.user});

  @override
  State<ScheduleCallView> createState() => _ScheduleCallViewState();
}

class _ScheduleCallViewState extends State<ScheduleCallView> {
  late DateTime selectedDate;
  TimeOfDay selectedTime = const TimeOfDay(hour: 18, minute: 0); // Default 6:00 PM
  final TextEditingController _noteController = TextEditingController(text: 'Macros & Workout plan review');

  final List<TimeOfDay> availableSlots = const [
    TimeOfDay(hour: 9, minute: 0),
    TimeOfDay(hour: 10, minute: 30),
    TimeOfDay(hour: 14, minute: 0),
    TimeOfDay(hour: 16, minute: 30),
    TimeOfDay(hour: 18, minute: 0),
    TimeOfDay(hour: 19, minute: 30),
  ];

  @override
  void initState() {
    super.initState();
    selectedDate = DateTime.now();
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  DateTime get scheduledDateTime {
    return DateTime(
      selectedDate.year,
      selectedDate.month,
      selectedDate.day,
      selectedTime.hour,
      selectedTime.minute,
    );
  }

  @override
  Widget build(BuildContext context) {
    final next3Days = List.generate(
      3,
      (index) => DateTime.now().add(Duration(days: index)),
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Schedule 100ms Call'),
      ),
      body: BlocListener<CallCubit, CallState>(
        listener: (context, state) {
          if (state.error != null && state.error!.isNotEmpty) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.error!),
                backgroundColor: AppColors.error,
              ),
            );
            context.read<CallCubit>().clearError();
          }
        },
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Select Date (Next 3 Days)',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),

              // Date Selection Chips
              Row(
                children: next3Days.map((date) {
                  final isSelected = selectedDate.day == date.day &&
                      selectedDate.month == date.month &&
                      selectedDate.year == date.year;

                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () => setState(() => selectedDate = date),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 150),
                          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
                          decoration: BoxDecoration(
                            color: isSelected ? AppColors.guruPrimary : AppColors.surfaceVariant,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: isSelected ? AppColors.guruPrimary : AppColors.border,
                              width: isSelected ? 2 : 1,
                            ),
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                DateFormat('EEE').format(date),
                                style: TextStyle(
                                  color: isSelected ? Colors.white : AppColors.textSecondary,
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                DateFormat('MMM d').format(date),
                                style: TextStyle(
                                  color: isSelected ? Colors.white : AppColors.textPrimary,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),

              const SizedBox(height: 24),
              const Text(
                'Select Time Slot (30-min Block)',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),

              // Time Chips Grid
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: availableSlots.map((time) {
                  final isSelected = selectedTime == time;
                  final formattedTime = DateFormat('h:mm a').format(
                    DateTime(2026, 1, 1, time.hour, time.minute),
                  );

                  return ChoiceChip(
                    selectedColor: AppColors.guruPrimary,
                    backgroundColor: AppColors.surfaceVariant,
                    label: Text(
                      formattedTime,
                      style: TextStyle(
                        color: isSelected ? Colors.white : AppColors.textPrimary,
                        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                      ),
                    ),
                    selected: isSelected,
                    onSelected: (val) {
                      if (val) setState(() => selectedTime = time);
                    },
                  );
                }).toList(),
              ),

              const SizedBox(height: 24),
              Row(
                children: [
                  const Text(
                    'Call Note',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const Spacer(),
                  ValueListenableBuilder<TextEditingValue>(
                    valueListenable: _noteController,
                    builder: (context, value, child) {
                      return Text(
                        '${value.text.length}/140',
                        style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
                      );
                    },
                  ),
                ],
              ),
              const SizedBox(height: 8),

              TextField(
                controller: _noteController,
                maxLength: 140,
                maxLines: 3,
                buildCounter: (_, {required currentLength, required isFocused, maxLength}) => null,
                decoration: const InputDecoration(
                  hintText: 'Describe what you want to focus on during this 100ms call...',
                ),
              ),

              const SizedBox(height: 32),

              PrimaryButton(
                label: 'Request Call',
                icon: Icons.calendar_today,
                onPressed: () async {
                  final callCubit = context.read<CallCubit>();
                  final messenger = ScaffoldMessenger.of(context);
                  final navigator = Navigator.of(context);

                  final success = await callCubit.createCallRequest(
                        memberId: widget.user.id,
                        trainerId: widget.user.assignedTrainerId ?? 'trainer_aarav',
                        scheduledFor: scheduledDateTime,
                        note: _noteController.text.trim(),
                      );

                  if (success) {
                    messenger.showSnackBar(
                      const SnackBar(
                        content: Text('Call requested. Waiting for trainer approval.'),
                        backgroundColor: AppColors.success,
                      ),
                    );
                    navigator.pop();
                  }
                },
              ),
              const SizedBox(height: 24),

              // Existing Pending & Approved Requests Card
              BlocBuilder<CallCubit, CallState>(
                builder: (context, state) {
                  final myRequests = state.callRequests.where((r) => r.memberId == widget.user.id).toList();
                  if (myRequests.isEmpty) return const SizedBox.shrink();

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'My Call Requests',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 12),
                      ...myRequests.map((req) => _buildRequestCard(context, req)),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRequestCard(BuildContext context, CallRequestModel req) {
    Color statusColor = AppColors.warning;
    if (req.isApproved) statusColor = AppColors.success;
    if (req.isDeclined) statusColor = AppColors.error;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(14.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.video_call, color: AppColors.guruPrimary, size: 20),
                const SizedBox(width: 8),
                Text(
                  DateFormatter.formatFullDateTime(req.scheduledFor),
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: statusColor),
                  ),
                  child: Text(
                    req.status.toUpperCase(),
                    style: TextStyle(color: statusColor, fontSize: 11, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Note: ${req.note}',
              style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
            ),
            if (req.isDeclined && req.declineReason != null) ...[
              const SizedBox(height: 4),
              Text(
                'Reason: ${req.declineReason}',
                style: const TextStyle(fontSize: 12, color: AppColors.error, fontWeight: FontWeight.bold),
              ),
            ],
            if (req.isApproved) ...[
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(backgroundColor: AppColors.guruPrimary),
                  onPressed: () {
                    PreJoinDeviceCheckModal.show(
                      context,
                      userName: widget.user.name,
                      role: 'member',
                      onJoin: () {
                        context.read<CallCubit>().prepareAndJoinCall(
                              userId: widget.user.id,
                              role: 'member',
                              request: req,
                            );
                      },
                    );
                  },
                  icon: const Icon(Icons.videocam, size: 18),
                  label: const Text('Join 100ms Call'),
                ),
              ),
            ]
          ],
        ),
      ),
    );
  }
}

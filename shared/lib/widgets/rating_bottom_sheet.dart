import 'package:flutter/material.dart';
import '../utils/app_colors.dart';

class RatingBottomSheet extends StatefulWidget {
  final bool isTrainer;
  final Function(int rating, String notes) onSubmit;

  const RatingBottomSheet({
    super.key,
    required this.isTrainer,
    required this.onSubmit,
  });

  static void show(
    BuildContext context, {
    required bool isTrainer,
    required Function(int rating, String notes) onSubmit,
  }) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => RatingBottomSheet(
        isTrainer: isTrainer,
        onSubmit: onSubmit,
      ),
    );
  }

  @override
  State<RatingBottomSheet> createState() => _RatingBottomSheetState();
}

class _RatingBottomSheetState extends State<RatingBottomSheet> {
  int selectedRating = 5;
  final TextEditingController _notesController = TextEditingController();

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Container(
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

            Text(
              widget.isTrainer ? 'Trainer Session Summary' : 'Rate Your 100ms Session',
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 4),

            const Text(
              'Session saved to your logs.',
              style: TextStyle(
                fontSize: 14,
                color: AppColors.success,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 20),

            if (!widget.isTrainer) ...[
              const Text(
                'How was your session with Aarav?',
                style: TextStyle(fontSize: 14, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(5, (index) {
                  final starVal = index + 1;
                  return IconButton(
                    iconSize: 36,
                    icon: Icon(
                      starVal <= selectedRating ? Icons.star : Icons.star_border,
                      color: Colors.amber,
                    ),
                    onPressed: () => setState(() => selectedRating = starVal),
                  );
                }),
              ),
              const SizedBox(height: 16),
            ],

            Text(
              widget.isTrainer ? 'Trainer Notes for Member:' : 'Optional Feedback Note:',
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),

            TextField(
              controller: _notesController,
              maxLines: 3,
              decoration: InputDecoration(
                hintText: widget.isTrainer
                    ? 'e.g. Discussed upper body split, targets met.'
                    : 'e.g. Great form feedback, answered all questions!',
              ),
            ),
            const SizedBox(height: 24),

            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: widget.isTrainer ? AppColors.trainerPrimary : AppColors.guruPrimary,
                ),
                onPressed: () {
                  widget.onSubmit(selectedRating, _notesController.text.trim());
                  Navigator.pop(context);
                },
                child: Text(
                  widget.isTrainer ? 'Mark as Complete' : 'Submit Rating & Save Log',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

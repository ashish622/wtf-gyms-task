import 'package:flutter/material.dart';
import 'package:shared/shared.dart';
import 'chat_view.dart';

class TrainerMembersView extends StatelessWidget {
  final UserModel user;
  const TrainerMembersView({super.key, required this.user});

  @override
  Widget build(BuildContext context) {
    const assignedMembers = [
      AuthService.memberDK,
      UserModel(
        id: 'member_alex',
        role: 'member',
        name: 'Alex Rivera',
        email: 'alex.r@wtfgyms.com',
        avatarUrl: 'https://images.unsplash.com/photo-1539571696357-5a69c17a67c6?auto=format&fit=crop&q=80&w=200',
        assignedTrainerId: 'trainer_aarav',
      ),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Assigned Gym Members'),
      ),
      body: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: assignedMembers.length,
        itemBuilder: (context, index) {
          final member = assignedMembers[index];
          return Card(
            margin: const EdgeInsets.only(bottom: 12),
            child: ListTile(
              contentPadding: const EdgeInsets.all(12),
              leading: CircleAvatar(
                radius: 24,
                backgroundImage: NetworkImage(member.avatarUrl!),
              ),
              title: Row(
                children: [
                  Text(
                    member.name,
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                  const SizedBox(width: 8),
                  if (member.id == 'member_dk')
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppColors.memberBadgeBg,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Text(
                        'DK Persona',
                        style: TextStyle(color: AppColors.memberBadgeText, fontSize: 11, fontWeight: FontWeight.bold),
                      ),
                    ),
                ],
              ),
              subtitle: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(height: 4),
                  Text('Plan: Hypertrophy & Macro Split • Active', style: TextStyle(fontSize: 13, color: AppColors.textSecondary)),
                  SizedBox(height: 2),
                  Text('Lead Trainer: Aarav', style: TextStyle(fontSize: 12, color: AppColors.textMuted)),
                ],
              ),
              trailing: IconButton(
                icon: const Icon(Icons.chat, color: AppColors.trainerPrimary),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => TrainerChatView(user: user)),
                  );
                },
              ),
            ),
          );
        },
      ),
    );
  }
}

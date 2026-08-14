import 'package:equatable/equatable.dart';

class UserModel extends Equatable {
  final String id;
  final String role; // 'trainer' | 'member'
  final String name;
  final String email;
  final String? avatarUrl;
  final String? assignedTrainerId;

  const UserModel({
    required this.id,
    required this.role,
    required this.name,
    required this.email,
    this.avatarUrl,
    this.assignedTrainerId,
  });

  bool get isTrainer => role == 'trainer';
  bool get isMember => role == 'member';

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id'] as String,
      role: json['role'] as String,
      name: json['name'] as String,
      email: json['email'] as String,
      avatarUrl: json['avatarUrl'] as String?,
      assignedTrainerId: json['assignedTrainerId'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'role': role,
      'name': name,
      'email': email,
      'avatarUrl': avatarUrl,
      'assignedTrainerId': assignedTrainerId,
    };
  }

  UserModel copyWith({
    String? id,
    String? role,
    String? name,
    String? email,
    String? avatarUrl,
    String? assignedTrainerId,
  }) {
    return UserModel(
      id: id ?? this.id,
      role: role ?? this.role,
      name: name ?? this.name,
      email: email ?? this.email,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      assignedTrainerId: assignedTrainerId ?? this.assignedTrainerId,
    );
  }

  @override
  List<Object?> get props => [
        id,
        role,
        name,
        email,
        avatarUrl,
        assignedTrainerId,
      ];
}

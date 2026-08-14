import 'package:equatable/equatable.dart';

class RoomMetaModel extends Equatable {
  final String id;
  final String callRequestId;
  final String hmsRoomId;
  final String hmsRoleMember;
  final String hmsRoleTrainer;

  const RoomMetaModel({
    required this.id,
    required this.callRequestId,
    required this.hmsRoomId,
    this.hmsRoleMember = 'member',
    this.hmsRoleTrainer = 'trainer',
  });

  factory RoomMetaModel.fromJson(Map<String, dynamic> json) {
    return RoomMetaModel(
      id: json['id'] as String,
      callRequestId: json['callRequestId'] as String,
      hmsRoomId: json['hmsRoomId'] as String,
      hmsRoleMember: json['hmsRoleMember'] as String? ?? 'member',
      hmsRoleTrainer: json['hmsRoleTrainer'] as String? ?? 'trainer',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'callRequestId': callRequestId,
      'hmsRoomId': hmsRoomId,
      'hmsRoleMember': hmsRoleMember,
      'hmsRoleTrainer': hmsRoleTrainer,
    };
  }

  @override
  List<Object?> get props => [
        id,
        callRequestId,
        hmsRoomId,
        hmsRoleMember,
        hmsRoleTrainer,
      ];
}

import 'dart:async';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user_model.dart';
import '../utils/dev_logger.dart';

class AuthService {
  static final AuthService _instance = AuthService._internal();
  factory AuthService() => _instance;
  AuthService._internal();

  UserModel? _currentUser;
  bool _isOnboarded = false;

  UserModel? get currentUser => _currentUser;
  bool get isOnboarded => _isOnboarded;
  bool get isAuthenticated => _currentUser != null;

  // Pre-seeded Trainers
  static const UserModel trainerAarav = UserModel(
    id: 'trainer_aarav',
    role: 'trainer',
    name: 'Aarav',
    email: 'aarav.lead@wtfgyms.com',
    avatarUrl: 'https://images.unsplash.com/photo-1534528741775-53994a69daeb?auto=format&fit=crop&q=80&w=200',
  );

  static const List<UserModel> seedTrainers = [
    trainerAarav,
    UserModel(
      id: 'trainer_sarah',
      role: 'trainer',
      name: 'Sarah Jenkins',
      email: 'sarah.j@wtfgyms.com',
      avatarUrl: 'https://images.unsplash.com/photo-1494790108377-be9c29b29330?auto=format&fit=crop&q=80&w=200',
    ),
  ];

  // Pre-seeded Member DK
  static const UserModel memberDK = UserModel(
    id: 'member_dk',
    role: 'member',
    name: 'DK',
    email: 'dk@wtfgyms.com',
    avatarUrl: 'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?auto=format&fit=crop&q=80&w=200',
    assignedTrainerId: 'trainer_aarav',
  );

  Future<void> init({required bool isTrainerApp}) async {
    final prefs = await SharedPreferences.getInstance();
    
    if (isTrainerApp) {
      // Trainer App always logs in as Aarav (seeded)
      _currentUser = trainerAarav;
      _isOnboarded = true;
      DevLogger.auth('Trainer App initialized as Aarav (${_currentUser!.id})');
    } else {
      // Guru App (Member DK)
      _isOnboarded = prefs.getBool('guru_onboarded') ?? false;
      final savedName = prefs.getString('guru_user_name');
      final savedTrainerId = prefs.getString('guru_trainer_id');

      if (_isOnboarded) {
        _currentUser = memberDK.copyWith(
          name: savedName ?? 'DK',
          assignedTrainerId: savedTrainerId ?? 'trainer_aarav',
        );
        DevLogger.auth('Guru App restored session for ${currentUser!.name}');
      } else {
        _currentUser = null;
        DevLogger.auth('Guru App requires onboarding');
      }
    }
  }

  Future<UserModel> completeGuruOnboarding({
    required String name,
    required String selectedTrainerId,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('guru_onboarded', true);
    await prefs.setString('guru_user_name', name.trim().isEmpty ? 'DK' : name.trim());
    await prefs.setString('guru_trainer_id', selectedTrainerId);

    _isOnboarded = true;
    _currentUser = memberDK.copyWith(
      name: name.trim().isEmpty ? 'DK' : name.trim(),
      assignedTrainerId: selectedTrainerId,
    );

    DevLogger.auth('Completed Guru onboarding for ${_currentUser!.name}, assigned trainer: $selectedTrainerId');
    return _currentUser!;
  }

  Future<void> resetOnboarding() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('guru_onboarded');
    await prefs.remove('guru_user_name');
    await prefs.remove('guru_trainer_id');
    _isOnboarded = false;
    _currentUser = null;
    DevLogger.auth('Reset onboarding state');
  }
}

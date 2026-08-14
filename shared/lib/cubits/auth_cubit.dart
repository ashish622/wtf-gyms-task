import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import '../models/user_model.dart';
import '../services/auth_service.dart';

abstract class AuthState extends Equatable {
  const AuthState();
  @override
  List<Object?> get props => [];
}

class AuthInitial extends AuthState {}
class AuthLoading extends AuthState {}
class AuthOnboardingRequired extends AuthState {}

class Authenticated extends AuthState {
  final UserModel user;
  const Authenticated(this.user);

  @override
  List<Object?> get props => [user];
}

class AuthCubit extends Cubit<AuthState> {
  final AuthService _authService = AuthService();

  AuthCubit() : super(AuthInitial());

  Future<void> init({required bool isTrainerApp}) async {
    emit(AuthLoading());
    await _authService.init(isTrainerApp: isTrainerApp);
    if (_authService.isAuthenticated) {
      emit(Authenticated(_authService.currentUser!));
    } else {
      emit(AuthOnboardingRequired());
    }
  }

  Future<void> completeOnboarding({
    required String name,
    required String selectedTrainerId,
  }) async {
    emit(AuthLoading());
    final user = await _authService.completeGuruOnboarding(
      name: name,
      selectedTrainerId: selectedTrainerId,
    );
    emit(Authenticated(user));
  }

  Future<void> resetOnboarding({required bool isTrainerApp}) async {
    await _authService.resetOnboarding();
    await init(isTrainerApp: isTrainerApp);
  }
}

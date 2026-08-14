import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared/shared.dart';
import 'views/onboarding_view.dart';
import 'views/home_view.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SyncService().init();
  runApp(const GuruApp());
}

class GuruApp extends StatelessWidget {
  const GuruApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => AuthCubit()..init(isTrainerApp: false)),
        BlocProvider(create: (_) => ChatCubit()..init()),
        BlocProvider(create: (_) => CallCubit()..init()),
        BlocProvider(create: (_) => SessionLogCubit()..init()),
      ],
      child: MaterialApp(
        title: 'WTF Guru App',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.getTheme(isTrainer: false),
        home: BlocBuilder<AuthCubit, AuthState>(
          builder: (context, state) {
            if (state is Authenticated) {
              return GuruHomeView(user: state.user);
            }
            if (state is AuthOnboardingRequired) {
              return const OnboardingView();
            }
            return const Scaffold(
              body: Center(
                child: CircularProgressIndicator(color: AppColors.guruPrimary),
              ),
            );
          },
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared/shared.dart';
import 'views/login_view.dart';
import 'views/home_view.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SyncService().init();
  runApp(const TrainerApp());
}

class TrainerApp extends StatelessWidget {
  const TrainerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => AuthCubit()..init(isTrainerApp: true)),
        BlocProvider(create: (_) => ChatCubit()..init()),
        BlocProvider(create: (_) => CallCubit()..init()),
        BlocProvider(create: (_) => SessionLogCubit()..init()),
      ],
      child: MaterialApp(
        title: 'WTF Trainer App',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.getTheme(isTrainer: true),
        home: BlocBuilder<AuthCubit, AuthState>(
          builder: (context, state) {
            if (state is Authenticated) {
              return TrainerHomeView(user: state.user);
            }
            return const TrainerLoginView();
          },
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

// Imports for your Data and UI layers
import 'data/repositories/health_repository_impl.dart';
import 'presentation/bloc/health_bloc.dart';
import 'presentation/screens/health_screen.dart';

void main() {
  // We only need this binding. No background services are started.
  WidgetsFlutterBinding.ensureInitialized();

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Health Connect App',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
        useMaterial3: true,
      ),
      // We inject the Repository and Bloc here so the screen can access data
      home: RepositoryProvider(
        create: (context) => HealthRepositoryImpl(),
        child: BlocProvider(
          create: (context) =>
              HealthBloc(RepositoryProvider.of<HealthRepositoryImpl>(context)),
          child: const HealthScreen(),
        ),
      ),
    );
  }
}

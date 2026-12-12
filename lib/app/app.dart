import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:superthai/core/services/auth_service.dart';
import 'package:superthai/core/services/theme_service.dart';
import 'package:superthai/ui/screens/navigation/main_container.dart';
import 'package:superthai/ui/screens/welcome/onboarding_screen.dart';
import 'package:superthai/ui/theme/app_theme.dart';

class SuperThaiApp extends StatelessWidget {
  const SuperThaiApp({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<ThemeService>(
      builder: (context, theme, _) {
        return MaterialApp(
          title: 'SuperThai',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.getLightTheme(theme.primaryColor),
          darkTheme: AppTheme.getDarkTheme(theme.primaryColor),
          themeMode: theme.themeMode,
          builder: (context, child) {
            final mediaQuery = MediaQuery.of(context);
            return MediaQuery(
              data: mediaQuery.copyWith(
                textScaler: TextScaler.linear(theme.uiScale),
              ),
              child: child!,
            );
          },
          home: const AppHome(),
        );
      },
    );
  }
}

class AppHome extends StatefulWidget {
  const AppHome({super.key});

  @override
  State<AppHome> createState() => _AppHomeState();
}

class _AppHomeState extends State<AppHome> {
  bool _isLoading = true;
  bool _hasSeenOnboarding = false;

  @override
  void initState() {
    super.initState();
    _checkOnboardingStatus();
  }

  Future<void> _checkOnboardingStatus() async {
    final prefs = await SharedPreferences.getInstance();
    final hasSeen = prefs.getBool('has_seen_onboarding') ?? false;
    if (mounted) {
      setState(() {
        _hasSeenOnboarding = hasSeen;
        _isLoading = false;
      });
    }
  }

  void _finishOnboarding() {
    setState(() {
      _hasSeenOnboarding = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        body: const Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    if (!_hasSeenOnboarding) {
      return OnboardingScreen(
        onComplete: _finishOnboarding,
      );
    }

    return StreamBuilder<User?>(
      stream: context.read<AuthService>().userChanges,
      builder: (context, snapshot) {
        // Firebase restores the persisted user asynchronously on startup.
        // Wait for its initial auth state before initializing app pages that
        // load user-specific data.
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Scaffold(
            backgroundColor: Theme.of(context).scaffoldBackgroundColor,
            body: const Center(child: CircularProgressIndicator()),
          );
        }

        return const MainContainer();
      },
    );
  }
}

import 'package:flutter/material.dart';

import '../features/auth/presentation/screens/auth_gate_screen.dart';
import '../features/auth/presentation/screens/login_screen.dart';
import '../features/auth/presentation/screens/register_screen.dart';
import '../features/alarms/presentation/screens/alarm_screen.dart';
import '../features/home/presentation/screens/home_screen.dart';
import '../features/medications/presentation/screens/medication_form_screen.dart';
import '../features/profile/presentation/screens/profile_edit_screen.dart';
import '../features/profile/presentation/screens/about_screen.dart';
import '../features/profile/presentation/screens/doctor_report_screen.dart';

class AppRouter {
  static final GlobalKey<NavigatorState> navigatorKey =
      GlobalKey<NavigatorState>();

  static const String splash = '/';
  static const String alarm = '/alarm';
  static const String login = '/login';
  static const String register = '/register';
  static const String home = '/home';
  static const String medicationForm = '/medication-form';
  static const String profileEdit = '/profile-edit';
  static const String about = '/about';
  static const String doctorReport = '/doctor-report';

  static Route<dynamic> generateRoute(RouteSettings settings) {
    switch (settings.name) {
      case splash:
        return MaterialPageRoute(builder: (_) => const AuthGateScreen());
      case alarm:
        final args = settings.arguments is AlarmScreenArgs
            ? settings.arguments! as AlarmScreenArgs
            : const AlarmScreenArgs(notificationId: null);
        return MaterialPageRoute(builder: (_) => AlarmScreen(args: args));
      case login:
        return MaterialPageRoute(builder: (_) => const LoginScreen());
      case register:
        return MaterialPageRoute(builder: (_) => const RegisterScreen());
      case home:
        return MaterialPageRoute(builder: (_) => const HomeScreen());
      case medicationForm:
        return MaterialPageRoute(builder: (_) => const MedicationFormScreen());
      case profileEdit:
        return MaterialPageRoute(builder: (_) => const ProfileEditScreen());
      case about:
        return MaterialPageRoute(builder: (_) => const AboutScreen());
      case doctorReport:
        return MaterialPageRoute(builder: (_) => const DoctorReportScreen());
      default:
        return MaterialPageRoute(
          builder: (_) => Scaffold(
            body: Center(
              child: Text('No route defined for ${settings.name}'),
            ),
          ),
        );
    }
  }
}

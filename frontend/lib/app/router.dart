import 'package:go_router/go_router.dart';

import '../core/navigation/app_navigation.dart';
import '../features/students/domain/entities/student.dart';
import '../features/students/presentation/screens/student_detail_screen.dart';
import '../features/students/presentation/screens/student_form_screen.dart';
import '../features/students/presentation/screens/student_list_screen.dart';
import '../screens/admin_schedules_screen.dart';
import '../screens/admin_users_screen.dart';
import '../screens/home_screen.dart';
import '../screens/login_screen.dart';
import '../screens/profile_screen.dart';
import '../screens/register_screen.dart';
import '../screens/splash_screen.dart';

final appRouter = GoRouter(
  navigatorKey: rootNavigatorKey,
  initialLocation: '/splash',
  routes: [
    GoRoute(path: '/splash', builder: (context, state) => const SplashScreen()),
    GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),
    GoRoute(
      path: '/register',
      builder: (context, state) => const RegisterScreen(),
    ),
    GoRoute(path: '/home', builder: (context, state) => const HomeScreen()),
    GoRoute(
      path: '/profile',
      builder: (context, state) => const ProfileScreen(),
    ),
    GoRoute(
      path: '/admin/users',
      builder: (context, state) => const AdminUsersScreen(),
    ),
    GoRoute(
      path: '/admin/schedules',
      builder: (context, state) => const AdminSchedulesScreen(),
    ),
    GoRoute(
      path: '/students',
      builder: (context, state) => const StudentListScreen(),
    ),
    GoRoute(
      path: '/students/new',
      builder: (context, state) => const StudentFormScreen(),
    ),
    GoRoute(
      path: '/students/:studentId/edit',
      builder: (context, state) {
        final studentId = int.parse(state.pathParameters['studentId']!);
        final extra = state.extra;

        if (extra is Student) {
          return StudentFormScreen(student: extra);
        }

        return StudentEditRouteScreen(studentId: studentId);
      },
    ),
    GoRoute(
      path: '/students/:studentId',
      builder: (context, state) => StudentDetailScreen(
        studentId: int.parse(state.pathParameters['studentId']!),
      ),
    ),
  ],
);

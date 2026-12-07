import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';
import '../../models/vacancy_model.dart';
import '../../views/auth/login_screen.dart';
import '../../views/auth/register_screen.dart';
import '../../views/peserta/peserta_dashboard_screen.dart';
import '../../views/peserta/vacancy_list_screen.dart';
import '../../views/peserta/vacancy_detail_screen.dart';
import '../../views/peserta/apply_screen.dart';
import '../../views/peserta/my_applications_screen.dart';
import '../../views/peserta/logbook_screen.dart';
import '../../views/peserta/peserta_profile_screen.dart';
import '../../views/perusahaan/perusahaan_dashboard_screen.dart';
import '../../views/perusahaan/manage_vacancies_screen.dart';
import '../../views/perusahaan/vacancy_form_screen.dart';
import '../../views/perusahaan/applicants_screen.dart';
import '../../views/perusahaan/applicant_detail_screen.dart';
import '../../views/perusahaan/intern_monitoring_screen.dart';
import '../../views/admin/admin_dashboard_screen.dart';
import '../../views/admin/admin_users_screen.dart';
import '../../views/admin/admin_vacancies_screen.dart';
import '../../views/admin/admin_monitoring_screen.dart';
import '../../views/common/notifications_screen.dart';
import '../../views/common/ml_insights_screen.dart';

/// Notifier ringan untuk sinkronisasi status auth ke GoRouter tanpa re-entrant Provider loop
class AuthRouterNotifier extends ChangeNotifier {
  static final AuthRouterNotifier instance = AuthRouterNotifier._();
  AuthRouterNotifier._();

  bool _isLoggedIn = false;
  String _activeRole = 'peserta';

  bool get isLoggedIn => _isLoggedIn;
  String get activeRole => _activeRole;

  void updateAuth({required bool isLoggedIn, required String activeRole}) {
    final normalizedRole = activeRole.trim().toLowerCase();
    final safeRole = (normalizedRole == 'perusahaan' || normalizedRole == 'admin')
        ? normalizedRole
        : 'peserta';

    if (_isLoggedIn == isLoggedIn && _activeRole == safeRole) return;
    _isLoggedIn = isLoggedIn;
    _activeRole = safeRole;

    Future.microtask(notifyListeners);
  }
}

String _dashboardForRole(String role) {
  if (role == 'perusahaan') return '/perusahaan/dashboard';
  if (role == 'admin') return '/admin/dashboard';
  return '/peserta/dashboard';
}

final appRouter = GoRouter(
  initialLocation: '/login',
  refreshListenable: AuthRouterNotifier.instance,
  redirect: (context, state) {
    final auth = AuthRouterNotifier.instance;
    final isLoggedIn = auth.isLoggedIn;
    final loc = state.matchedLocation;
    final isAuthRoute = loc == '/login' || loc == '/register';

    // 1. Jika belum login dan mencoba masuk ke rute privat -> arahkan ke /login
    if (!isLoggedIn) {
      return isAuthRoute ? null : '/login';
    }

    final role = auth.activeRole;
    final targetDashboard = _dashboardForRole(role);

    // 2. Jika sudah login dan masih di /login atau /register -> arahkan ke dashboard perannya
    if (isAuthRoute) {
      return loc == targetDashboard ? null : targetDashboard;
    }

    // 3. Role-Based Access Guard: cegah akses lintas peran lewat URL langsung
    if (loc.startsWith('/admin') && role != 'admin') {
      return loc == targetDashboard ? null : targetDashboard;
    }
    if (loc.startsWith('/perusahaan') && role != 'perusahaan' && role != 'admin') {
      return loc == targetDashboard ? null : targetDashboard;
    }
    if (loc.startsWith('/peserta') && role != 'peserta' && role != 'admin') {
      return loc == targetDashboard ? null : targetDashboard;
    }

    return null;
  },
  routes: [
    GoRoute(
      path: '/login',
      builder: (context, state) => const LoginScreen(),
    ),
    GoRoute(
      path: '/register',
      builder: (context, state) => RegisterScreen(
        initialEmail: state.uri.queryParameters['email'],
      ),
    ),

    // Peserta Routes
    GoRoute(
      path: '/peserta/dashboard',
      builder: (context, state) => const PesertaDashboardScreen(),
    ),
    GoRoute(
      path: '/peserta/lowongan',
      builder: (context, state) => const VacancyListScreen(),
    ),
    GoRoute(
      path: '/peserta/lowongan/:id',
      builder: (context, state) => VacancyDetailScreen(
        vacancyId: state.pathParameters['id'] ?? 'vac-1',
      ),
    ),
    GoRoute(
      path: '/peserta/daftar/:id',
      builder: (context, state) => ApplyScreen(
        vacancyId: state.pathParameters['id'] ?? 'vac-1',
      ),
    ),
    GoRoute(
      path: '/peserta/pendaftaran',
      builder: (context, state) => const MyApplicationsScreen(),
    ),
    GoRoute(
      path: '/peserta/kegiatan',
      builder: (context, state) => const LogbookScreen(),
    ),
    GoRoute(
      path: '/peserta/profil',
      builder: (context, state) => const PesertaProfileScreen(),
    ),

    // Perusahaan Routes
    GoRoute(
      path: '/perusahaan/dashboard',
      builder: (context, state) => const PerusahaanDashboardScreen(),
    ),
    GoRoute(
      path: '/perusahaan/lowongan',
      builder: (context, state) => const ManageVacanciesScreen(),
    ),
    GoRoute(
      path: '/perusahaan/lowongan/tambah',
      builder: (context, state) => const VacancyFormScreen(),
    ),
    GoRoute(
      path: '/perusahaan/lowongan/edit/:id',
      builder: (context, state) => VacancyFormScreen(
        vacancyId: state.pathParameters['id'],
        existingVacancy: state.extra as VacancyModel?,
      ),
    ),
    GoRoute(
      path: '/perusahaan/pelamar',
      builder: (context, state) => const ApplicantsScreen(),
    ),
    GoRoute(
      path: '/perusahaan/pelamar/:id',
      builder: (context, state) => ApplicantDetailScreen(
        applicantId: state.pathParameters['id'] ?? 'app-1',
      ),
    ),
    GoRoute(
      path: '/perusahaan/monitoring',
      builder: (context, state) => const InternMonitoringScreen(),
    ),

    // Admin Routes
    GoRoute(
      path: '/admin/dashboard',
      builder: (context, state) => const AdminDashboardScreen(),
    ),
    GoRoute(
      path: '/admin/users',
      builder: (context, state) => const AdminUsersScreen(),
    ),
    GoRoute(
      path: '/admin/lowongan',
      builder: (context, state) => const AdminVacanciesScreen(),
    ),
    GoRoute(
      path: '/admin/monitoring',
      builder: (context, state) => const AdminMonitoringScreen(),
    ),

    // Common
    GoRoute(
      path: '/notifikasi',
      builder: (context, state) => const NotificationsScreen(),
    ),
    GoRoute(
      path: '/ai-insights',
      builder: (context, state) => const MLInsightsScreen(),
    ),
  ],
);

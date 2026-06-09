import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:provider/provider.dart';
import 'package:shimmer/shimmer.dart';
import 'package:intl/intl.dart';

// ══════════════════════════════════════════════════════════════════════════════
// BRAND TOKENS
// ══════════════════════════════════════════════════════════════════════════════
class C {
  // Emerald-green + warm coral palette
  static const Color green1 = Color(0xFF00695C); // deep teal-green
  static const Color green2 = Color(0xFF26A69A); // medium teal
  static const Color coral = Color(0xFFFF6E6E); // warm coral accent
  static const Color gold = Color(0xFFFFB300); // amber
  static const Color bgLight = Color(0xFFF4F9F8);
  static const Color surface = Color(0xFFFFFFFF);

  // Dark
  static const Color bgDark = Color(0xFF0D1F1E);
  static const Color surfDark = Color(0xFF132420);
  static const Color green1D = Color(0xFF4DB6AC);

  static const List<Color> grad = [Color(0xFF00695C), Color(0xFF26A69A)];
  static const List<Color> gradDark = [Color(0xFF0D1F1E), Color(0xFF132420)];

  // Status
  static Color status(String s) {
    switch (s) {
      case 'pending':
        return const Color(0xFFFF8F00);
      case 'confirmed':
        return const Color(0xFF1565C0);
      case 'processing':
        return const Color(0xFF6A1B9A);
      case 'shipped':
        return const Color(0xFF00838F);
      case 'delivered':
        return const Color(0xFF2E7D32);
      case 'cancelled':
        return const Color(0xFFC62828);
      default:
        return Colors.grey;
    }
  }

  static IconData statusIcon(String s) {
    switch (s) {
      case 'pending':
        return Icons.hourglass_top_rounded;
      case 'confirmed':
        return Icons.check_circle_outline_rounded;
      case 'processing':
        return Icons.sync_rounded;
      case 'shipped':
        return Icons.local_shipping_rounded;
      case 'delivered':
        return Icons.done_all_rounded;
      case 'cancelled':
        return Icons.cancel_outlined;
      default:
        return Icons.receipt_long_rounded;
    }
  }
}

// ══════════════════════════════════════════════════════════════════════════════
// HELPERS — safe Firestore casting
// ══════════════════════════════════════════════════════════════════════════════

/// Safely cast Firestore doc data — avoids _InternalLinkedHashMap cast errors
Map<String, dynamic> _safeMap(dynamic raw) {
  if (raw == null) return {};
  if (raw is Map<String, dynamic>) return raw;
  // Firestore sometimes returns Map<Object?, Object?>
  return Map<String, dynamic>.from(raw as Map);
}

/// Safe numeric → double
double _toDouble(dynamic v) => (v as num?)?.toDouble() ?? 0.0;

/// Safe int
int _toInt(dynamic v) => (v as num?)?.toInt() ?? 0;

Widget _emptyState(IconData icon, String title, String sub) => Center(
  child: Column(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      Icon(icon, size: 72, color: Colors.grey[300]),
      const SizedBox(height: 16),
      Text(
        title,
        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
      ),
      const SizedBox(height: 6),
      Text(sub, style: TextStyle(fontSize: 13, color: Colors.grey[400])),
    ],
  ),
);

void _toast(BuildContext ctx, String msg, {Color color = C.green2}) {
  ScaffoldMessenger.of(ctx).showSnackBar(
    SnackBar(
      content: Text(
        msg,
        style: const TextStyle(
          fontWeight: FontWeight.w600,
          color: Colors.white,
        ),
      ),
      backgroundColor: color,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
  );
}

// ══════════════════════════════════════════════════════════════════════════════
// MAIN
// ══════════════════════════════════════════════════════════════════════════════
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
      ],
      child: Consumer<ThemeProvider>(
        builder: (_, tp, __) => MaterialApp(
          title: 'Ween Admin',
          debugShowCheckedModeBanner: false,
          theme: tp.lightTheme,
          darkTheme: tp.darkTheme,
          themeMode: tp.themeMode,
          home: const AuthWrapper(),
        ),
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════════
// THEME PROVIDER
// ══════════════════════════════════════════════════════════════════════════════
class ThemeProvider extends ChangeNotifier {
  ThemeMode _mode = ThemeMode.system;
  ThemeMode get themeMode => _mode;
  void setThemeMode(ThemeMode m) {
    _mode = m;
    notifyListeners();
  }

  ThemeData get lightTheme => ThemeData(
    brightness: Brightness.light,
    scaffoldBackgroundColor: C.bgLight,
    colorScheme: const ColorScheme.light(
      primary: C.green1,
      secondary: C.green2,
      surface: C.surface,
      tertiary: C.coral,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: C.green1,
      elevation: 0,
      centerTitle: true,
      titleTextStyle: TextStyle(
        color: Colors.white,
        fontSize: 18,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.4,
      ),
      iconTheme: IconThemeData(color: Colors.white),
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      color: C.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: C.green1,
        foregroundColor: Colors.white,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: const Color(0xFFE8F5F3),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: C.green2, width: 2),
      ),
      labelStyle: const TextStyle(color: C.green1),
    ),
  );

  ThemeData get darkTheme => ThemeData(
    brightness: Brightness.dark,
    scaffoldBackgroundColor: C.bgDark,
    colorScheme: const ColorScheme.dark(
      primary: C.green1D,
      secondary: C.green2,
      surface: C.surfDark,
      tertiary: C.coral,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: C.surfDark,
      elevation: 0,
      centerTitle: true,
      titleTextStyle: TextStyle(
        color: Colors.white,
        fontSize: 18,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.4,
      ),
      iconTheme: IconThemeData(color: Colors.white),
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      color: C.surfDark,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: const Color(0xFF1A3330),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: C.green2, width: 2),
      ),
    ),
  );
}

// ══════════════════════════════════════════════════════════════════════════════
// AUTH PROVIDER
// ══════════════════════════════════════════════════════════════════════════════
class AuthProvider extends ChangeNotifier {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final GoogleSignIn _gsi = GoogleSignIn();
  final FirebaseFirestore _fs = FirebaseFirestore.instance;

  User? _user;
  bool _loading = false;
  bool _isAdmin = false;
  String? _error;

  User? get user => _user;
  bool get isLoading => _loading;
  bool get isAdmin => _isAdmin;
  String? get errorMessage => _error;

  AuthProvider() {
    _auth.authStateChanges().listen((u) {
      _user = u;
      if (u != null) {
        _checkAdmin(u.uid);
      } else {
        _isAdmin = false;
        notifyListeners();
      }
    });
  }

  Future<void> _checkAdmin(String uid) async {
    try {
      final doc = await _fs.collection('users').doc(uid).get();
      _isAdmin = doc.exists
          ? (doc.data()?['isAdmin'] as bool? ?? false)
          : false;
    } catch (_) {
      _isAdmin = false;
    }
    notifyListeners();
  }

  Future<User?> signInWithGoogle(BuildContext context) async {
    try {
      _loading = true;
      _error = null;
      notifyListeners();

      final googleUser = await _gsi.signIn();
      if (googleUser == null) {
        _loading = false;
        notifyListeners();
        return null;
      }

      final ga = await googleUser.authentication;
      final cred = GoogleAuthProvider.credential(
        accessToken: ga.accessToken,
        idToken: ga.idToken,
      );

      final uc = await _auth.signInWithCredential(cred);
      final user = uc.user;
      if (user == null) {
        _loading = false;
        notifyListeners();
        return null;
      }

      final docRef = _fs.collection('users').doc(user.uid);
      final doc = await docRef.get();

      if (!doc.exists) {
        await docRef.set({
          'name': user.displayName ?? 'User',
          'email': user.email ?? '',
          'phone': '',
          'photoUrl': user.photoURL ?? '',
          'isAdmin': true,
          'userType': 'admin',
          'createdAt': FieldValue.serverTimestamp(),
          'lastLogin': FieldValue.serverTimestamp(),
        });
        _isAdmin = true;
      } else {
        _isAdmin = doc.data()?['isAdmin'] as bool? ?? false;
        await docRef.update({'lastLogin': FieldValue.serverTimestamp()});
      }

      _user = user;
      _loading = false;
      notifyListeners();
      return user;
    } catch (e) {
      _error = e.toString();
      _loading = false;
      notifyListeners();
      return null;
    }
  }

  Future<void> signOut() async {
    try {
      await _gsi.signOut();
      await _auth.signOut();
      _user = null;
      _isAdmin = false;
      notifyListeners();
    } catch (e) {
      debugPrint('SignOut: $e');
    }
  }
}

// ══════════════════════════════════════════════════════════════════════════════
// AUTH WRAPPER
// ══════════════════════════════════════════════════════════════════════════════
class AuthWrapper extends StatelessWidget {
  const AuthWrapper({super.key});
  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);
    if (auth.isLoading) return const SplashScreen();
    if (auth.user == null) return const LoginScreen();
    if (auth.isAdmin) return const MainAdminScreen();
    return const CustomerPage();
  }
}

// ══════════════════════════════════════════════════════════════════════════════
// SPLASH
// ══════════════════════════════════════════════════════════════════════════════
class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: C.grad,
          ),
        ),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Shimmer.fromColors(
                baseColor: Colors.white,
                highlightColor: Colors.white54,
                child: Container(
                  width: 90,
                  height: 90,
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(26),
                    border: Border.all(color: Colors.white38, width: 2),
                  ),
                  child: const Icon(
                    Icons.storefront_rounded,
                    size: 50,
                    color: Colors.white,
                  ),
                ),
              ),
              const SizedBox(height: 24),
              const Text(
                'WEEN',
                style: TextStyle(
                  fontSize: 44,
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                  letterSpacing: 12,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Samriddhi Industries',
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.white.withOpacity(0.7),
                  letterSpacing: 2,
                ),
              ),
              const SizedBox(height: 48),
              const SizedBox(
                width: 28,
                height: 28,
                child: CircularProgressIndicator(
                  color: Colors.white,
                  strokeWidth: 2.5,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════════
// LOGIN
// ══════════════════════════════════════════════════════════════════════════════
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _ac;
  late Animation<double> _fade;
  late Animation<Offset> _slide;

  @override
  void initState() {
    super.initState();
    _ac = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _fade = CurvedAnimation(parent: _ac, curve: Curves.easeOut);
    _slide = Tween(
      begin: const Offset(0, 0.07),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _ac, curve: Curves.easeOut));
    _ac.forward();
  }

  @override
  void dispose() {
    _ac.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);
    final dark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: dark ? C.gradDark : C.grad,
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
              child: FadeTransition(
                opacity: _fade,
                child: SlideTransition(
                  position: _slide,
                  child: Column(
                    children: [
                      // Logo badge
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(40),
                          border: Border.all(
                            color: Colors.white.withOpacity(0.3),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 38,
                              height: 38,
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Icon(
                                Icons.storefront_rounded,
                                size: 22,
                                color: C.green1,
                              ),
                            ),
                            const SizedBox(width: 12),
                            const Text(
                              'WEEN',
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w900,
                                color: Colors.white,
                                letterSpacing: 5,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Samriddhi Industries',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.white.withOpacity(0.6),
                          letterSpacing: 2,
                        ),
                      ),
                      const SizedBox(height: 36),

                      // Card
                      Container(
                        decoration: BoxDecoration(
                          color: dark ? C.surfDark : Colors.white,
                          borderRadius: BorderRadius.circular(28),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.2),
                              blurRadius: 40,
                              offset: const Offset(0, 12),
                            ),
                          ],
                        ),
                        padding: const EdgeInsets.all(30),
                        child: Column(
                          children: [
                            Text(
                              'Admin Sign In',
                              style: TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w800,
                                color: dark ? Colors.white : C.green1,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Access your business dashboard',
                              style: TextStyle(
                                fontSize: 13,
                                color: dark
                                    ? Colors.grey[400]
                                    : Colors.grey[500],
                              ),
                            ),
                            const SizedBox(height: 28),

                            if (auth.errorMessage != null)
                              Container(
                                padding: const EdgeInsets.all(12),
                                margin: const EdgeInsets.only(bottom: 18),
                                decoration: BoxDecoration(
                                  color: C.coral.withOpacity(0.08),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: C.coral.withOpacity(0.4),
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(
                                      Icons.error_outline_rounded,
                                      color: C.coral,
                                      size: 18,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        auth.errorMessage!,
                                        style: const TextStyle(
                                          color: C.coral,
                                          fontSize: 13,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),

                            SizedBox(
                              width: double.infinity,
                              height: 52,
                              child: ElevatedButton(
                                onPressed: auth.isLoading
                                    ? null
                                    : () async {
                                        final user = await auth
                                            .signInWithGoogle(context);
                                        if (user != null && context.mounted) {
                                          _toast(
                                            context,
                                            'Welcome, ${user.displayName}!',
                                          );
                                        }
                                      },
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: dark
                                      ? const Color(0xFF1A3330)
                                      : C.bgLight,
                                  foregroundColor: dark
                                      ? Colors.white
                                      : C.green1,
                                  elevation: 0,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14),
                                    side: BorderSide(
                                      color: dark
                                          ? Colors.white12
                                          : C.green1.withOpacity(0.2),
                                    ),
                                  ),
                                ),
                                child: auth.isLoading
                                    ? const SizedBox(
                                        width: 22,
                                        height: 22,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: C.green2,
                                        ),
                                      )
                                    : Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          Image.network(
                                            'https://www.gstatic.com/firebasejs/ui/2.0.0/images/auth/google.svg',
                                            height: 22,
                                            width: 22,
                                            errorBuilder: (_, __, ___) =>
                                                const Icon(
                                                  Icons.login,
                                                  size: 22,
                                                ),
                                          ),
                                          const SizedBox(width: 12),
                                          const Text(
                                            'Continue with Google',
                                            style: TextStyle(
                                              fontSize: 15,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ],
                                      ),
                              ),
                            ),
                            const SizedBox(height: 18),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.lock_outline_rounded,
                                  size: 13,
                                  color: Colors.grey[400],
                                ),
                                const SizedBox(width: 5),
                                Text(
                                  'Authorized personnel only',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.grey[400],
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════════
// CUSTOMER PAGE (non-admin)
// ══════════════════════════════════════════════════════════════════════════════
class CustomerPage extends StatelessWidget {
  const CustomerPage({super.key});
  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);
    final user = auth.user;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Ween Customer Portal'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout_rounded),
            onPressed: auth.signOut,
          ),
        ],
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircleAvatar(
                radius: 48,
                backgroundColor: C.bgLight,
                backgroundImage: user?.photoURL != null
                    ? NetworkImage(user!.photoURL!)
                    : null,
                child: user?.photoURL == null
                    ? const Icon(Icons.person, size: 48, color: C.green1)
                    : null,
              ),
              const SizedBox(height: 16),
              Text(
                'Hi, ${user?.displayName?.split(' ').first ?? "there"}!',
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                user?.email ?? '',
                style: TextStyle(color: Colors.grey[500], fontSize: 14),
              ),
              const SizedBox(height: 32),
              Container(
                padding: const EdgeInsets.all(28),
                decoration: BoxDecoration(
                  color: Theme.of(context).cardColor,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: C.coral.withOpacity(0.3)),
                ),
                child: Column(
                  children: [
                    const Icon(Icons.shield_outlined, size: 56, color: C.coral),
                    const SizedBox(height: 16),
                    const Text(
                      'Access Restricted',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'You are not authorised to access the Admin Dashboard.\nPlease contact your administrator.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey[500],
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 24),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: auth.signOut,
                        icon: const Icon(Icons.logout_rounded, size: 18),
                        label: const Text('Sign Out'),
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════════
// MAIN ADMIN SCREEN (bottom nav shell)
// ══════════════════════════════════════════════════════════════════════════════
class MainAdminScreen extends StatefulWidget {
  const MainAdminScreen({super.key});
  @override
  State<MainAdminScreen> createState() => _MainAdminScreenState();
}

class _MainAdminScreenState extends State<MainAdminScreen> {
  int _idx = 0;
  static const _screens = [
    DashboardScreen(),
    ProductsScreen(),
    OrdersScreen(),
    UsersScreen(),
    FeedbacksScreen(),
    ProfileScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      body: _screens[_idx],
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: dark ? C.surfDark : Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.07),
              blurRadius: 16,
              offset: const Offset(0, -3),
            ),
          ],
        ),
        child: BottomNavigationBar(
          currentIndex: _idx,
          onTap: (i) => setState(() => _idx = i),
          type: BottomNavigationBarType.fixed,
          elevation: 0,
          backgroundColor: Colors.transparent,
          selectedItemColor: C.green2,
          unselectedItemColor: Colors.grey,
          selectedFontSize: 11,
          unselectedFontSize: 11,
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.dashboard_rounded),
              label: 'Dashboard',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.inventory_2_rounded),
              label: 'Products',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.receipt_long_rounded),
              label: 'Orders',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.people_alt_rounded),
              label: 'Users',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.chat_bubble_outline_rounded),
              label: 'Feedback',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.person_rounded),
              label: 'Profile',
            ),
          ],
        ),
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════════
// DASHBOARD
// ══════════════════════════════════════════════════════════════════════════════
class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});
  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final _fs = FirebaseFirestore.instance;
  int _orders = 0, _products = 0, _users = 0;
  double _revenue = 0;
  bool _statLoading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (mounted) setState(() => _statLoading = true);
    try {
      final orders = await _fs.collection('orders').get();
      final products = await _fs.collection('products').get();
      final users = await _fs.collection('users').get();
      double rev = 0;
      for (final doc in orders.docs) {
        final d = _safeMap(doc.data());
        if (d['paymentStatus'] == 'verified') {
          rev += _toDouble(d['totalAmount']);
        }
      }
      if (mounted)
        setState(() {
          _orders = orders.size;
          _products = products.size;
          _users = users.size;
          _revenue = rev;
          _statLoading = false;
        });
    } catch (e) {
      if (mounted) setState(() => _statLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);
    final user = auth.user;
    final dark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard'),
        actions: [
          IconButton(icon: const Icon(Icons.refresh_rounded), onPressed: _load),
          PopupMenuButton<ThemeMode>(
            icon: const Icon(Icons.brightness_6_rounded),
            onSelected: (m) => Provider.of<ThemeProvider>(
              context,
              listen: false,
            ).setThemeMode(m),
            itemBuilder: (_) => const [
              PopupMenuItem(value: ThemeMode.light, child: Text('Light Mode')),
              PopupMenuItem(value: ThemeMode.dark, child: Text('Dark Mode')),
              PopupMenuItem(
                value: ThemeMode.system,
                child: Text('System Default'),
              ),
            ],
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        color: C.green2,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Welcome banner
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: C.grad,
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 28,
                      backgroundColor: Colors.white.withOpacity(0.2),
                      backgroundImage: user?.photoURL != null
                          ? NetworkImage(user!.photoURL!)
                          : null,
                      child: user?.photoURL == null
                          ? const Icon(
                              Icons.person,
                              size: 28,
                              color: Colors.white,
                            )
                          : null,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Welcome back,',
                            style: TextStyle(
                              color: Colors.white.withOpacity(0.8),
                              fontSize: 13,
                            ),
                          ),
                          Text(
                            user?.displayName?.split(' ').first ?? 'Admin',
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.18),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: Colors.white.withOpacity(0.4),
                        ),
                      ),
                      child: const Text(
                        'ADMIN',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 11,
                          letterSpacing: 1,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // ── KPI
              _secLabel('Overview'),
              const SizedBox(height: 12),
              _statLoading
                  ? const Center(
                      child: Padding(
                        padding: EdgeInsets.all(24),
                        child: CircularProgressIndicator(color: C.green2),
                      ),
                    )
                  : GridView.count(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      crossAxisCount: 2,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                      childAspectRatio: 1.3,
                      children: [
                        _kpi(
                          'Orders',
                          '$_orders',
                          Icons.receipt_long_rounded,
                          C.green2,
                        ),
                        _kpi(
                          'Products',
                          '$_products',
                          Icons.inventory_2_rounded,
                          C.gold,
                        ),
                        _kpi(
                          'Users',
                          '$_users',
                          Icons.people_alt_rounded,
                          const Color(0xFF0288D1),
                        ),
                        _kpi(
                          'Revenue',
                          '₹${NumberFormat('#,###').format(_revenue)}',
                          Icons.currency_rupee_rounded,
                          C.coral,
                        ),
                      ],
                    ),
              const SizedBox(height: 24),

              // ── Quick actions
              _secLabel('Quick Actions'),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _qa(
                      'Add Product',
                      Icons.add_box_rounded,
                      C.gold,
                      context,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _qa(
                      'View Orders',
                      Icons.receipt_rounded,
                      C.green2,
                      context,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _qa(
                      'Manage Users',
                      Icons.manage_accounts_rounded,
                      const Color(0xFF0288D1),
                      context,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _qa(
                      'Feedbacks',
                      Icons.chat_bubble_outline_rounded,
                      C.coral,
                      context,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  Widget _secLabel(String t) => Text(
    t,
    style: const TextStyle(
      fontSize: 16,
      fontWeight: FontWeight.w700,
      letterSpacing: 0.2,
    ),
  );

  Widget _kpi(String title, String value, IconData icon, Color col) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [col.withOpacity(0.85), col],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: col.withOpacity(0.3),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 20, color: Colors.white),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                ),
              ),
              Text(
                title,
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.white.withOpacity(0.85),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _qa(String title, IconData icon, Color col, BuildContext ctx) {
    final dark = Theme.of(ctx).brightness == Brightness.dark;
    return GestureDetector(
      onTap: () {
        Widget s;
        switch (title) {
          case 'Add Product':
            s = const ProductsScreen();
            break;
          case 'View Orders':
            s = const OrdersScreen();
            break;
          case 'Manage Users':
            s = const UsersScreen();
            break;
          default:
            s = const FeedbacksScreen();
        }
        Navigator.push(ctx, MaterialPageRoute(builder: (_) => s));
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: BoxDecoration(
          color: dark ? C.surfDark : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: col.withOpacity(0.2)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: col.withOpacity(0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, size: 18, color: col),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Icon(
              Icons.arrow_forward_ios_rounded,
              size: 12,
              color: Colors.grey[400],
            ),
          ],
        ),
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════════
// PRODUCTS
// ══════════════════════════════════════════════════════════════════════════════
class ProductsScreen extends StatefulWidget {
  const ProductsScreen({super.key});
  @override
  State<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends State<ProductsScreen> {
  final _fs = FirebaseFirestore.instance;
  final _name = TextEditingController();
  final _price = TextEditingController();
  final _stock = TextEditingController();
  final _cat = TextEditingController();
  final _desc = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    _price.dispose();
    _stock.dispose();
    _cat.dispose();
    _desc.dispose();
    super.dispose();
  }

  void _showAdd() {
    _name.clear();
    _price.clear();
    _stock.clear();
    _cat.clear();
    _desc.clear();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text(
          'Add Product',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        content: SizedBox(
          width: 350,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _field(_name, 'Product Name', Icons.inventory_2_outlined),
                const SizedBox(height: 12),
                _field(
                  _price,
                  'Price (₹)',
                  Icons.currency_rupee_rounded,
                  t: TextInputType.number,
                ),
                const SizedBox(height: 12),
                _field(
                  _stock,
                  'Stock',
                  Icons.numbers_rounded,
                  t: TextInputType.number,
                ),
                const SizedBox(height: 12),
                _field(_cat, 'Category', Icons.category_outlined),
                const SizedBox(height: 12),
                _field(_desc, 'Description', Icons.notes_rounded, lines: 2),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (_name.text.trim().isEmpty) return;
              await _fs.collection('products').add({
                'name': _name.text.trim(),
                'price': double.tryParse(_price.text) ?? 0.0,
                'stock': int.tryParse(_stock.text) ?? 0,
                'category': _cat.text.trim(),
                'description': _desc.text.trim(),
                'createdAt': FieldValue.serverTimestamp(),
              });
              if (ctx.mounted) Navigator.pop(ctx);
              if (mounted) _toast(context, 'Product added!');
            },
            child: const Text('Add Product'),
          ),
        ],
      ),
    );
  }

  Widget _field(
    TextEditingController c,
    String label,
    IconData icon, {
    TextInputType t = TextInputType.text,
    int lines = 1,
  }) => TextField(
    controller: c,
    keyboardType: t,
    maxLines: lines,
    decoration: InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon, size: 20),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      appBar: AppBar(title: const Text('Products')),
      body: StreamBuilder<QuerySnapshot>(
        stream: _fs
            .collection('products')
            .orderBy('createdAt', descending: true)
            .snapshots(),
        builder: (ctx, snap) {
          if (!snap.hasData) {
            return const Center(
              child: CircularProgressIndicator(color: C.green2),
            );
          }
          final docs = snap.data!.docs;
          if (docs.isEmpty)
            return _emptyState(
              Icons.inventory_2_outlined,
              'No products yet',
              'Tap + to add your first product',
            );

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: docs.length,
            itemBuilder: (_, i) {
              final d = _safeMap(docs[i].data());
              final name = d['name']?.toString() ?? 'Product';
              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: dark ? C.surfDark : Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.04),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(colors: C.grad),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Center(
                        child: Text(
                          name.isNotEmpty ? name[0].toUpperCase() : 'P',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            name,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 15,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 6,
                            children: [
                              _chip(
                                '₹${_toDouble(d['price']).toStringAsFixed(0)}',
                                C.green2,
                              ),
                              _chip('Stock: ${_toInt(d['stock'])}', C.gold),
                              if ((d['category']?.toString() ?? '').isNotEmpty)
                                _chip(d['category'].toString(), Colors.grey),
                            ],
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(
                        Icons.delete_outline_rounded,
                        color: C.coral,
                      ),
                      onPressed: () => docs[i].reference.delete(),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAdd,
        backgroundColor: C.green1,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Add Product'),
      ),
    );
  }

  Widget _chip(String label, Color col) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(
      color: col.withOpacity(0.12),
      borderRadius: BorderRadius.circular(8),
    ),
    child: Text(
      label,
      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: col),
    ),
  );
}

// ══════════════════════════════════════════════════════════════════════════════
// ORDERS
// ══════════════════════════════════════════════════════════════════════════════
class OrdersScreen extends StatelessWidget {
  const OrdersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final fs = FirebaseFirestore.instance;
    return Scaffold(
      appBar: AppBar(title: const Text('Orders')),
      body: StreamBuilder<QuerySnapshot>(
        stream: fs
            .collection('orders')
            .orderBy('orderDate', descending: true)
            .snapshots(),
        builder: (ctx, snap) {
          if (!snap.hasData) {
            return const Center(
              child: CircularProgressIndicator(color: C.green2),
            );
          }
          final docs = snap.data!.docs;
          if (docs.isEmpty)
            return _emptyState(
              Icons.receipt_long_outlined,
              'No orders yet',
              'Orders will appear here once placed',
            );

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: docs.length,
            itemBuilder: (_, i) {
              final d = _safeMap(docs[i].data());
              final status = d['status']?.toString() ?? 'pending';
              final total = _toDouble(d['totalAmount']);
              final items = d['items'] as List? ?? [];
              final oid = docs[i].id;
              final short = oid.length > 8 ? oid.substring(0, 8) : oid;
              final col = C.status(status);
              final dark = Theme.of(ctx).brightness == Brightness.dark;

              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: dark ? C.surfDark : Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.04),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Theme(
                  data: Theme.of(
                    ctx,
                  ).copyWith(dividerColor: Colors.transparent),
                  child: ExpansionTile(
                    tilePadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 4,
                    ),
                    leading: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: col.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(C.statusIcon(status), color: col, size: 20),
                    ),
                    title: Text(
                      'Order #$short',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                      ),
                    ),
                    subtitle: Text(
                      '₹${total.toStringAsFixed(2)}  ·  '
                      '${items.length} item${items.length != 1 ? "s" : ""}',
                      style: const TextStyle(fontSize: 12),
                    ),
                    trailing: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: col.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        status.toUpperCase(),
                        style: TextStyle(
                          color: col,
                          fontWeight: FontWeight.bold,
                          fontSize: 10,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                        child: Column(
                          children: [
                            // Customer
                            _oSec(
                              Icons.person_outline_rounded,
                              'Customer',
                              Colors.blue,
                              FutureBuilder<DocumentSnapshot>(
                                future: fs
                                    .collection('users')
                                    .doc(d['userId']?.toString())
                                    .get(),
                                builder: (_, us) {
                                  if (!us.hasData)
                                    return const Text(
                                      'Loading...',
                                      style: TextStyle(fontSize: 13),
                                    );
                                  if (!(us.data?.exists ?? false)) {
                                    return const Text(
                                      'User not found',
                                      style: TextStyle(fontSize: 13),
                                    );
                                  }
                                  final u = _safeMap(us.data!.data());
                                  return Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      _ir(
                                        'Name',
                                        u['name']?.toString() ?? 'N/A',
                                      ),
                                      _ir(
                                        'Email',
                                        u['email']?.toString() ?? 'N/A',
                                      ),
                                      _ir(
                                        'Phone',
                                        u['phone']?.toString() ?? 'N/A',
                                      ),
                                    ],
                                  );
                                },
                              ),
                            ),
                            const SizedBox(height: 10),

                            // Address
                            _oSec(
                              Icons.location_on_outlined,
                              'Delivery Address',
                              Colors.green,
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _safeMap(
                                          d['deliveryAddress'],
                                        )['street']?.toString() ??
                                        'No address',
                                    style: const TextStyle(fontSize: 13),
                                  ),
                                  Text(
                                    '${_safeMap(d['deliveryAddress'])['city'] ?? ''}, '
                                    '${_safeMap(d['deliveryAddress'])['state'] ?? ''}',
                                    style: const TextStyle(fontSize: 13),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 10),

                            // Payment
                            _oSec(
                              Icons.payment_rounded,
                              'Payment',
                              C.gold,
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  _ir(
                                    'Method',
                                    d['paymentMethod']?.toString() ?? 'N/A',
                                  ),
                                  _ir(
                                    'Status',
                                    d['paymentStatus']?.toString() ?? 'N/A',
                                  ),
                                  if (d['paymentStatus'] != 'verified') ...[
                                    const SizedBox(height: 10),
                                    SizedBox(
                                      width: double.infinity,
                                      child: ElevatedButton.icon(
                                        onPressed: () async {
                                          await docs[i].reference.update({
                                            'paymentStatus': 'verified',
                                          });
                                          if (ctx.mounted)
                                            _toast(ctx, 'Payment verified!');
                                        },
                                        icon: const Icon(
                                          Icons.verified_rounded,
                                          size: 18,
                                        ),
                                        label: const Text('Verify Payment'),
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: Colors.green,
                                          padding: const EdgeInsets.symmetric(
                                            vertical: 10,
                                          ),
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(
                                              12,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            const SizedBox(height: 10),

                            // Status update
                            _oSec(
                              Icons.update_rounded,
                              'Update Status',
                              C.green2,
                              DropdownButtonFormField<String>(
                                value: status,
                                decoration: InputDecoration(
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 10,
                                  ),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    borderSide: BorderSide(
                                      color: Colors.grey[300]!,
                                    ),
                                  ),
                                ),
                                items:
                                    const [
                                          'pending',
                                          'confirmed',
                                          'processing',
                                          'shipped',
                                          'delivered',
                                          'cancelled',
                                        ]
                                        .map(
                                          (s) => DropdownMenuItem(
                                            value: s,
                                            child: Text(
                                              s.toUpperCase(),
                                              style: const TextStyle(
                                                fontSize: 13,
                                              ),
                                            ),
                                          ),
                                        )
                                        .toList(),
                                onChanged: (ns) async {
                                  await docs[i].reference.update({
                                    'status': ns,
                                  });
                                  if (ctx.mounted)
                                    _toast(
                                      ctx,
                                      'Status → ${ns?.toUpperCase()}',
                                    );
                                },
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  Widget _oSec(IconData icon, String title, Color col, Widget child) =>
      Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: col.withOpacity(0.06),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: col.withOpacity(0.15)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 16, color: col),
                const SizedBox(width: 6),
                Text(
                  title,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                    color: col,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            child,
          ],
        ),
      );

  Widget _ir(String label, String value) => Padding(
    padding: const EdgeInsets.only(bottom: 4),
    child: Row(
      children: [
        Text(
          '$label: ',
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
        ),
        Expanded(child: Text(value, style: const TextStyle(fontSize: 13))),
      ],
    ),
  );
}

// ══════════════════════════════════════════════════════════════════════════════
// USERS
// ══════════════════════════════════════════════════════════════════════════════
class UsersScreen extends StatelessWidget {
  const UsersScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final fs = FirebaseFirestore.instance;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      appBar: AppBar(title: const Text('Users')),
      body: StreamBuilder<QuerySnapshot>(
        stream: fs.collection('users').snapshots(),
        builder: (_, snap) {
          if (!snap.hasData) {
            return const Center(
              child: CircularProgressIndicator(color: C.green2),
            );
          }
          final docs = snap.data!.docs;
          if (docs.isEmpty)
            return _emptyState(
              Icons.people_outline,
              'No users',
              'User list is empty',
            );

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: docs.length,
            itemBuilder: (_, i) {
              final d = _safeMap(docs[i].data());
              final isAdmin = d['isAdmin'] as bool? ?? false;
              final name = d['name']?.toString() ?? 'User';
              final email = d['email']?.toString() ?? '';
              final photo = d['photoUrl']?.toString() ?? '';

              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: dark ? C.surfDark : Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.04),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 24,
                      backgroundColor: isAdmin ? C.green1 : Colors.grey[300],
                      backgroundImage: photo.isNotEmpty
                          ? NetworkImage(photo)
                          : null,
                      child: photo.isEmpty
                          ? Text(
                              name.isNotEmpty ? name[0].toUpperCase() : 'U',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                              ),
                            )
                          : null,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            name,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 15,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            email,
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey[500],
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: isAdmin
                            ? C.green1.withOpacity(0.12)
                            : Colors.grey.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        isAdmin ? 'ADMIN' : 'CUSTOMER',
                        style: TextStyle(
                          color: isAdmin ? C.green1 : Colors.grey,
                          fontWeight: FontWeight.bold,
                          fontSize: 11,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════════
// FEEDBACKS
// ══════════════════════════════════════════════════════════════════════════════
class FeedbacksScreen extends StatelessWidget {
  const FeedbacksScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final fs = FirebaseFirestore.instance;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      appBar: AppBar(title: const Text('Feedback')),
      body: StreamBuilder<QuerySnapshot>(
        stream: fs
            .collection('feedbacks')
            .orderBy('createdAt', descending: true)
            .snapshots(),
        builder: (_, snap) {
          if (!snap.hasData) {
            return const Center(
              child: CircularProgressIndicator(color: C.green2),
            );
          }
          final docs = snap.data!.docs;
          if (docs.isEmpty)
            return _emptyState(
              Icons.chat_bubble_outline,
              'No feedback yet',
              'Customer feedback will appear here',
            );

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: docs.length,
            itemBuilder: (_, i) {
              final d = _safeMap(docs[i].data());
              final rating = _toDouble(d['rating']);
              final comment = d['comment']?.toString() ?? 'No comment';

              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: dark ? C.surfDark : Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.04),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: C.gold.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.person_outline_rounded,
                        color: C.gold,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: List.generate(
                              5,
                              (j) => Icon(
                                j < rating
                                    ? Icons.star_rounded
                                    : Icons.star_outline_rounded,
                                size: 16,
                                color: C.gold,
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            comment,
                            style: TextStyle(
                              fontSize: 13,
                              color: Colors.grey[600],
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(
                        Icons.delete_outline_rounded,
                        color: C.coral,
                        size: 20,
                      ),
                      onPressed: () => docs[i].reference.delete(),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════════
// PROFILE
// ══════════════════════════════════════════════════════════════════════════════
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final fs = FirebaseFirestore.instance;
    final auth = Provider.of<AuthProvider>(context);
    final user = auth.user;
    final dark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: FutureBuilder<DocumentSnapshot>(
        future: fs.collection('users').doc(user?.uid).get(),
        builder: (_, snap) {
          if (!snap.hasData) {
            return const Center(
              child: CircularProgressIndicator(color: C.green2),
            );
          }
          final d = _safeMap(snap.data!.data());
          final name = d['name']?.toString() ?? user?.displayName ?? 'Admin';
          final email = d['email']?.toString() ?? user?.email ?? '';
          final phone = d['phone']?.toString() ?? 'Not provided';
          final photoUrl = d['photoUrl']?.toString() ?? user?.photoURL ?? '';

          return SingleChildScrollView(
            child: Column(
              children: [
                // Header
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(24, 36, 24, 32),
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      colors: C.grad,
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.only(
                      bottomLeft: Radius.circular(32),
                      bottomRight: Radius.circular(32),
                    ),
                  ),
                  child: Column(
                    children: [
                      Container(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: Colors.white.withOpacity(0.4),
                            width: 3,
                          ),
                        ),
                        child: CircleAvatar(
                          radius: 48,
                          backgroundColor: Colors.white24,
                          backgroundImage: photoUrl.isNotEmpty
                              ? NetworkImage(photoUrl)
                              : null,
                          child: photoUrl.isEmpty
                              ? const Icon(
                                  Icons.person,
                                  size: 48,
                                  color: Colors.white,
                                )
                              : null,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        name,
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        email,
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.8),
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.18),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: Colors.white.withOpacity(0.4),
                          ),
                        ),
                        child: const Text(
                          'ADMINISTRATOR',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 11,
                            letterSpacing: 1.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Column(
                    children: [
                      _pTile(Icons.phone_rounded, 'Phone Number', phone, dark),
                      const SizedBox(height: 12),
                      _pTile(
                        Icons.admin_panel_settings_rounded,
                        'Access Level',
                        'Full administrator privileges',
                        dark,
                        trailing: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: C.green2.withOpacity(0.15),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: const Text(
                            'ACTIVE',
                            style: TextStyle(
                              color: C.green2,
                              fontWeight: FontWeight.bold,
                              fontSize: 11,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Sign out tile
                      GestureDetector(
                        onTap: auth.signOut,
                        child: Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.red.withOpacity(0.05),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: Colors.red.withOpacity(0.2),
                            ),
                          ),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: Colors.red.withOpacity(0.12),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Icon(
                                  Icons.logout_rounded,
                                  color: Colors.red,
                                  size: 20,
                                ),
                              ),
                              const SizedBox(width: 14),
                              const Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Sign Out',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w700,
                                        color: Colors.red,
                                      ),
                                    ),
                                    Text(
                                      'Sign out from your account',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: Colors.redAccent,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const Icon(
                                Icons.arrow_forward_ios_rounded,
                                size: 14,
                                color: Colors.red,
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 28),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _pTile(
    IconData icon,
    String title,
    String sub,
    bool dark, {
    Widget? trailing,
  }) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: dark ? C.surfDark : Colors.white,
      borderRadius: BorderRadius.circular(16),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withOpacity(0.04),
          blurRadius: 8,
          offset: const Offset(0, 2),
        ),
      ],
    ),
    child: Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: C.green1.withOpacity(0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: C.green1, size: 20),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                sub,
                style: TextStyle(fontSize: 12, color: Colors.grey[500]),
              ),
            ],
          ),
        ),
        if (trailing != null) trailing,
      ],
    ),
  );
}

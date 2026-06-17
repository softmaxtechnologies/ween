// import 'dart:convert';
import 'dart:convert';
import 'dart:io';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:http/http.dart' as http;

// ══════════════════════════════════════════════════════════════════════════════
// BRAND TOKENS
// ══════════════════════════════════════════════════════════════════════════════
class AppColors {
  static const Color primaryDarkBlue = Color(0xFF0E3F7A);
  static const Color secondaryBlue = Color(0xFF1975B1);
  static const Color lightBlue = Color(0xFF6696BB);
  static const Color whiteBg = Color(0xFFF5F8FC);
  static const Color yellowHighlight = Color(0xFFE4BF1A);
  static const Color lightYellow = Color(0xFFE6CA6E);
  static const Color redLogo = Color(0xFFD7291C);
  static const Color darkText = Color(0xFF1A2A3A);
  static const Color oliveGreen = Color(0xFF69762D);
  static const Color greyText = Color(0xFF6B7A8A);
  static const Color successGreen = Color(0xFF2E7D32);
  static const Color warningOrange = Color(0xFFE65100);

  static const List<Color> primaryGradient = [primaryDarkBlue, secondaryBlue];

  static Color statusColor(String status) {
    switch (status) {
      case 'pending':
        return const Color(0xFFFF8F00);
      case 'confirmed':
        return const Color(0xFF0E3F7A);
      case 'processing':
        return const Color(0xFF1975B1);
      case 'shipped':
        return const Color(0xFF6696BB);
      case 'delivered':
        return const Color(0xFF69762D);
      case 'cancelled':
        return const Color(0xFFD7291C);
      case 'payment_verification':
        return const Color(0xFFFF8F00);
      default:
        return Colors.grey;
    }
  }

  static IconData statusIcon(String status) {
    switch (status) {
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
      case 'payment_verification':
        return Icons.pending_actions_rounded;
      default:
        return Icons.receipt_long_rounded;
    }
  }
}

// ══════════════════════════════════════════════════════════════════════════════
// HELPERS
// ══════════════════════════════════════════════════════════════════════════════
Map<String, dynamic> safeMap(dynamic raw) {
  if (raw == null) return {};
  if (raw is Map<String, dynamic>) return raw;
  return Map<String, dynamic>.from(raw as Map);
}

double toDouble(dynamic v) => (v as num?)?.toDouble() ?? 0.0;
int toInt(dynamic v) => (v as num?)?.toInt() ?? 0;

void showToast(
  BuildContext ctx,
  String msg, {
  Color color = AppColors.secondaryBlue,
}) {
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
      duration: const Duration(seconds: 2),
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
        ChangeNotifierProvider(create: (_) => EmailProvider()),
      ],
      child: Consumer<ThemeProvider>(
        builder: (_, tp, __) => MaterialApp(
          title: 'Admin Panel',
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
// EMAIL PROVIDER
// ══════════════════════════════════════════════════════════════════════════════
class EmailProvider extends ChangeNotifier {
  final FirebaseFirestore _fs = FirebaseFirestore.instance;
  bool _isSending = false;
  bool get isSending => _isSending;

  Future<void> sendEmail({
    required List<String> toEmails,
    required String subject,
    required String body,
    bool isHtml = false,
  }) async {
    _isSending = true;
    notifyListeners();

    try {
      final response = await http.post(
        Uri.parse('https://samruddhiindustries.netlify.app/api/send-mail'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'to': toEmails,
          'subject': subject,
          'body': body,
          'isHtml': isHtml,
        }),
      );

      if (response.statusCode == 200) {
        _isSending = false;
        notifyListeners();
        return;
      } else {
        throw Exception('Failed to send email');
      }
    } catch (e) {
      _isSending = false;
      notifyListeners();
      rethrow;
    }
  }

  Future<void> sendOrderStatusEmail({
    required String userEmail,
    required String userName,
    required String orderId,
    required String status,
    required double totalAmount,
  }) async {
    final subject = 'Order Status Update - #${orderId.substring(0, 8)}';
    final body =
        '''
      <html>
        <body style="font-family: Arial, sans-serif; max-width: 600px; margin: 0 auto; padding: 20px;">
          <div style="background: linear-gradient(135deg, #0E3F7A, #1975B1); padding: 20px; border-radius: 10px; text-align: center;">
            <h1 style="color: white; margin: 0;">Order Update</h1>
          </div>
          <div style="padding: 20px; border: 1px solid #e0e0e0; border-radius: 0 0 10px 10px;">
            <h2>Hello ${userName},</h2>
            <p>Your order <strong>#${orderId.substring(0, 8)}</strong> status has been updated to:</p>
            <div style="background: #f5f5f5; padding: 15px; border-radius: 8px; text-align: center; margin: 20px 0;">
              <h2 style="color: #0E3F7A; margin: 0; text-transform: uppercase;">${status}</h2>
            </div>
            <p><strong>Total Amount:</strong> ₹${totalAmount.toStringAsFixed(2)}</p>
            <p>Track your order status anytime in the app.</p>
            <hr style="border: 1px solid #eee; margin: 20px 0;">
            <p style="color: #666; font-size: 12px;">This is an automated email. Please do not reply.</p>
          </div>
        </body>
      </html>
    ''';

    await sendEmail(
      toEmails: [userEmail],
      subject: subject,
      body: body,
      isHtml: true,
    );
  }

  Future<void> sendPaymentVerifiedEmail({
    required String userEmail,
    required String userName,
    required String orderId,
    required double totalAmount,
  }) async {
    final subject = 'Payment Verified - Order #${orderId.substring(0, 8)}';
    final body =
        '''
      <html>
        <body style="font-family: Arial, sans-serif; max-width: 600px; margin: 0 auto; padding: 20px;">
          <div style="background: linear-gradient(135deg, #2E7D32, #4CAF50); padding: 20px; border-radius: 10px; text-align: center;">
            <h1 style="color: white; margin: 0;">✅ Payment Verified!</h1>
          </div>
          <div style="padding: 20px; border: 1px solid #e0e0e0; border-radius: 0 0 10px 10px;">
            <h2>Hello ${userName},</h2>
            <p>Your payment for order <strong>#${orderId.substring(0, 8)}</strong> has been verified successfully.</p>
            <div style="background: #e8f5e9; padding: 15px; border-radius: 8px; text-align: center; margin: 20px 0;">
              <h2 style="color: #2E7D32; margin: 0;">₹${totalAmount.toStringAsFixed(2)}</h2>
              <p style="margin: 0; color: #2E7D32;">Payment Confirmed</p>
            </div>
            <p>Your order will be processed and shipped soon.</p>
            <hr style="border: 1px solid #eee; margin: 20px 0;">
            <p style="color: #666; font-size: 12px;">This is an automated email. Please do not reply.</p>
          </div>
        </body>
      </html>
    ''';

    await sendEmail(
      toEmails: [userEmail],
      subject: subject,
      body: body,
      isHtml: true,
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
    scaffoldBackgroundColor: AppColors.whiteBg,
    fontFamily: 'Poppins',
    useMaterial3: true,
    colorScheme: const ColorScheme.light(
      primary: AppColors.primaryDarkBlue,
      secondary: AppColors.secondaryBlue,
      surface: Colors.white,
      tertiary: AppColors.yellowHighlight,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.primaryDarkBlue,
      elevation: 0,
      centerTitle: true,
      titleTextStyle: TextStyle(
        color: Colors.white,
        fontSize: 18,
        fontWeight: FontWeight.w600,
      ),
      iconTheme: IconThemeData(color: Colors.white),
    ),
    cardTheme: CardThemeData(
      elevation: 2,
      shadowColor: Colors.black.withOpacity(0.05),
      color: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.primaryDarkBlue,
        foregroundColor: Colors.white,
        elevation: 0,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.secondaryBlue, width: 2),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: Colors.grey[200]!),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
    ),
  );

  ThemeData get darkTheme => ThemeData(
    brightness: Brightness.dark,
    scaffoldBackgroundColor: const Color(0xFF121212),
    fontFamily: 'Poppins',
    useMaterial3: true,
    colorScheme: const ColorScheme.dark(
      primary: AppColors.secondaryBlue,
      secondary: AppColors.lightBlue,
      surface: Color(0xFF1E1E1E),
      tertiary: AppColors.yellowHighlight,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: Color(0xFF1A1A2E),
      elevation: 0,
      centerTitle: true,
      titleTextStyle: TextStyle(
        color: Colors.white,
        fontSize: 18,
        fontWeight: FontWeight.w600,
      ),
      iconTheme: IconThemeData(color: Colors.white),
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      color: const Color(0xFF1E1E2E),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.secondaryBlue,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: const Color(0xFF2A2A3A),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.secondaryBlue, width: 2),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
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
  bool _loading = true;
  bool _isAdmin = false;
  String? _error;
  Stream<DocumentSnapshot>? _userDocStream;

  User? get user => _user;
  bool get isLoading => _loading;
  bool get isAdmin => _isAdmin;
  String? get errorMessage => _error;

  AuthProvider() {
    _auth.authStateChanges().listen((u) async {
      _user = u;
      if (u != null) {
        await _setupUserStream(u.uid);
        await _setupFCMToken(u.uid);
      } else {
        _isAdmin = false;
        _userDocStream = null;
        _loading = false;
        notifyListeners();
      }
    });
  }

  Future<void> _setupFCMToken(String uid) async {
    try {
      final token = await FirebaseMessaging.instance.getToken();
      if (token != null) {
        await _fs.collection('users').doc(uid).update({'fcmToken': token});
      }
    } catch (e) {
      print('FCM token setup error: $e');
    }
  }

  Future<void> _setupUserStream(String uid) async {
    _userDocStream = _fs.collection('users').doc(uid).snapshots();
    _userDocStream?.listen(
      (doc) {
        if (doc.exists) {
          final data = doc.data() as Map<String, dynamic>?;
          _isAdmin = data?['isAdmin'] as bool? ?? false;
        } else {
          _isAdmin = false;
        }
        _loading = false;
        notifyListeners();
      },
      onError: (error) {
        _loading = false;
        notifyListeners();
      },
    );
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
          'isAdmin': false,
          'userType': 'customer',
          'createdAt': FieldValue.serverTimestamp(),
          'lastLogin': FieldValue.serverTimestamp(),
        });
        _isAdmin = false;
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
    await _gsi.signOut();
    await _auth.signOut();
    _user = null;
    _isAdmin = false;
    _userDocStream = null;
    notifyListeners();
  }
}

// ══════════════════════════════════════════════════════════════════════════════
// AUTH WRAPPER & SPLASH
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

class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(colors: AppColors.primaryGradient),
        ),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 90,
                height: 90,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(26),
                ),
                child: const Icon(
                  Icons.admin_panel_settings_rounded,
                  size: 50,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 24),
              const Text(
                'ADMIN PANEL',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                  letterSpacing: 4,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Complete Management Solution',
                style: TextStyle(
                  fontSize: 13,
                  color: Colors.white.withOpacity(0.7),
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
// LOGIN SCREEN
// ══════════════════════════════════════════════════════════════════════════════
class LoginScreen extends StatelessWidget {
  const LoginScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(colors: AppColors.primaryGradient),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 16,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(60),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.admin_panel_settings_rounded,
                          color: Colors.white,
                          size: 32,
                        ),
                        SizedBox(width: 12),
                        Text(
                          'ADMIN',
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                            letterSpacing: 3,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 40),
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(32),
                      boxShadow: const [
                        BoxShadow(color: Colors.black26, blurRadius: 40),
                      ],
                    ),
                    padding: const EdgeInsets.all(28),
                    child: Column(
                      children: [
                        const Text(
                          'Welcome Back',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            color: AppColors.primaryDarkBlue,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Sign in to manage your store',
                          style: TextStyle(
                            fontSize: 13,
                            color: Colors.grey[500],
                          ),
                        ),
                        const SizedBox(height: 28),
                        if (auth.errorMessage != null)
                          Container(
                            padding: const EdgeInsets.all(12),
                            margin: const EdgeInsets.only(bottom: 16),
                            decoration: BoxDecoration(
                              color: AppColors.redLogo.withOpacity(0.08),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.error_outline,
                                  color: AppColors.redLogo,
                                  size: 18,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    auth.errorMessage!,
                                    style: const TextStyle(
                                      color: AppColors.redLogo,
                                      fontSize: 12,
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
                                    final user = await auth.signInWithGoogle(
                                      context,
                                    );
                                    if (user != null && context.mounted) {
                                      showToast(
                                        context,
                                        'Welcome ${user.displayName?.split(' ').first ?? "User"}!',
                                      );
                                    }
                                  },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.whiteBg,
                              foregroundColor: AppColors.primaryDarkBlue,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                            child: auth.isLoading
                                ? const SizedBox(
                                    width: 22,
                                    height: 22,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(Icons.g_mobiledata, size: 26),
                                      SizedBox(width: 12),
                                      Text(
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
                        const SizedBox(height: 16),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.security,
                              size: 12,
                              color: Colors.grey[400],
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'Secure admin access only',
                              style: TextStyle(
                                fontSize: 10,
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
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════════
// CUSTOMER PAGE
// ══════════════════════════════════════════════════════════════════════════════
class CustomerPage extends StatelessWidget {
  const CustomerPage({super.key});
  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Customer Portal'),
        actions: [
          IconButton(icon: const Icon(Icons.logout), onPressed: auth.signOut),
        ],
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primaryDarkBlue.withOpacity(0.3),
                      blurRadius: 20,
                    ),
                  ],
                ),
                child: const CircleAvatar(
                  radius: 55,
                  backgroundColor: AppColors.lightBlue,
                  child: Icon(Icons.person, size: 48, color: Colors.white),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'Hi ${auth.user?.displayName?.split(' ').first ?? "there"}!',
                style: const TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                auth.user?.email ?? '',
                style: TextStyle(fontSize: 13, color: Colors.grey[500]),
              ),
              const SizedBox(height: 32),
              Container(
                padding: const EdgeInsets.all(28),
                decoration: BoxDecoration(
                  color: dark ? Colors.grey[850] : Colors.white,
                  borderRadius: BorderRadius.circular(28),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.05),
                      blurRadius: 20,
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    const Icon(
                      Icons.security,
                      size: 60,
                      color: AppColors.redLogo,
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Access Restricted',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'You are not authorized to access the Admin Dashboard.\nPlease contact your administrator.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 13, color: Colors.grey[500]),
                    ),
                    const SizedBox(height: 24),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: auth.signOut,
                        icon: const Icon(Icons.logout, size: 18),
                        label: const Text('Sign Out'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.redLogo,
                          padding: const EdgeInsets.symmetric(vertical: 12),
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
// MAIN ADMIN SCREEN
// ══════════════════════════════════════════════════════════════════════════════
class MainAdminScreen extends StatefulWidget {
  const MainAdminScreen({super.key});
  @override
  State<MainAdminScreen> createState() => _MainAdminScreenState();
}

class _MainAdminScreenState extends State<MainAdminScreen> {
  int _idx = 0;
  late List<Widget> _screens;

  @override
  void initState() {
    super.initState();
    _screens = [
      const DashboardScreen(),
      const ProductsScreen(),
      const OrdersScreen(),
      const UsersScreen(),
      const FeedbacksScreen(),
      const ProfileScreen(),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      body: _screens[_idx],
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: dark ? const Color(0xFF1A1A2E) : Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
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
          selectedItemColor: AppColors.yellowHighlight,
          unselectedItemColor: dark ? Colors.white54 : AppColors.greyText,
          selectedFontSize: 11,
          unselectedFontSize: 11,
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.dashboard_outlined),
              activeIcon: Icon(Icons.dashboard),
              label: 'Home',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.inventory_2_outlined),
              activeIcon: Icon(Icons.inventory_2),
              label: 'Products',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.receipt_long_outlined),
              activeIcon: Icon(Icons.receipt_long),
              label: 'Orders',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.people_outline),
              activeIcon: Icon(Icons.people),
              label: 'Users',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.feedback_outlined),
              activeIcon: Icon(Icons.feedback),
              label: 'Feedback',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.person_outline),
              activeIcon: Icon(Icons.person),
              label: 'Profile',
            ),
          ],
        ),
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════════
// DASHBOARD SCREEN WITH EMAIL QUICK ACTION
// ══════════════════════════════════════════════════════════════════════════════
class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});
  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final _fs = FirebaseFirestore.instance;
  int _orders = 0, _products = 0, _users = 0, _feedbacks = 0;
  double _revenue = 0;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _loading = true);
    try {
      final orders = await _fs.collection('orders').get();
      final products = await _fs.collection('products').get();
      final users = await _fs.collection('users').get();
      final feedbacks = await _fs.collection('feedbacks').get();
      double rev = 0;
      for (final doc in orders.docs) {
        final data = safeMap(doc.data());
        if (data['paymentStatus'] == 'verified')
          rev += toDouble(data['totalAmount']);
      }
      setState(() {
        _orders = orders.size;
        _products = products.size;
        _users = users.size;
        _feedbacks = feedbacks.size;
        _revenue = rev;
        _loading = false;
      });
    } catch (e) {
      setState(() => _loading = false);
    }
  }

  void _showEmailDialog(BuildContext context) {
    final emailProvider = Provider.of<EmailProvider>(context, listen: false);
    final fs = FirebaseFirestore.instance;
    final _subjectController = TextEditingController();
    final _bodyController = TextEditingController();
    bool isHtml = false;
    String selectedRecipient = 'all';
    List<String> selectedUsers = [];
    List<Map<String, dynamic>> usersList = [];

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setStateDialog) {
          return AlertDialog(
            title: const Text(
              'Send Email',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            content: SizedBox(
              width: 400,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Recipient selection
                    const Text(
                      'Recipients',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: RadioListTile<String>(
                            title: const Text('All Users'),
                            value: 'all',
                            groupValue: selectedRecipient,
                            onChanged: (v) => setStateDialog(() {
                              selectedRecipient = v!;
                              selectedUsers.clear();
                            }),
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                          ),
                        ),
                        Expanded(
                          child: RadioListTile<String>(
                            title: const Text('Select Users'),
                            value: 'selected',
                            groupValue: selectedRecipient,
                            onChanged: (v) => setStateDialog(() {
                              selectedRecipient = v!;
                              _loadUsers();
                            }),
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                          ),
                        ),
                      ],
                    ),
                    if (selectedRecipient == 'selected') ...[
                      const SizedBox(height: 8),
                      Container(
                        height: 120,
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.grey[300]!),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: FutureBuilder<QuerySnapshot>(
                          future: fs.collection('users').get(),
                          builder: (_, snap) {
                            if (!snap.hasData) {
                              return const Center(
                                child: CircularProgressIndicator(),
                              );
                            }
                            usersList = snap.data!.docs.map((doc) {
                              final data = safeMap(doc.data());
                              return {
                                'id': doc.id,
                                'name': data['name']?.toString() ?? 'User',
                                'email': data['email']?.toString() ?? '',
                              };
                            }).toList();
                            return ListView.builder(
                              itemCount: usersList.length,
                              itemBuilder: (_, i) {
                                final user = usersList[i];
                                final isSelected = selectedUsers.contains(
                                  user['id'],
                                );
                                return CheckboxListTile(
                                  title: Text(
                                    user['name'] ?? 'User',
                                    style: const TextStyle(fontSize: 13),
                                  ),
                                  subtitle: Text(
                                    user['email'] ?? '',
                                    style: const TextStyle(fontSize: 11),
                                  ),
                                  value: isSelected,
                                  onChanged: (_) => setStateDialog(() {
                                    if (isSelected) {
                                      selectedUsers.remove(user['id']);
                                    } else {
                                      selectedUsers.add(user['id']);
                                    }
                                  }),
                                  dense: true,
                                  contentPadding: EdgeInsets.zero,
                                );
                              },
                            );
                          },
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    TextField(
                      controller: _subjectController,
                      decoration: const InputDecoration(
                        labelText: 'Subject',
                        prefixIcon: Icon(Icons.subject),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        const Text(
                          'HTML Format',
                          style: TextStyle(fontSize: 13),
                        ),
                        const SizedBox(width: 8),
                        Switch(
                          value: isHtml,
                          onChanged: (v) => setStateDialog(() {
                            isHtml = v;
                            if (isHtml) {
                              _bodyController.text = '''
<html>
  <body style="font-family: Arial, sans-serif; max-width: 600px; margin: 0 auto; padding: 20px;">
    <div style="background: linear-gradient(135deg, #0E3F7A, #1975B1); padding: 20px; border-radius: 10px; text-align: center;">
      <h1 style="color: white; margin: 0;">Your Brand</h1>
    </div>
    <div style="padding: 20px; border: 1px solid #e0e0e0; border-radius: 0 0 10px 10px;">
      <p>Hello,</p>
      <p>Write your message here...</p>
      <hr style="border: 1px solid #eee; margin: 20px 0;">
      <p style="color: #666; font-size: 12px;">This is an automated email.</p>
    </div>
  </body>
</html>''';
                            } else {
                              _bodyController.text =
                                  'Hello,\n\nWrite your message here...\n\nRegards,\nAdmin';
                            }
                          }),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _bodyController,
                      maxLines: 10,
                      decoration: const InputDecoration(
                        labelText: 'Message Body',
                        alignLabelWithHint: true,
                        prefixIcon: Icon(Icons.message),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancel'),
              ),
              ElevatedButton.icon(
                onPressed: emailProvider.isSending
                    ? null
                    : () async {
                        try {
                          List<String> emails = [];
                          if (selectedRecipient == 'all') {
                            final usersSnapshot = await fs
                                .collection('users')
                                .get();
                            emails = usersSnapshot.docs
                                .map(
                                  (doc) =>
                                      safeMap(
                                        doc.data(),
                                      )['email']?.toString() ??
                                      '',
                                )
                                .where((e) => e.isNotEmpty)
                                .toList();
                          } else {
                            for (final userId in selectedUsers) {
                              final doc = await fs
                                  .collection('users')
                                  .doc(userId)
                                  .get();
                              if (doc.exists) {
                                final email =
                                    safeMap(doc.data())['email']?.toString() ??
                                    '';
                                if (email.isNotEmpty) emails.add(email);
                              }
                            }
                          }

                          if (emails.isEmpty) {
                            showToast(
                              ctx,
                              'No recipients selected',
                              color: AppColors.redLogo,
                            );
                            return;
                          }

                          await emailProvider.sendEmail(
                            toEmails: emails,
                            subject: _subjectController.text.trim(),
                            body: _bodyController.text,
                            isHtml: isHtml,
                          );

                          if (ctx.mounted) {
                            Navigator.pop(ctx);
                            showToast(
                              ctx,
                              'Email sent to ${emails.length} recipient(s)!',
                              color: AppColors.oliveGreen,
                            );
                          }
                        } catch (e) {
                          showToast(
                            ctx,
                            'Failed to send email: $e',
                            color: AppColors.redLogo,
                          );
                        }
                      },
                icon: emailProvider.isSending
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.send),
                label: Text(
                  emailProvider.isSending ? 'Sending...' : 'Send Email',
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _loadUsers() async {
    // This is handled inside the dialog
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard'),
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _loadData),
          PopupMenuButton<ThemeMode>(
            icon: const Icon(Icons.brightness_6),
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
        onRefresh: _loadData,
        color: AppColors.secondaryBlue,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: AppColors.primaryGradient,
                  ),
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Row(
                  children: [
                    Container(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: Colors.white.withOpacity(0.3),
                          width: 2,
                        ),
                      ),
                      child: const CircleAvatar(
                        radius: 28,
                        backgroundColor: Colors.white24,
                        child: Icon(
                          Icons.admin_panel_settings,
                          color: Colors.white,
                          size: 28,
                        ),
                      ),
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
                              fontSize: 12,
                            ),
                          ),
                          Text(
                            auth.user?.displayName?.split(' ').first ?? 'Admin',
                            style: const TextStyle(
                              fontSize: 18,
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
                        color: Colors.white.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(30),
                      ),
                      child: const Text(
                        'ADMIN',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 11,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              const Text(
                'Overview',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 14),
              if (_loading)
                const Center(
                  child: CircularProgressIndicator(
                    color: AppColors.secondaryBlue,
                  ),
                )
              else
                GridView.count(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisCount: 2,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: 1.4,
                  children: [
                    _kpiCard(
                      'Orders',
                      '$_orders',
                      Icons.receipt_long,
                      AppColors.secondaryBlue,
                    ),
                    _kpiCard(
                      'Products',
                      '$_products',
                      Icons.inventory,
                      AppColors.yellowHighlight,
                    ),
                    _kpiCard(
                      'Customers',
                      '$_users',
                      Icons.people,
                      AppColors.lightBlue,
                    ),
                    _kpiCard(
                      'Revenue',
                      '₹${NumberFormat('#,###').format(_revenue)}',
                      Icons.currency_rupee,
                      AppColors.primaryDarkBlue,
                    ),
                  ],
                ),
              const SizedBox(height: 24),
              const Text(
                'Quick Actions',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: _quickAction(
                      'Add Product',
                      Icons.add_box,
                      AppColors.yellowHighlight,
                      () => _navigateTo(const ProductsScreen()),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _quickAction(
                      'View Orders',
                      Icons.receipt,
                      AppColors.secondaryBlue,
                      () => _navigateTo(const OrdersScreen()),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _quickAction(
                      'Manage Users',
                      Icons.people,
                      AppColors.lightBlue,
                      () => _navigateTo(const UsersScreen()),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _quickAction(
                      'Feedback',
                      Icons.feedback,
                      AppColors.oliveGreen,
                      () => _navigateTo(const FeedbacksScreen()),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              // NEW: Email Quick Action
              Row(
                children: [
                  Expanded(
                    child: _quickAction(
                      'Send Email',
                      Icons.email_outlined,
                      AppColors.redLogo,
                      () => _showEmailDialog(context),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _quickAction(
                      'View Profile',
                      Icons.person_outline,
                      AppColors.primaryDarkBlue,
                      () => _navigateTo(const ProfileScreen()),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  Widget _kpiCard(String title, String value, IconData icon, Color color) =>
      Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(colors: [color.withOpacity(0.9), color]),
          borderRadius: BorderRadius.circular(18),
        ),
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.25),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, size: 18, color: Colors.white),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                  ),
                ),
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 11,
                    color: Colors.white.withOpacity(0.9),
                  ),
                ),
              ],
            ),
          ],
        ),
      );

  Widget _quickAction(
    String title,
    IconData icon,
    Color color,
    VoidCallback onTap,
  ) => GestureDetector(
    onTap: onTap,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withOpacity(0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, size: 18, color: color),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              title,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            ),
          ),
          Icon(Icons.arrow_forward_ios, size: 12, color: Colors.grey[400]),
        ],
      ),
    ),
  );

  void _navigateTo(Widget screen) =>
      Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
}

// ══════════════════════════════════════════════════════════════════════════════
// PRODUCTS SCREEN (Removed Email Button from here)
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
  final _category = TextEditingController();
  final _description = TextEditingController();
  String? _base64Image;
  bool _isUploading = false;
  final ImagePicker _picker = ImagePicker();
  String? _editingDocId;

  Future<void> _pickImage() async {
    final picked = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 50,
    );
    if (picked != null) {
      setState(() => _isUploading = true);
      final bytes = await picked.readAsBytes();
      setState(() {
        _base64Image = base64Encode(bytes);
        _isUploading = false;
      });
    }
  }

  void _showAddProductDialog() {
    _name.clear();
    _price.clear();
    _stock.clear();
    _category.clear();
    _description.clear();
    _base64Image = null;
    _editingDocId = null;
    _showProductDialog(isEdit: false);
  }

  void _showEditProductDialog(Map<String, dynamic> data, String docId) {
    _name.text = data['name']?.toString() ?? '';
    _price.text = data['price']?.toString() ?? '';
    _stock.text = data['stock']?.toString() ?? '';
    _category.text = data['category']?.toString() ?? '';
    _description.text = data['description']?.toString() ?? '';
    _base64Image = data['imageBase64']?.toString();
    _editingDocId = docId;
    _showProductDialog(isEdit: true);
  }

  void _showProductDialog({required bool isEdit}) {
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setStateDialog) => AlertDialog(
          title: Text(
            isEdit ? 'Update Product' : 'Add Product',
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          content: SizedBox(
            width: 360,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  GestureDetector(
                    onTap: () async {
                      await _pickImage();
                      setStateDialog(() {});
                    },
                    child: Container(
                      height: 120,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: AppColors.whiteBg,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.lightBlue),
                      ),
                      child: _base64Image != null && _base64Image!.isNotEmpty
                          ? ClipRRect(
                              borderRadius: BorderRadius.circular(14),
                              child: Image.memory(
                                base64Decode(_base64Image!),
                                fit: BoxFit.cover,
                              ),
                            )
                          : Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  _isUploading
                                      ? Icons.hourglass_empty
                                      : Icons.add_photo_alternate,
                                  size: 40,
                                  color: AppColors.primaryDarkBlue,
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  _isUploading
                                      ? 'Uploading...'
                                      : 'Tap to add image',
                                  style: const TextStyle(
                                    color: AppColors.primaryDarkBlue,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: _name,
                    decoration: const InputDecoration(
                      labelText: 'Product Name',
                      prefixIcon: Icon(Icons.inventory),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _price,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Price',
                            prefixIcon: Icon(Icons.currency_rupee),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: _stock,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Stock',
                            prefixIcon: Icon(Icons.numbers),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _category,
                    decoration: const InputDecoration(
                      labelText: 'Category',
                      prefixIcon: Icon(Icons.category),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _description,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'Description',
                      prefixIcon: Icon(Icons.notes),
                    ),
                  ),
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
                if (_name.text.trim().isEmpty) {
                  showToast(
                    ctx,
                    'Enter product name',
                    color: AppColors.redLogo,
                  );
                  return;
                }
                final productData = {
                  'name': _name.text.trim(),
                  'price': double.tryParse(_price.text) ?? 0,
                  'stock': int.tryParse(_stock.text) ?? 0,
                  'category': _category.text.trim(),
                  'description': _description.text.trim(),
                  'imageBase64': _base64Image,
                };

                if (isEdit && _editingDocId != null) {
                  await _fs
                      .collection('products')
                      .doc(_editingDocId)
                      .update(productData);
                  if (ctx.mounted) Navigator.pop(ctx);
                  if (mounted)
                    showToast(
                      context,
                      'Product updated!',
                      color: AppColors.oliveGreen,
                    );
                } else {
                  await _fs.collection('products').add({
                    ...productData,
                    'createdAt': FieldValue.serverTimestamp(),
                  });
                  if (ctx.mounted) Navigator.pop(ctx);
                  if (mounted)
                    showToast(
                      context,
                      'Product added!',
                      color: AppColors.oliveGreen,
                    );
                }
              },
              child: Text(isEdit ? 'Update' : 'Add'),
            ),
          ],
        ),
      ),
    );
  }

  void _updateStock(String docId, int currentStock, int change) async {
    int newStock = currentStock + change;
    if (newStock < 0) {
      showToast(context, 'Stock cannot be negative!', color: AppColors.redLogo);
      return;
    }
    await _fs.collection('products').doc(docId).update({'stock': newStock});
    if (mounted)
      showToast(
        context,
        change > 0 ? 'Stock +$change' : 'Stock $change',
        color: AppColors.oliveGreen,
      );
  }

  Future<void> _deleteProduct(String docId) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Product'),
        content: const Text('Are you sure you want to delete this product?'),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text(
              'Delete',
              style: TextStyle(color: AppColors.redLogo),
            ),
          ),
        ],
      ),
    );
    if (confirm == true) {
      await _fs.collection('products').doc(docId).delete();
      if (mounted)
        showToast(context, 'Product deleted', color: AppColors.redLogo);
    }
  }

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
          if (!snap.hasData)
            return const Center(
              child: CircularProgressIndicator(color: AppColors.secondaryBlue),
            );
          final docs = snap.data!.docs;
          if (docs.isEmpty)
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.inventory,
                    size: 64,
                    color: dark ? Colors.grey[600] : Colors.grey[300],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'No products',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: dark ? Colors.white70 : AppColors.darkText,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Tap + to add your first product',
                    style: TextStyle(
                      fontSize: 13,
                      color: dark ? Colors.grey[500] : AppColors.greyText,
                    ),
                  ),
                ],
              ),
            );
          return ListView.builder(
            padding: const EdgeInsets.all(14),
            itemCount: docs.length,
            itemBuilder: (_, i) {
              final data = safeMap(docs[i].data());
              final docId = docs[i].id;
              final name = data['name']?.toString() ?? 'Product';
              final price = toDouble(data['price']);
              final stock = toInt(data['stock']);
              final category = data['category']?.toString() ?? '';
              final imageBase64 = data['imageBase64']?.toString();
              final lowStock = stock < 10;
              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: dark ? const Color(0xFF1E1E2E) : Colors.white,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(14),
                            child: imageBase64 != null && imageBase64.isNotEmpty
                                ? Image.memory(
                                    base64Decode(imageBase64),
                                    width: 60,
                                    height: 60,
                                    fit: BoxFit.cover,
                                  )
                                : Container(
                                    width: 60,
                                    height: 60,
                                    decoration: BoxDecoration(
                                      gradient: const LinearGradient(
                                        colors: AppColors.primaryGradient,
                                      ),
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                    child: Center(
                                      child: Text(
                                        name[0].toUpperCase(),
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 24,
                                          fontWeight: FontWeight.bold,
                                        ),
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
                                const SizedBox(height: 4),
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 4,
                                  children: [
                                    _chip(
                                      '₹${price.toStringAsFixed(0)}',
                                      AppColors.secondaryBlue,
                                    ),
                                    _chip(
                                      'Stock: $stock',
                                      lowStock
                                          ? AppColors.redLogo
                                          : AppColors.oliveGreen,
                                    ),
                                    if (category.isNotEmpty)
                                      _chip(category, AppColors.lightBlue),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          Column(
                            children: [
                              IconButton(
                                icon: const Icon(
                                  Icons.edit_outlined,
                                  color: AppColors.secondaryBlue,
                                  size: 20,
                                ),
                                onPressed: () =>
                                    _showEditProductDialog(data, docId),
                                tooltip: 'Edit Product',
                              ),
                              IconButton(
                                icon: const Icon(
                                  Icons.delete_outline,
                                  color: AppColors.redLogo,
                                  size: 20,
                                ),
                                onPressed: () => _deleteProduct(docId),
                                tooltip: 'Delete Product',
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: dark
                            ? const Color(0xFF2A2A3A)
                            : AppColors.whiteBg,
                        borderRadius: const BorderRadius.only(
                          bottomLeft: Radius.circular(20),
                          bottomRight: Radius.circular(20),
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Update Stock',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Row(
                            children: [
                              IconButton(
                                icon: const Icon(
                                  Icons.remove_circle_outline,
                                  color: AppColors.redLogo,
                                ),
                                iconSize: 24,
                                padding: EdgeInsets.zero,
                                constraints: const BoxConstraints(),
                                onPressed: () => _updateStock(docId, stock, -1),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: dark ? Colors.grey[800] : Colors.white,
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: Text(
                                  '$stock',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                  ),
                                ),
                              ),
                              IconButton(
                                icon: const Icon(
                                  Icons.add_circle_outline,
                                  color: AppColors.oliveGreen,
                                ),
                                iconSize: 24,
                                padding: EdgeInsets.zero,
                                constraints: const BoxConstraints(),
                                onPressed: () => _updateStock(docId, stock, 1),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showAddProductDialog,
        backgroundColor: AppColors.primaryDarkBlue,
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _chip(String label, Color color) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(
      color: color.withOpacity(0.12),
      borderRadius: BorderRadius.circular(10),
    ),
    child: Text(
      label,
      style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: color),
    ),
  );
}

// ══════════════════════════════════════════════════════════════════════════════
// ORDERS SCREEN
// ══════════════════════════════════════════════════════════════════════════════
class OrdersScreen extends StatelessWidget {
  const OrdersScreen({super.key});

  Future<void> _confirmStatusChange(
    DocumentReference ref,
    String currentStatus,
    BuildContext ctx,
    String userEmail,
    String userName,
    String orderId,
    double totalAmount,
  ) async {
    String? selectedStatus = currentStatus;
    final emailProvider = Provider.of<EmailProvider>(ctx, listen: false);

    final confirmed = await showDialog<bool>(
      context: ctx,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (dialogCtx, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.secondaryBlue.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.update,
                  color: AppColors.secondaryBlue,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              const Text(
                'Update Order Status',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Current: ${currentStatus.toUpperCase()}',
                style: TextStyle(fontSize: 12, color: Colors.grey[500]),
              ),
              const SizedBox(height: 12),
              const Text(
                'Select new status:',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 10),
              ...[
                'pending',
                'confirmed',
                'processing',
                'shipped',
                'delivered',
                'cancelled',
              ].map(
                (s) => RadioListTile<String>(
                  value: s,
                  groupValue: selectedStatus,
                  onChanged: (v) => setDialogState(() => selectedStatus = v),
                  title: Text(
                    s.toUpperCase(),
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.statusColor(s),
                    ),
                  ),
                  activeColor: AppColors.secondaryBlue,
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                ),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.secondaryBlue.withOpacity(0.06),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.email_outlined,
                      size: 16,
                      color: AppColors.secondaryBlue,
                    ),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        'Email notification will be sent to customer',
                        style: TextStyle(fontSize: 12),
                      ),
                    ),
                    Switch(
                      value: true,
                      onChanged: (v) {},
                      activeColor: AppColors.oliveGreen,
                    ),
                  ],
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogCtx, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: selectedStatus == currentStatus
                  ? null
                  : () => Navigator.pop(dialogCtx, true),
              child: const Text('Confirm Change'),
            ),
          ],
        ),
      ),
    );

    if (confirmed == true &&
        selectedStatus != null &&
        selectedStatus != currentStatus) {
      await ref.update({'status': selectedStatus});

      if (userEmail.isNotEmpty) {
        try {
          await emailProvider.sendOrderStatusEmail(
            userEmail: userEmail,
            userName: userName,
            orderId: orderId,
            status: selectedStatus!,
            totalAmount: totalAmount,
          );
        } catch (e) {
          print('Email send error: $e');
        }
      }

      if (ctx.mounted)
        showToast(ctx, 'Status → ${selectedStatus!.toUpperCase()}');
    }
  }

  Future<void> _confirmVerifyPayment(
    DocumentReference ref,
    String paymentMethod,
    String? transactionId,
    BuildContext ctx,
    String userEmail,
    String userName,
    String orderId,
    double totalAmount,
  ) async {
    final emailProvider = Provider.of<EmailProvider>(ctx, listen: false);

    final confirmed = await showDialog<bool>(
      context: ctx,
      builder: (dialogCtx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColors.oliveGreen.withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.verified_user,
                color: AppColors.oliveGreen,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            const Text(
              'Verify Payment',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (paymentMethod.toLowerCase() == 'qr' ||
                paymentMethod.toLowerCase() == 'online' ||
                paymentMethod.toLowerCase() == 'upi') ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.yellowHighlight.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: AppColors.yellowHighlight.withOpacity(0.4),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Transaction ID',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: AppColors.greyText,
                      ),
                    ),
                    const SizedBox(height: 4),
                    SelectableText(
                      (transactionId != null && transactionId.isNotEmpty)
                          ? transactionId
                          : 'No transaction ID submitted',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color:
                            (transactionId != null && transactionId.isNotEmpty)
                            ? AppColors.primaryDarkBlue
                            : AppColors.redLogo,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.secondaryBlue.withOpacity(0.06),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.info_outline,
                    size: 16,
                    color: AppColors.secondaryBlue,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      paymentMethod.toLowerCase() == 'cod'
                          ? 'Mark this COD order payment as verified?\nThis action cannot be undone.'
                          : 'Please match the Transaction ID above before verifying.\nThis action cannot be undone.',
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.oliveGreen.withOpacity(0.06),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.email_outlined,
                    size: 16,
                    color: AppColors.oliveGreen,
                  ),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'Email notification will be sent to customer',
                      style: TextStyle(fontSize: 12),
                    ),
                  ),
                  Switch(
                    value: true,
                    onChanged: (v) {},
                    activeColor: AppColors.oliveGreen,
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogCtx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.oliveGreen,
            ),
            child: const Text('Verify Payment'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await ref.update({'paymentStatus': 'verified'});

      if (userEmail.isNotEmpty) {
        try {
          await emailProvider.sendPaymentVerifiedEmail(
            userEmail: userEmail,
            userName: userName,
            orderId: orderId,
            totalAmount: totalAmount,
          );
        } catch (e) {
          print('Email send error: $e');
        }
      }

      if (ctx.mounted)
        showToast(ctx, 'Payment verified!', color: AppColors.oliveGreen);
    }
  }

  Future<void> _openMap(double lat, double lng, String address) async {
    final uri = Uri.parse(
      'https://www.openstreetmap.org/?mlat=$lat&mlon=$lng&zoom=16',
    );
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    final fs = FirebaseFirestore.instance;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      appBar: AppBar(title: const Text('Orders')),
      body: StreamBuilder<QuerySnapshot>(
        stream: fs
            .collection('orders')
            .orderBy('orderDate', descending: true)
            .snapshots(),
        builder: (ctx, snap) {
          if (!snap.hasData)
            return const Center(
              child: CircularProgressIndicator(color: AppColors.secondaryBlue),
            );
          final docs = snap.data!.docs;
          if (docs.isEmpty)
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.receipt_long,
                    size: 64,
                    color: dark ? Colors.grey[600] : Colors.grey[300],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'No orders',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: dark ? Colors.white70 : AppColors.darkText,
                    ),
                  ),
                ],
              ),
            );
          return ListView.builder(
            padding: const EdgeInsets.all(14),
            itemCount: docs.length,
            itemBuilder: (_, i) {
              final data = safeMap(docs[i].data());
              final status = data['status']?.toString() ?? 'pending';
              final paymentStatus =
                  data['paymentStatus']?.toString() ?? 'pending';
              final paymentMethod = data['paymentMethod']?.toString() ?? 'cod';
              final transactionId = data['transactionId']?.toString();
              final total = toDouble(data['totalAmount']);
              final items = data['items'] as List? ?? [];
              final orderId = docs[i].id;
              final shortId = orderId.length > 8
                  ? orderId.substring(0, 8)
                  : orderId;
              final displayOrderId = data['orderId']?.toString() ?? shortId;
              final statusColor = AppColors.statusColor(status);
              final userEmail = data['userEmail']?.toString() ?? '';
              final userName = data['userName']?.toString() ?? 'Customer';

              final deliveryAddr = safeMap(data['deliveryAddress']);
              final mapLocation = safeMap(deliveryAddr['mapLocation']);
              final lat = mapLocation['latitude'] as double?;
              final lng = mapLocation['longitude'] as double?;
              final mapAddress = mapLocation['address']?.toString() ?? '';
              final hasMapLocation = lat != null && lng != null;

              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: dark ? const Color(0xFF1E1E2E) : Colors.white,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Theme(
                  data: Theme.of(
                    ctx,
                  ).copyWith(dividerColor: Colors.transparent),
                  child: ExpansionTile(
                    leading: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: statusColor.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        AppColors.statusIcon(status),
                        color: statusColor,
                        size: 20,
                      ),
                    ),
                    title: Text(
                      '#${displayOrderId.length > 12 ? displayOrderId.substring(displayOrderId.length - 12) : displayOrderId}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                      ),
                    ),
                    subtitle: Text(
                      '₹${total.toStringAsFixed(2)} · ${items.length} item${items.length != 1 ? 's' : ''}',
                      style: const TextStyle(fontSize: 11),
                    ),
                    trailing: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: statusColor.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        status.replaceAll('_', ' ').toUpperCase(),
                        style: TextStyle(
                          color: statusColor,
                          fontWeight: FontWeight.bold,
                          fontSize: 9,
                        ),
                      ),
                    ),
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
                        child: Column(
                          children: [
                            _section(
                              Icons.shopping_bag_outlined,
                              'Ordered Items',
                              AppColors.secondaryBlue,
                              Column(
                                children: items.isEmpty
                                    ? [
                                        const Text(
                                          'No items',
                                          style: TextStyle(fontSize: 12),
                                        ),
                                      ]
                                    : items.map((item) {
                                        final itemMap = safeMap(item);
                                        final pName =
                                            itemMap['productName']
                                                ?.toString() ??
                                            'Product';
                                        final qty = toInt(itemMap['quantity']);
                                        final pPrice = toDouble(
                                          itemMap['price'],
                                        );
                                        final pTotal = toDouble(
                                          itemMap['total'],
                                        );
                                        return Container(
                                          margin: const EdgeInsets.only(
                                            bottom: 8,
                                          ),
                                          padding: const EdgeInsets.all(10),
                                          decoration: BoxDecoration(
                                            color: AppColors.secondaryBlue
                                                .withOpacity(0.05),
                                            borderRadius: BorderRadius.circular(
                                              10,
                                            ),
                                            border: Border.all(
                                              color: AppColors.secondaryBlue
                                                  .withOpacity(0.15),
                                            ),
                                          ),
                                          child: Row(
                                            children: [
                                              Container(
                                                width: 36,
                                                height: 36,
                                                decoration: BoxDecoration(
                                                  color: AppColors
                                                      .primaryDarkBlue
                                                      .withOpacity(0.1),
                                                  borderRadius:
                                                      BorderRadius.circular(8),
                                                ),
                                                child: Center(
                                                  child: Text(
                                                    pName.isNotEmpty
                                                        ? pName[0].toUpperCase()
                                                        : 'P',
                                                    style: const TextStyle(
                                                      fontWeight:
                                                          FontWeight.bold,
                                                      color: AppColors
                                                          .primaryDarkBlue,
                                                      fontSize: 16,
                                                    ),
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(width: 10),
                                              Expanded(
                                                child: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    Text(
                                                      pName,
                                                      style: const TextStyle(
                                                        fontSize: 13,
                                                        fontWeight:
                                                            FontWeight.w600,
                                                      ),
                                                    ),
                                                    const SizedBox(height: 2),
                                                    Text(
                                                      '₹${pPrice.toStringAsFixed(0)} × $qty',
                                                      style: TextStyle(
                                                        fontSize: 11,
                                                        color: dark
                                                            ? Colors.white54
                                                            : AppColors
                                                                  .greyText,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                              Text(
                                                '₹${pTotal.toStringAsFixed(0)}',
                                                style: const TextStyle(
                                                  fontSize: 13,
                                                  fontWeight: FontWeight.w700,
                                                  color:
                                                      AppColors.primaryDarkBlue,
                                                ),
                                              ),
                                            ],
                                          ),
                                        );
                                      }).toList(),
                              ),
                            ),
                            const SizedBox(height: 10),
                            _section(
                              Icons.person_outline,
                              'Customer',
                              AppColors.primaryDarkBlue,
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  _infoRow(
                                    'Name',
                                    data['userName']?.toString() ?? 'N/A',
                                  ),
                                  _infoRow(
                                    'Email',
                                    data['userEmail']?.toString() ?? 'N/A',
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 10),
                            _section(
                              Icons.location_on,
                              'Delivery Address',
                              AppColors.oliveGreen,
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    deliveryAddr['street']?.toString() ??
                                        'No address',
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                  Text(
                                    '${deliveryAddr['city'] ?? ''}, ${deliveryAddr['state'] ?? ''} - ${deliveryAddr['pincode'] ?? ''}',
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                  if (deliveryAddr['phone'] != null) ...[
                                    const SizedBox(height: 4),
                                    _infoRow(
                                      'Phone',
                                      deliveryAddr['phone'].toString(),
                                    ),
                                  ],
                                  if (hasMapLocation) ...[
                                    const SizedBox(height: 10),
                                    SizedBox(
                                      width: double.infinity,
                                      child: OutlinedButton.icon(
                                        onPressed: () =>
                                            _openMap(lat!, lng!, mapAddress),
                                        icon: const Icon(
                                          Icons.map_outlined,
                                          size: 16,
                                        ),
                                        label: const Text(
                                          'View on Map',
                                          style: TextStyle(fontSize: 13),
                                        ),
                                        style: OutlinedButton.styleFrom(
                                          foregroundColor: AppColors.oliveGreen,
                                          side: const BorderSide(
                                            color: AppColors.oliveGreen,
                                          ),
                                          padding: const EdgeInsets.symmetric(
                                            vertical: 8,
                                          ),
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(
                                              10,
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
                            _section(
                              Icons.payment,
                              'Payment',
                              AppColors.yellowHighlight,
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  _infoRow(
                                    'Method',
                                    paymentMethod.toUpperCase(),
                                  ),
                                  _infoRow(
                                    'Status',
                                    paymentStatus
                                        .replaceAll('_', ' ')
                                        .toUpperCase(),
                                  ),
                                  if ((paymentMethod.toLowerCase() == 'qr' ||
                                          paymentMethod.toLowerCase() ==
                                              'online' ||
                                          paymentMethod.toLowerCase() ==
                                              'upi') &&
                                      transactionId != null &&
                                      transactionId.isNotEmpty) ...[
                                    const SizedBox(height: 6),
                                    Container(
                                      width: double.infinity,
                                      padding: const EdgeInsets.all(10),
                                      decoration: BoxDecoration(
                                        color: AppColors.yellowHighlight
                                            .withOpacity(0.1),
                                        borderRadius: BorderRadius.circular(10),
                                        border: Border.all(
                                          color: AppColors.yellowHighlight
                                              .withOpacity(0.35),
                                        ),
                                      ),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          const Text(
                                            'Transaction ID',
                                            style: TextStyle(
                                              fontSize: 10,
                                              fontWeight: FontWeight.w600,
                                              color: AppColors.greyText,
                                            ),
                                          ),
                                          const SizedBox(height: 3),
                                          SelectableText(
                                            transactionId,
                                            style: const TextStyle(
                                              fontSize: 13,
                                              fontWeight: FontWeight.w700,
                                              color: AppColors.primaryDarkBlue,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                  if (paymentStatus != 'verified') ...[
                                    const SizedBox(height: 10),
                                    SizedBox(
                                      width: double.infinity,
                                      child: ElevatedButton.icon(
                                        onPressed: () => _confirmVerifyPayment(
                                          docs[i].reference,
                                          paymentMethod,
                                          transactionId,
                                          ctx,
                                          userEmail,
                                          userName,
                                          orderId,
                                          total,
                                        ),
                                        icon: const Icon(
                                          Icons.verified,
                                          size: 16,
                                        ),
                                        label: const Text('Verify Payment'),
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: AppColors.oliveGreen,
                                          padding: const EdgeInsets.symmetric(
                                            vertical: 8,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            const SizedBox(height: 10),
                            _section(
                              Icons.update,
                              'Update Status',
                              AppColors.secondaryBlue,
                              SizedBox(
                                width: double.infinity,
                                child: ElevatedButton.icon(
                                  onPressed: () => _confirmStatusChange(
                                    docs[i].reference,
                                    status,
                                    ctx,
                                    userEmail,
                                    userName,
                                    orderId,
                                    total,
                                  ),
                                  icon: const Icon(
                                    Icons.swap_horiz_rounded,
                                    size: 18,
                                  ),
                                  label: Text(
                                    'Change Status  (Now: ${status.replaceAll('_', ' ').toUpperCase()})',
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.secondaryBlue,
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 10,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                  ),
                                ),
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

  Widget _section(IconData icon, String title, Color color, Widget child) =>
      Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: color.withOpacity(0.06),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withOpacity(0.15)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 16, color: color),
                const SizedBox(width: 6),
                Text(
                  title,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                    color: color,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            child,
          ],
        ),
      );

  Widget _infoRow(String label, String value) => Padding(
    padding: const EdgeInsets.only(bottom: 4),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '$label: ',
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
        ),
        Expanded(child: Text(value, style: const TextStyle(fontSize: 12))),
      ],
    ),
  );
}

// ══════════════════════════════════════════════════════════════════════════════
// USERS SCREEN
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
          if (snap.connectionState == ConnectionState.waiting)
            return const Center(
              child: CircularProgressIndicator(color: AppColors.secondaryBlue),
            );
          if (snap.hasError)
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.error_outline,
                    size: 48,
                    color: AppColors.redLogo,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Error loading users',
                    style: TextStyle(
                      color: dark ? Colors.white70 : AppColors.darkText,
                    ),
                  ),
                ],
              ),
            );
          if (!snap.hasData || snap.data!.docs.isEmpty)
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.people,
                    size: 64,
                    color: dark ? Colors.grey[600] : Colors.grey[300],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'No users found',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: dark ? Colors.white70 : AppColors.darkText,
                    ),
                  ),
                ],
              ),
            );
          final docs = snap.data!.docs;
          return ListView.builder(
            padding: const EdgeInsets.all(14),
            itemCount: docs.length,
            itemBuilder: (_, i) {
              final data = safeMap(docs[i].data());
              final isAdmin = data['isAdmin'] as bool? ?? false;
              final name = data['name']?.toString() ?? 'User';
              final email = data['email']?.toString() ?? '';
              final photoUrl = data['photoUrl']?.toString() ?? '';
              final lastLogin = data['lastLogin'] as Timestamp?;
              final fcmToken = data['fcmToken']?.toString();
              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: dark ? const Color(0xFF1E1E2E) : Colors.white,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 26,
                      backgroundColor: isAdmin
                          ? AppColors.primaryDarkBlue
                          : Colors.grey[300],
                      backgroundImage: photoUrl.isNotEmpty
                          ? NetworkImage(photoUrl)
                          : null,
                      child: photoUrl.isEmpty
                          ? Text(
                              name[0].toUpperCase(),
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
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
                              fontSize: 11,
                              color: dark ? Colors.white54 : AppColors.greyText,
                            ),
                          ),
                          if (lastLogin != null)
                            Text(
                              'Last: ${DateFormat('dd MMM').format(lastLogin.toDate())}',
                              style: TextStyle(
                                fontSize: 9,
                                color: dark ? Colors.white38 : Colors.grey[400],
                              ),
                            ),
                          if (fcmToken != null && fcmToken.isNotEmpty)
                            Container(
                              margin: const EdgeInsets.only(top: 2),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.oliveGreen.withOpacity(0.12),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Text(
                                'FCM Enabled',
                                style: TextStyle(
                                  fontSize: 8,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.oliveGreen,
                                ),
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
                            ? AppColors.primaryDarkBlue.withOpacity(0.12)
                            : Colors.grey.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        isAdmin ? 'ADMIN' : 'CUSTOMER',
                        style: TextStyle(
                          color: isAdmin
                              ? AppColors.primaryDarkBlue
                              : Colors.grey,
                          fontWeight: FontWeight.bold,
                          fontSize: 10,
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
// FEEDBACKS SCREEN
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
          if (!snap.hasData)
            return const Center(
              child: CircularProgressIndicator(color: AppColors.secondaryBlue),
            );
          final docs = snap.data!.docs;
          if (docs.isEmpty)
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.feedback_outlined,
                    size: 64,
                    color: dark ? Colors.grey[600] : Colors.grey[300],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'No feedback yet',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: dark ? Colors.white70 : AppColors.darkText,
                    ),
                  ),
                ],
              ),
            );
          return ListView.builder(
            padding: const EdgeInsets.all(14),
            itemCount: docs.length,
            itemBuilder: (_, i) {
              final data = safeMap(docs[i].data());
              final rating = toDouble(data['rating']);
              final comment = data['comment']?.toString() ?? 'No comment';
              final createdAt = data['createdAt'] as Timestamp?;
              final userId = data['userId']?.toString();

              final nameFromDoc =
                  data['userName']?.toString() ??
                  data['name']?.toString() ??
                  data['userEmail']?.toString();

              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: dark ? const Color(0xFF1E1E2E) : Colors.white,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: AppColors.yellowHighlight.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(
                        Icons.person_outline,
                        color: AppColors.yellowHighlight,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (nameFromDoc != null && nameFromDoc.isNotEmpty)
                            Text(
                              nameFromDoc,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                              ),
                            )
                          else if (userId != null && userId.isNotEmpty)
                            FutureBuilder<DocumentSnapshot>(
                              future: fs.collection('users').doc(userId).get(),
                              builder: (_, userSnap) {
                                String displayName = 'Anonymous';
                                if (userSnap.hasData && userSnap.data!.exists) {
                                  final userData = safeMap(
                                    userSnap.data!.data(),
                                  );
                                  displayName =
                                      userData['name']?.toString().isNotEmpty ==
                                          true
                                      ? userData['name'].toString()
                                      : userData['email']?.toString() ??
                                            'Anonymous';
                                }
                                return Text(
                                  displayName,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                  ),
                                );
                              },
                            )
                          else
                            const Text(
                              'Anonymous',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          const SizedBox(height: 4),
                          Row(
                            children: List.generate(
                              5,
                              (j) => Icon(
                                j < rating ? Icons.star : Icons.star_border,
                                size: 16,
                                color: AppColors.yellowHighlight,
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            comment,
                            style: TextStyle(
                              fontSize: 13,
                              color: dark ? Colors.white70 : AppColors.darkText,
                            ),
                          ),
                          if (createdAt != null) ...[
                            const SizedBox(height: 4),
                            Text(
                              DateFormat(
                                'dd MMM yyyy',
                              ).format(createdAt.toDate()),
                              style: TextStyle(
                                fontSize: 10,
                                color: dark ? Colors.white38 : Colors.grey[400],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(
                        Icons.delete_outline,
                        color: AppColors.redLogo,
                        size: 20,
                      ),
                      onPressed: () async {
                        final confirm = await showDialog<bool>(
                          context: context,
                          builder: (dialogCtx) => AlertDialog(
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20),
                            ),
                            title: const Text('Delete Feedback'),
                            content: const Text(
                              'Are you sure you want to delete this feedback?',
                            ),
                            actions: [
                              TextButton(
                                onPressed: () =>
                                    Navigator.pop(dialogCtx, false),
                                child: const Text('Cancel'),
                              ),
                              TextButton(
                                onPressed: () => Navigator.pop(dialogCtx, true),
                                child: const Text(
                                  'Delete',
                                  style: TextStyle(color: AppColors.redLogo),
                                ),
                              ),
                            ],
                          ),
                        );
                        if (confirm == true) docs[i].reference.delete();
                      },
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
// PROFILE SCREEN
// ══════════════════════════════════════════════════════════════════════════════
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final fs = FirebaseFirestore.instance;
    final auth = Provider.of<AuthProvider>(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: FutureBuilder<DocumentSnapshot>(
        future: fs.collection('users').doc(auth.user?.uid).get(),
        builder: (_, snap) {
          if (!snap.hasData)
            return const Center(
              child: CircularProgressIndicator(color: AppColors.secondaryBlue),
            );
          final data = safeMap(snap.data!.data());
          final name =
              data['name']?.toString() ?? auth.user?.displayName ?? 'Admin';
          final email = data['email']?.toString() ?? auth.user?.email ?? '';
          final photoUrl =
              data['photoUrl']?.toString() ?? auth.user?.photoURL ?? '';
          return SingleChildScrollView(
            child: Column(
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(20, 32, 20, 28),
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(colors: AppColors.primaryGradient),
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
                            width: 2,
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
                                  size: 44,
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
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.18),
                          borderRadius: BorderRadius.circular(30),
                        ),
                        child: const Text(
                          'ADMIN',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 11,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Column(
                    children: [
                      _profileTile(
                        Icons.phone,
                        'Phone',
                        data['phone']?.toString().isNotEmpty == true
                            ? data['phone'].toString()
                            : 'Not provided',
                        dark,
                      ),
                      const SizedBox(height: 12),
                      _profileTile(Icons.email, 'Email', email, dark),
                      const SizedBox(height: 12),
                      _profileTile(
                        Icons.admin_panel_settings,
                        'Role',
                        'Administrator',
                        dark,
                        trailing: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.oliveGreen.withOpacity(0.15),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: const Text(
                            'ACTIVE',
                            style: TextStyle(
                              color: AppColors.oliveGreen,
                              fontWeight: FontWeight.bold,
                              fontSize: 10,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      GestureDetector(
                        onTap: auth.signOut,
                        child: Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: AppColors.redLogo.withOpacity(0.08),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: AppColors.redLogo.withOpacity(0.2),
                            ),
                          ),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: AppColors.redLogo.withOpacity(0.12),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Icon(
                                  Icons.logout,
                                  color: AppColors.redLogo,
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
                                        fontSize: 15,
                                        color: AppColors.redLogo,
                                      ),
                                    ),
                                    Text(
                                      'Sign out from account',
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: AppColors.redLogo,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const Icon(
                                Icons.arrow_forward_ios,
                                size: 12,
                                color: AppColors.redLogo,
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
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

  Widget _profileTile(
    IconData icon,
    String title,
    String subtitle,
    bool dark, {
    Widget? trailing,
  }) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: dark ? const Color(0xFF1E1E2E) : Colors.white,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: AppColors.primaryDarkBlue.withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: AppColors.primaryDarkBlue, size: 20),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: TextStyle(
                  fontSize: 12,
                  color: dark ? Colors.white54 : AppColors.greyText,
                ),
              ),
            ],
          ),
        ),
        if (trailing != null) trailing,
      ],
    ),
  );
}

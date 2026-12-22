import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:chatapp/screens/login_screen.dart';
import 'package:chatapp/screens/home_screen.dart';
import 'package:chatapp/main.dart';
import '../utils/responsive.dart';
import '../services/auth_service.dart';
import '../widgets/gradient_button.dart';
import '../widgets/auth_widgets.dart';
import '../utils/app_toast.dart';

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  bool showEmailError = false;

  final fullNameController = TextEditingController();
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  final confirmPasswordController = TextEditingController();

final AuthService authService = AuthService();
final storage = const FlutterSecureStorage();
  

  bool isLoading = false;
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;

  @override
  void dispose() {
    fullNameController.dispose();
    emailController.dispose();
    passwordController.dispose();
    confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _signup() async {
    final name = fullNameController.text.trim();
    final email = emailController.text.trim();
    final password = passwordController.text;
    final confirmPassword = confirmPasswordController.text;

    if (name.length < 2) {
      _showMessage('Name must contain at least 2 characters');
      return;
    }

    if (email.isEmpty || !email.contains('@') || !email.contains('.')) {
      setState(() {
        showEmailError = true;
      });
      return;
    }

    setState(() {
      showEmailError = false;
    });

    if (password.length < 8) {
      _showMessage('Password must contain at least 8 characters');
      return;
    }

    if (password != confirmPassword) {
      _showMessage('Passwords do not match');
      return;
    }

    setState(() {
      isLoading = true;
    });

    try {
      final response = await authService.normalSignup(
        name: name,
        email: email,
        password: password,
      );

      await _saveTokenAndNavigate(response, name);
    } catch (e) {
      _showError(e, "Couldn't create your account");
    } finally {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  Future<void> _googleSignup() async {
    setState(() {
      isLoading = true;
    });

    try {
      final GoogleSignInAccount account = await GoogleSignIn.instance
          .authenticate();

      final googleAuth = account.authentication;
      final googleIdToken = googleAuth.idToken;

      if (googleIdToken == null || googleIdToken.isEmpty) {
        throw Exception('Google ID token not received');
      }

      final response = await authService.googleSignup(token: googleIdToken);

      final user = response['user'];

      final userName = user is Map
          ? user['name']?.toString() ??
                account.displayName ??
                account.email.split('@').first
          : account.displayName ?? account.email.split('@').first;

      await _saveTokenAndNavigate(response, userName);
    } catch (e) {
      _showError(e, "Google sign-up failed");
    } finally {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  Future<void> _githubSignup() async {
    setState(() {
      isLoading = true;
    });

    try {
      final deviceData = await authService.requestGithubDeviceCode();

      final deviceCode = deviceData['device_code'].toString();
      final userCode = deviceData['user_code'].toString();
      final verificationUrl = deviceData['verification_uri'].toString();

      final expiresIn = int.parse(deviceData['expires_in'].toString());
      final interval = int.parse(deviceData['interval'].toString());

      if (!mounted) return;

      final authorized = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) {
          return AlertDialog(
            title: const Text('GitHub Verification'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('Enter this code on the github page:'),
                const SizedBox(height: 16),
                SelectableText(
                  userCode,
                  style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 3,
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Click Continue after completing the github authorization.',
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () async {
                  final opened = await launchUrl(
                    Uri.parse(verificationUrl),
                    mode: LaunchMode.externalApplication,
                  );

                  if (!opened && dialogContext.mounted) {
                    AppToast.show(
                      dialogContext,
                      'Unable to open GitHub',
                      type: ToastType.error,
                    );
                  }
                },
                child: const Text('Open GitHub'),
              ),
              TextButton(
                onPressed: () {
                  Navigator.pop(dialogContext, false);
                },
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () {
                  Navigator.pop(dialogContext, true);
                },
                child: const Text('Continue'),
              ),
            ],
          );
        },
      );

      if (authorized != true) return;

      final githubToken = await authService.pollGithubAccessToken(
        deviceCode: deviceCode,
        interval: interval,
        expiresIn: expiresIn,
      );

      final response = await authService.githubSignup(token: githubToken);

      final user = response['user'];

      final userName = user is Map
          ? user['name']?.toString() ?? 'User'
          : 'User';

      await _saveTokenAndNavigate(response, userName);
    } catch (e) {
      _showError(e, "GitHub sign-up failed");
    } finally {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  Future<void> _saveTokenAndNavigate(
  Map<String, dynamic> response,
  String userName,
) async {
  final accessToken = response['access_token_jwt'];
  final refreshToken = response['refresh_token_jwt'];

  if (accessToken == null || accessToken.toString().isEmpty) {
    throw Exception('Backend access token missing');
  }

  if (refreshToken == null || refreshToken.toString().isEmpty) {
    throw Exception('Backend refresh token missing');
  }

  // Save Access Token
  await storage.write(
    key: 'access_token',
    value: accessToken.toString(),
  );

  // Save Refresh Token
  await storage.write(
    key: 'refresh_token',
    value: refreshToken.toString(),
  );

  if (!mounted) return;

  Navigator.pushAndRemoveUntil(
    context,
    MaterialPageRoute(
      builder: (context) =>
          HomeScreen(userName: userName, mythemeNotifier: themeNotifier),
    ),
    (route) => false,
  );
}

  void _showMessage(String message) {
    if (!mounted) return;
    AppToast.show(context, message, type: ToastType.error);
  }

  void _showError(Object error, String title) {
    if (!mounted) return;
    AppToast.error(context, error, title: title);
  }

  Widget _buildTextField({
    required TextEditingController mycontroller,
    required String myhint,
    required IconData myprefixIcon,
    required double myfontSize,
    required Responsive r,
    bool myobscureText = false,
    TextInputType keyboardType = TextInputType.text,
    Widget? mysuffixIcon,
  }) {
    return TextField(
      controller: mycontroller,
      obscureText: myobscureText,
      keyboardType: keyboardType,
      style: TextStyle(fontSize: myfontSize, color: Colors.black87),
      decoration: authInputDecoration(
        hint: myhint,
        icon: myprefixIcon,
        suffixIcon: mysuffixIcon,
        fontSize: myfontSize,
      ),
    );
  }

  Widget _buildSocialButton({
    required double width,
    required double height,
    required String label,
    required double fontSize,
    required Widget icon,
    required VoidCallback onPressed,
    required Responsive r,
  }) {
    return SizedBox(
      width: width,
      height: height,
      child: OutlinedButton.icon(
        onPressed: isLoading ? null : onPressed,
        icon: icon,
        label: Text(
          label,
          style: TextStyle(
            fontSize: fontSize,
            fontWeight: FontWeight.w500,
            color: Colors.black87,
          ),
        ),
        style: OutlinedButton.styleFrom(
          backgroundColor: Colors.white,
          side: BorderSide(color: Colors.grey[300]!),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(height / 2),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final r = Responsive.of(context);

    return Scaffold(
      backgroundColor: Colors.grey[200],
      extendBodyBehindAppBar: true,
      resizeToAvoidBottomInset: false,
      appBar: authAppBar(context),
      body: SafeArea(
        top: false,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final fieldTextSize = r.sp(15);
            final buttonWidth = r.w(320);
            final buttonTextSize = r.sp(16);
            final socialButtonHeight = r.h(50);
            final socialIconSize = r.w(24);

            return SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: Padding(
                  padding: r.symmetricPadding(horizontal: 30),
                  child: Column(
                    children: [
                      SizedBox(height: r.h(60)),
                      const AuthHeader(
                        title: "Create account",
                        subtitle: "It only takes a minute to get started.",
                      ),
                      SizedBox(height: r.h(28)),
                      _buildTextField(
                        mycontroller: fullNameController,
                        myhint: "Full Name",
                        myprefixIcon: Icons.person_outline,
                        myfontSize: fieldTextSize,
                        r: r,
                      ),
                      SizedBox(height: r.h(14)),
                      if (showEmailError) ...[
                        Row(
                          children: [
                            Icon(
                              Icons.error_outline,
                              color: Colors.red,
                              size: r.icon(20),
                            ),
                            SizedBox(width: r.w(8)),
                            Expanded(
                              child: Text(
                                "Please enter a valid email",
                                style: TextStyle(
                                  color: Colors.red,
                                  fontSize: r.sp(13),
                                ),
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: r.h(12)),
                      ],
                      _buildTextField(
                        mycontroller: emailController,
                        myhint: "Email",
                        myprefixIcon: Icons.email_outlined,
                        keyboardType: TextInputType.emailAddress,
                        myfontSize: fieldTextSize,
                        r: r,
                      ),
                      SizedBox(height: r.h(14)),
                      _buildTextField(
                        mycontroller: passwordController,
                        myhint: "Password",
                        myprefixIcon: Icons.lock_outline,
                        myobscureText: _obscurePassword,
                        myfontSize: fieldTextSize,
                        r: r,
                        mysuffixIcon: IconButton(
                          icon: Icon(
                            _obscurePassword
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined,
                            color: Colors.grey[500],
                            size: r.icon(20),
                          ),
                          onPressed: () {
                            setState(() {
                              _obscurePassword = !_obscurePassword;
                            });
                          },
                        ),
                      ),
                      SizedBox(height: r.h(14)),
                      _buildTextField(
                        mycontroller: confirmPasswordController,
                        myhint: "Confirm Password",
                        myprefixIcon: Icons.lock_outline,
                        myobscureText: _obscureConfirmPassword,
                        myfontSize: fieldTextSize,
                        r: r,
                        mysuffixIcon: IconButton(
                          icon: Icon(
                            _obscureConfirmPassword
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined,
                            color: Colors.grey[500],
                            size: r.icon(20),
                          ),
                          onPressed: () {
                            setState(() {
                              _obscureConfirmPassword =
                                  !_obscureConfirmPassword;
                            });
                          },
                        ),
                      ),
                      SizedBox(height: r.h(28)),
                      GradientButton(
                        width: buttonWidth,
                        height: socialButtonHeight,
                        onPressed: isLoading ? null : _signup,
                        child: isLoading
                            ? const SizedBox(
                                width: 24,
                                height: 24,
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2.5,
                                ),
                              )
                            : Text(
                                "Sign Up",
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: buttonTextSize,
                                ),
                              ),
                      ),
                      SizedBox(height: r.h(26)),
                      const AuthDivider(),
                      SizedBox(height: r.h(20)),
                      _buildSocialButton(
                        width: buttonWidth,
                        height: socialButtonHeight,
                        label: "Continue with Google",
                        fontSize: fieldTextSize,
                        r: r,
                        icon: Image.asset(
                          "utils/Google Icon.png",
                          width: socialIconSize,
                          height: socialIconSize,
                        ),
                        onPressed: _googleSignup,
                      ),
                      SizedBox(height: r.h(12)),
                      _buildSocialButton(
                        width: buttonWidth,
                        height: socialButtonHeight,
                        label: "Continue with GitHub",
                        fontSize: fieldTextSize,
                        r: r,
                        icon: Image.asset(
                          "utils/GitHub Icon.png",
                          width: socialIconSize,
                          height: socialIconSize,
                        ),
                        onPressed: _githubSignup,
                      ),
                      SizedBox(height: r.h(30)),
                      AuthSwitchLink(
                        prompt: "Already have an account?",
                        action: "Log in",
                        onTap: () {
                          Navigator.pushReplacement(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const GetstartedScreen(),
                            ),
                          );
                        },
                      ),
                      SizedBox(height: r.h(24)),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}


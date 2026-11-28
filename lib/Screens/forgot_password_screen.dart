import 'package:flutter/material.dart';
import 'package:nour/nour_theme.dart';
import 'package:nour/repositories/auth_repository.dart';
import 'package:nour/widgets/nour_primary_button.dart';
import 'package:nour/widgets/nour_surface_card.dart';
import 'package:nour/widgets/nour_text_field.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key, this.initialEmail = ''});

  final String initialEmail;

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final AuthRepository _authRepository = AuthRepository();
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _emailController;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _emailController = TextEditingController(text: widget.initialEmail);
  }

  bool _emailSent = false;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _sendResetLink() async {
    FocusScope.of(context).unfocus();

    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      await _authRepository.sendPasswordResetLink(
        email: _emailController.text.trim(),
      );

      if (!mounted) return;

      setState(() {
        _isLoading = false;
        _emailSent = true;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() => _isLoading = false);

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(
        SnackBar(content: Text('Unable to send the reset link: $error')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: NourColors.background,
      body: Stack(
        fit: StackFit.expand,
        children: [
          const _ForgotPasswordBackground(),
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 28,
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: Column(
                    children: [
                      Align(
                        alignment: Alignment.centerLeft,
                        child: IconButton(
                          onPressed: () => Navigator.pop(context),
                          icon: Icon(
                            Icons.arrow_back_rounded,
                            color: NourColors.accent,
                            size: 27,
                          ),
                        ),
                      ),

                      const SizedBox(height: 25),

                      // Nour logo
                      Container(
                        width: 90,
                        height: 90,
                        decoration: BoxDecoration(
                          color: NourColors.accent,
                          borderRadius: BorderRadius.circular(28),
                          boxShadow: [
                            BoxShadow(
                              color: NourColors.black.withValues(alpha: 0.08),
                              blurRadius: 25,
                              offset: const Offset(0, 8),
                            ),
                          ],
                        ),
                        child: Icon(
                          _emailSent
                              ? Icons.mark_email_read_rounded
                              : Icons.lock_reset_rounded,
                          color: NourColors.leaf,
                          size: 43,
                        ),
                      ),

                      const SizedBox(height: 24),

                      Text(
                        'Nour',
                        style: TextStyle(
                          fontFamily: NourTypography.logoFont,
                          fontSize: 38,
                          fontWeight: FontWeight.bold,
                          color: NourColors.white,
                        ),
                      ),

                      const SizedBox(height: 35),

                      NourSurfaceCard(
                        uniformPadding: MediaQuery.sizeOf(context).width < 380
                            ? 20
                            : 28,
                        child: _emailSent
                            ? _buildSuccessContent()
                            : _buildResetForm(),
                      ),

                      const SizedBox(height: 25),

                      Text(
                        'Your Health, Our Priority',
                        style: TextStyle(
                          color: NourColors.subtitle,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildResetForm() {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Forgot Password?',
            style: TextStyle(
              fontFamily: NourTypography.logoFont,
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: NourColors.white,
            ),
          ),

          const SizedBox(height: 12),

          Text(
            'Don’t worry! It happens. Enter your email address '
            'and we will send you a link to reset your password.',
            style: TextStyle(
              color: NourColors.subtitle,
              fontSize: 14,
              height: 1.7,
            ),
          ),

          const SizedBox(height: 30),

          Text(
            'Enter your email',
            style: TextStyle(
              color: NourColors.white,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),

          const SizedBox(height: 12),

          NourTextField(
            controller: _emailController,
            keyboardType: TextInputType.emailAddress,
            hint: 'Enter your email address',
            icon: Icons.mail_outline_rounded,
            validator: (value) {
              final email = value?.trim() ?? '';

              if (email.isEmpty) {
                return 'Please enter your email address.';
              }

              if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
                return 'Please enter a valid email address.';
              }

              return null;
            },
          ),

          const SizedBox(height: 28),

          NourPrimaryButton(
            label: 'Send Reset Link',
            isLoading: _isLoading,
            onPressed: _sendResetLink,
            trailing: const Icon(Icons.arrow_forward_rounded, size: 22),
          ),

          const SizedBox(height: 22),

          Center(
            child: TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(
                'Back to Login',
                style: TextStyle(
                  color: NourColors.accent,
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSuccessContent() {
    return Column(
      children: [
        Icon(
          Icons.check_circle_outline_rounded,
          color: NourColors.accent,
          size: 65,
        ),

        const SizedBox(height: 22),

        Text(
          'Check your email',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: NourTypography.logoFont,
            fontSize: 26,
            fontWeight: FontWeight.bold,
            color: NourColors.white,
          ),
        ),

        const SizedBox(height: 14),

        Text(
          'We sent a password reset link to:',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: NourColors.subtitle,
            fontSize: 14,
            height: 1.6,
          ),
        ),

        const SizedBox(height: 10),

        Text(
          _emailController.text.trim(),
          textAlign: TextAlign.center,
          style: TextStyle(
            color: NourColors.accent,
            fontWeight: FontWeight.bold,
            fontSize: 14,
          ),
        ),

        const SizedBox(height: 25),

        Text(
          'Open the link in that email to continue resetting your password.',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: NourColors.subtitle,
            fontSize: 13,
            height: 1.7,
          ),
        ),

        const SizedBox(height: 28),

        TextButton(
          onPressed: _isLoading
              ? null
              : () {
                  setState(() => _emailSent = false);
                },
          child: Text(
            'Try another email address',
            style: TextStyle(color: NourColors.accent),
          ),
        ),
      ],
    );
  }
}

class _ForgotPasswordBackground extends StatelessWidget {
  const _ForgotPasswordBackground();

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: LayoutBuilder(
        builder: (context, constraints) {
          return Stack(
            clipBehavior: Clip.hardEdge,
            children: [
              Positioned(
                top: -105,
                left: -105,
                child: Container(
                  width: 280,
                  height: 280,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: NourColors.decorationFill.withValues(alpha: 0.075),
                  ),
                ),
              ),
              Positioned(
                right: -95,
                bottom: -155,
                child: Container(
                  width: 295,
                  height: 295,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: NourColors.decorationFill.withValues(alpha: 0.055),
                  ),
                ),
              ),
              Positioned(
                width: constraints.maxWidth * 0.78,
                height: constraints.maxWidth * 0.78,
                left: constraints.maxWidth * 0.11,
                top: constraints.maxHeight * 0.2,
                child: Container(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: NourColors.decoration.withValues(alpha: 0.07),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

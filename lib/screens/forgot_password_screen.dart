import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../services/api_service.dart';

class ForgotPasswordScreen extends StatefulWidget {
  final String initialEmail;

  const ForgotPasswordScreen({super.key, this.initialEmail = ''});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _emailController;
  final _codeController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmationController = TextEditingController();

  int _step = 0;
  bool _isLoading = false;
  bool _isPasswordVisible = false;
  bool _isConfirmationVisible = false;

  @override
  void initState() {
    super.initState();
    _emailController = TextEditingController(text: widget.initialEmail);
  }

  @override
  void dispose() {
    _emailController.dispose();
    _codeController.dispose();
    _passwordController.dispose();
    _confirmationController.dispose();
    super.dispose();
  }

  Future<void> _submitStep() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);
    try {
      switch (_step) {
        case 0:
          await ApiService.sendPasswordResetCode(_emailController.text.trim());
          if (!mounted) return;
          setState(() => _step = 1);
          _showMessage('Kode OTP dikirim. Periksa kotak masuk email kamu.');
        case 1:
          await ApiService.verifyPasswordResetCode(
            _emailController.text.trim(),
            _codeController.text.trim(),
          );
          if (!mounted) return;
          setState(() => _step = 2);
          _showMessage('Kode OTP terverifikasi. Buat password baru.');
        case 2:
          await ApiService.resetPassword(
            email: _emailController.text.trim(),
            code: _codeController.text.trim(),
            password: _passwordController.text,
            passwordConfirmation: _confirmationController.text,
          );
          if (!mounted) return;
          Navigator.pop(context, true);
      }
    } catch (error) {
      if (!mounted) return;
      _showMessage(
        error.toString().replaceFirst('Exception: ', ''),
        isError: true,
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showMessage(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor:
              isError ? Colors.red.shade700 : Colors.green.shade700,
        ),
      );
  }

  String get _stepTitle => switch (_step) {
        0 => 'Email terdaftar',
        1 => 'Verifikasi kode',
        _ => 'Password baru',
      };

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Lupa Password')),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: colorScheme.surface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: colorScheme.outlineVariant),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: List.generate(3, (index) {
                        final isActive = index <= _step;
                        return Expanded(
                          child: Padding(
                            padding: EdgeInsets.only(right: index == 2 ? 0 : 8),
                            child: Column(
                              children: [
                                Container(
                                  height: 4,
                                  decoration: BoxDecoration(
                                    color: isActive
                                        ? colorScheme.primary
                                        : colorScheme.outlineVariant,
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  ['Email', 'Kode', 'Password'][index],
                                  style: TextStyle(
                                    color: isActive
                                        ? colorScheme.primary
                                        : colorScheme.onSurfaceVariant,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }),
                    ),
                    const SizedBox(height: 28),
                    Icon(
                      _step == 2
                          ? Icons.lock_reset
                          : Icons.mark_email_read_outlined,
                      size: 34,
                      color: colorScheme.primary,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      _stepTitle,
                      style: TextStyle(
                        color: colorScheme.onSurface,
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      switch (_step) {
                        0 => 'Masukkan email yang terhubung ke akun JadwalKu.',
                        1 =>
                          'Masukkan kode 6 digit yang kami kirim ke email kamu.',
                        _ => 'Gunakan password baru minimal 8 karakter.',
                      },
                      style: TextStyle(color: colorScheme.onSurfaceVariant),
                    ),
                    const SizedBox(height: 22),
                    Form(
                      key: _formKey,
                      child: Column(
                        children: [
                          if (_step == 0) _buildEmailField(),
                          if (_step == 1) _buildCodeField(),
                          if (_step == 2) ...[
                            _buildPasswordField(
                              controller: _passwordController,
                              label: 'Password baru',
                              isVisible: _isPasswordVisible,
                              onVisibilityChanged: (visible) => setState(
                                () => _isPasswordVisible = visible,
                              ),
                            ),
                            const SizedBox(height: 14),
                            _buildPasswordField(
                              controller: _confirmationController,
                              label: 'Konfirmasi password',
                              isVisible: _isConfirmationVisible,
                              onVisibilityChanged: (visible) => setState(
                                () => _isConfirmationVisible = visible,
                              ),
                              isConfirmation: true,
                            ),
                          ],
                          const SizedBox(height: 22),
                          SizedBox(
                            width: double.infinity,
                            height: 50,
                            child: ElevatedButton(
                              onPressed: _isLoading ? null : _submitStep,
                              child: _isLoading
                                  ? const SizedBox(
                                      width: 22,
                                      height: 22,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : Text([
                                      'Kirim Kode',
                                      'Verifikasi Kode',
                                      'Reset Password',
                                    ][_step]),
                            ),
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
    );
  }

  Widget _buildEmailField() {
    return TextFormField(
      controller: _emailController,
      keyboardType: TextInputType.emailAddress,
      autofillHints: const [AutofillHints.email],
      decoration: const InputDecoration(
        labelText: 'Email',
        prefixIcon: Icon(Icons.email_outlined),
      ),
      validator: (value) {
        final email = value?.trim() ?? '';
        if (email.isEmpty) return 'Email wajib diisi.';
        if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
          return 'Format email tidak valid.';
        }
        return null;
      },
    );
  }

  Widget _buildCodeField() {
    return TextFormField(
      controller: _codeController,
      keyboardType: TextInputType.number,
      autofillHints: const [AutofillHints.oneTimeCode],
      textInputAction: TextInputAction.done,
      maxLength: 6,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      decoration: const InputDecoration(
        labelText: 'Kode OTP 6 digit',
        prefixIcon: Icon(Icons.pin_outlined),
        counterText: '',
      ),
      validator: (value) =>
          value?.trim().length == 6 ? null : 'Masukkan kode OTP 6 digit.',
    );
  }

  Widget _buildPasswordField({
    required TextEditingController controller,
    required String label,
    required bool isVisible,
    required ValueChanged<bool> onVisibilityChanged,
    bool isConfirmation = false,
  }) {
    return TextFormField(
      controller: controller,
      obscureText: !isVisible,
      autofillHints: isConfirmation ? null : const [AutofillHints.newPassword],
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: const Icon(Icons.lock_outline),
        suffixIcon: IconButton(
          tooltip: isVisible ? 'Sembunyikan password' : 'Tampilkan password',
          onPressed: () => onVisibilityChanged(!isVisible),
          icon: Icon(isVisible ? Icons.visibility_off : Icons.visibility),
        ),
      ),
      validator: (value) {
        if (value == null || value.isEmpty) return 'Password wajib diisi.';
        if (!isConfirmation && value.length < 8) {
          return 'Password minimal 8 karakter.';
        }
        if (isConfirmation && value != _passwordController.text) {
          return 'Konfirmasi password tidak sama.';
        }
        return null;
      },
    );
  }
}

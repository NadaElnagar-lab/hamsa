import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../core/utils.dart';
import '../providers/auth_provider.dart';
import '../widgets/pastel_background.dart';
import '../widgets/responsive.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});
  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _pass = TextEditingController();
  bool _signup = false;
  bool _hide = true;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _pass.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final auth = context.read<AuthProvider>();
    final err = _signup
        ? await auth.signUp(_name.text, _email.text, _pass.text)
        : await auth.signIn(_email.text, _pass.text);
    if (err != null) showSnack(err);
  }

  Future<void> _forgot() async {
    if (_email.text.trim().isEmpty) {
      showSnack('Type your email first, then tap "Forgot password".');
      return;
    }
    final err = await context.read<AuthProvider>().resetPassword(_email.text);
    showSnack(err ?? 'Password reset email sent 💌');
  }

  @override
  Widget build(BuildContext context) {
    final busy = context.watch<AuthProvider>().busy;
    return Scaffold(
      body: PastelBackground(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ResponsiveCenter(
                maxWidth: 440,
                child: Form(
                  key: _form,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(22),
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: LinearGradient(colors: [AppColors.lavender, AppColors.pink]),
                        ),
                        child: const Icon(Icons.chat_bubble_rounded, color: Colors.white, size: 44),
                      ),
                      const SizedBox(height: 16),
                      const Text('Hamsa',
                          style: TextStyle(fontSize: 34, fontWeight: FontWeight.w900, color: AppColors.lavenderDark)),
                      const Text('Soft words, close people.', style: TextStyle(color: AppColors.textSoft)),
                      const SizedBox(height: 28),
                      AnimatedSize(
                        duration: const Duration(milliseconds: 250),
                        curve: Curves.easeOut,
                        child: _signup
                            ? Padding(
                                padding: const EdgeInsets.only(bottom: 14),
                                child: TextFormField(
                                  controller: _name,
                                  textCapitalization: TextCapitalization.words,
                                  decoration: const InputDecoration(
                                      hintText: 'Your name', prefixIcon: Icon(Icons.person_outline_rounded)),
                                  validator: (v) => (v == null || v.trim().length < 2) ? 'Enter your name' : null,
                                ),
                              )
                            : const SizedBox(width: double.infinity),
                      ),
                      TextFormField(
                        controller: _email,
                        keyboardType: TextInputType.emailAddress,
                        autofillHints: const [AutofillHints.email],
                        decoration: const InputDecoration(
                            hintText: 'Email', prefixIcon: Icon(Icons.mail_outline_rounded)),
                        validator: (v) =>
                            (v == null || !v.contains('@') || !v.contains('.')) ? 'Enter a valid email' : null,
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _pass,
                        obscureText: _hide,
                        decoration: InputDecoration(
                          hintText: 'Password',
                          prefixIcon: const Icon(Icons.lock_outline_rounded),
                          suffixIcon: IconButton(
                            icon: Icon(_hide ? Icons.visibility_off_rounded : Icons.visibility_rounded),
                            onPressed: () => setState(() => _hide = !_hide),
                          ),
                        ),
                        validator: (v) => (v == null || v.length < 6) ? 'At least 6 characters' : null,
                        onFieldSubmitted: (_) => _submit(),
                      ),
                      const SizedBox(height: 20),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          onPressed: busy ? null : _submit,
                          child: busy
                              ? const SizedBox(
                                  width: 22, height: 22,
                                  child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white))
                              : Text(_signup ? 'Create account' : 'Sign in'),
                        ),
                      ),
                      if (!_signup) TextButton(onPressed: _forgot, child: const Text('Forgot password?')),
                      TextButton(
                        onPressed: () => setState(() => _signup = !_signup),
                        child: Text(_signup ? 'I already have an account' : 'New here? Create an account'),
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

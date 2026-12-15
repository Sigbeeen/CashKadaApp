import 'package:flutter/material.dart';
import '../api.dart';
import '../theme.dart';
import 'shell.dart';

/// Log in and register share one screen.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final name = TextEditingController();
  final mobile = TextEditingController();
  final password = TextEditingController();
  bool registering = false;
  bool busy = false;
  bool hidden = true;

  @override
  void dispose() {
    name.dispose();
    mobile.dispose();
    password.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    setState(() => busy = true);
    try {
      final data = await Api.post(registering ? 'register' : 'login', {
        'full_name': name.text,
        'mobile': mobile.text,
        'password': password.text,
      });
      await Api.saveToken(data['token'] as String);
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const Shell()),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      showMessage(context, e.message);
      setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              Image.asset(
                'assets/images/cashkada_logo.png',
                width: 240,
                height: 210,
                fit: BoxFit.contain,
                semanticLabel: 'CashKada — Safe, Fast, Convenient',
              ),
              const SizedBox(height: 20),
              if (registering) ...[
                TextField(
                  controller: name,
                  textCapitalization: TextCapitalization.words,
                  decoration: fieldStyle('', label: 'Full name'),
                ),
                const SizedBox(height: 14),
              ],
              TextField(
                controller: mobile,
                keyboardType: TextInputType.phone,
                decoration: fieldStyle(
                  '9171234567',
                  label: 'Mobile number',
                  prefix: '+63 ',
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: password,
                obscureText: hidden,
                decoration: fieldStyle('', label: 'Password').copyWith(
                  suffixIcon: IconButton(
                    icon: Icon(
                      hidden ? Icons.visibility : Icons.visibility_off,
                    ),
                    onPressed: () => setState(() => hidden = !hidden),
                  ),
                ),
              ),
              const SizedBox(height: 22),
              PrimaryButton(
                registering ? 'Create account' : 'Log in',
                busy: busy,
                onPressed: submit,
              ),
              TextButton(
                onPressed: busy
                    ? null
                    : () => setState(() => registering = !registering),
                child: Text(
                  registering
                      ? 'I already have an account'
                      : 'Create a new account',
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

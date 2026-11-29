import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/store.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';
import '../public/track_screen.dart';
import 'forgot_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final email = TextEditingController();
  final pass = TextEditingController();
  bool busy = false, show = false;
  String? error;

  Future<void> _go() async {
    if (email.text.trim().isEmpty || pass.text.isEmpty) {
      setState(() => error = 'Enter your email and password.');
      return;
    }
    setState(() {
      busy = true;
      error = null;
    });
    final st = context.read<AppStore>();
    final err = await st.login(email.text, pass.text);
    if (!mounted) return;
    if (err == null) {
      Navigator.of(context).popUntil((r) => r.isFirst);
    } else {
      setState(() {
        error = err;
        busy = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Log in')),
        body: ListView(padding: const EdgeInsets.all(22), children: [
          const Gap(8),
          const Center(child: Logo(size: 76)),
          const Gap(14),
          Center(child: Text('Welcome back', style: Theme.of(context).textTheme.headlineMedium)),
          const Gap(6),
          const Center(child: Text('Students, teachers, HR and admins log in here.', style: TextStyle(color: C.muted), textAlign: TextAlign.center)),
          const Gap(24),
          TextField(controller: email, keyboardType: TextInputType.emailAddress, autocorrect: false, decoration: const InputDecoration(labelText: 'Email', prefixIcon: Icon(Icons.mail_outline))),
          const Gap(12),
          TextField(
            controller: pass,
            obscureText: !show,
            onSubmitted: (_) => _go(),
            decoration: InputDecoration(
              labelText: 'Password',
              prefixIcon: const Icon(Icons.lock_outline),
              suffixIcon: IconButton(icon: Icon(show ? Icons.visibility_off : Icons.visibility), onPressed: () => setState(() => show = !show)),
            ),
          ),
          if (error != null) ...[
            const Gap(12),
            Container(
              padding: const EdgeInsets.all(12),
              color: const Color(0xFFF7DAD7),
              child: Text(error!, style: const TextStyle(color: C.red, fontWeight: FontWeight.w600)),
            ),
            if (error!.contains('application')) TextButton(onPressed: () => pushPage(context, const TrackScreen()), child: const Text('Track my application')),
          ],
          const Gap(18),
          SizedBox(width: double.infinity, child: FilledButton(onPressed: busy ? null : _go, child: Text(busy ? 'LOGGING IN…' : 'LOG IN'))),
          const Gap(6),
          Center(child: TextButton(onPressed: () => pushPage(context, const ForgotScreen()), child: const Text('Forgot password?'))),
        ]),
      );
}

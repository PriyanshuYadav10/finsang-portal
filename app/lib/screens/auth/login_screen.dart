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
        backgroundColor: C.paper,
        body: ListView(padding: EdgeInsets.zero, children: [
          Container(
            decoration: const BoxDecoration(gradient: C.inkGrad, borderRadius: BorderRadius.vertical(bottom: Radius.circular(36))),
            child: Stack(children: [
              const Positioned.fill(child: IgnorePointer(child: CustomPaint(painter: OrbitPainter()))),
              SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(8, 4, 24, 34),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    IconButton(onPressed: () => Navigator.of(context).maybePop(), icon: const Icon(Icons.arrow_back_rounded, color: Colors.white)),
                    Padding(
                      padding: const EdgeInsets.only(left: 16),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Container(padding: const EdgeInsets.all(4), decoration: const BoxDecoration(shape: BoxShape.circle, gradient: C.goldGrad), child: const Logo(size: 58)),
                        const Gap(18),
                        Text('Welcome back', style: Theme.of(context).textTheme.headlineMedium?.copyWith(color: Colors.white)),
                        const Gap(6),
                        const Text('Students, teachers, HR and admins\nlog in here.', style: TextStyle(color: Color(0xFFBDBAB0), height: 1.45)),
                      ]),
                    ),
                  ]),
                ),
              ),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.all(24),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              TextField(controller: email, keyboardType: TextInputType.emailAddress, autocorrect: false, decoration: const InputDecoration(labelText: 'Email', prefixIcon: Icon(Icons.mail_outline_rounded))),
              const Gap(14),
              TextField(
                controller: pass,
                obscureText: !show,
                onSubmitted: (_) => _go(),
                decoration: InputDecoration(
                  labelText: 'Password',
                  prefixIcon: const Icon(Icons.lock_outline_rounded),
                  suffixIcon: IconButton(icon: Icon(show ? Icons.visibility_off_rounded : Icons.visibility_rounded), onPressed: () => setState(() => show = !show)),
                ),
              ),
              if (error != null) ...[
                const Gap(14),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(color: const Color(0xFFF7DAD7), borderRadius: BorderRadius.circular(R.btn)),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Icon(Icons.error_outline_rounded, color: C.red, size: 20),
                    const SizedBox(width: 10),
                    Expanded(child: Text(error!, style: const TextStyle(color: C.red, fontWeight: FontWeight.w600))),
                  ]),
                ),
                if (error!.contains('application')) TextButton(onPressed: () => pushPage(context, const TrackScreen()), child: const Text('Track my application')),
              ],
              const Gap(22),
              GoldButton(text: busy ? 'LOGGING IN…' : 'LOG IN', icon: Icons.login_rounded, busy: busy, onTap: busy ? null : _go),
              const Gap(6),
              Center(child: TextButton(onPressed: () => pushPage(context, const ForgotScreen()), child: const Text('Forgot password?'))),
            ]),
          ),
        ]),
      );
}

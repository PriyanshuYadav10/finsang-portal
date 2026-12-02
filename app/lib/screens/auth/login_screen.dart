import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/store.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';
import '../../widgets/partner.dart';
import '../public/apply_screen.dart';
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
  bool busy = false, show = false, staff = false, remember = true;
  String? error;

  @override
  void initState() {
    super.initState();
    AppStore.rememberedLogin().then((r) {
      if (!mounted) return;
      setState(() {
        remember = r.remember;
        if (r.email.isNotEmpty && email.text.isEmpty) email.text = r.email;
      });
    });
  }

  @override
  void dispose() {
    email.dispose();
    pass.dispose();
    super.dispose();
  }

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
    final err = await st.login(email.text, pass.text, remember: remember);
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
  Widget build(BuildContext context) {
    final st = context.watch<AppStore>();
    final partners = st.partners.where((p) => p['id'] != 'finsang').toList();
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(title: const Text('Log in')),
      body: SafeArea(
        child: ListView(
            padding: const EdgeInsets.fromLTRB(22, 18, 22, 28),
            children: [
              FadeIn(
                  index: 0,
                  child: Center(
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: C.goldGrad,
                          boxShadow: [
                            BoxShadow(
                                color: C.gold.withValues(alpha: 0.35),
                                blurRadius: 26,
                                offset: const Offset(0, 10))
                          ]),
                      child: const FloatY(distance: 4, child: Logo(size: 84)),
                    ),
                  )),
              const Gap(18),
              FadeIn(
                  index: 1,
                  child: Center(
                      child: Text('Welcome back',
                          style: Theme.of(context).textTheme.headlineMedium))),
              const Gap(6),
              Center(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 280),
                  transitionBuilder: (c, a) => FadeTransition(
                      opacity: a,
                      child: SlideTransition(
                          position: Tween(
                                  begin: const Offset(0, 0.25),
                                  end: Offset.zero)
                              .animate(a),
                          child: c)),
                  child: Text(
                      staff
                          ? 'Sign in with your staff account to manage learners, content and more.'
                          : 'Sign in to continue learning, track your progress and get your certificate.',
                      key: ValueKey(staff),
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: C.muted, height: 1.45)),
                ),
              ),
              const Gap(20),
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                    color: const Color(0xFFF1F0EA),
                    borderRadius: BorderRadius.circular(12)),
                child: Row(children: [
                  for (final e in [
                    (false, 'Student', Icons.school_rounded),
                    (true, 'Staff', Icons.badge_rounded)
                  ])
                    Expanded(
                      child: GestureDetector(
                        onTap: () => setState(() => staff = e.$1),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          padding: const EdgeInsets.symmetric(vertical: 11),
                          decoration: BoxDecoration(
                              color: staff == e.$1
                                  ? Colors.white
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(9),
                              boxShadow: staff == e.$1
                                  ? [
                                      BoxShadow(
                                          color: Colors.black
                                              .withValues(alpha: 0.08),
                                          blurRadius: 6,
                                          offset: const Offset(0, 2))
                                    ]
                                  : null),
                          child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(e.$3,
                                    size: 18,
                                    color:
                                        staff == e.$1 ? C.goldDark : C.muted),
                                const SizedBox(width: 6),
                                Text(e.$2,
                                    style: TextStyle(
                                        fontWeight: FontWeight.w800,
                                        color:
                                            staff == e.$1 ? C.ink : C.muted)),
                              ]),
                        ),
                      ),
                    ),
                ]),
              ),
              const Gap(18),
              TextField(
                  controller: email,
                  keyboardType: TextInputType.emailAddress,
                  autocorrect: false,
                  decoration: InputDecoration(
                      labelText: 'Email',
                      hintText: staff
                          ? 'name@finsang.in'
                          : 'The email you applied with',
                      prefixIcon: const Icon(Icons.mail_outline_rounded))),
              const Gap(14),
              TextField(
                controller: pass,
                obscureText: !show,
                onSubmitted: (_) => _go(),
                decoration: InputDecoration(
                  labelText: 'Password',
                  prefixIcon: const Icon(Icons.lock_outline_rounded),
                  suffixIcon: IconButton(
                      icon: Icon(show
                          ? Icons.visibility_off_rounded
                          : Icons.visibility_rounded),
                      onPressed: () => setState(() => show = !show)),
                ),
              ),
              Row(children: [
                InkWell(
                  borderRadius: BorderRadius.circular(6),
                  onTap: () => setState(() => remember = !remember),
                  child: Padding(
                    padding:
                        const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      SizedBox(
                          height: 24,
                          width: 24,
                          child: Checkbox(
                              value: remember,
                              activeColor: C.goldDark,
                              onChanged: (v) =>
                                  setState(() => remember = v ?? true))),
                      const SizedBox(width: 8),
                      const Text('Remember me',
                          style: TextStyle(
                              fontWeight: FontWeight.w600, fontSize: 13.5)),
                    ]),
                  ),
                ),
                const Spacer(),
                TextButton(
                    onPressed: () => pushPage(context, const ForgotScreen()),
                    child: const Text('Forgot password?')),
              ]),
              if (error != null) ...[
                FadeIn(
                    child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                      color: const Color(0xFFF7DAD7),
                      borderRadius: BorderRadius.circular(R.btn)),
                  child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.error_outline_rounded,
                            color: C.red, size: 20),
                        const SizedBox(width: 10),
                        Expanded(
                            child: Text(error!,
                                style: const TextStyle(
                                    color: C.red,
                                    fontWeight: FontWeight.w600))),
                      ]),
                )),
                if (error!.contains('application'))
                  TextButton(
                      onPressed: () => pushPage(context, const TrackScreen()),
                      child: const Text('Track my application')),
                const Gap(8),
              ],
              GoldButton(
                  text: busy ? 'LOGGING IN…' : 'LOG IN',
                  icon: Icons.login_rounded,
                  busy: busy,
                  onTap: busy ? null : _go),
              const Gap(22),
              Row(children: [
                const Expanded(child: Divider()),
                Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Text(staff ? 'Not staff?' : 'New to Finsang?',
                        style: const TextStyle(
                            color: C.muted,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600))),
                const Expanded(child: Divider())
              ]),
              const Gap(14),
              if (!staff) ...[
                OutlinedButton.icon(
                    onPressed: () =>
                        pushPage(context, const ApplyScreen(standalone: true)),
                    icon: const Icon(Icons.edit_note_rounded),
                    label: const Text('APPLY FOR THE PROGRAM')),
                const Gap(10),
                OutlinedButton.icon(
                    onPressed: () => pushPage(context, const TrackScreen()),
                    icon: const Icon(Icons.search_rounded),
                    label: const Text('TRACK MY APPLICATION')),
              ] else
                const Text(
                    'Staff accounts are created by an administrator. If you cannot sign in, ask the admin to check your role and access.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        color: C.muted, fontSize: 12.5, height: 1.45)),
              if (partners.isNotEmpty) ...[
                const Gap(26),
                const Center(
                    child: Text('IN ASSOCIATION WITH',
                        style: TextStyle(
                            color: C.muted,
                            fontWeight: FontWeight.w800,
                            fontSize: 10.5,
                            letterSpacing: 1.6))),
                const Gap(10),
                Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      for (final p in partners) PartnerLogo(p, size: 40)
                    ]),
              ],
            ]),
      ),
    );
  }
}

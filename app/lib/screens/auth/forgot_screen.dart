import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api.dart';
import '../../core/store.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';

class ForgotScreen extends StatefulWidget {
  const ForgotScreen({super.key});
  @override
  State<ForgotScreen> createState() => _ForgotScreenState();
}

class _ForgotScreenState extends State<ForgotScreen> {
  final email = TextEditingController();
  bool busy = false, sent = false;

  Future<void> _go() async {
    if (!email.text.contains('@')) {
      toast(context, 'Enter your registered email address.', error: true);
      return;
    }
    setState(() => busy = true);
    try {
      await context.read<AppStore>().forgot(email.text.trim());
      if (mounted) setState(() => sent = true);
    } on ApiException catch (e) {
      if (mounted) toast(context, e.message, error: true);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Forgot password')),
        body: ListView(padding: const EdgeInsets.all(22), children: [
          if (sent)
            const FCard(
                accent: true,
                child: Column(children: [
                  Icon(Icons.mark_email_read_outlined, size: 44, color: C.green),
                  Gap(10),
                  Text('Check your email', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
                  Gap(6),
                  Text('If that address is registered, we have sent a link to choose a new password. The link works for one hour. Open it in your browser.', textAlign: TextAlign.center, style: TextStyle(color: C.muted)),
                ]))
          else ...[
            const Text('Enter the email you registered with. We will email you a link to choose a new password.', style: TextStyle(color: C.muted, height: 1.45)),
            const Gap(16),
            TextField(controller: email, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(labelText: 'Email', prefixIcon: Icon(Icons.mail_outline))),
            const Gap(16),
            SizedBox(width: double.infinity, child: FilledButton(onPressed: busy ? null : _go, child: Text(busy ? 'SENDING…' : 'SEND RESET LINK'))),
          ],
        ]),
      );
}

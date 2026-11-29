import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/api.dart';
import '../../core/store.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';
import '../auth/login_screen.dart';
import 'track_screen.dart';

Future<void> openUrl(BuildContext c, String url) async {
  final ok = await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
  if (!ok && c.mounted) toast(c, 'Could not open that link.', error: true);
}

class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final st = context.watch<AppStore>();
    final site = st.site;
    return Body(children: [
      FCard(
        pad: 8,
        child: Column(children: [
          NavRow(Icons.login, 'Log in', sub: 'Students, teachers, HR and admins', onTap: () => pushPage(context, const LoginScreen())),
          const Divider(),
          NavRow(Icons.search, 'Track my application', sub: 'Use your application ID and email', onTap: () => pushPage(context, const TrackScreen())),
          const Divider(),
          NavRow(Icons.verified_outlined, 'Verify a certificate', sub: 'Check a Finsang certificate ID', onTap: () => pushPage(context, const VerifyScreen())),
          const Divider(),
          NavRow(Icons.mail_outline, 'Contact us', sub: 'Send us a message', onTap: () => pushPage(context, const ContactScreen())),
          if (st.chatOn) ...[const Divider(), NavRow(Icons.smart_toy_outlined, 'Ask the assistant', sub: 'Questions about tracks, fees and admissions', onTap: () => pushPage(context, const ChatScreen()))],
          const Divider(),
          NavRow(Icons.settings_outlined, 'Settings', sub: 'Server address', onTap: () => pushPage(context, const SettingsScreen())),
        ]),
      ),
      const Heading('Contact'),
      FCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (s(site['email']).isNotEmpty) NavRow(Icons.email_outlined, s(site['email']), onTap: () => openUrl(context, 'mailto:${site['email']}')),
          if (s(site['phone']).isNotEmpty) NavRow(Icons.call_outlined, s(site['phone']), onTap: () => openUrl(context, 'tel:${s(site['phone']).replaceAll(RegExp(r'[^\d+]'), '')}')),
          if (s(site['address']).isNotEmpty) NavRow(Icons.place_outlined, s(site['address']), trailing: const SizedBox()),
        ]),
      ),
    ]);
  }
}

class VerifyScreen extends StatefulWidget {
  const VerifyScreen({super.key});
  @override
  State<VerifyScreen> createState() => _VerifyScreenState();
}

class _VerifyScreenState extends State<VerifyScreen> {
  final id = TextEditingController();
  bool busy = false;
  J? result;
  bool notFound = false;

  Future<void> _go() async {
    setState(() {
      busy = true;
      result = null;
      notFound = false;
    });
    try {
      final r = await context.read<AppStore>().verify(id.text.trim());
      if (mounted) setState(() => result = r);
    } on ApiException catch (e) {
      if (mounted) {
        if (e.status == 404) {
          setState(() => notFound = true);
        } else {
          toast(context, e.message, error: true);
        }
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = result;
    return Scaffold(
      appBar: AppBar(title: const Text('Verify a certificate')),
      body: Body(children: [
        TextField(controller: id, textCapitalization: TextCapitalization.characters, decoration: const InputDecoration(labelText: 'Certificate ID (FSC-2026-0001)')),
        const Gap(14),
        SizedBox(width: double.infinity, child: FilledButton(onPressed: busy ? null : _go, child: Text(busy ? 'CHECKING…' : 'VERIFY'))),
        if (notFound)
          const Padding(padding: EdgeInsets.only(top: 18), child: FCard(child: Text('No certificate was found with that ID. Check the ID and try again, or contact us.'))),
        if (r != null)
          Padding(
            padding: const EdgeInsets.only(top: 18),
            child: FCard(
              accent: true,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Row(children: [Icon(Icons.verified, color: C.green), SizedBox(width: 8), Text('Valid certificate', style: TextStyle(color: C.green, fontWeight: FontWeight.w800))]),
                const Gap(10),
                Text(s(r['name']), style: Theme.of(context).textTheme.titleLarge),
                Text(s(r['program']), style: const TextStyle(fontWeight: FontWeight.w700)),
                Text('Issued ${fmtDate(s(r['date']))} · ID ${id.text.trim().toUpperCase()}', style: const TextStyle(color: C.muted)),
                if (r['demo'] == true) const Padding(padding: EdgeInsets.only(top: 6), child: TagChip('SAMPLE / DEMO', kind: 'a')),
              ]),
            ),
          ),
      ]),
    );
  }
}

class ContactScreen extends StatefulWidget {
  const ContactScreen({super.key});
  @override
  State<ContactScreen> createState() => _ContactScreenState();
}

class _ContactScreenState extends State<ContactScreen> {
  final name = TextEditingController(), email = TextEditingController(), msg = TextEditingController();
  bool busy = false, sent = false;

  Future<void> _go() async {
    if (name.text.trim().isEmpty || !email.text.contains('@') || msg.text.trim().isEmpty) {
      toast(context, 'Please fill in your name, a valid email and a message.', error: true);
      return;
    }
    setState(() => busy = true);
    try {
      await context.read<AppStore>().contact(name.text.trim(), email.text.trim(), msg.text.trim());
      if (mounted) setState(() => sent = true);
    } on ApiException catch (e) {
      if (mounted) toast(context, e.message, error: true);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Contact us')),
        body: Body(children: [
          if (sent)
            const FCard(accent: true, child: Column(children: [Icon(Icons.check_circle, color: C.green, size: 48), Gap(8), Text('Message sent', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18)), Gap(4), Text('Thank you. We will reply by email soon.')]))
          else ...[
            TextField(controller: name, decoration: const InputDecoration(labelText: 'Your name')),
            const Gap(12),
            TextField(controller: email, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(labelText: 'Email')),
            const Gap(12),
            TextField(controller: msg, maxLines: 6, maxLength: 3000, decoration: const InputDecoration(labelText: 'How can we help?', alignLabelWithHint: true)),
            const Gap(12),
            SizedBox(width: double.infinity, child: FilledButton(onPressed: busy ? null : _go, child: Text(busy ? 'SENDING…' : 'SEND MESSAGE'))),
          ],
        ]),
      );
}

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});
  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final input = TextEditingController();
  final msgs = <J>[];
  bool busy = false;

  Future<void> _send() async {
    final t = input.text.trim();
    if (t.isEmpty || busy) return;
    setState(() {
      msgs.add({'role': 'user', 'content': t});
      busy = true;
      input.clear();
    });
    try {
      final reply = await context.read<AppStore>().chat(msgs.length > 10 ? msgs.sublist(msgs.length - 10) : msgs);
      if (mounted) setState(() => msgs.add({'role': 'assistant', 'content': reply}));
    } on ApiException catch (e) {
      if (mounted) setState(() => msgs.add({'role': 'assistant', 'content': e.message}));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Finsang assistant')),
        body: Column(children: [
          Expanded(
            child: ListView(padding: const EdgeInsets.all(16), children: [
              const _Bubble('Hi! I am the Finsang assistant. Ask me about our tracks, fees, how to apply, or certificates.', false),
              for (final m in msgs) _Bubble(s(m['content']), m['role'] == 'user'),
              if (busy) const Padding(padding: EdgeInsets.all(8), child: Text('Typing…', style: TextStyle(color: C.muted))),
            ]),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: Row(children: [
                Expanded(child: TextField(controller: input, onSubmitted: (_) => _send(), decoration: const InputDecoration(hintText: 'Type your question'))),
                const SizedBox(width: 8),
                IconButton.filled(onPressed: busy ? null : _send, style: IconButton.styleFrom(backgroundColor: C.gold, foregroundColor: C.ink), icon: const Icon(Icons.send)),
              ]),
            ),
          ),
        ]),
      );
}

class _Bubble extends StatelessWidget {
  const _Bubble(this.text, this.me);
  final String text;
  final bool me;
  @override
  Widget build(BuildContext context) => Align(
        alignment: me ? Alignment.centerRight : Alignment.centerLeft,
        child: Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(12),
          constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * .8),
          color: me ? C.ink : Colors.white,
          child: Text(text, style: TextStyle(color: me ? Colors.white : C.ink, height: 1.4)),
        ),
      );
}

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late final TextEditingController url;

  @override
  void initState() {
    super.initState();
    url = TextEditingController(text: context.read<AppStore>().api.baseUrl);
  }

  @override
  Widget build(BuildContext context) {
    final st = context.read<AppStore>();
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: Body(children: [
        const Text('Server address', style: TextStyle(fontWeight: FontWeight.w800)),
        const Gap(6),
        const Text('The portal this app connects to. Only change it if your website address changes.', style: TextStyle(color: C.muted)),
        const Gap(12),
        TextField(controller: url, keyboardType: TextInputType.url, autocorrect: false, decoration: const InputDecoration(labelText: 'https://portal.finsang.in')),
        const Gap(14),
        FilledButton(
          onPressed: () async {
            await st.api.setBaseUrl(url.text);
            try {
              await st.bootstrap();
              if (context.mounted) toast(context, 'Connected to ${st.api.baseUrl}');
            } on ApiException catch (e) {
              if (context.mounted) toast(context, e.message, error: true);
            }
          },
          child: const Text('SAVE AND CONNECT'),
        ),
        const Gap(10),
        TextButton(onPressed: () => url.text = kDefaultBaseUrl, child: const Text('Use the default address')),
      ]),
    );
  }
}

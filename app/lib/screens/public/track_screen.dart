import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api.dart';
import '../../core/store.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';

class TrackScreen extends StatefulWidget {
  const TrackScreen({super.key});
  @override
  State<TrackScreen> createState() => _TrackScreenState();
}

class _TrackScreenState extends State<TrackScreen> {
  final id = TextEditingController(), email = TextEditingController();
  bool busy = false;
  J? result;

  Future<void> _go() async {
    setState(() {
      busy = true;
      result = null;
    });
    try {
      final r = await context.read<AppStore>().track(id.text.trim(), email.text.trim());
      if (mounted) setState(() => result = r);
    } on ApiException catch (e) {
      if (mounted) toast(context, e.message, error: true);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final st = context.watch<AppStore>();
    final r = result;
    final status = s(r?['status']);
    return Scaffold(
      appBar: AppBar(title: const Text('Track application')),
      body: Body(children: [
        const Text('Enter the application ID you received and the email you applied with.', style: TextStyle(color: C.muted)),
        const Gap(14),
        TextField(controller: id, textCapitalization: TextCapitalization.characters, decoration: const InputDecoration(labelText: 'Application ID (APP-2026-1001)')),
        const Gap(12),
        TextField(controller: email, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(labelText: 'Email')),
        const Gap(14),
        SizedBox(width: double.infinity, child: FilledButton(onPressed: busy ? null : _go, child: Text(busy ? 'CHECKING…' : 'CHECK STATUS'))),
        if (r != null) ...[
          const Gap(18),
          FCard(
            accent: true,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(s(r['name']), style: Theme.of(context).textTheme.titleLarge),
              Text('${s(r['id'])} · applied ${fmtDate(s(r['date']))}', style: const TextStyle(color: C.muted)),
              const Gap(8),
              Text(st.pname(s(r['program'])), style: const TextStyle(fontWeight: FontWeight.w700)),
              const Gap(10),
              TagChip(status, kind: status == 'Approved' ? 'g' : status == 'Rejected' ? 'r' : 'a'),
              if (status == 'Approved') const Padding(padding: EdgeInsets.only(top: 10), child: Text('Approved! You can now log in with the email and password you chose when you applied.')),
              if (s(r['reason']).isNotEmpty) Padding(padding: const EdgeInsets.only(top: 10), child: Text('Note: ${s(r['reason'])}')),
            ]),
          ),
        ],
      ]),
    );
  }
}

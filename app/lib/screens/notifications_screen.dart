import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/store.dart';
import '../core/theme.dart';
import '../widgets/common.dart';

/// The bell in the top bar.
class BellButton extends StatelessWidget {
  const BellButton({super.key});
  @override
  Widget build(BuildContext context) {
    final n = context.watch<AppStore>().notifications().length;
    return IconButton(
      onPressed: () => pushPage(context, const NotificationsScreen()),
      icon: Badge(isLabelVisible: n > 0, label: Text('$n'), child: const Icon(Icons.notifications_none_rounded, color: C.goldBright)),
    );
  }
}

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final st = context.watch<AppStore>();
    final list = st.notifications();
    return Scaffold(
      appBar: AppBar(title: const Text('Notifications')),
      body: Body(onRefresh: st.bootstrap, children: [
        if (list.isEmpty) const Empty("You're all caught up.", icon: Icons.notifications_none_rounded),
        for (var i = 0; i < list.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: FadeIn(
              index: i,
              child: FCard(
                pad: 14,
                child: Row(children: [
                  Container(width: 44, height: 44, alignment: Alignment.center, decoration: BoxDecoration(color: C.cream, borderRadius: BorderRadius.circular(14)), child: Text(list[i].$1, style: const TextStyle(fontSize: 21))),
                  const SizedBox(width: 12),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(list[i].$2, style: const TextStyle(fontWeight: FontWeight.w700)),
                    Text(list[i].$3, style: const TextStyle(color: C.muted, fontSize: 12.5, height: 1.35)),
                  ])),
                ]),
              ),
            ),
          ),
      ]),
    );
  }
}

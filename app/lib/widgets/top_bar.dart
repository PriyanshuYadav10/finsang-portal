import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/store.dart';
import '../core/theme.dart';
import '../screens/auth/login_screen.dart';
import '../screens/notifications_screen.dart';
import '../screens/public/more_screen.dart' show showCallback;
import '../screens/search_screen.dart';
import 'common.dart';

/// The white top bar: logo on the left, search / call-back / account on the right.
class TopBar extends StatelessWidget implements PreferredSizeWidget {
  const TopBar({super.key});
  @override
  Size get preferredSize => const Size.fromHeight(58);

  @override
  Widget build(BuildContext context) {
    final st = context.watch<AppStore>();
    return AppBar(
      automaticallyImplyLeading: false,
      titleSpacing: 14,
      toolbarHeight: 58,
      title: Row(children: [
        const Logo(size: 34),
        const SizedBox(width: 10),
        Text('Finsang 360°', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontSize: 18)),
      ]),
      actions: [
        IconButton(tooltip: 'Search', onPressed: () => pushPage(context, const SearchScreen()), icon: const Icon(Icons.search_rounded)),
        if (!st.loggedIn) IconButton(tooltip: 'Request a call back', onPressed: () => showCallback(context), icon: const Icon(Icons.call_outlined)),
        if (st.loggedIn) IconButton(tooltip: 'Notifications', onPressed: () => pushPage(context, const NotificationsScreen()), icon: Badge(isLabelVisible: st.notifications().isNotEmpty, label: Text('${st.notifications().length}'), child: const Icon(Icons.notifications_none_rounded))),
        IconButton(
          tooltip: st.loggedIn ? 'Account' : 'Log in',
          onPressed: () => st.loggedIn ? _account(context, st) : pushPage(context, const LoginScreen()),
          icon: Container(
            padding: const EdgeInsets.all(1.5),
            decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: C.ink, width: 1.6)),
            child: const Icon(Icons.person_rounded, size: 22),
          ),
        ),
        const SizedBox(width: 4),
      ],
    );
  }

  Future<void> _account(BuildContext context, AppStore st) => showModalBottomSheet(
        context: context,
        backgroundColor: Colors.transparent,
        builder: (c) => Container(
          decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Center(child: Container(width: 42, height: 4, decoration: BoxDecoration(color: C.line, borderRadius: BorderRadius.circular(4)))),
            const Gap(16),
            Row(children: [
              CircleAvatar(radius: 26, backgroundColor: C.ink, child: Text(s(st.me?['name']).isEmpty ? '?' : s(st.me!['name'])[0].toUpperCase(), style: const TextStyle(color: C.goldBright, fontWeight: FontWeight.w800, fontSize: 20))),
              const SizedBox(width: 14),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(s(st.me?['name']), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                Text(s(st.me?['email']), style: const TextStyle(color: C.muted, fontSize: 12.5)),
                const Gap(4),
                TagChip(switch (st.role) { 'admin' => 'Admin', 'hr' => 'HR', 'trainer' => 'Teacher', _ => 'Student' }, kind: 'a'),
              ])),
            ]),
            const Gap(16),
            SizedBox(width: double.infinity, child: OutlinedButton.icon(onPressed: () {
              Navigator.pop(c);
              st.logout();
            }, icon: const Icon(Icons.logout_rounded), label: const Text('LOG OUT'))),
          ]),
        ),
      );
}

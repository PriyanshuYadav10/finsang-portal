import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../core/theme.dart';

String fmtDate(String iso) {
  if (iso.length < 10) return iso;
  try {
    return DateFormat('d MMM y').format(DateTime.parse(iso.substring(0, 10)));
  } catch (_) {
    return iso;
  }
}

String istTime(String iso) {
  if (iso.isEmpty) return '';
  try {
    final d = DateTime.parse(iso).toUtc().add(const Duration(hours: 5, minutes: 30));
    return DateFormat('h:mm a').format(d);
  } catch (_) {
    return '';
  }
}

String hoursText(String inAt, String outAt) {
  if (inAt.isEmpty || outAt.isEmpty) return '';
  try {
    final m = DateTime.parse(outAt).difference(DateTime.parse(inAt)).inMinutes.clamp(0, 100000);
    return '${m ~/ 60}h ${(m % 60).toString().padLeft(2, '0')}m';
  } catch (_) {
    return '';
  }
}

void toast(BuildContext c, String msg, {bool error = false}) {
  ScaffoldMessenger.of(c)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(msg), backgroundColor: error ? C.red : C.ink, duration: const Duration(seconds: 4)));
}

class Gap extends StatelessWidget {
  const Gap(this.h, {super.key});
  final double h;
  @override
  Widget build(BuildContext context) => SizedBox(height: h, width: h);
}

class FCard extends StatelessWidget {
  const FCard({super.key, required this.child, this.pad = 18, this.accent = false, this.dark = false, this.onTap});
  final Widget child;
  final double pad;
  final bool accent, dark;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) {
    final box = Container(
      width: double.infinity,
      padding: EdgeInsets.all(pad),
      decoration: BoxDecoration(
        color: dark ? C.ink : Colors.white,
        border: Border.all(color: dark ? const Color(0xFF3A3320) : C.line),
        boxShadow: const [BoxShadow(color: Color(0x0F11110F), blurRadius: 18, offset: Offset(0, 6))],
      ),
      foregroundDecoration: accent ? const BoxDecoration(border: Border(top: BorderSide(color: C.gold, width: 3))) : null,
      child: child,
    );
    return onTap == null ? box : InkWell(onTap: onTap, child: box);
  }
}

class Heading extends StatelessWidget {
  const Heading(this.text, {super.key, this.sub, this.action});
  final String text;
  final String? sub;
  final Widget? action;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 6, bottom: 12),
        child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(text, style: Theme.of(context).textTheme.titleLarge),
            if (sub != null) Padding(padding: const EdgeInsets.only(top: 2), child: Text(sub!, style: const TextStyle(color: C.muted, fontSize: 13))),
          ])),
          if (action != null) action!,
        ]),
      );
}

class TagChip extends StatelessWidget {
  const TagChip(this.text, {super.key, this.kind = 'm'});
  final String text;
  final String kind; // m muted, g green, a gold, r red
  @override
  Widget build(BuildContext context) {
    final (bg, fg) = switch (kind) {
      'g' => (const Color(0xFFDDF0E4), C.green),
      'a' => (const Color(0xFFF3E7C4), C.goldDark),
      'r' => (const Color(0xFFF7DAD7), C.red),
      't' => (const Color(0xFFE2E8F8), const Color(0xFF2B4FA8)),
      _ => (const Color(0xFFEBE7D8), C.muted),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(2)),
      child: Text(text, style: TextStyle(color: fg, fontSize: 11.5, fontWeight: FontWeight.w800, letterSpacing: .3)),
    );
  }
}

class ProgressBar extends StatelessWidget {
  const ProgressBar(this.value, {super.key, this.height = 8, this.onDark = false});
  final double value;
  final double height;
  final bool onDark;
  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(height),
        child: LinearProgressIndicator(
          value: value.clamp(0, 1),
          minHeight: height,
          backgroundColor: onDark ? Colors.white24 : const Color(0xFFECE7D6),
          valueColor: const AlwaysStoppedAnimation(C.gold),
        ),
      );
}

class Empty extends StatelessWidget {
  const Empty(this.text, {super.key, this.icon = Icons.inbox_outlined});
  final String text;
  final IconData icon;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.all(28),
        child: Center(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 40, color: C.line),
          const Gap(10),
          Text(text, textAlign: TextAlign.center, style: const TextStyle(color: C.muted)),
        ])),
      );
}

class StatTile extends StatelessWidget {
  const StatTile(this.value, this.label, {super.key, this.icon});
  final String value, label;
  final IconData? icon;
  @override
  Widget build(BuildContext context) => FCard(
        pad: 14,
        accent: true,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (icon != null) Icon(icon, size: 20, color: C.goldDark),
          if (icon != null) const Gap(6),
          Text(value, style: Theme.of(context).textTheme.headlineSmall),
          Text(label, style: const TextStyle(color: C.muted, fontSize: 12.5)),
        ]),
      );
}

class Logo extends StatelessWidget {
  const Logo({super.key, this.size = 40});
  final double size;
  @override
  Widget build(BuildContext context) => ClipOval(child: Image.asset('assets/logo.png', width: size, height: size, fit: BoxFit.cover));
}

/// A tappable list row used on More screens and lists.
class NavRow extends StatelessWidget {
  const NavRow(this.icon, this.title, {super.key, this.sub, this.onTap, this.trailing});
  final IconData icon;
  final String title;
  final String? sub;
  final VoidCallback? onTap;
  final Widget? trailing;
  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 13),
          child: Row(children: [
            Container(
                width: 40,
                height: 40,
                color: C.cream,
                child: Icon(icon, color: C.goldDark, size: 21)),
            const SizedBox(width: 14),
            Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
              if (sub != null) Text(sub!, style: const TextStyle(color: C.muted, fontSize: 12.5)),
            ])),
            trailing ?? const Icon(Icons.chevron_right, color: C.muted),
          ]),
        ),
      );
}

Future<T?> pushPage<T>(BuildContext c, Widget page) => Navigator.of(c).push<T>(MaterialPageRoute(builder: (_) => page));

/// Wraps a screen body in the standard padding and scroll behaviour with pull-to-refresh.
class Body extends StatelessWidget {
  const Body({super.key, required this.children, this.onRefresh, this.pad = 16});
  final List<Widget> children;
  final Future<void> Function()? onRefresh;
  final double pad;
  @override
  Widget build(BuildContext context) {
    final list = ListView(
      padding: EdgeInsets.fromLTRB(pad, pad, pad, 28),
      physics: const AlwaysScrollableScrollPhysics(),
      children: children,
    );
    return onRefresh == null ? list : RefreshIndicator(color: C.goldDark, onRefresh: onRefresh!, child: list);
  }
}

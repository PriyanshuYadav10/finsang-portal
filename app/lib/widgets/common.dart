import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../core/api.dart';
import '../core/store.dart' show s;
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
    final d =
        DateTime.parse(iso).toUtc().add(const Duration(hours: 5, minutes: 30));
    return DateFormat('h:mm a').format(d);
  } catch (_) {
    return '';
  }
}

String hoursText(String inAt, String outAt) {
  if (inAt.isEmpty || outAt.isEmpty) return '';
  try {
    final m = DateTime.parse(outAt)
        .difference(DateTime.parse(inAt))
        .inMinutes
        .clamp(0, 100000);
    return '${m ~/ 60}h ${(m % 60).toString().padLeft(2, '0')}m';
  } catch (_) {
    return '';
  }
}

void toast(BuildContext c, String msg, {bool error = false}) {
  ScaffoldMessenger.of(c)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
        content: Text(msg),
        backgroundColor: error ? C.red : C.ink,
        duration: const Duration(seconds: 4)));
}

class Gap extends StatelessWidget {
  const Gap(this.h, {super.key});
  final double h;
  @override
  Widget build(BuildContext context) => SizedBox(height: h, width: h);
}

class FCard extends StatelessWidget {
  const FCard(
      {super.key,
      required this.child,
      this.pad = 18,
      this.accent = false,
      this.dark = false,
      this.onTap});
  final Widget child;
  final double pad;
  final bool accent, dark;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(R.card);
    final box = Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: dark ? null : Colors.white,
        gradient: dark ? C.inkGrad : null,
        borderRadius: radius,
        border: Border.all(color: dark ? const Color(0xFF3A3320) : C.line),
        boxShadow: [
          BoxShadow(
              color: (dark ? C.gold : C.ink)
                  .withValues(alpha: dark ? 0.10 : 0.045),
              blurRadius: 14,
              offset: const Offset(0, 4))
        ],
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: Material(
          type: MaterialType.transparency,
          child: Stack(children: [
            if (dark)
              const Positioned.fill(
                  child: IgnorePointer(
                      child: CustomPaint(painter: OrbitPainter()))),
            Padding(padding: EdgeInsets.all(pad), child: child),
            if (accent)
              Positioned(
                  left: 0,
                  right: 0,
                  top: 0,
                  child: Container(
                      height: 4,
                      decoration: const BoxDecoration(gradient: C.goldGrad))),
          ]),
        ),
      ),
    );
    return onTap == null
        ? box
        : Pressable(
            scale: 0.985,
            child: Material(
                color: Colors.transparent,
                child:
                    InkWell(borderRadius: radius, onTap: onTap, child: box)));
  }
}

/// Soft gold rings that sit behind dark panels, like the website's hero.
class OrbitPainter extends CustomPainter {
  const OrbitPainter();
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = C.gold.withValues(alpha: 0.16);
    final c = Offset(size.width * 1.02, -size.height * 0.05);
    for (var i = 1; i <= 4; i++) {
      canvas.drawCircle(c, size.shortestSide * (0.28 + i * 0.2), p);
    }
    canvas.drawCircle(
        Offset(size.width * 0.06, size.height * 1.05),
        size.shortestSide * 0.32,
        Paint()..color = C.gold.withValues(alpha: 0.07));
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}

/// A circular progress ring with a label in the middle.
class ProgressRing extends StatelessWidget {
  const ProgressRing(
      {super.key,
      required this.value,
      this.size = 92,
      this.stroke = 9,
      this.label,
      this.sub,
      this.onDark = true});
  final double value;
  final double size, stroke;
  final String? label, sub;
  final bool onDark;
  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: value.clamp(0, 1)),
        duration: const Duration(milliseconds: 900),
        curve: Curves.easeOutCubic,
        builder: (c, v, _) => SizedBox(
          width: size,
          height: size,
          child: CustomPaint(
            painter: _RingPainter(v, stroke, onDark),
            child: Center(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Text(label ?? '${(v * 100).round()}%',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: onDark ? C.goldBright : C.ink,
                        fontSize: size * 0.25)),
                if (sub != null)
                  Text(sub!,
                      style: TextStyle(
                          color: onDark ? const Color(0xFFA9A79D) : C.muted,
                          fontSize: size * 0.115)),
              ]),
            ),
          ),
        ),
      );
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.v, this.stroke, this.onDark);
  final double v, stroke;
  final bool onDark;
  @override
  void paint(Canvas canvas, Size size) {
    final r = Rect.fromLTWH(
        stroke / 2, stroke / 2, size.width - stroke, size.height - stroke);
    canvas.drawArc(
        r,
        0,
        6.2832,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke
          ..color = onDark ? Colors.white12 : const Color(0xFFECE7D6));
    final g = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..shader = const SweepGradient(
              startAngle: -1.5708,
              endAngle: 4.7124,
              colors: [Color(0xFFE9CF8C), Color(0xFFC9A04A), Color(0xFFE9CF8C)])
          .createShader(r);
    canvas.drawArc(r, -1.5708, 6.2832 * v, false, g);
  }

  @override
  bool shouldRepaint(covariant _RingPainter old) =>
      old.v != v || old.onDark != onDark;
}

/// Fades and slides a child in; give each list item a growing [index] for a staggered entrance.
class FadeIn extends StatelessWidget {
  const FadeIn({super.key, required this.child, this.index = 0});
  final Widget child;
  final int index;
  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: Duration(milliseconds: 380 + (index.clamp(0, 8)) * 70),
        curve: Curves.easeOutCubic,
        builder: (c, v, ch) => Opacity(
            opacity: v,
            child: Transform.translate(
                offset: Offset(0, (1 - v) * 18),
                child: Transform.scale(scale: 0.96 + 0.04 * v, child: ch))),
        child: child,
      );
}

/// Gold gradient call-to-action button.
class GoldButton extends StatelessWidget {
  const GoldButton(
      {super.key,
      required this.text,
      required this.onTap,
      this.icon,
      this.busy = false});
  final String text;
  final VoidCallback? onTap;
  final IconData? icon;
  final bool busy;
  @override
  Widget build(BuildContext context) => Pressable(
        enabled: onTap != null && !busy,
        scale: 0.97,
        child: AnimatedOpacity(
          duration: const Duration(milliseconds: 200),
          opacity: onTap == null ? 0.55 : 1,
          child: Container(
            decoration: BoxDecoration(
                color: C.gold, borderRadius: BorderRadius.circular(R.btn)),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(R.btn),
                onTap: busy ? null : onTap,
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
                  child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (busy)
                          const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2, color: C.ink))
                        else if (icon != null)
                          Icon(icon, size: 20, color: C.ink),
                        if (busy || icon != null) const SizedBox(width: 8),
                        Flexible(
                            child: Text(text,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    color: C.ink,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 0.8,
                                    fontSize: 14.5))),
                      ]),
                ),
              ),
            ),
          ),
        ),
      );
}

/// A rounded icon tile used in menus and lists.
class IconTile extends StatelessWidget {
  const IconTile(this.icon,
      {super.key, this.color = C.cream, this.fg = C.goldDark, this.size = 44});
  final IconData icon;
  final Color color, fg;
  final double size;
  @override
  Widget build(BuildContext context) => Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
          color: color, borderRadius: BorderRadius.circular(size * 0.32)),
      child: Icon(icon, color: fg, size: size * 0.5));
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
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Text(text, style: Theme.of(context).textTheme.titleLarge),
                if (sub != null)
                  Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(sub!,
                          style:
                              const TextStyle(color: C.muted, fontSize: 13))),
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
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration:
          BoxDecoration(color: bg, borderRadius: BorderRadius.circular(R.chip)),
      child: Text(text,
          style: TextStyle(
              color: fg,
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
              letterSpacing: .3)),
    );
  }
}

class ProgressBar extends StatelessWidget {
  const ProgressBar(this.value,
      {super.key, this.height = 8, this.onDark = false});
  final double value;
  final double height;
  final bool onDark;
  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(height),
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: value.clamp(0, 1).toDouble()),
          duration: const Duration(milliseconds: 800),
          curve: Curves.easeOutCubic,
          builder: (c, v, _) => LinearProgressIndicator(
            value: v,
            minHeight: height,
            backgroundColor: onDark ? Colors.white24 : const Color(0xFFECE7D6),
            valueColor: const AlwaysStoppedAnimation(C.gold),
          ),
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
          FloatY(child: Icon(icon, size: 40, color: C.line)),
          const Gap(10),
          Text(text,
              textAlign: TextAlign.center,
              style: const TextStyle(color: C.muted)),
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
          _CountText(value, style: Theme.of(context).textTheme.headlineSmall),
          Text(label, style: const TextStyle(color: C.muted, fontSize: 12.5)),
        ]),
      );
}

/// Text like '12', '45%' or '290+' whose leading number counts up from 0.
class _CountText extends StatelessWidget {
  const _CountText(this.text, {this.style});
  final String text;
  final TextStyle? style;
  @override
  Widget build(BuildContext context) {
    final m = RegExp(r'^(\d{1,7})(\D.*)?$').firstMatch(text);
    if (m == null) return Text(text, style: style);
    final rest = m.group(2) ?? '';
    return CountUp(
        value: int.parse(m.group(1)!),
        builder: (v) => Text('$v$rest', style: style));
  }
}

class Logo extends StatelessWidget {
  const Logo({super.key, this.size = 40});
  final double size;
  @override
  Widget build(BuildContext context) => ClipOval(
      child: Image.asset('assets/logo.png',
          width: size, height: size, fit: BoxFit.cover));
}

/// A tappable list row used on More screens and lists.
class NavRow extends StatelessWidget {
  const NavRow(this.icon, this.title,
      {super.key, this.sub, this.onTap, this.trailing});
  final IconData icon;
  final String title;
  final String? sub;
  final VoidCallback? onTap;
  final Widget? trailing;
  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: const Duration(milliseconds: 420),
        curve: Curves.easeOutCubic,
        builder: (c, v, ch) => Opacity(
            opacity: v,
            child: Transform.translate(offset: Offset((1 - v) * 22, 0), child: ch)),
        child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 13),
          child: Row(children: [
            IconTile(icon, size: 42),
            const SizedBox(width: 14),
            Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  Text(title,
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                  if (sub != null)
                    Text(sub!,
                        style: const TextStyle(color: C.muted, fontSize: 12.5)),
                ])),
            trailing ?? const Icon(Icons.chevron_right, color: C.muted),
          ]),
        ),
      ));
}

Future<T?> pushPage<T>(BuildContext c, Widget page) =>
    Navigator.of(c).push<T>(MaterialPageRoute(builder: (_) => page));

/// Wraps a screen body in the standard padding and scroll behaviour with pull-to-refresh.
class Body extends StatelessWidget {
  const Body(
      {super.key,
      required this.children,
      this.onRefresh,
      this.pad = 16,
      this.stagger = true});
  final List<Widget> children;
  final Future<void> Function()? onRefresh;
  final double pad;

  /// Each child rises in one after another (set false when the screen already animates its own children).
  final bool stagger;
  @override
  Widget build(BuildContext context) {
    final list = ListView(
      padding: EdgeInsets.fromLTRB(pad, pad, pad, 28),
      physics: const AlwaysScrollableScrollPhysics(),
      children: stagger
          ? [
              for (var i = 0; i < children.length; i++)
                FadeIn(key: children[i].key, index: i, child: children[i])
            ]
          : children,
    );
    return onRefresh == null
        ? list
        : RefreshIndicator(
            color: C.goldDark, onRefresh: onRefresh!, child: list);
  }
}

/// '#e8eefe' -> Color (falls back to [fallback] if it cannot be read).
Color hexColor(String h, [Color fallback = C.cream]) {
  final t = h.replaceAll('#', '').trim();
  if (t.length != 6) return fallback;
  final v = int.tryParse(t, radix: 16);
  return v == null ? fallback : Color(0xFF000000 | v);
}

/// A coloured track card with a large emoji, used on the home screen and in lists.
class TrackCard extends StatelessWidget {
  const TrackCard(
      {super.key,
      required this.icon,
      required this.name,
      required this.meta,
      required this.color,
      this.onTap,
      this.width});
  final String icon, name, meta, color;
  final VoidCallback? onTap;
  final double? width;
  @override
  Widget build(BuildContext context) {
    final base = hexColor(color);
    return SizedBox(
      width: width,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(R.card),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [base, Color.lerp(base, Colors.white, 0.55)!]),
              borderRadius: BorderRadius.circular(R.card),
              border: Border.all(color: Colors.white, width: 2),
              boxShadow: [
                BoxShadow(
                    color: C.ink.withValues(alpha: 0.08),
                    blurRadius: 20,
                    offset: const Offset(0, 8))
              ],
            ),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Container(
                  width: 52,
                  height: 52,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.85),
                      borderRadius: BorderRadius.circular(16)),
                  child: Text(icon, style: const TextStyle(fontSize: 28))),
              const Spacer(),
              Text(name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 15.5,
                      height: 1.2)),
              const SizedBox(height: 6),
              Row(children: [
                Expanded(
                    child: Text(meta,
                        style: TextStyle(
                            color: C.ink.withValues(alpha: 0.6),
                            fontSize: 12.5))),
                Container(
                    width: 28,
                    height: 28,
                    decoration: const BoxDecoration(
                        color: C.ink, shape: BoxShape.circle),
                    child: const Icon(Icons.arrow_forward_rounded,
                        size: 16, color: C.goldBright)),
              ]),
            ]),
          ),
        ),
      ),
    );
  }
}

/// A course card: colour banner (category + mode), title, short description, partner, and a footer with duration, fee note and an arrow.
class CourseCard extends StatelessWidget {
  const CourseCard(
      {super.key,
      required this.course,
      this.partner,
      this.onTap,
      this.width,
      this.height});
  final J course;
  final J? partner;
  final VoidCallback? onTap;
  final double? width;
  final double? height;

  @override
  Widget build(BuildContext context) {
    final base = hexColor(s(course['color']));
    final pn = partner == null
        ? ''
        : (s(partner!['short']).isEmpty
            ? s(partner!['name'])
            : s(partner!['short']));
    final mode = s(course['mode']).isEmpty ? 'Online' : s(course['mode']);
    final desc = s(course['short']);
    final footer = Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 10, 10),
      decoration:
          const BoxDecoration(border: Border(top: BorderSide(color: C.line))),
      child: Row(children: [
        Expanded(
          child: Row(children: [
            const Icon(Icons.schedule_rounded, size: 15, color: C.muted),
            const SizedBox(width: 4),
            Flexible(
                child: Text('${course['months']} months',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        color: C.muted,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600))),
            const SizedBox(width: 8),
            const Icon(Icons.verified_user_rounded, size: 15, color: C.green),
            const SizedBox(width: 3),
            const Flexible(
                child: Text('In fee',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        color: C.green,
                        fontWeight: FontWeight.w700,
                        fontSize: 12.5))),
          ]),
        ),
        const SizedBox(width: 6),
        Container(
          width: 30,
          height: 30,
          decoration: const BoxDecoration(shape: BoxShape.circle, color: C.ink),
          child: const Icon(Icons.arrow_forward_rounded,
              size: 16, color: C.goldBright),
        ),
      ]),
    );
    final body = Padding(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(s(course['name']),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
                fontWeight: FontWeight.w800, fontSize: 16, height: 1.25)),
        if (desc.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(desc,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                  color: C.muted, fontSize: 12.5, height: 1.35)),
        ],
        if (pn.isNotEmpty) ...[
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
            decoration: BoxDecoration(
                color: C.cream,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: C.line)),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.handshake_outlined, size: 14, color: C.goldDark),
              const SizedBox(width: 5),
              Flexible(
                  child: Text(pn,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 12, fontWeight: FontWeight.w700))),
            ]),
          ),
        ],
      ]),
    );
    return Pressable(
        scale: 0.975,
        child: SizedBox(
          width: width,
          height: height,
          child: Material(
            color: Colors.white,
            borderRadius: BorderRadius.circular(R.card),
            child: InkWell(
              borderRadius: BorderRadius.circular(R.card),
              onTap: onTap,
              child: Container(
                decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(R.card),
                    border: Border.all(color: C.line),
                    boxShadow: [
                      BoxShadow(
                          color: C.ink.withValues(alpha: 0.05),
                          blurRadius: 16,
                          offset: const Offset(0, 5))
                    ]),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(R.card),
                  child: Column(
                      mainAxisSize:
                          height == null ? MainAxisSize.min : MainAxisSize.max,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          height: 112,
                          width: double.infinity,
                          decoration: BoxDecoration(
                              gradient: LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [
                                base,
                                Color.lerp(base, Colors.white, 0.65)!
                              ])),
                          child: Stack(children: [
                            Positioned(
                                right: -14,
                                bottom: -22,
                                child: Text(s(course['icon']),
                                    style: TextStyle(
                                        fontSize: 88,
                                        color: Colors.white
                                            .withValues(alpha: 0.35)))),
                            Positioned(
                              left: 14,
                              bottom: 12,
                              child: Container(
                                width: 56,
                                height: 56,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(16),
                                    boxShadow: [
                                      BoxShadow(
                                          color: Colors.black
                                              .withValues(alpha: 0.12),
                                          blurRadius: 10,
                                          offset: const Offset(0, 4))
                                    ]),
                                child: Text(s(course['icon']),
                                    style: const TextStyle(fontSize: 30)),
                              ),
                            ),
                            Positioned(
                              left: 14,
                              top: 10,
                              child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(
                                      color:
                                          Colors.white.withValues(alpha: 0.85),
                                      borderRadius: BorderRadius.circular(20)),
                                  child: Text(s(course['cat']),
                                      style: const TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w800))),
                            ),
                            Positioned(
                              right: 0,
                              top: 0,
                              child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 12, vertical: 6),
                                  decoration: const BoxDecoration(
                                      color: Color(0xFF1F2F86),
                                      borderRadius: BorderRadius.only(
                                          bottomLeft: Radius.circular(12))),
                                  child: Text(mode,
                                      style: const TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.w700,
                                          fontSize: 12))),
                            ),
                          ]),
                        ),
                        if (height == null)
                          body
                        else
                          Expanded(
                              child: SingleChildScrollView(
                                  physics: const NeverScrollableScrollPhysics(),
                                  child: body)),
                        footer,
                      ]),
                ),
              ),
            ),
          ),
        ));
  }
}

/// A round icon with a label under it, used for the "Explore" grid on the home screen.
class ServiceTile extends StatelessWidget {
  const ServiceTile(this.icon, this.label, {super.key, this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => Pressable(
      scale: 0.92,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: C.line),
                    boxShadow: [
                      BoxShadow(
                          color: C.ink.withValues(alpha: 0.05),
                          blurRadius: 10,
                          offset: const Offset(0, 3))
                    ]),
                child: Icon(icon, color: C.goldDark, size: 26)),
            const SizedBox(height: 7),
            Text(label,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    fontSize: 11.5, fontWeight: FontWeight.w700, height: 1.2)),
          ]),
        ),
      ));
}

/// A password box with a show / hide eye.
class PwField extends StatefulWidget {
  const PwField(
      {super.key,
      required this.controller,
      required this.label,
      this.validator});
  final TextEditingController controller;
  final String label;
  final String? Function(String?)? validator;
  @override
  State<PwField> createState() => _PwFieldState();
}

class _PwFieldState extends State<PwField> {
  bool show = false;
  @override
  Widget build(BuildContext context) => TextFormField(
        controller: widget.controller,
        obscureText: !show,
        validator: widget.validator,
        decoration: InputDecoration(
          labelText: widget.label,
          counterText: '',
          suffixIcon: IconButton(
            tooltip: show ? 'Hide password' : 'Show password',
            icon: Icon(
                show ? Icons.visibility_off_rounded : Icons.visibility_rounded),
            onPressed: () => setState(() => show = !show),
          ),
        ),
      );
}

/// Presses in a little while a finger is down on the child (cards, buttons and tiles).
class Pressable extends StatefulWidget {
  const Pressable(
      {super.key, required this.child, this.enabled = true, this.scale = 0.96});
  final Widget child;
  final bool enabled;
  final double scale;
  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool down = false;
  void _set(bool v) {
    if (widget.enabled && down != v) setState(() => down = v);
  }

  @override
  Widget build(BuildContext context) => Listener(
        onPointerDown: (_) => _set(true),
        onPointerUp: (_) => _set(false),
        onPointerCancel: (_) => _set(false),
        child: AnimatedScale(
            scale: down ? widget.scale : 1,
            duration: const Duration(milliseconds: 130),
            curve: Curves.easeOut,
            child: widget.child),
      );
}

/// One page of a tab view that stays mounted: it fades and rises a little when its tab becomes active.
class TabPage extends StatelessWidget {
  const TabPage({super.key, required this.active, required this.child});
  final bool active;
  final Widget child;
  @override
  Widget build(BuildContext context) => AnimatedOpacity(
        opacity: active ? 1 : 0,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
        child: AnimatedSlide(
            offset: active ? Offset.zero : const Offset(0, 0.025),
            duration: const Duration(milliseconds: 320),
            curve: Curves.easeOutCubic,
            child: child),
      );
}

/// Pops in with a springy scale (badges, success ticks).
class PopIn extends StatelessWidget {
  const PopIn({super.key, required this.child, this.delay = Duration.zero, this.alignment = Alignment.center});
  final Widget child;
  final Duration delay;
  final Alignment alignment;
  @override
  Widget build(BuildContext context) => _Delayed(
        delay: delay,
        builder: () => TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: const Duration(milliseconds: 750),
          curve: Curves.elasticOut,
          builder: (c, v, ch) => Transform.scale(scale: v.clamp(0.0, 1.4), alignment: alignment, child: ch),
          child: child,
        ),
      );
}

/// Shows [builder] only after [delay] (used to stagger PopIn).
class _Delayed extends StatefulWidget {
  const _Delayed({required this.delay, required this.builder});
  final Duration delay;
  final Widget Function() builder;
  @override
  State<_Delayed> createState() => _DelayedState();
}

class _DelayedState extends State<_Delayed> {
  late bool ready = widget.delay == Duration.zero;
  @override
  void initState() {
    super.initState();
    if (!ready) {
      Future.delayed(widget.delay, () {
        if (mounted) setState(() => ready = true);
      });
    }
  }

  @override
  Widget build(BuildContext context) => ready ? widget.builder() : const Opacity(opacity: 0, child: SizedBox(width: 1, height: 1));
}

/// Gently floats up and down forever (logos, icons).
class FloatY extends StatefulWidget {
  const FloatY({super.key, required this.child, this.distance = 5});
  final Widget child;
  final double distance;
  @override
  State<FloatY> createState() => _FloatYState();
}

class _FloatYState extends State<FloatY> with SingleTickerProviderStateMixin {
  late final AnimationController c = AnimationController(vsync: this, duration: const Duration(milliseconds: 2400))..repeat(reverse: true);
  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: c,
        builder: (_, ch) => Transform.translate(offset: Offset(0, (Curves.easeInOut.transform(c.value) - 0.5) * 2 * widget.distance), child: ch),
        child: widget.child,
      );
}

/// A soft gold ring that keeps pulsing out of the child (calls to action).
class PulseGlow extends StatefulWidget {
  const PulseGlow({super.key, required this.child, this.active = true, this.radius = 10});
  final Widget child;
  final bool active;
  final double radius;
  @override
  State<PulseGlow> createState() => _PulseGlowState();
}

class _PulseGlowState extends State<PulseGlow> with SingleTickerProviderStateMixin {
  late final AnimationController c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1700))..repeat();
  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: c,
        builder: (_, ch) => DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(widget.radius),
            boxShadow: widget.active ? [BoxShadow(color: C.gold.withValues(alpha: 0.55 * (1 - c.value)), spreadRadius: 12 * c.value, blurRadius: 4)] : null,
          ),
          child: ch,
        ),
        child: widget.child,
      );
}

/// Counts up from zero to [value] (prices, numbers).
class CountUp extends StatelessWidget {
  const CountUp({super.key, required this.value, required this.builder});
  final int value;
  final Widget Function(int v) builder;
  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: value.toDouble()),
        duration: const Duration(milliseconds: 1100),
        curve: Curves.easeOutCubic,
        builder: (c, v, _) => builder(v.round()),
      );
}

/// A pulsing grey block shown while content loads.
class Skeleton extends StatefulWidget {
  const Skeleton({super.key, this.width, this.height = 14, this.radius = 8});
  final double? width;
  final double height, radius;
  @override
  State<Skeleton> createState() => _SkeletonState();
}

class _SkeletonState extends State<Skeleton> with SingleTickerProviderStateMixin {
  late final AnimationController c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1100))..repeat(reverse: true);
  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: c,
        builder: (_, __) => Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(color: Color.lerp(const Color(0xFFECE9DF), const Color(0xFFF7F5EE), c.value), borderRadius: BorderRadius.circular(widget.radius)),
        ),
      );
}

/// Placeholder shaped like a course card.
class SkeletonCard extends StatelessWidget {
  const SkeletonCard({super.key, this.width = 262, this.height = 288});
  final double width, height;
  @override
  Widget build(BuildContext context) => Container(
        width: width,
        height: height,
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(R.card), border: Border.all(color: C.line)),
        child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Skeleton(height: 112, radius: 0),
          Padding(
            padding: EdgeInsets.all(14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Skeleton(width: 170, height: 16),
              SizedBox(height: 10),
              Skeleton(height: 11),
              SizedBox(height: 6),
              Skeleton(width: 140, height: 11),
              SizedBox(height: 14),
              Skeleton(width: 90, height: 24, radius: 6),
            ]),
          ),
        ]),
      );
}

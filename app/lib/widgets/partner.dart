import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/api.dart';
import '../core/store.dart';
import '../core/theme.dart';
import 'common.dart';

/// A partner's logo: an uploaded image (data URL), a file on the portal, or the monogram letters.
class PartnerLogo extends StatelessWidget {
  const PartnerLogo(this.p, {super.key, this.size = 56});
  final J p;
  final double size;
  @override
  Widget build(BuildContext context) {
    final logo = s(p['logo']);
    final wide = p['wide'] == true;
    final base = hexColor(s(p['color']), C.goldDark);
    Widget inner;
    if (logo.startsWith('data:image')) {
      try {
        inner = Image.memory(base64Decode(logo.substring(logo.indexOf(',') + 1)), fit: BoxFit.contain);
      } catch (_) {
        inner = const SizedBox();
      }
    } else if (logo.isNotEmpty) {
      final url = logo.startsWith('http') ? logo : '${context.read<AppStore>().api.baseUrl}/$logo';
      inner = Image.network(url, fit: BoxFit.contain, errorBuilder: (_, __, ___) => _mono(base));
    } else {
      inner = _mono(base);
    }
    return Container(
      width: wide ? size * 1.7 : size,
      height: size,
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(size * 0.28), border: Border.all(color: C.line)),
      child: inner,
    );
  }

  Widget _mono(Color c) => Container(
        decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(size * 0.22)),
        alignment: Alignment.center,
        child: Text(s(p['mono']).isEmpty ? (s(p['short']).isEmpty ? s(p['name']) : s(p['short'])).characters.first.toUpperCase() : s(p['mono']), style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: size * 0.34)),
      );
}

/// The full partner card used on the Partners screen.
class PartnerCard extends StatelessWidget {
  const PartnerCard(this.p, {super.key, this.featured = false});
  final J p;
  final bool featured;
  @override
  Widget build(BuildContext context) {
    final color = hexColor(s(p['color']), C.goldDark);
    final contrib = (p['contrib'] as List? ?? const []).map(s).where((e) => e.isNotEmpty).toList();
    final web = s(p['web']);
    return FCard(
      accent: true,
      pad: 18,
      dark: featured,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          PartnerLogo(p, size: 62),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(s(p['role']).toUpperCase(), style: TextStyle(color: featured ? C.gold : color, fontWeight: FontWeight.w800, fontSize: 11, letterSpacing: 1.2)),
              const SizedBox(height: 3),
              Text(s(p['short']).isEmpty ? s(p['name']) : s(p['short']), style: Theme.of(context).textTheme.titleLarge?.copyWith(color: featured ? Colors.white : C.ink)),
              Text(s(p['name']), style: TextStyle(color: featured ? const Color(0xFFA9A79D) : C.muted, fontSize: 12.5)),
            ]),
          ),
        ]),
        const Gap(12),
        Text(s(p['desc']), style: TextStyle(color: featured ? const Color(0xFFD0CDC2) : const Color(0xFF2A2924), height: 1.55, fontSize: 14)),
        if (contrib.isNotEmpty) ...[
          const Gap(12),
          for (final c in contrib)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Icon(Icons.check_circle_rounded, size: 18, color: featured ? C.goldBright : C.green),
                const SizedBox(width: 9),
                Expanded(child: Text(c, style: TextStyle(color: featured ? Colors.white : C.ink, height: 1.4, fontSize: 13.5))),
              ]),
            ),
        ],
        if (web.isNotEmpty) ...[
          const Gap(12),
          InkWell(
            onTap: () => launchUrl(Uri.parse(web), mode: LaunchMode.externalApplication),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(Icons.language_rounded, size: 18, color: featured ? C.goldBright : C.goldDark),
              const SizedBox(width: 6),
              Text(web.replaceFirst(RegExp(r'^https?://'), ''), style: TextStyle(color: featured ? C.goldBright : C.goldDark, fontWeight: FontWeight.w700, decoration: TextDecoration.underline)),
              const SizedBox(width: 4),
              Icon(Icons.north_east_rounded, size: 14, color: featured ? C.goldBright : C.goldDark),
            ]),
          ),
        ],
      ]),
    );
  }
}

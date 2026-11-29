import 'package:flutter/material.dart';

import '../core/theme.dart';

class NavItem {
  const NavItem(this.icon, this.label, {this.badge = 0});
  final IconData icon;
  final String label;
  final int badge;
}

/// A floating, rounded bottom bar. The selected item opens into a gold pill with its label.
class FloatingNav extends StatelessWidget {
  const FloatingNav({super.key, required this.items, required this.index, required this.onTap});
  final List<NavItem> items;
  final int index;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) => SafeArea(
        top: false,
        child: Container(
          margin: const EdgeInsets.fromLTRB(14, 0, 14, 12),
          padding: const EdgeInsets.all(7),
          decoration: BoxDecoration(
            gradient: C.inkGrad,
            borderRadius: BorderRadius.circular(30),
            border: Border.all(color: const Color(0xFF3A3320)),
            boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.35), blurRadius: 24, offset: const Offset(0, 10))],
          ),
          child: Row(children: [
            for (var i = 0; i < items.length; i++)
              Expanded(
                flex: i == index ? 3 : 2,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => onTap(i),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 260),
                    curve: Curves.easeOutCubic,
                    height: 48,
                    decoration: BoxDecoration(gradient: i == index ? C.goldGrad : null, borderRadius: BorderRadius.circular(24)),
                    child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                      Badge(
                        isLabelVisible: items[i].badge > 0,
                        label: Text('${items[i].badge}'),
                        child: Icon(items[i].icon, size: 22, color: i == index ? C.ink : const Color(0xFFA9A79D)),
                      ),
                      if (i == index) ...[
                        const SizedBox(width: 6),
                        Flexible(child: Text(items[i].label, overflow: TextOverflow.clip, maxLines: 1, style: const TextStyle(color: C.ink, fontWeight: FontWeight.w800, fontSize: 13))),
                      ],
                    ]),
                  ),
                ),
              ),
          ]),
        ),
      );
}

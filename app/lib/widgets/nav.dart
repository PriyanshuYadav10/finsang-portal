import 'package:flutter/material.dart';

import '../core/theme.dart';

class NavItem {
  const NavItem(this.icon, this.label, {this.badge = 0});
  final IconData icon;
  final String label;
  final int badge;
}

/// A floating dark bar. The selected tab grows into a gold pill with its label; the others show just an icon.
class FloatingNav extends StatelessWidget {
  const FloatingNav({super.key, required this.items, required this.index, required this.onTap});
  final List<NavItem> items;
  final int index;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) => SafeArea(
        top: false,
        minimum: const EdgeInsets.only(bottom: 8),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 6, 14, 0),
          child: Container(
            height: 64,
            padding: const EdgeInsets.symmetric(horizontal: 6),
            decoration: BoxDecoration(
              gradient: C.inkGrad,
              borderRadius: BorderRadius.circular(32),
              border: Border.all(color: C.gold.withValues(alpha: 0.35)),
              boxShadow: const [BoxShadow(color: Color(0x40000000), blurRadius: 22, offset: Offset(0, 8))],
            ),
            child: Row(children: [
              for (var i = 0; i < items.length; i++)
                Expanded(
                  flex: i == index ? 5 : 3,
                  child: Semantics(
                    button: true,
                    selected: i == index,
                    label: items[i].label,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => onTap(i),
                      child: Center(
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 260),
                          curve: Curves.easeOutCubic,
                          height: 46,
                          padding: EdgeInsets.symmetric(horizontal: i == index ? 14 : 8),
                          decoration: BoxDecoration(gradient: i == index ? C.goldGrad : null, borderRadius: BorderRadius.circular(23)),
                          child: Row(mainAxisSize: MainAxisSize.min, children: [
                            Badge(
                              isLabelVisible: items[i].badge > 0,
                              label: Text('${items[i].badge}'),
                              child: Icon(items[i].icon, size: 24, color: i == index ? C.ink : const Color(0xFFB9B6A8)),
                            ),
                            if (i == index) ...[
                              const SizedBox(width: 6),
                              Flexible(child: Text(items[i].label, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: C.ink))),
                            ],
                          ]),
                        ),
                      ),
                    ),
                  ),
                ),
            ]),
          ),
        ),
      );
}

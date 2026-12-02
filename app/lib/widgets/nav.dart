import 'package:flutter/material.dart';

import '../core/theme.dart';

class NavItem {
  const NavItem(this.icon, this.label, {this.badge = 0});
  final IconData icon;
  final String label;
  final int badge;
}

/// A flat bottom bar with a label under every icon. The selected tab gets a soft gold block, like the Skill India app.
class FloatingNav extends StatelessWidget {
  const FloatingNav(
      {super.key,
      required this.items,
      required this.index,
      required this.onTap});
  final List<NavItem> items;
  final int index;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) => Container(
        decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(top: BorderSide(color: C.line)),
            boxShadow: [
              BoxShadow(
                  color: Color(0x14000000),
                  blurRadius: 12,
                  offset: Offset(0, -2))
            ]),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 62,
            child: Row(children: [
              for (var i = 0; i < items.length; i++)
                Expanded(
                  child: InkWell(
                    onTap: () => onTap(i),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 260),
                      curve: Curves.easeOut,
                      color: i == index
                          ? const Color(0xFFFBF1D9)
                          : Colors.transparent,
                      child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 260),
                              curve: Curves.easeOutBack,
                              height: 3,
                              width: i == index ? 26 : 0,
                              margin: const EdgeInsets.only(bottom: 4),
                              decoration: BoxDecoration(
                                  color: C.goldDark,
                                  borderRadius: BorderRadius.circular(3)),
                            ),
                            AnimatedScale(
                              scale: i == index ? 1.18 : 1,
                              duration: const Duration(milliseconds: 260),
                              curve: Curves.easeOutBack,
                              child: Badge(
                                isLabelVisible: items[i].badge > 0,
                                label: Text('${items[i].badge}'),
                                child: Icon(items[i].icon,
                                    size: 24,
                                    color: i == index
                                        ? C.goldDark
                                        : const Color(0xFF8C8A82)),
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(items[i].label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: i == index
                                        ? FontWeight.w800
                                        : FontWeight.w600,
                                    color: i == index
                                        ? C.goldDark
                                        : const Color(0xFF8C8A82))),
                          ]),
                    ),
                  ),
                ),
            ]),
          ),
        ),
      );
}

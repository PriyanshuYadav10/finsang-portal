import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:provider/provider.dart';

import '../core/api.dart';
import '../core/store.dart';
import '../core/theme.dart';
import 'common.dart';

/// Check in / check out. The phone sends its GPS position; the server measures the distance to the
/// centre and accepts the check-in only inside the allowed radius (100 m by default).
class CheckinCard extends StatefulWidget {
  const CheckinCard({super.key});
  @override
  State<CheckinCard> createState() => _CheckinCardState();
}

class _CheckinCardState extends State<CheckinCard> {
  bool busy = false;
  String msg = '';
  bool bad = false;

  Future<Position> _position() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw ApiException('Location is switched off. Turn on GPS and try again.');
    }
    var perm = await Geolocator.checkPermission();
    if (perm == LocationPermission.denied) perm = await Geolocator.requestPermission();
    if (perm == LocationPermission.denied || perm == LocationPermission.deniedForever) {
      throw ApiException('Location permission is blocked. Allow location for this app in your phone settings.');
    }
    return Geolocator.getCurrentPosition(locationSettings: const LocationSettings(accuracy: LocationAccuracy.best, timeLimit: Duration(seconds: 25)));
  }

  Future<void> _go(AppStore st, String action) async {
    setState(() {
      busy = true;
      msg = 'Finding your location…';
      bad = false;
    });
    try {
      final p = await _position();
      final r = await st.checkin(action, p.latitude, p.longitude, p.accuracy);
      if (!mounted) return;
      setState(() => msg = '');
      toast(context, '${action == 'in' ? 'Checked in' : 'Checked out'} · ${r['dist']} m from the centre');
    } on ApiException catch (e) {
      if (mounted) setState(() {
        msg = e.message;
        bad = true;
      });
    } catch (_) {
      if (mounted) setState(() {
        msg = 'Could not get your location. Move to an open area and try again.';
        bad = true;
      });
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final st = context.watch<AppStore>();
    final site = st.site;
    final set = site['attLat'] is num && site['attLng'] is num;
    final rad = n(site['attRadius'], 100);
    final name = s(site['attName']).isEmpty ? 'the centre' : s(site['attName']);
    final today = st.todayCheckin();
    final out = today != null && s(today['outAt']).isNotEmpty;

    final (label, kind) = !set
        ? ('Not set up', 'm')
        : today == null
            ? ('Not checked in', 'm')
            : out
                ? ('Day complete', 'g')
                : ('Checked in', 'a');
    final line = !set
        ? 'The attendance location has not been set yet. An admin can set it in Settings.'
        : today == null
            ? 'Be within $rad m of $name, then tap Check in.'
            : out
                ? 'In ${istTime(s(today['inAt']))} · Out ${istTime(s(today['outAt']))} · ${hoursText(s(today['inAt']), s(today['outAt']))}'
                : 'Checked in at ${istTime(s(today['inAt']))}. Tap Check out when you leave.';

    return FCard(
      accent: true,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Icon(Icons.place_outlined, color: C.goldDark),
          const SizedBox(width: 8),
          const Text('Attendance', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
          const SizedBox(width: 10),
          TagChip(label, kind: kind),
        ]),
        const Gap(8),
        Text(line, style: const TextStyle(color: C.muted, fontSize: 13.5, height: 1.4)),
        if (msg.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 8), child: Text(msg, style: TextStyle(color: bad ? C.red : C.ink, fontWeight: FontWeight.w600, fontSize: 13))),
        if (set && !out) ...[
          const Gap(12),
          SizedBox(
            width: double.infinity,
            child: PulseGlow(active: !busy, child: FilledButton.icon(
              onPressed: busy ? null : () => _go(st, today == null ? 'in' : 'out'),
              icon: busy ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: C.ink)) : Icon(today == null ? Icons.login : Icons.logout),
              label: Text(today == null ? 'CHECK IN' : 'CHECK OUT'),
            )),
          ),
        ],
      ]),
    );
  }
}

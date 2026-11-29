import 'package:chewie/chewie.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:video_player/video_player.dart';

import '../../core/api.dart';
import '../../core/files.dart';
import '../../core/store.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';

class LessonScreen extends StatefulWidget {
  const LessonScreen({super.key, required this.pid, required this.lessonId});
  final String pid, lessonId;
  @override
  State<LessonScreen> createState() => _LessonScreenState();
}

class _LessonScreenState extends State<LessonScreen> {
  late String id = widget.lessonId;
  VideoPlayerController? vc;
  ChewieController? cc;
  String? videoError;

  J? lesson(AppStore st) {
    for (final v in st.videosOf(widget.pid)) {
      if (v['id'] == id) return v;
    }
    return null;
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    _dispose();
    final st = context.read<AppStore>();
    final v = lesson(st);
    if (v == null || s(v['fileId']).isEmpty) {
      if (mounted) setState(() {});
      return;
    }
    try {
      final c = VideoPlayerController.networkUrl(Uri.parse(st.api.fileUrl(s(v['fileId']))), httpHeaders: st.api.authHeaders);
      await c.initialize();
      vc = c;
      cc = ChewieController(
        videoPlayerController: c,
        aspectRatio: c.value.aspectRatio == 0 ? 16 / 9 : c.value.aspectRatio,
        allowFullScreen: true,
        materialProgressColors: ChewieProgressColors(playedColor: C.gold, handleColor: C.goldBright, backgroundColor: Colors.white24, bufferedColor: Colors.white38),
      );
      videoError = null;
    } catch (_) {
      videoError = 'This video could not be played on this device.';
    }
    if (mounted) setState(() {});
  }

  void _dispose() {
    cc?.dispose();
    vc?.dispose();
    cc = null;
    vc = null;
  }

  @override
  void dispose() {
    _dispose();
    super.dispose();
  }

  Future<void> _toggle(AppStore st, bool done) async {
    try {
      await st.setLesson(id, done);
      if (mounted) toast(context, done ? 'Lesson marked complete ✓' : 'Marked incomplete');
    } on ApiException catch (e) {
      if (mounted) toast(context, e.message, error: true);
    }
  }

  void _go(AppStore st, int delta) {
    final vids = st.videosOf(widget.pid);
    final i = vids.indexWhere((v) => v['id'] == id) + delta;
    if (i < 0 || i >= vids.length) return;
    if (st.lessonLocked(widget.pid, s(vids[i]['id']))) {
      toast(context, 'Complete this module first to unlock the next one.');
      return;
    }
    setState(() => id = s(vids[i]['id']));
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final st = context.watch<AppStore>();
    final v = lesson(st);
    if (v == null) return Scaffold(appBar: AppBar(), body: const Empty('Lesson not found.'));
    final done = st.lessonDone(id);
    final vids = st.videosOf(widget.pid);
    final idx = vids.indexWhere((x) => x['id'] == id);
    final hasFile = s(v['fileId']).isNotEmpty;
    final url = s(v['url']);
    final desc = s(v['desc']).isEmpty ? 'In this lesson you will cover "${s(v['title'])}": key concepts, a guided walkthrough and a short practice task.' : s(v['desc']);
    return Scaffold(
      appBar: AppBar(title: Text('Lesson ${idx + 1} of ${vids.length}')),
      body: Body(children: [
        if (hasFile)
          AspectRatio(
            aspectRatio: 16 / 9,
            child: Container(
              color: Colors.black,
              child: cc != null ? Chewie(controller: cc!) : Center(child: videoError != null ? Text(videoError!, style: const TextStyle(color: Colors.white70), textAlign: TextAlign.center) : const CircularProgressIndicator(color: C.gold)),
            ),
          )
        else if (url.isNotEmpty)
          FCard(
            dark: true,
            child: Column(children: [
              const Icon(Icons.play_circle_fill, size: 56, color: C.gold),
              const Gap(8),
              const Text('This lesson is a video link', style: TextStyle(color: Colors.white70)),
              const Gap(10),
              FilledButton.icon(onPressed: () => openLink(context, url), icon: const Icon(Icons.open_in_new), label: const Text('WATCH VIDEO')),
            ]),
          )
        else
          const FCard(child: Padding(padding: EdgeInsets.all(14), child: Center(child: Text('The video for this lesson will be available soon.', style: TextStyle(color: C.muted))))),
        const Gap(14),
        Text(s(v['moduleTitle']).toUpperCase(), style: const TextStyle(color: C.goldDark, fontWeight: FontWeight.w800, fontSize: 11.5, letterSpacing: 1.2)),
        const Gap(4),
        Text(s(v['title']), style: Theme.of(context).textTheme.headlineSmall),
        const Gap(4),
        Text('${v['dur'] ?? 10} minutes', style: const TextStyle(color: C.muted)),
        const Gap(12),
        Text(desc, style: const TextStyle(height: 1.6, color: Color(0xFF2A2924))),
        const Gap(18),
        SizedBox(
          width: double.infinity,
          child: done
              ? OutlinedButton.icon(onPressed: () => _toggle(st, false), icon: const Icon(Icons.check_circle, color: C.green), label: const Text('COMPLETED · TAP TO UNDO'))
              : FilledButton.icon(onPressed: () => _toggle(st, true), icon: const Icon(Icons.check), label: const Text('MARK AS COMPLETE')),
        ),
        const Gap(10),
        Row(children: [
          Expanded(child: OutlinedButton(onPressed: idx > 0 ? () => _go(st, -1) : null, child: const Text('← PREVIOUS'))),
          const SizedBox(width: 10),
          Expanded(child: OutlinedButton(onPressed: idx < vids.length - 1 ? () => _go(st, 1) : null, child: const Text('NEXT →'))),
        ]),
      ]),
    );
  }
}

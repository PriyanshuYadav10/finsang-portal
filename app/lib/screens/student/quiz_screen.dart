import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api.dart';
import '../../core/store.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';

/// One question at a time. The score is saved to the student's results.
class QuizScreen extends StatefulWidget {
  const QuizScreen({super.key, required this.title, required this.mode, required this.questions, this.minutes});
  final String title, mode;
  final List<J> questions;
  final int? minutes;
  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> {
  int i = 0;
  late final List<int?> answers = List.filled(widget.questions.length, null);
  bool done = false, saving = false;
  int secs = 0;
  Timer? timer;

  @override
  void initState() {
    super.initState();
    if (widget.minutes != null) {
      secs = widget.minutes! * 60;
      timer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted || done) return;
        setState(() => secs--);
        if (secs <= 0) _finish(force: true);
      });
    }
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  int get score {
    var c = 0;
    for (var k = 0; k < widget.questions.length; k++) {
      if (answers[k] == n(widget.questions[k]['a'])) c++;
    }
    return c;
  }

  Future<void> _finish({bool force = false}) async {
    if (done || saving) return;
    final unanswered = answers.where((a) => a == null).length;
    if (!force && unanswered > 0) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: const Text('Submit now?'),
          content: Text('$unanswered question${unanswered == 1 ? '' : 's'} unanswered.'),
          actions: [TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Keep going')), TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('Submit'))],
        ),
      );
      if (ok != true) return;
    }
    setState(() {
      done = true;
      saving = true;
    });
    timer?.cancel();
    try {
      await context.read<AppStore>().saveResult(widget.title, score, widget.questions.length, widget.mode);
    } on ApiException catch (e) {
      if (mounted) toast(context, 'Score could not be saved: ${e.message}', error: true);
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final qs = widget.questions;
    if (qs.isEmpty) return Scaffold(appBar: AppBar(title: Text(widget.title)), body: const Empty('There are no questions here yet.'));
    if (done) return _result();
    final q = qs[i];
    final opts = (q['opts'] as List? ?? const []).map(s).toList();
    return Scaffold(
      appBar: AppBar(title: Text(widget.title, overflow: TextOverflow.ellipsis), actions: [
        if (widget.minutes != null) Padding(padding: const EdgeInsets.only(right: 14), child: Center(child: Text('⏱ ${secs ~/ 60}:${(secs % 60).toString().padLeft(2, '0')}', style: const TextStyle(color: C.goldBright, fontWeight: FontWeight.w800)))),
      ]),
      body: Body(children: [
        Text('QUESTION ${i + 1} OF ${qs.length}', style: const TextStyle(color: C.muted, fontWeight: FontWeight.w800, fontSize: 12, letterSpacing: 1)),
        const Gap(8),
        ProgressBar((i + 1) / qs.length),
        const Gap(16),
        Text(s(q['q']), style: Theme.of(context).textTheme.titleLarge?.copyWith(height: 1.35)),
        const Gap(14),
        for (var k = 0; k < opts.length; k++)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: InkWell(
              onTap: () => setState(() => answers[i] = k),
              child: Container(
                padding: const EdgeInsets.all(15),
                decoration: BoxDecoration(color: answers[i] == k ? C.cream : Colors.white, border: Border.all(color: answers[i] == k ? C.gold : C.line, width: answers[i] == k ? 2 : 1)),
                child: Row(children: [
                  Icon(answers[i] == k ? Icons.radio_button_checked : Icons.radio_button_off, color: answers[i] == k ? C.goldDark : C.muted, size: 20),
                  const SizedBox(width: 12),
                  Expanded(child: Text(opts[k], style: const TextStyle(fontWeight: FontWeight.w600))),
                ]),
              ),
            ),
          ),
        const Gap(8),
        Row(children: [
          Expanded(child: OutlinedButton(onPressed: i > 0 ? () => setState(() => i--) : null, child: const Text('← BACK'))),
          const SizedBox(width: 10),
          Expanded(
            child: i < qs.length - 1
                ? FilledButton(onPressed: () => setState(() => i++), child: const Text('NEXT →'))
                : FilledButton(onPressed: _finish, child: const Text('SUBMIT')),
          ),
        ]),
      ]),
    );
  }

  Widget _result() {
    final qs = widget.questions, sc = score, pct = (sc / qs.length * 100).round();
    return Scaffold(
      appBar: AppBar(title: const Text('Result')),
      body: Body(children: [
        FCard(
          dark: true,
          child: Column(children: [
            Text(pct >= 80 ? '🏆' : pct >= 60 ? '🎉' : '💪', style: const TextStyle(fontSize: 40)),
            const Gap(8),
            ProgressRing(value: pct / 100, size: 130, stroke: 11, label: '$sc/${qs.length}', sub: '$pct%'),
            const Gap(10),
            Text(pct >= 80 ? 'Outstanding!' : pct >= 60 ? 'Well done!' : 'Keep practising', style: Theme.of(context).textTheme.titleLarge?.copyWith(color: Colors.white)),
            if (saving) const Padding(padding: EdgeInsets.only(top: 8), child: Text('Saving…', style: TextStyle(color: Colors.white54))),
          ]),
        ),
        const Heading('Review'),
        for (var k = 0; k < qs.length; k++) _review(k),
        const Gap(8),
        FilledButton(onPressed: () => Navigator.pop(context), child: const Text('DONE')),
      ]),
    );
  }

  Widget _review(int k) {
    final q = widget.questions[k], opts = (q['opts'] as List? ?? const []).map(s).toList();
    final a = answers[k], right = n(q['a']);
    final ok = a == right;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: FCard(
        pad: 14,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [Icon(ok ? Icons.check_circle : Icons.cancel, color: ok ? C.green : C.red, size: 18), const SizedBox(width: 8), Expanded(child: Text(s(q['q']), style: const TextStyle(fontWeight: FontWeight.w700)))]),
          const Gap(6),
          Text('Your answer: ${a == null ? 'not answered' : opts[a]}', style: TextStyle(color: ok ? C.green : C.red, fontSize: 13)),
          if (!ok && right >= 0 && right < opts.length) Text('Correct: ${opts[right]}', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
        ]),
      ),
    );
  }
}

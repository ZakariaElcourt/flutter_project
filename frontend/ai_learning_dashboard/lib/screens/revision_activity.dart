import 'dart:async';

import '../services/focus_service.dart';

import 'package:flutter/material.dart';

import '../l10n/l10n.dart';

import '../core/network/api_client.dart';

String isoDay(DateTime time) => time.toIso8601String().split('T').first;
Future<void> recordFocus(
  ApiClient client,
  int module,
  DateTime end, {
  int minutes = 25,
}) async {
  await client.post(
    '/revision/focus',
    body: {
      'module_id': module,
      'minutes': minutes,
      'day': isoDay(end),
      'end_ms': end.millisecondsSinceEpoch,
    },
  );
}

String _clock(int seconds) =>
    '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, "0")}';

class FocusSession extends StatefulWidget {
  const FocusSession({
    super.key,
    required this.moduleId,
    required this.name,
    this.owner,
    this.saved,
    this.minutes = 25,
    this.pauseMinutes = 5,
  });
  final String? owner;
  final int minutes, pauseMinutes;
  final Map<String, dynamic>? saved;
  final int moduleId;
  final String name;
  @override
  State<FocusSession> createState() => _FocusSessionState();
}

class _FocusSessionState extends State<FocusSession> {
  int get duration => widget.minutes * 60;
  int get pauseDuration => widget.pauseMinutes * 60;
  late final Timer ticker;
  late DateTime end;
  late int left;
  bool rest = false,
      saving = false,
      running = true,
      native = false,
      started = false;
  int count = 0;
  String? error;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (started) return;
    started = true;
    final saved = widget.saved;
    rest = saved?['rest'] == true;
    left = rest ? pauseDuration : duration;
    end = saved == null
        ? DateTime.now().add(Duration(seconds: duration))
        : DateTime.fromMillisecondsSinceEpoch(saved['end']);
    native = saved != null;
    if (saved == null) startService();
    ticker = Timer.periodic(const Duration(milliseconds: 500), (_) => tick());
  }

  Future<void> startService() async {
    if (widget.owner == null) return;
    final active = await FocusService.start(
      module: widget.moduleId,
      owner: widget.owner!,
      end: end,
      rest: rest,
      minutes: widget.minutes,
      pauseMinutes: widget.pauseMinutes,
      label: rest
          ? context.l10n.revisionBreak(widget.pauseMinutes)
          : context.l10n.revisionFocus(widget.minutes),
      done: rest
          ? context.l10n.revisionBreakEnd
          : context.l10n.revisionFocusEnd,
    );
    if (mounted) setState(() => native = active);
  }

  void tick() {
    if (!running || saving) return;
    final next = ((end.difference(DateTime.now()).inMilliseconds + 999) ~/ 1000)
        .clamp(0, rest ? pauseDuration : duration);
    if (next == left) return;
    setState(() => left = next);
    if (left == 0) {
      running = false;
      if (!rest) {
        save();
      } else {
        FocusService.stop();
      }
    }
  }

  void toggle() {
    setState(() => running = !running);
    if (running) {
      end = DateTime.now().add(Duration(seconds: left));
      startService();
    } else {
      FocusService.stop();
    }
  }

  void begin(bool pause) {
    setState(() {
      rest = pause;
      left = pause ? pauseDuration : duration;
      running = true;
      end = DateTime.now().add(Duration(seconds: left));
    });
    startService();
  }

  Future<void> save() async {
    if (saving) return;
    setState(() {
      saving = true;
      error = null;
    });
    try {
      await recordFocus(
        sharedApiClient,
        widget.moduleId,
        end,
        minutes: widget.minutes,
      );
      await FocusService.stop();
      if (!mounted) return;
      count++;
      if (WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed) {
        begin(true);
      } else {
        rest = true;
        left = 0;
      }
    } catch (e) {
      if (mounted) {
        error = context.localizedError(
          e.toString(),
          fallback: context.l10n.revisionFailure,
        );
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  void dispose() {
    ticker.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !saving,
    child: Scaffold(
      appBar: AppBar(title: Text(widget.name)),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                Text(
                  rest
                      ? context.l10n.revisionBreak(widget.pauseMinutes)
                      : context.l10n.revisionFocus(widget.minutes),
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 32),
                SizedBox.square(
                  dimension: 210,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Positioned.fill(
                        child: CircularProgressIndicator(
                          value: left / (rest ? pauseDuration : duration),
                          strokeWidth: 10,
                          backgroundColor: Theme.of(context)
                              .colorScheme
                              .surfaceContainerHighest,
                        ),
                      ),
                      Semantics(
                        label: context.l10n.timerRemaining,
                        value: _clock(left),
                        excludeSemantics: true,
                        child: FittedBox(
                          child: Text(
                            _clock(left),
                            textDirection: TextDirection.ltr,
                            style: Theme.of(context).textTheme.displayMedium,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 32),
                Text('$count ${context.l10n.revisionRecorded}'),
                if (left > 0)
                  FilledButton.icon(
                    onPressed: toggle,
                    icon: Icon(running ? Icons.pause : Icons.play_arrow),
                    label: Text(
                      running
                          ? context.l10n.revisionPause
                          : context.l10n.revisionResume,
                    ),
                  ),
                if (rest)
                  OutlinedButton(
                    onPressed: () => begin(false),
                    child: Text(context.l10n.revisionNew),
                  ),
                if (saving) const LinearProgressIndicator(),
                if (error != null) ...[
                  Text(error!),
                  TextButton(
                    onPressed: save,
                    child: Text(context.l10n.revisionRetrySave),
                  ),
                ],
                const SizedBox(height: 18),
                if (left > 0)
                  TextButton(
                    onPressed: () async {
                      await FocusService.stop();
                      if (context.mounted) Navigator.pop(context);
                    },
                    child: Text(context.l10n.revisionStop),
                  ),
                Text(
                  native && running
                      ? context.l10n.revisionNative
                      : context.l10n.revisionOpen,
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class PracticeSession extends StatefulWidget {
  const PracticeSession({
    super.key,
    required this.deckId,
    this.client,
    required this.mode,
    required this.cards,
  });
  final int deckId;
  final ApiClient? client;
  final String mode;
  final List<Map<String, dynamic>> cards;
  @override
  State<PracticeSession> createState() => _PracticeSessionState();
}

class _PracticeSessionState extends State<PracticeSession> {
  int index = 0;
  bool reveal = false, sending = false;
  late final answers = List.filled(widget.cards.length, '');
  int? score;
  String? error;
  Timer? timer;
  int seconds = 0;
  bool get exam => widget.mode == 'exam';
  Future<void> rate(bool remembered) async {
    if (sending) return;
    setState(() => sending = true);
    try {
      await (widget.client ?? sharedApiClient).post(
        '/revision/decks/${widget.deckId}/review',
        body: {
          'index': widget.cards[index]['originalIndex'] ?? index,
          'day': isoDay(DateTime.now()),
          'remembered': remembered,
        },
      );
      if (!mounted) return;
      if (index + 1 == widget.cards.length) {
        Navigator.pop(context);
      } else {
        setState(() {
          index++;
          reveal = false;
        });
      }
    } on ApiException {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(context.l10n.revisionFailure)));
      }
    } finally {
      if (mounted) setState(() => sending = false);
    }
  }

  bool get flash => widget.mode == 'cards';
  @override
  void initState() {
    super.initState();
    if (exam) {
      seconds = widget.cards.length * 60;
      final watch = Stopwatch()..start();
      timer = Timer.periodic(const Duration(seconds: 1), (t) {
        setState(
          () => seconds = (answers.length * 60 - watch.elapsed.inSeconds).clamp(
            0,
            answers.length * 60,
          ),
        );
        if (seconds == 0) finish();
      });
    }
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  Future<void> finish() async {
    if (sending || score != null) return;
    timer?.cancel();
    setState(() {
      sending = true;
      error = null;
    });
    try {
      final result = await (widget.client ?? sharedApiClient).post(
        '/revision/decks/${widget.deckId}/attempts',
        body: {
          'day': isoDay(DateTime.now()),
          'answers': answers,
          'mode': widget.mode,
        },
      ) as Map;
      score = result['correct'];
    } catch (e) {
      if (mounted) {
        error = context.localizedError(
          e.toString(),
          fallback: context.l10n.revisionFailure,
        );
      }
    } finally {
      if (mounted) setState(() => sending = false);
    }
  }

  String support(Map<String, dynamic> card) => card['quote'] == null
      ? ''
      : '\n${card["explanation"]}\n« ${card["quote"]} »';

  Widget review() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          '$score / ${answers.length}',
          style: Theme.of(context).textTheme.displaySmall,
        ),
        Text(context.l10n.revisionSaved),
        for (final (i, card) in widget.cards.indexed)
          Card(
            child: ListTile(
              leading: Icon(
                answers[i] == card['answer']
                    ? Icons.check_circle_outline
                    : Icons.cancel_outlined,
              ),
              title: Text(card['prompt']),
              subtitle: Text(
                '${context.l10n.revisionYour} : ${answers[i].isEmpty ? "—" : answers[i]}\n${context.l10n.revisionSolution} : ${card["answer"]} · ${context.l10n.revisionPage} ${card["page"]}${support(card)}',
              ),
            ),
          ),
        FilledButton(
          onPressed: () => Navigator.pop(context),
          child: Text(context.l10n.revisionFinish),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final card = widget.cards[index];
    final last = index == answers.length - 1;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          flash
              ? context.l10n.revisionFlash
              : exam
              ? context.l10n.revisionMock
              : context.l10n.revisionQuiz,
        ),
        actions: [
          if (exam && score == null)
            Padding(
              padding: const EdgeInsets.all(14),
              child: Text(_clock(seconds)),
            ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                if (score != null)
                  review()
                else if (sending)
                  const LinearProgressIndicator()
                else if (error != null) ...[
                  Text(error!),
                  FilledButton(
                    onPressed: finish,
                    child: Text(context.l10n.revisionRetry),
                  ),
                ] else ...[
                  LinearProgressIndicator(value: (index + 1) / answers.length),
                  const SizedBox(height: 20),
                  Text(
                    '${index + 1} / ${answers.length} · ${context.l10n.revisionPage} ${card["page"]}',
                  ),
                  if (exam) Text(context.l10n.revisionTime),
                  const SizedBox(height: 16),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(22),
                      child: Text(
                        card['prompt'],
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  if (flash) ...[
                    if (reveal)
                      Center(
                        child: Text(
                          card['answer'] + support(card),
                          style: Theme.of(context).textTheme.headlineSmall,
                        ),
                      )
                    else
                      OutlinedButton(
                        onPressed: () => setState(() => reveal = true),
                        child: Text(context.l10n.revisionFlip),
                      ),
                  ] else ...[
                    for (final option in card['choices'] as List)
                      OutlinedButton.icon(
                        onPressed: !exam && answers[index].isNotEmpty
                            ? null
                            : () => setState(() => answers[index] = option),
                        icon: Icon(
                          answers[index] == option
                              ? Icons.radio_button_checked
                              : Icons.radio_button_off,
                        ),
                        label: Text(option),
                      ),
                    if (!exam && answers[index].isNotEmpty)
                      Text(
                        answers[index] == card['answer']
                            ? context.l10n.revisionCorrect
                            : '${context.l10n.revisionExpected} : ${card["answer"]}',
                      ),
                  ],
                  const SizedBox(height: 24),
                  if (index > 0 && exam)
                    TextButton(
                      onPressed: () => setState(() {
                        index--;
                        reveal = false;
                      }),
                      child: Text(context.l10n.revisionPrevious),
                    ),
                  if (flash && reveal) ...[
                    OutlinedButton(
                      onPressed: () => rate(false),
                      child: Text(context.l10n.reviewAgain),
                    ),
                    FilledButton(
                      onPressed: () => rate(true),
                      child: Text(context.l10n.reviewKnown),
                    ),
                  ],
                  if (!flash)
                    FilledButton(
                      onPressed: answers[index].isEmpty
                          ? null
                          : () {
                              if (last) {
                                finish();
                              } else {
                                setState(() {
                                  index++;
                                  reveal = false;
                                });
                              }
                            },
                      child: Text(
                        last
                            ? context.l10n.revisionFinish
                            : context.l10n.revisionNext,
                      ),
                    ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

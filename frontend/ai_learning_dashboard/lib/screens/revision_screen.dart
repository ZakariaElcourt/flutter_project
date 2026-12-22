import 'dart:typed_data';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../services/focus_service.dart';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../l10n/l10n.dart';

import '../core/network/api_client.dart';
import 'revision_activity.dart';

typedef RowData = Map<String, dynamic>;

class RevisionEntry extends StatelessWidget {
  const RevisionEntry({super.key, required this.onRefresh});
  final Future<void> Function() onRefresh;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 14),
    child: Material(
      color: Theme.of(context).colorScheme.secondaryContainer,
      borderRadius: BorderRadius.circular(18),
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        leading: const Icon(Icons.auto_stories_outlined),
        title: Text(context.l10n.revisionTitle),
        subtitle: Text(context.l10n.revisionDesc),
        trailing: const Icon(Icons.chevron_right),
        onTap: () async {
          await Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const RevisionScreen()),
          );
          if (context.mounted) await onRefresh();
        },
      ),
    ),
  );
}

class RevisionScreen extends StatefulWidget {
  const RevisionScreen({super.key, this.client});
  final ApiClient? client;
  @override
  State<RevisionScreen> createState() => _RevisionScreenState();
}

class _RevisionScreenState extends State<RevisionScreen> {
  late final api = widget.client ?? sharedApiClient;
  RowData? data;
  String? failure, advice;
  bool busy = false;
  int blocks = 2;
  int minutes = 25, pauseMinutes = 5;
  static const storage = FlutterSecureStorage();
  static const workOptions = [10, 15, 20, 25, 30, 40, 45, 50, 60];
  static const breakOptions = [5, 10, 15, 20];

  Future<void> changeDuration(bool work, int value) async {
    setState(() {
      if (work) {
        minutes = value;
      } else {
        pauseMinutes = value;
      }
    });
    try {
      await storage.write(key: 'timer:$owner', value: '$minutes,$pauseMinutes');
    } catch (_) {
      // The session remains usable without persistent preferences.
    }
    if (mounted && work) await load();
  }

  Widget lengthPicker(bool work) => DropdownButtonFormField<int>(
    initialValue: work ? minutes : pauseMinutes,
    decoration: InputDecoration(
      labelText: work ? context.l10n.workLength : context.l10n.breakLength,
    ),
    isExpanded: true,
    items: [
      for (final value in work ? workOptions : breakOptions)
        DropdownMenuItem(
          value: value,
          child: Text('$value ${context.l10n.revisionMinutes}'),
        ),
    ],
    onChanged: busy ? null : (value) => changeDuration(work, value!),
  );
  int? selected;
  RowData? active;
  String get language => Localizations.localeOf(context).languageCode;
  String get owner => data!['owner'].toString();
  List<RowData> rows(String key) => (data![key] as List).cast<RowData>();
  String module(dynamic id) =>
      rows('modules').firstWhere((m) => m['id'] == id)['name'];
  Map<String, Object?> get params => {
    'today': isoDay(DateTime.now()),
    'blocks': blocks,
    'minutes': minutes,
  };
  String short(String day) =>
      MaterialLocalizations.of(context).formatMediumDate(DateTime.parse(day));
  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load([Future<void> Function()? action]) async {
    if (busy) return;
    setState(() {
      busy = true;
      failure = null;
    });
    try {
      if (action != null) await action();
      if (!mounted) return;
      var result =
          await api.get('/revision', queryParameters: params) as RowData;
      if (!mounted) return;
      if (data == null && result['owner'] != null) {
        String? savedDurations;
        try {
          savedDurations = await storage.read(key: 'timer:${result["owner"]}');
        } catch (_) {
          // Use defaults on devices without secure storage.
        }
        if (!mounted) return;
        final values = savedDurations?.split(',').map(int.tryParse).toList();
        if (values != null &&
            values.length == 2 &&
            workOptions.contains(values.first) &&
            breakOptions.contains(values.last)) {
          minutes = values.first!;
          pauseMinutes = values.last!;
          if (minutes != 25) {
            result =
                await api.get('/revision', queryParameters: params) as RowData;
          }
        }
      }
      final saved = result['owner'] == null
          ? null
          : await FocusService.state(result['owner'].toString());
      if (!mounted) return;
      data = result;
      active = saved;
      if (saved != null &&
          !rows('modules').any((m) => m['id'] == saved['module'])) {
        active = null;
        await FocusService.stop();
      }
      if (active != null &&
          active!['end'] <= DateTime.now().millisecondsSinceEpoch) {
        final session = active!;
        if (session['rest'] != true) {
          await recordFocus(
            api,
            session['module'],
            DateTime.fromMillisecondsSinceEpoch(session['end']),
            minutes: session['minutes'] ?? 25,
          );
        }
        await FocusService.stop();
        active = null;
        if (!mounted) return;
        data = await api.get('/revision', queryParameters: params) as RowData;
        if (!mounted) return;
      }
      advice = null;
      if (!rows('modules').any((m) => m['id'] == selected)) {
        selected = rows('modules').firstOrNull?['id'];
      }
    } catch (e) {
      if (mounted) {
        failure = context.localizedError(
          e.toString(),
          fallback: context.l10n.revisionFailure,
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          busy = false;
        });
      }
    }
  }

  Future<bool> confirm(String title, String detail, String label) async =>
      await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: Text(title),
          content: Text(detail),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: Text(context.l10n.revisionCancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(c, true),
              child: Text(label),
            ),
          ],
        ),
      ) ??
      false;

  Widget remove(String type, RowData row) => IconButton(
    tooltip: context.l10n.revisionDelete,
    icon: const Icon(Icons.delete_outline),
    onPressed: () async {
      if (await confirm(
            '${context.l10n.revisionDelete} « ${row["title"]} » ?',
            type == 'decks'
                ? context.l10n.revisionRelated
                : context.l10n.revisionFinal,
            context.l10n.revisionDelete,
          ) &&
          mounted) {
        await load(() async {
          await api.delete('/revision/$type/${row["id"]}');
        });
      }
    },
  );

  Future<void> create([RowData? term, RowData? existing]) async {
    final exam = term != null;
    String name = existing?['title'] ?? '';
    final first = exam ? DateTime.parse(term['start']) : DateTime(2000);
    final last = exam ? DateTime.parse(term['end']) : DateTime(2100);
    final now = DateUtils.dateOnly(DateTime.now());
    DateTime from = now.isBefore(first)
        ? first
        : now.isAfter(last)
        ? last
        : now;
    DateTime until = from.add(const Duration(days: 120));
    if (existing != null) {
      from = DateTime.parse(existing[exam ? 'day' : 'start']);
      if (!exam) until = DateTime.parse(existing['end']);
    }
    int? subject = existing?['module_id'] ?? selected;
    final result = await showDialog<RowData>(
      context: context,
      builder: (dialog) => StatefulBuilder(
        builder: (c, update) {
          Widget pick(bool end) => OutlinedButton.icon(
            icon: const Icon(Icons.event_outlined),
            label: Text(
              '${exam
                  ? context.l10n.revisionExam
                  : end
                  ? context.l10n.revisionEnd
                  : context.l10n.revisionStart} · ${short(isoDay(end ? until : from))}',
            ),
            onPressed: () async {
              final day = await showDatePicker(
                context: c,
                initialDate: end ? until : from,
                firstDate: end ? from : first,
                lastDate: last,
              );
              if (day != null && c.mounted) {
                update(() {
                  if (end) {
                    until = day;
                  } else {
                    from = day;
                    if (until.isBefore(from)) until = from;
                  }
                });
              }
            },
          );
          return AlertDialog(
            title: Text(
              existing != null
                  ? context.l10n.revisionEdit
                  : exam
                  ? context.l10n.revisionNewExam
                  : context.l10n.revisionNewTerm,
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextFormField(
                    initialValue: existing?['title'],
                    maxLength: 100,
                    decoration: InputDecoration(
                      labelText: exam
                          ? context.l10n.revisionExamTitle
                          : context.l10n.revisionTermName,
                    ),
                    onChanged: (s) => update(() => name = s.trim()),
                  ),
                  if (exam) selector(subject, (v) => update(() => subject = v)),
                  pick(false),
                  if (!exam) pick(true),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(c),
                child: Text(context.l10n.revisionCancel),
              ),
              FilledButton(
                onPressed: name.isEmpty
                    ? null
                    : () => Navigator.pop(c, <String, dynamic>{
                        'title': name,
                        if (exam) ...{
                          'module_id': subject,
                          'semester_id': term['id'],
                          'day': isoDay(from),
                        } else ...{
                          'start': isoDay(from),
                          'end': isoDay(until),
                        },
                      }),
                child: Text(
                  existing != null
                      ? context.l10n.revisionSave
                      : context.l10n.revisionAdd,
                ),
              ),
            ],
          );
        },
      ),
    );
    if (result != null && mounted) {
      await load(() async {
        final path = exam ? '/revision/exams' : '/revision/semesters';
        if (existing == null) {
          await api.post(path, body: result);
        } else {
          await api.put('$path/${existing["id"]}', body: result);
        }
      });
    }
  }

  Widget selector(int? value, ValueChanged<int?> change) => DropdownButton<int>(
    value: value,
    isExpanded: true,
    items: [
      for (final m in rows('modules'))
        DropdownMenuItem<int>(
          value: m['id'],
          child: Text(m['name'], overflow: TextOverflow.ellipsis),
        ),
    ],
    onChanged: change,
  );

  Widget heading(String title) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 12),
    child: Text(title, style: Theme.of(context).textTheme.titleMedium),
  );
  Widget page(List<Widget> items) => ListView(
    padding: const EdgeInsets.fromLTRB(16, 12, 16, 60),
    children: items,
  );
  Widget agenda() => page([
    FilledButton.icon(
      onPressed: () => create(),
      icon: const Icon(Icons.add),
      label: Text(context.l10n.revisionAddTerm),
    ),
    if (selected == null) Text(context.l10n.revisionNeedModule),
    for (final term in rows('semesters'))
      Card(
        margin: const EdgeInsets.only(top: 14),
        child: Column(
          children: [
            ListTile(
              onTap: () => create(null, term),
              leading: const Icon(Icons.edit_calendar_outlined),
              title: Text(term['title']),
              subtitle: Text('${term["start"]} → ${term["end"]}'),
              trailing: remove('semesters', term),
            ),
            for (final e in rows(
              'exams',
            ).where((e) => e['semester_id'] == term['id']))
              ListTile(
                onTap: () => create(term, e),
                leading: const Icon(Icons.event_note),
                title: Text(e['title']),
                subtitle: Text('${module(e["module_id"])} · ${e["day"]}'),
                trailing: remove('exams', e),
              ),
            if (selected != null)
              TextButton.icon(
                onPressed: () => create(term),
                icon: const Icon(Icons.add),
                label: Text(context.l10n.revisionAddExam),
              ),
          ],
        ),
      ),
  ]);

  Future<void> focus(int id) async {
    final saved = await FocusService.state(owner);
    if (!mounted) return;
    if (saved != null) id = saved['module'];
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => FocusSession(
          moduleId: id,
          name: module(id),
          owner: owner,
          saved: saved,
          minutes: saved == null ? minutes : saved['minutes'] ?? 25,
          pauseMinutes: saved == null
              ? pauseMinutes
              : saved['pauseMinutes'] ?? 5,
        ),
      ),
    );
    if (mounted) await load();
  }

  Widget planning() {
    final plan = rows('plan');
    return page([
      if (selected != null) ...[
        heading(context.l10n.revisionFree),
        if (active == null) ...[lengthPicker(true), lengthPicker(false)],
        if (active != null) Text(module(active!['module'])),
        if (active == null)
          selector(selected, (v) => setState(() => selected = v)),
        FilledButton.icon(
          onPressed: () => focus(selected!),
          icon: const Icon(Icons.timer_outlined),
          label: Text(
            active != null
                ? context.l10n.revisionResumeSession
                : context.l10n.revisionBegin(minutes),
          ),
        ),
        const Divider(height: 32),
      ],
      heading(context.l10n.revisionWeek),
      Text('${data!["completed"]} / $blocks ${context.l10n.revisionToday}'),
      Text(context.l10n.revisionCriteria),
      DropdownButton<int>(
        value: blocks,
        isExpanded: true,
        items: [
          for (int i = 1; i <= 8; i++)
            DropdownMenuItem(
              value: i,
              child: Text('$i × $minutes ${context.l10n.revisionDaily}'),
            ),
        ],
        onChanged: (v) {
          blocks = v!;
          load();
        },
      ),
      if (data!["completed"] >= blocks) Text(context.l10n.revisionGoal),
      if (plan.isEmpty && data!["completed"] < blocks)
        Text(context.l10n.revisionNoPlan),
      for (int i = 0; i < plan.length; i++) ...[
        if (i == 0 || plan[i]['day'] != plan[i - 1]['day'])
          heading(short(plan[i]['day'])),
        Card(
          child: ListTile(
            title: Text(module(plan[i]['module_id'])),
            subtitle: Text(
              '${plan[i]["title"]} · ${context.l10n.revisionOn} ${short(plan[i]["deadline"])}',
            ),
            trailing: const Icon(Icons.play_circle_outline),
            onTap: () => focus(plan[i]['module_id']),
          ),
        ),
      ],
    ]);
  }

  Future<void> upload({bool semantic = false}) async {
    if (semantic &&
        (!await confirm(
              context.l10n.revisionGemini,
              context.l10n.revisionConsent,
              context.l10n.revisionContinue,
            ) ||
            !mounted)) {
      return;
    }
    final lang = language;
    final tooLarge = context.l10n.revisionLimit;
    final files = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['pdf'],
    );
    if (!mounted || files.isEmpty) return;
    await load(() async {
      final file = files.single;
      final bytes = BytesBuilder(copy: false);
      await for (final part in file.readAsByteStream()) {
        if (bytes.length + part.length > 5 * 1024 * 1024) {
          throw FormatException(tooLarge);
        }
        bytes.add(part);
      }
      await api.postMultipart(
        '/revision/decks',
        field: 'file',
        bytes: bytes.takeBytes(),
        filename: file.name,
        queryParameters: {
          'module_id': selected,
          'semantic': semantic,
          'language': lang,
        },
        timeout: const Duration(seconds: 60),
      );
    });
  }

  Future<void> practice(RowData deck, String mode) async {
    setState(() => busy = true);
    try {
      var cards = (await api.get('/revision/decks/${deck["id"]}') as List)
          .cast<RowData>();
      if (!mounted) return;
      if (mode == 'cards') {
        final today = isoDay(DateTime.now());
        final ordered = [
          for (final (i, card) in cards.indexed) {...card, 'originalIndex': i},
        ];
        String due(RowData card) => card['due'] ?? today;
        ordered.sort((a, b) => due(a).compareTo(due(b)));
        cards = ordered
            .where((card) => due(card).compareTo(today) <= 0)
            .toList();
        if (cards.isEmpty) {
          if (ordered.isNotEmpty) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  '${context.l10n.reviewDone} ${short(due(ordered.first))}',
                ),
              ),
            );
          }
          return;
        }
      }
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => PracticeSession(
            client: api,
            deckId: deck['id'],
            mode: mode,
            cards: mode == 'quiz' ? cards.take(10).toList() : cards,
          ),
        ),
      );
    } catch (e) {
      if (mounted) {
        failure = context.localizedError(
          e.toString(),
          fallback: context.l10n.revisionFailure,
        );
      }
      return;
    } finally {
      if (mounted) setState(() => busy = false);
    }
    if (mounted) await load();
  }

  Widget library() => page([
    heading(context.l10n.revisionExercises),
    Text(context.l10n.revisionPdfInfo),
    if (selected == null)
      Text(context.l10n.revisionFirst)
    else ...[
      selector(selected, (v) => setState(() => selected = v)),
      FilledButton.icon(
        onPressed: upload,
        icon: const Icon(Icons.upload_file),
        label: Text(context.l10n.revisionImport),
      ),
      if (data!['remote_documents'] == true)
        OutlinedButton.icon(
          onPressed: () => upload(semantic: true),
          icon: const Icon(Icons.auto_awesome),
          label: Text(context.l10n.revisionGemini),
        )
      else
        Text(context.l10n.revisionDisabled),
    ],
    for (final deck in rows('decks'))
      Card(
        margin: const EdgeInsets.only(top: 14),
        child: Column(
          children: [
            ListTile(
              title: Text(deck['title']),
              subtitle: Text(
                '${module(deck["module_id"])} · ${deck["count"]} ${context.l10n.revisionCards}',
              ),
              trailing: remove('decks', deck),
            ),
            Wrap(
              alignment: WrapAlignment.center,
              children: [
                for (final item in {
                  'quiz': context.l10n.revisionQuiz,
                  'cards': context.l10n.revisionFlash,
                  'exam': context.l10n.revisionMock,
                }.entries)
                  TextButton(
                    onPressed: () => practice(deck, item.key),
                    child: Text(item.value),
                  ),
              ],
            ),
          ],
        ),
      ),
  ]);

  Future<void> ask() async {
    if (!await confirm(
          context.l10n.revisionAdvice,
          context.l10n.revisionSend,
          context.l10n.revisionAsk,
        ) ||
        !mounted) {
      return;
    }
    setState(() {
      busy = true;
      failure = null;
    });
    try {
      final result = await api.post(
        '/revision/coach',
        queryParameters: {...params, 'language': language},
        timeout: const Duration(seconds: 65),
      ) as RowData;
      advice = result['message'];
    } catch (e) {
      if (mounted) {
        failure = context.localizedError(
          e.toString(),
          fallback: context.l10n.revisionFailure,
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Widget coach() {
    final d = data!;
    final diff = d['current'] - d['previous'];
    final plan = rows('plan');
    return page([
      heading(context.l10n.revisionSummary),
      Card(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${d["current"]} ${context.l10n.revisionMinutes}',
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              Text('${diff >= 0 ? "+" : ""}$diff ${context.l10n.revisionVs}'),
              if (d['accuracy'] != null)
                Text(
                  '${d["accuracy"]} % ${context.l10n.revisionRate} · ${d["attempts"]} ${context.l10n.revisionTries}',
                ),
              if (d['weakest'] != null)
                Text(
                  '${context.l10n.revisionWeak} : ${module(d["weakest"])} · ${d["averages"][d["weakest"].toString()]}/20',
                ),
            ],
          ),
        ),
      ),
      heading(context.l10n.revisionNextAction),
      if (plan.isNotEmpty)
        FilledButton.tonal(
          onPressed: () => focus(plan.first['module_id']),
          child: Text(
            '$minutes ${context.l10n.revisionMinutes} · ${module(plan.first["module_id"])}',
          ),
        )
      else if (d['weakest'] != null)
        FilledButton.tonal(
          onPressed: () => focus(d['weakest']),
          child: Text('${context.l10n.revisionReview} ${module(d["weakest"])}'),
        )
      else
        Text(context.l10n.revisionNeedData),
      if (d['accuracy'] != null && d['accuracy'] < 70)
        Text(context.l10n.revisionMistakes),
      OutlinedButton.icon(
        onPressed: ask,
        icon: const Icon(Icons.auto_awesome_outlined),
        label: Text(context.l10n.revisionCoachAi),
      ),
      if (advice != null) SelectableText(advice!),
      heading(context.l10n.revisionResults),
      if (rows('history').isEmpty) Text(context.l10n.revisionNoResults),
      for (final a in rows('history'))
        ListTile(
          title: Text(a['title']),
          subtitle: Text(
            '${a["mode"] == "quiz" ? context.l10n.revisionQuiz : context.l10n.revisionMock} · ${a["day"]}',
          ),
          trailing: Text('${a["correct"]}/${a["total"]}'),
        ),
    ]);
  }

  @override
  Widget build(BuildContext context) => DefaultTabController(
    length: 4,
    child: Scaffold(
      appBar: AppBar(
        title: Text(context.l10n.revisionTitle),
        actions: [
          IconButton(
            tooltip: MaterialLocalizations.of(context)
                .refreshIndicatorSemanticLabel,
            onPressed: busy ? null : () => load(),
            icon: const Icon(Icons.refresh),
          ),
        ],
        bottom: TabBar(
          isScrollable: true,
          tabAlignment: TabAlignment.start,
          tabs: [
            Tab(text: context.l10n.revisionAgenda),
            Tab(text: context.l10n.revisionPlanning),
            Tab(text: context.l10n.revisionPdf),
            Tab(text: context.l10n.revisionCoach),
          ],
        ),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 800),
            child: Column(
              children: [
                if (busy) const LinearProgressIndicator(),
                if (failure != null)
                  ListTile(
                    title: Text(
                      failure!,
                      maxLines: 4,
                      overflow: TextOverflow.ellipsis,
                    ),
                    trailing: IconButton(
                      tooltip: context.l10n.commonRetry,
                      onPressed: () => load(),
                      icon: const Icon(Icons.refresh),
                    ),
                  ),
                if (data != null)
                  Expanded(
                    child: AbsorbPointer(
                      absorbing: busy,
                      child: TabBarView(
                        children: [agenda(), planning(), library(), coach()],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

import 'dart:async';

import 'package:contracts/contracts.dart';
import 'package:engine/engine.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// The owner's own exam (B66): he says about images from his own chats which
/// ones are forwards, and at the end sees how often the engine agrees. While he
/// answers, nothing on the screen says what the engine thinks. Moves and deletes
/// nothing. `docs/input/launch/own_exam.md` says every tap.
class ExamPage extends StatefulWidget {
  const ExamPage({required this.engine, this.now = DateTime.now, super.key});

  final RealEngine engine;
  final DateTime Function() now;

  @override
  State<ExamPage> createState() => _ExamPageState();
}

/// The image large enough to read a card on the whole screen. Null when it
/// cannot be shown.
Future<Uint8List?> _large(EngineApi engine, String id) async {
  if (defaultTargetPlatform == TargetPlatform.android) {
    // Android's own previews are about half as wide as the screen.
    try {
      final picture = await const MethodChannel('lab/image')
          .invokeMethod<Uint8List>('large', {'id': id, 'side': 1600});
      if (picture != null) return picture;
    } catch (_) {
      // A preview is better than nothing.
    }
  }
  try {
    return await engine.thumbnail(id, size: 1200);
  } catch (_) {
    // One that cannot be shown must not hold up the others.
    return null;
  }
}

enum _Step { waiting, choosing, begun, searching, asking, result }

class _ExamPageState extends State<ExamPage> {
  late final OwnExam _exam = widget.engine.ownExam;

  _Step _step = _Step.waiting;
  String _waitingFor = '';
  String? _problem;

  List<ExamDays> _choices = const <ExamDays>[];
  ExamDays? _days;
  DateTime? _ownDay;
  int _most = 100;

  ExamPaper? _paper;
  ScanProgress? _progress;

  /// The place of the image on the screen.
  int _at = 0;
  ExamReport? _report;
  String _text = '';

  /// The one on the screen and the next one.
  final Map<String, Future<Uint8List?>> _pictures =
      <String, Future<Uint8List?>>{};

  @override
  void initState() {
    super.initState();
    unawaited(_try('One moment', _open));
  }

  @override
  void dispose() {
    _exam.stop();
    super.dispose();
  }

  /// Shows [what] until [work] has set the next step, or what went wrong.
  Future<void> _try(String what, Future<void> Function() work) async {
    setState(() {
      _step = _Step.waiting;
      _waitingFor = what;
      _problem = null;
    });
    try {
      await work();
    } catch (error) {
      _problem = '$error';
    }
    if (mounted) setState(() {});
  }

  Future<void> _open() async {
    final paper = _paper = await _exam.open();
    if (paper == null) return _list();
    _step = _Step.begun;
  }

  Future<void> _list() async {
    if (mounted) setState(() => _waitingFor = 'Listing your images');
    await _askForPhotos();
    await _exam.list(
      onSeen: (count) {
        if (!mounted) return;
        setState(() => _waitingFor = 'Listing your images, $count so far');
      },
    );
    _choices = ExamDays.choices(widget.now());
    _days = null;
    _step = _Step.choosing;
  }

  Future<void> _askForPhotos() async {
    final access = await widget.engine.requestAccess();
    if (access != PhotoAccess.full && access != PhotoAccess.selectedOnly) {
      throw StateError('It may not see the photos: ${access.name}');
    }
  }

  Future<void> _begin() async {
    _paper = await _exam.begin(_days!, _most);
    await _search();
  }

  /// Also before an exam goes on: the lab may have better rules by now, or not
  /// all images were opened.
  Future<void> _search() async {
    try {
      await _askForPhotos();
    } catch (_) {
      _step = _Step.begun;
      rethrow;
    }
    if (!mounted) return;
    setState(() {
      _progress = null;
      _step = _Step.searching;
    });
    await for (final now in _exam.search()) {
      if (!mounted) return;
      setState(() => _progress = now);
    }
    switch (_progress?.stage) {
      case ScanStage.done:
        _at = _paper!.next;
        _pictures.clear();
        _at < _paper!.ids.length ? _step = _Step.asking : await _finish();
      case ScanStage.cancelled:
        _step = _Step.begun;
      default:
        _step = _Step.begun;
        throw StateError('The search failed. Your answers are safe.');
    }
  }

  Future<void> _answer(ExamAnswer answer) async {
    final paper = _paper!;
    final id = paper.ids[_at];
    // The next image at once. The answer is on its way to the phone's storage.
    final saved = _exam.answer(id, answer);
    setState(() => _at++);
    try {
      await saved;
    } catch (error) {
      if (mounted) setState(() => _problem = 'Not saved: $error');
    }
    if (mounted && _at == paper.ids.length && _step == _Step.asking) {
      await _try('Counting', _finish);
    }
  }

  void _back() => setState(() => _at--);

  Future<void> _finish() async {
    final report = _report = await _exam.report();
    const build = kReleaseMode ? 'Release build' : 'Test build, slower';
    _text =
        'My own exam on ${await widget.engine.describePhone()}\n'
        '$build\n$report';
    _step = _Step.result;
  }

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: _text));
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('The numbers are copied.')));
  }

  Future<void> _startAnew() async {
    final sure = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Erase this exam?'),
        content: const Text(
          'Your answers and what was read for them are erased from this phone. '
          'Your images stay as they are.',
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Keep it'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Erase'),
          ),
        ],
      ),
    );
    if (sure != true || !mounted) return;
    await _try('Erasing', () async {
      await _exam.erase();
      _paper = null;
      _report = null;
      _pictures.clear();
      await _list();
    });
  }

  Future<void> _chooseDay() async {
    final now = widget.now();
    final day = await showDatePicker(
      context: context,
      initialDate: _ownDay ?? now,
      firstDate: DateTime(2010),
      lastDate: now,
    );
    if (day == null || !mounted) return;
    setState(() {
      _ownDay = day;
      _days = ExamDays.oneDay(day);
    });
  }

  Future<Uint8List?> _picture(String id) =>
      _pictures[id] ??= _large(widget.engine, id).then((bytes) async {
        // Unpacked too, so that it is on the screen when the buttons wake up.
        if (bytes != null && mounted) {
          await precacheImage(MemoryImage(bytes), context, onError: (_, _) {});
        }
        return bytes;
      });

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      titleSpacing: _step == _Step.asking ? 0 : null,
      title: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          _step == _Step.asking && _at < _paper!.ids.length
              ? '${_at + 1} of ${_paper!.ids.length}'
              : 'My own exam',
        ),
      ),
      actions: <Widget>[
        if (_step == _Step.asking) ...[
          TextButton(
            onPressed: _at > 0 ? _back : null,
            child: const Text('One back'),
          ),
          if (_paper!.answered > 0)
            TextButton(
              onPressed: () => _try('Counting', _finish),
              child: const Text('Numbers'),
            ),
        ],
      ],
    ),
    body: SafeArea(
      child: switch (_step) {
        _Step.waiting when _problem == null => _waiting(_waitingFor),
        _Step.waiting => _page(<Widget>[
          FilledButton(
            onPressed: () => _try('One moment', _open),
            child: const Text('Try again'),
          ),
        ]),
        _Step.choosing => _choosing(),
        _Step.begun => _page(<Widget>[
          Text(
            'Your exam from ${_paper!.days}: ${_paper!.answered} of '
            '${_paper!.ids.length} answered.',
          ),
          FilledButton(
            onPressed: () => _try('One moment', _search),
            child: const Text('Go on'),
          ),
          _anewButton(),
        ]),
        _Step.searching => _searching(),
        _Step.asking => _asking(),
        _Step.result => _result(),
      },
    ),
  );

  Widget _waiting(String text) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      spacing: 16,
      children: <Widget>[const CircularProgressIndicator(), Text(text)],
    ),
  );

  Widget _page(List<Widget> children) => ListView(
    padding: const EdgeInsets.all(16),
    children: <Widget>[
      for (final child in <Widget>[
        if (_problem case final problem?)
          Text(
            problem,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        ...children,
      ])
        Padding(padding: const EdgeInsets.only(bottom: 12), child: child),
    ],
  );

  Widget _anewButton() => OutlinedButton(
    onPressed: _startAnew,
    child: const Text('Erase it and begin a new exam'),
  );

  Widget _choosing() {
    final titles = Theme.of(context).textTheme.titleMedium;
    final chosen = _days;
    final count = chosen == null ? 0 : _exam.count(chosen);
    String images(ExamDays days) => '${_exam.count(days)} images from chats';
    return _page(<Widget>[
      const Text(
        'You say which images from your chats are forwards, and then see how '
        'often the engine agrees. Nothing is moved or deleted, and your '
        'answers stay on this phone.',
      ),
      Text('Which days?', style: titles),
      RadioGroup<String>(
        groupValue: chosen?.label,
        onChanged: (label) => setState(
          () => _days = _choices.where((d) => d.label == label).firstOrNull,
        ),
        child: Column(
          children: <Widget>[
            for (final days in _choices)
              RadioListTile<String>(
                contentPadding: EdgeInsets.zero,
                value: days.label,
                title: Text(_capital(days.label)),
                subtitle: Text(images(days)),
              ),
          ],
        ),
      ),
      OutlinedButton(
        onPressed: _chooseDay,
        child: Text(switch (_ownDay) {
          final day? when chosen != null && !_choices.contains(chosen) =>
            '${day.day}.${day.month}.${day.year}: ${images(chosen)}',
          _ => 'Another day',
        }),
      ),
      Text('How many images at most?', style: titles),
      SegmentedButton<int>(
        segments: const <ButtonSegment<int>>[
          ButtonSegment<int>(value: 100, label: Text('100')),
          ButtonSegment<int>(value: 200, label: Text('200')),
          ButtonSegment<int>(value: 300, label: Text('300')),
        ],
        selected: <int>{_most},
        onSelectionChanged: (most) => setState(() => _most = most.single),
      ),
      if (chosen != null && count == 0)
        const Text('No image came from a chat on these days.'),
      FilledButton(
        onPressed: count == 0 ? null : () => _try('One moment', _begin),
        child: const Text('Start'),
      ),
    ]);
  }

  static String _capital(String text) =>
      '${text[0].toUpperCase()}${text.substring(1)}';

  Widget _searching() {
    final now = _progress;
    // From the first moment on, also before the engine has said a word.
    final total = _paper!.ids.length;
    final done = now?.done ?? 0;
    return _page(<Widget>[
      const Text(
        'The engine looks at the images first. Keep this screen open. '
        'Then it is your turn.',
      ),
      // It moves by itself until there is something to count.
      LinearProgressIndicator(
        value: done == 0 || done >= total ? null : done / total,
      ),
      Text(switch (now) {
        ScanProgress(rest: ScanRest.phoneIsHot) =>
          'It rests until the phone has cooled down.',
        ScanProgress(rest: ScanRest.batteryIsLow) =>
          'It rests until the phone charges.',
        _ when done >= total => 'Almost ready',
        _ => 'Looking at image ${done + 1} of $total',
      }),
      OutlinedButton(onPressed: _exam.stop, child: const Text('Stop')),
    ]);
  }

  Widget _asking() {
    final ids = _paper!.ids;
    // For a moment after the last answer.
    if (_at >= ids.length) return _waiting('Counting');
    final id = ids[_at];
    _pictures.removeWhere((other, _) => !ids.skip(_at).take(2).contains(other));
    final shown = _picture(id);
    if (_at + 1 < ids.length) unawaited(_picture(ids[_at + 1]));
    return FutureBuilder<Uint8List?>(
      key: ValueKey<String>(id),
      future: shown,
      builder: (context, picture) {
        // Not before the image is there, so that a second tap by mistake does
        // not answer for an image that nobody has seen.
        final isThere = picture.connectionState == ConnectionState.done;
        return Column(
          children: <Widget>[
            if (_problem case final problem?)
              Text(
                problem,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            Expanded(
              child: !isThere
                  ? const Center(child: CircularProgressIndicator())
                  : _Large(picture.data),
            ),
            Padding(
              padding: const EdgeInsets.all(8),
              child: Row(
                spacing: 8,
                children: <Widget>[
                  for (final (answer, words) in const <(ExamAnswer, String)>[
                    (ExamAnswer.mine, 'Mine, stays'),
                    (ExamAnswer.cantSay, "Can't say"),
                    (ExamAnswer.forward, 'Forward, can go'),
                  ])
                    Expanded(
                      child: SizedBox(
                        height: 88,
                        child: FilledButton.tonal(
                          style: FilledButton.styleFrom(
                            padding: const EdgeInsets.all(8),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          onPressed: isThere ? () => _answer(answer) : null,
                          child: Text(words, textAlign: TextAlign.center),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _result() {
    final report = _report!;
    final theme = Theme.of(context).textTheme;
    final apart = report.disagreements;
    final isOver = _paper!.next == _paper!.ids.length;
    return CustomScrollView(
      slivers: <Widget>[
        SliverPadding(
          padding: const EdgeInsets.all(16),
          sliver: SliverList.list(
            children: <Widget>[
              Text(isOver ? 'Finished' : 'So far', style: theme.titleLarge),
              const SizedBox(height: 8),
              FilledButton(
                onPressed: _copy,
                child: const Text('Copy the numbers'),
              ),
              const SizedBox(height: 8),
              SelectableText(_text),
              const SizedBox(height: 8),
              if (!isOver)
                FilledButton.tonal(
                  onPressed: () => setState(() {
                    _at = _paper!.next;
                    _step = _Step.asking;
                  }),
                  child: const Text('Go on answering'),
                ),
              _anewButton(),
              const SizedBox(height: 16),
              Text(
                'Where you and the engine disagree: ${apart.length}',
                style: theme.titleMedium,
              ),
              const Text(
                'This part stays on this phone and is not in the copied text.',
              ),
            ],
          ),
        ),
        SliverList.builder(
          itemCount: apart.length,
          itemBuilder: (context, at) => _Disagreement(
            apart[at],
            engine: widget.engine,
            key: ValueKey<String>(apart[at].id),
          ),
        ),
      ],
    );
  }
}

/// The image as large as it fits. Two fingers make it larger.
class _Large extends StatelessWidget {
  const _Large(this.picture);

  final Uint8List? picture;

  @override
  Widget build(BuildContext context) => switch (picture) {
    final bytes? => InteractiveViewer(
      maxScale: 6,
      child: SizedBox.expand(
        child: Image.memory(
          bytes,
          fit: BoxFit.contain,
          errorBuilder: (_, _, _) => const _NotShown(),
        ),
      ),
    ),
    null => const _NotShown(),
  };
}

class _NotShown extends StatelessWidget {
  const _NotShown();

  @override
  Widget build(BuildContext context) => const Center(
    child: Text('This image cannot be shown. Tap "Can\'t say".'),
  );
}

class _Disagreement extends StatefulWidget {
  const _Disagreement(this.image, {required this.engine, super.key});

  final ExamImage image;
  final EngineApi engine;

  @override
  State<_Disagreement> createState() => _DisagreementState();
}

class _DisagreementState extends State<_Disagreement> {
  late final Future<Uint8List?> _small = widget.engine
      .thumbnail(widget.image.id, size: 256)
      .onError<Object>((_, _) => null);

  void _openLarge() {
    final large = _large(widget.engine, widget.image.id);
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => Scaffold(
          appBar: AppBar(title: Text(_title)),
          body: SafeArea(
            child: FutureBuilder<Uint8List?>(
              future: large,
              builder: (_, picture) =>
                  picture.connectionState == ConnectionState.done
                  ? _Large(picture.data)
                  : const Center(child: CircularProgressIndicator()),
            ),
          ),
        ),
      ),
    );
  }

  String get _title =>
      widget.image.answer == ExamAnswer.mine ? 'You: mine' : 'You: a forward';

  @override
  Widget build(BuildContext context) {
    final ExamImage(:answer, :place, :reasons) = widget.image;
    final isWorst = answer == ExamAnswer.mine && place == ExamPlace.ticked;
    return InkWell(
      onTap: _openLarge,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Row(
          spacing: 16,
          children: <Widget>[
            SizedBox.square(
              dimension: 96,
              child: FutureBuilder<Uint8List?>(
                future: _small,
                builder: (_, picture) => switch (picture.data) {
                  final bytes? => Image.memory(
                    bytes,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => const Icon(Icons.broken_image),
                  ),
                  null => const ColoredBox(color: Color(0x22888888)),
                },
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(_title),
                  Text(
                    'Engine: ${place.label}',
                    style: isWorst
                        ? TextStyle(
                            color: Theme.of(context).colorScheme.error,
                            fontWeight: FontWeight.bold,
                          )
                        : null,
                  ),
                  if (answer == ExamAnswer.forward && reasons.isNotEmpty)
                    Text(
                      'Why no tick: ${reasons.join('; ')}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

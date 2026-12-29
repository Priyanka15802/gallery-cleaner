import 'package:contracts/contracts.dart';
import 'package:engine/engine.dart';
import 'package:material_ui/material_ui.dart';

import 'describe.dart';
import 'exam_page.dart';
import 'speed_page.dart';

/// One button per engine call. Each press adds its result and timing to a list.
class LabPage extends StatefulWidget {
  const LabPage({required this.real, required this.pretend, super.key});

  final EngineApi real;
  final EngineApi pretend;

  @override
  State<LabPage> createState() => _LabPageState();
}

class _LabPageState extends State<LabPage> {
  final TextEditingController _ids = TextEditingController();
  final List<_Entry> _log = <_Entry>[];

  /// How many images task A9 wants to see move on a real phone.
  static const int _many = 2000;

  Shelf _shelf = Shelf.goodMorning;
  bool _pretend = false;
  final RealReminders _reminders = RealReminders();

  EngineApi get _engine => _pretend ? widget.pretend : widget.real;

  List<String> get _chosenIds => _ids.text
      .split(',')
      .map((id) => id.trim())
      .where((id) => id.isNotEmpty)
      .toList();

  @override
  void dispose() {
    _ids.dispose();
    super.dispose();
  }

  Future<void> _run(String name, Future<Object?> Function() call) =>
      _watch(name, Stream<Object?>.fromFuture(Future.sync(call)));

  /// Shows every value as it arrives, with the time since the button was
  /// pressed. A normal call is a stream of one.
  Future<void> _watch(String name, Stream<Object?> values) async {
    final entry = _Entry(_pretend ? '$name (pretend)' : name);
    setState(() => _log.insert(0, entry));
    final clock = Stopwatch()..start();
    void show(String text, {bool failed = false}) {
      if (!mounted) return;
      setState(() {
        entry
          ..result = text
          ..failed = failed
          ..elapsed = clock.elapsed;
      });
    }

    try {
      await for (final value in values) {
        show(describe(value));
      }
    } on UnimplementedError catch (error) {
      show(error.message ?? 'Not built yet.', failed: true);
    } catch (error) {
      show('$error', failed: true);
    }
  }

  /// Fills the ids field, so the calls that need ids have some to work on.
  Future<List<Finding>> _findings() async {
    final found = await _engine.findings(_shelf);
    if (mounted) {
      _ids.text = found.take(3).map((f) => f.item.id).join(', ');
    }
    return found;
  }

  Future<Object?> _firstThumbnail() async {
    final ids = _chosenIds;
    if (ids.isEmpty) return 'Type an id first, or press findings.';
    return _engine.thumbnail(ids.first);
  }

  Future<Object?> _withIds(Future<Object?> Function(List<String>) call) async {
    final ids = _chosenIds;
    if (ids.isEmpty) return 'Type an id first, or press findings.';
    return call(ids);
  }

  Future<Object?> _turnOnReminders() => _reminders.turnOn(
    channelName: 'Festival reminders',
    title: 'After the festival',
    body: '{count} new images have come in since your last clean.',
    bodyWithoutCount: 'New images may have come in. Have a look?',
  );

  /// Only while a search runs, or while one waits to go on.
  Future<Object?> _tellWhenDone() => _reminders.tellWhenDone(
    channelName: 'Search finished',
    title: 'Your search is done',
    body: 'Images picked for you to check: {count}.',
    bodyWithNone: 'Nothing is ticked for you.',
  );

  /// Shows the largest ones, and puts the ticked ones in the ids field.
  Future<Object?> _videos(RealEngine engine) async {
    final found = await engine.videos();
    if (mounted) {
      _ids.text = found
          .where((f) => f.tickedInAdvance)
          .map((f) => f.item.id)
          .join(', ');
    }
    return found;
  }

  /// Shows that many images survive the trip to the bin and back.
  Stream<Object?> _thereAndBack(RealEngine engine) async* {
    final clock = Stopwatch()..start();
    final ids = await engine.chatImageIds(_many);
    yield 'Found ${ids.length} chat images. The phone asks before it moves '
        'them, and again before it brings them back.';
    if (ids.isEmpty) return;
    clock.reset();
    final moved = await engine.moveToBin(ids);
    final there =
        'Moved: ${describe(moved)}, ${describeTime(clock.elapsed)}, '
        'with the time you took to answer.';
    yield there;
    if (moved.changedIds.isEmpty) return;
    clock.reset();
    final back = await engine.restoreFromBin(moved.changedIds);
    yield '$there\nBrought back: ${describe(back)}, '
        '${describeTime(clock.elapsed)}.\n'
        'Now: ${describe(await engine.binState())}\n'
        'If any are left in the bin, press restoreAll.';
  }

  @override
  Widget build(BuildContext context) {
    final engine = _engine;
    final real = widget.real;
    final buttons = <String, Future<void> Function(String)>{
      if (real is RealEngine) ...{
        'describePhone': (name) => _run(name, real.describePhone),
        'countBySource': (name) => _watch(name, real.countBySource()),
        'imagesBySource': (name) => _run(name, real.imagesBySource),
        'spaceBySource': (name) => _run(name, real.spaceBySource),
        'turnOnReminders': (name) => _run(name, _turnOnReminders),
        'reminderStatus': (name) => _run(name, _reminders.status),
        'checkToday': (name) => _run(name, _reminders.checkToday),
        'turnOffReminders': (name) => _run(name, _reminders.turnOff),
        'tellWhenDone': (name) => _run(name, _tellWhenDone),
        'searchNotice': (name) => _run(name, _reminders.searchNotice),
        'dontTell': (name) => _run(name, _reminders.dontTell),
        'move $_many and bring back': (name) =>
            _watch(name, _thereAndBack(real)),
        'restoreAll': (name) => _run(name, real.restoreAll),
        'videoAccess': (name) => _run(name, real.videoAccess),
        'requestVideoAccess': (name) => _run(name, real.requestVideoAccess),
        'scanVideos': (name) => _watch(name, real.scanVideos()),
        'videoSummary': (name) => _run(name, real.videoSummary),
        'videos': (name) => _run(name, () => _videos(real)),
      },
      'access': (name) => _run(name, engine.access),
      'requestAccess': (name) => _run(name, engine.requestAccess),
      'openSystemSettings': (name) => _run(name, engine.openSystemSettings),
      'scan': (name) => _watch(name, engine.scan()),
      'scan fresh': (name) => _watch(name, engine.scan(fresh: true)),
      'cancelScan': (name) => _run(name, engine.cancelScan),
      'shelves': (name) => _run(name, engine.shelves),
      'festivals': (name) => _run(name, engine.festivals),
      'findings': (name) => _run(name, _findings),
      'thumbnail': (name) => _run(name, _firstThumbnail),
      'moveToBin': (name) => _run(name, () => _withIds(engine.moveToBin)),
      'restoreFromBin': (name) =>
          _run(name, () => _withIds(engine.restoreFromBin)),
      'binState': (name) => _run(name, engine.binState),
      'emptyBin': (name) => _run(name, engine.emptyBin),
      'keep': (name) => _run(
        name,
        () => _withIds((ids) => engine.keep(ids).then((_) => null)),
      ),
      'wipeAppData': (name) => _run(name, engine.wipeAppData),
    };

    return Scaffold(
      appBar: AppBar(title: const Text('Engine Lab')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(12),
          children: <Widget>[
            if (real is RealEngine) ...[
              Card(
                child: ListTile(
                  title: const Text('My own exam'),
                  subtitle: const Text(
                    'You say what is a forward, and see how often it agrees',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => ExamPage(engine: real),
                    ),
                  ),
                ),
              ),
              Card(
                child: ListTile(
                  title: const Text('Speed run'),
                  subtitle: const Text('Measures a whole scan on this phone'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => SpeedPage(engine: real),
                    ),
                  ),
                ),
              ),
            ],
            SwitchListTile(
              title: const Text('Pretend engine'),
              value: _pretend,
              onChanged: (on) => setState(() => _pretend = on),
            ),
            Row(
              children: <Widget>[
                const Text('Shelf for findings: '),
                DropdownButton<Shelf>(
                  value: _shelf,
                  items: <DropdownMenuItem<Shelf>>[
                    for (final shelf in Shelf.values)
                      DropdownMenuItem<Shelf>(
                        value: shelf,
                        child: Text(shelf.name),
                      ),
                  ],
                  onChanged: (shelf) =>
                      setState(() => _shelf = shelf ?? _shelf),
                ),
              ],
            ),
            TextField(
              controller: _ids,
              decoration: const InputDecoration(
                labelText: 'Ids, with commas between them',
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: <Widget>[
                for (final button in buttons.entries)
                  FilledButton.tonal(
                    onPressed: () => button.value(button.key),
                    child: Text(button.key),
                  ),
              ],
            ),
            const Divider(height: 24),
            for (final entry in _log) _EntryTile(entry),
          ],
        ),
      ),
    );
  }
}

class _Entry {
  _Entry(this.name);

  final String name;
  String result = 'Running';
  bool failed = false;
  Duration? elapsed;
}

class _EntryTile extends StatelessWidget {
  const _EntryTile(this.entry);

  final _Entry entry;

  @override
  Widget build(BuildContext context) {
    final elapsed = entry.elapsed;
    final time = elapsed == null ? '' : ', ${describeTime(elapsed)}';
    return ListTile(
      dense: true,
      contentPadding: EdgeInsets.zero,
      title: Text('${entry.name}$time'),
      subtitle: SelectableText(
        entry.result,
        style: entry.failed
            ? TextStyle(color: Theme.of(context).colorScheme.error)
            : null,
      ),
    );
  }
}

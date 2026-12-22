import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

const String supabaseUrl = 'https://supabase.co';
const String supabaseAnonKey = 'sb_publishable_MWKJa82OIz1EQutXTg9dUQ_gHKXhllT';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(url: supabaseUrl, anonKey: supabaseAnonKey);
  runApp(MaterialApp(
    title: 'Next To Watch',
    debugShowCheckedModeBanner: false,
    theme: ThemeData.dark().copyWith(scaffoldBackgroundColor: const Color(0xFF0B0C0E)),
    home: const HomeScreen(),
  ));
}

class ShowItem {
  String id, title, platform, category, releaseTime, frequency;
  int startEpisode;
  List<int> weekdays, watched;
  DateTime firstDate;
  bool isPaused;

  ShowItem({
    required this.id, required this.title, required this.platform, required this.category,
    required this.startEpisode, required this.releaseTime, required this.frequency,
    required this.weekdays, required this.firstDate, this.isPaused = false, this.watched = const [],
  });

  Map<String, dynamic> toMap() => {
    'id': id, 'title': title, 'platform': platform, 'category': category,
    'startEpisode': startEpisode, 'releaseTime': releaseTime, 'frequency': frequency,
    'weekdays': weekdays, 'firstDate': firstDate.toIso8601String(), 'isPaused': isPaused, 'watched': watched,
  };

  factory ShowItem.fromMap(Map<String, dynamic> m) => ShowItem(
    id: m['id'], title: m['title'], platform: m['platform'], category: m['category'],
    startEpisode: m['startEpisode'] ?? 1, releaseTime: m['releaseTime'] ?? '21:00',
    frequency: m['frequency'] ?? 'daily', weekdays: List<int>.from(m['weekdays'] ?? []),
    firstDate: DateTime.parse(m['firstDate']), isPaused: m['isPaused'] ?? false,
    watched: List<int>.from(m['watched'] ?? []),
  );
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<ShowItem> shows = [];
  String search = '';
  late Timer timer;

  @override
  void initState() {
    super.initState();
    _load();
    timer = Timer.periodic(const Duration(seconds: 1), (_) { if (mounted) setState(() {}); });
  }

  @override
  void dispose() { timer.cancel(); super.dispose(); }

  Future<void> _load() async {
    final p = await SharedPreferences.getInstance();
    final raw = p.getString('shows_data');
    if (raw != null) {
      setState(() => shows = (jsonDecode(raw) as List).map((e) => ShowItem.fromMap(e)).toList());
    } else {
      shows = [
        ShowItem(id: const Uuid().v4(), title: 'Bigg Boss', platform: 'Colors / JioHotstar', category: 'Reality', startEpisode: 1, releaseTime: '21:00', frequency: 'daily', weekdays: [], firstDate: DateTime.now().subtract(const Duration(days: 3))),
        ShowItem(id: const Uuid().v4(), title: 'KBC', platform: 'Sony / SonyLIV', category: 'Reality', startEpisode: 1, releaseTime: '21:00', frequency: 'weekdays', weekdays: [], firstDate: DateTime.now().subtract(const Duration(days: 5))),
      ];
      _save();
    }
  }
  Future<void> _save() async {
    final p = await SharedPreferences.getInstance();
    await p.setString('shows_data', jsonEncode(shows.map((e) => e.toMap()).toList()));
    setState(() {});
  }

  List<Map<String, dynamic>> _schedule() {
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, now.day).subtract(const Duration(days: 2));
    final end = DateTime(now.year, now.month, now.day).add(const Duration(days: 7));
    final List<Map<String, dynamic>> eps = [];
    for (var s in shows) {
      if (s.isPaused || (search.isNotEmpty && !s.title.toLowerCase().contains(search.toLowerCase()))) continue;
      final t = s.releaseTime.split(':');
      DateTime c = DateTime(s.firstDate.year, s.firstDate.month, s.firstDate.day, int.parse(t[0]), int.parse(t[1]));
      int ep = s.startEpisode;
      while (c.isBefore(end)) {
        bool airs = s.frequency == 'daily' || (s.frequency == 'weekly' && c.weekday == s.firstDate.weekday) || (s.frequency == 'weekdays' && s.weekdays.contains(c.weekday)) || (s.frequency == 'onetime' && c.day == s.firstDate.day && c.month == s.firstDate.month);
        if (airs) {
          if (c.isAfter(start)) eps.add({'show': s, 'ep': ep, 'time': c});
          ep++;
          if (s.frequency == 'onetime') break;
        }
        c = c.add(const Duration(days: 1));
      }
    }
    eps.sort((a, b) => (a['time'] as DateTime).compareTo(b['time'] as DateTime));
    return eps;
  }

  void _dialog([ShowItem? ex]) {
    final titleC = TextEditingController(text: ex?.title ?? '');
    final platC = TextEditingController(text: ex?.platform ?? 'JioHotstar');
    final epC = TextEditingController(text: '${ex?.startEpisode ?? 1}');
    TimeOfDay time = ex != null ? TimeOfDay(hour: int.parse(ex.releaseTime.split(':')[0]), minute: int.parse(ex.releaseTime.split(':')[1])) : const TimeOfDay(hour: 21, minute: 30);
    String freq = ex?.frequency ?? 'daily';
    List<int> days = List.from(ex?.weekdays ?? [1, 2, 3, 4, 5]);
    DateTime fDate = ex?.firstDate ?? DateTime.now();

    showModalBottomSheet(
      context: context, isScrollControlled: true, backgroundColor: const Color(0xFF14161A),
      builder: (ctx) => StatefulBuilder(builder: (ctx, setM) => Padding(
        padding: EdgeInsets.only(left: 20, right: 20, top: 20, bottom: MediaQuery.of(ctx).viewInsets.bottom + 20),
        child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: titleC, decoration: const InputDecoration(labelText: 'Show Name')),
          TextField(controller: platC, decoration: const InputDecoration(labelText: 'Channel / Platform')),
          TextField(controller: epC, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Start Episode')),
          DropdownButtonFormField<String>(
            value: freq,
            items: const [DropdownMenuItem(value: 'daily', child: Text('Daily')), DropdownMenuItem(value: 'weekdays', child: Text('Weekdays')), DropdownMenuItem(value: 'weekly', child: Text('Weekly')), DropdownMenuItem(value: 'onetime', child: Text('One-Time'))],
            onChanged: (v) => setM(() => freq = v!),
          ),
          if (freq == 'weekdays') Wrap(spacing: 4, children: List.generate(7, (i) => FilterChip(
            label: Text(['M', 'T', 'W', 'T', 'F', 'S', 'S'][i]), selected: days.contains(i + 1),
            onSelected: (v) => setM(() => v ? days.add(i + 1) : days.remove(i + 1)),
          ))),
          ListTile(title: Text('Time (IST): ${time.format(ctx)}'), onTap: () async { final t = await showTimePicker(context: ctx, initialTime: time); if (t != null) setM(() => time = t); }),
          ListTile(title: Text('Start Date: ${DateFormat('dd MMM yyyy').format(fDate)}'), onTap: () async { final d = await showDatePicker(context: ctx, initialDate: fDate, firstDate: DateTime(2020), lastDate: DateTime(2030)); if (d != null) setM(() => fDate = d); }),
          ElevatedButton(onPressed: () {
            final tStr = '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
            if (ex != null) { ex.title = titleC.text; ex.platform = platC.text; ex.startEpisode = int.tryParse(epC.text) ?? 1; ex.releaseTime = tStr; ex.frequency = freq; ex.weekdays = days; ex.firstDate = fDate; }
            else { shows.add(ShowItem(id: const Uuid().v4(), title: titleC.text.isEmpty ? 'Show' : titleC.text, platform: platC.text, category: 'TV', startEpisode: int.tryParse(epC.text) ?? 1, releaseTime: tStr, frequency: freq, weekdays: days, firstDate: fDate)); }
            _save(); Navigator.pop(ctx);
          }, child: const Text('Save')),
        ])),
      )),
    );
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final all = _schedule();
    final today = all.where((e) { final t = e['time'] as DateTime; return t.year == now.year && t.month == now.month && t.day == now.day; }).toList();
    return DefaultTabController(
      length: 5,
      child: Scaffold(
        appBar: AppBar(title: const Text('Next To Watch'), bottom: const TabBar(isScrollable: true, tabs: [Tab(text: 'Today'), Tab(text: 'Out Now'), Tab(text: 'Upcoming'), Tab(text: 'This Week'), Tab(text: 'All Shows')])),
        floatingActionButton: FloatingActionButton(onPressed: () => _dialog(), child: const Icon(Icons.add)),
        body: Column(children: [
          Padding(padding: const EdgeInsets.all(10), child: TextField(onChanged: (v) => setState(() => search = v), decoration: const InputDecoration(hintText: 'Search...', prefixIcon: Icon(Icons.search)))),
          Expanded(child: TabBarView(children: [
            _list(today),
            _list(today.where((e) => (e['time'] as DateTime).isBefore(now)).toList()),
            _list(all.where((e) => (e['time'] as DateTime).isAfter(now)).toList()),
            _list(all),
            ListView.builder(itemCount: shows.length, itemBuilder: (_, i) {
              final s = shows[i];
              return ListTile(title: Text(s.title), subtitle: Text('${s.platform} • ${s.releaseTime} IST'), trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                IconButton(icon: Icon(s.isPaused ? Icons.play_arrow : Icons.pause), onPressed: () { s.isPaused = !s.isPaused; _save(); }),
                IconButton(icon: const Icon(Icons.edit), onPressed: () => _dialog(s)),
                IconButton(icon: const Icon(Icons.delete, color: Colors.red), onPressed: () { shows.removeAt(i); _save(); }),
              ]));
            }),
          ])),
        ]),
      ),
    );
  }

  Widget _list(List<Map<String, dynamic>> list) {
    if (list.isEmpty) return const Center(child: Text('No episodes here.'));
    return ListView.builder(itemCount: list.length, itemBuilder: (_, i) {
      final ShowItem s = list[i]['show']; final int ep = list[i]['ep']; final DateTime t = list[i]['time'];
      final diff = t.difference(DateTime.now()); final out = diff.isNegative; final w = s.watched.contains(ep);
      return Card(child: ListTile(
        title: Text('${s.title} • Ep $ep'),
        subtitle: Text('${s.platform} • ${DateFormat('EEE, MMM d • hh:mm a').format(t)} IST'),
        trailing: Row(mainAxisSize: MainAxisSize.min, children: [
          Text(out ? 'OUT NOW' : '${diff.inHours}h ${diff.inMinutes % 60}m', style: TextStyle(color: out ? Colors.green : Colors.indigo, fontWeight: FontWeight.bold)),
          IconButton(icon: Icon(w ? Icons.check_circle : Icons.radio_button_unchecked, color: w ? Colors.green : Colors.grey), onPressed: () { setState(() => w ? s.watched.remove(ep) : s.watched.add(ep)); _save(); }),
        ]),
      ));
    });
  }
}

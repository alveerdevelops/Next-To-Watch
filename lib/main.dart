import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';
const String supabaseUrl = 'supabase.co';
const String supabaseAnonKey = 'sb_publishable_MWKJa82OIz1EQutXTg9dUQ_gHKXhllT';
void main() async {
WidgetsFlutterBinding.ensureInitialized();
await Supabase.initialize(url: supabaseUrl, anonKey: supabaseAnonKey);
runApp(const NextToWatchApp());
}
class NextToWatchApp extends StatelessWidget {
const NextToWatchApp({super.key});
@override
Widget build(BuildContext context) {
return MaterialApp(
title: 'Next To Watch',
debugShowCheckedModeBanner: false,
theme: ThemeData.dark().copyWith(
scaffoldBackgroundColor: const Color(0xFF0B0C0E),
cardColor: const Color(0xFF14161A),
colorScheme: const ColorScheme.dark(
primary: Color(0xFF6366F1),
secondary: Color(0xFF10B981),
),
),
home: const HomeScreen(),
);
}
}
class ShowItem {
String id;
String title;
String platform;
String category;
int startEpisode;
String releaseTime;
String frequency;
List weekdays;
DateTime firstDate;
bool isPaused;
List watched;
ShowItem({
required this.id,
required this.title,
required this.platform,
required this.category,
required this.startEpisode,
required this.releaseTime,
required this.frequency,
required this.weekdays,
required this.firstDate,
this.isPaused = false,
this.watched = const [],
});
Map<String, dynamic> toMap() => {
'id': id,
'title': title,
'platform': platform,
'category': category,
'startEpisode': startEpisode,
'releaseTime': releaseTime,
'frequency': frequency,
'weekdays': weekdays,
'firstDate': firstDate.toIso8601String(),
'isPaused': isPaused,
'watched': watched,
};
factory ShowItem.fromMap(Map<String, dynamic> m) => ShowItem(
id: m['id'],
title: m['title'],
platform: m['platform'],
category: m['category'],
startEpisode: m['startEpisode'] ?? 1,
releaseTime: m['releaseTime'] ?? '21:00',
frequency: m['frequency'] ?? 'daily',
weekdays: List.from(m['weekdays'] ?? []),
firstDate: DateTime.parse(m['firstDate']),
isPaused: m['isPaused'] ?? false,
watched: List.from(m['watched'] ?? []),
);
}
class HomeScreen extends StatefulWidget {
const HomeScreen({super.key});
@override
State createState() => _HomeScreenState();
}
class _HomeScreenState extends State {
List shows = [];
String search = '';
late Timer timer;
@override
void initState() {
super.initState();
loadData();
timer = Timer.periodic(const Duration(seconds: 1), () {
if (mounted) setState(() {});
});
}
@override
void dispose() {
timer.cancel();
super.dispose();
}
Future _loadData() async {
final prefs = await SharedPreferences.getInstance();
final raw = prefs.getString('shows_data');
if (raw != null) {
final list = jsonDecode(raw) as List;
setState(() => shows = list.map((e) => ShowItem.fromMap(e)).toList());
} else {
shows = [
ShowItem(
id: const Uuid().v4(),
title: 'Bigg Boss',
platform: 'Colors TV / JioHotstar',
category: 'Reality Show',
startEpisode: 1,
releaseTime: '21:30',
frequency: 'daily',
weekdays: [],
firstDate: DateTime.now().subtract(const Duration(days: 4)),
),
ShowItem(
id: const Uuid().v4(),
title: 'Kaun Banega Crorepati',
platform: 'Sony TV / SonyLIV',
category: 'Reality Show',
startEpisode: 1,
releaseTime: '21:00',
frequency: 'weekdays',
weekdays:,
firstDate: DateTime.now().subtract(const Duration(days: 7)),
),
];
_saveData();
}
}
Future _saveData() async {
final prefs = await SharedPreferences.getInstance();
await prefs.setString('shows_data', jsonEncode(shows.map((e) => e.toMap()).toList()));
setState(() {});
}
List<Map<String, dynamic>> _generateSchedule() {
final now = DateTime.now();
final start = DateTime(now.year, now.month, now.day).subtract(const Duration(days: 2));
final end = DateTime(now.year, now.month, now.day).add(const Duration(days: 7));
final List<Map<String, dynamic>> episodes = [];
for (var s in shows) {
if (s.isPaused) continue;
if (search.isNotEmpty && !s.title.toLowerCase().contains(search.toLowerCase())) continue;
final parts = s.releaseTime.split(':');
DateTime cursor = DateTime(s.firstDate.year, s.firstDate.month, s.firstDate.day,
int.parse(parts[0]), int.parse(parts[1]));
int ep = s.startEpisode;
while (cursor.isBefore(end)) {
bool airs = s.frequency == 'daily' ||
(s.frequency == 'weekly' && cursor.weekday == s.firstDate.weekday) ||
(s.frequency == 'weekdays' && s.weekdays.contains(cursor.weekday)) ||
(s.frequency == 'onetime' &&
cursor.day == s.firstDate.day &&
cursor.month == s.firstDate.month);
if (airs) {
if (cursor.isAfter(start)) {
episodes.add({'show': s, 'ep': ep, 'time': cursor});
}
ep++;
if (s.frequency == 'onetime') break;
}
cursor = cursor.add(const Duration(days: 1));
}
}
episodes.sort((a, b) => (a['time'] as DateTime).compareTo(b['time'] as DateTime));
return episodes;
}
void _openAddDialog([ShowItem? existing]) {
final titleCtrl = TextEditingController(text: existing?.title ?? '');
final platCtrl = TextEditingController(text: existing?.platform ?? 'JioHotstar');
final catCtrl = TextEditingController(text: existing?.category ?? 'Reality Show');
final epCtrl = TextEditingController(text: '${existing?.startEpisode ?? 1}');
TimeOfDay pickedTime = existing != null
? TimeOfDay(
hour: int.parse(existing.releaseTime.split(':')[0]),
minute: int.parse(existing.releaseTime.split(':')[1]))
: const TimeOfDay(hour: 21, minute: 30);
String freq = existing?.frequency ?? 'daily';
List days = List.from(existing?.weekdays ?? [1, 2, 3, 4, 5]);
DateTime firstDate = existing?.firstDate ?? DateTime.now();
showModalBottomSheet(
context: context,
isScrollControlled: true,
backgroundColor: const Color(0xFF14161A),
builder: (ctx) => StatefulBuilder(
builder: (ctx, setModalState) => Padding(
padding: EdgeInsets.only(
left: 20, right: 20, top: 20, bottom: MediaQuery.of(ctx).viewInsets.bottom + 20),
child: SingleChildScrollView(
child: Column(
mainAxisSize: MainAxisSize.min,
children: [
Text(existing == null ? 'Add New Show' : 'Edit Show',
style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
TextField(controller: titleCtrl, decoration: const InputDecoration(labelText: 'Show Name')),
TextField(controller: platCtrl, decoration: const InputDecoration(labelText: 'Channel / Platform')),
TextField(controller: catCtrl, decoration: const InputDecoration(labelText: 'Category')),
TextField(
controller: epCtrl,
keyboardType: TextInputType.number,
decoration: const InputDecoration(labelText: 'Starting Episode Number')),
const SizedBox(height: 12),
DropdownButtonFormField(
value: freq,
decoration: const InputDecoration(labelText: 'Release Frequency'),
items: const [
DropdownMenuItem(value: 'daily', child: Text('Daily')),
DropdownMenuItem(value: 'weekdays', child: Text('Selected Weekdays')),
DropdownMenuItem(value: 'weekly', child: Text('Weekly')),
DropdownMenuItem(value: 'onetime', child: Text('One-Time / Special')),
],
onChanged: (v) => setModalState(() => freq = v!),
),
if (freq == 'weekdays')
Wrap(
spacing: 6,
children: List.generate(7, (i) {
const names = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
final dayNum = i + 1;
final selected = days.contains(dayNum);
return FilterChip(
label: Text(names[i]),
selected: selected,
onSelected: (val) => setModalState(
() => val ? days.add(dayNum) : days.remove(dayNum)),
);
}),
),
ListTile(
title: Text('Air Time (IST): ${pickedTime.format(ctx)}'),
trailing: const Icon(Icons.access_time),
onTap: () async {
final t = await showTimePicker(context: ctx, initialTime: pickedTime);
if (t != null) setModalState(() => pickedTime = t);
},
),
ListTile(
title: Text('First Episode Date: ${DateFormat('dd MMM yyyy').format(firstDate)}'),
trailing: const Icon(Icons.calendar_today),
onTap: () async {
final d = await showDatePicker(
context: ctx,
initialDate: firstDate,
firstDate: DateTime(2020),
lastDate: DateTime(2030));
if (d != null) setModalState(() => firstDate = d);
},
),
const SizedBox(height: 12),
ElevatedButton(
onPressed: () {
final timeStr =
'pickedTime.hour.toString().padLeft(2, '0'):{pickedTime.minute.toString().padLeft(2, '0')}';
if (existing != null) {
existing.title = titleCtrl.text;
existing.platform = platCtrl.text;
existing.category = catCtrl.text;
existing.startEpisode = int.tryParse(epCtrl.text) ?? 1;
existing.releaseTime = timeStr;
existing.frequency = freq;
existing.weekdays = days;
existing.firstDate = firstDate;
} else {
shows.add(ShowItem(
id: const Uuid().v4(),
title: titleCtrl.text.isEmpty ? 'Untitled Show' : titleCtrl.text,
platform: platCtrl.text,
category: catCtrl.text,
startEpisode: int.tryParse(epCtrl.text) ?? 1,
releaseTime: timeStr,
frequency: freq,
weekdays: days,
firstDate: firstDate,
));
}
_saveData();
Navigator.pop(ctx);
},
child: const Text('Save Show'),
)
],
),
),
),
),
);
}
@override
Widget build(BuildContext context) {
final now = DateTime.now();
final allEps = _generateSchedule();
final todayEps = allEps.where((e) {
final t = e['time'] as DateTime;
return t.year == now.year && t.month == now.month && t.day == now.day;
}).toList();
final outNow = todayEps.where((e) => (e['time'] as DateTime).isBefore(now)).toList();
final upcoming = allEps.where((e) => (e['time'] as DateTime).isAfter(now)).toList();
return DefaultTabController(
length: 5,
child: Scaffold(
appBar: AppBar(
title: const Text('Next To Watch', style: TextStyle(fontWeight: FontWeight.bold)),
backgroundColor: const Color(0xFF0B0C0E),
bottom: const TabBar(
isScrollable: true,
tabs: [
Tab(text: 'Today'),
Tab(text: 'Out Now'),
Tab(text: 'Upcoming'),
Tab(text: 'This Week'),
Tab(text: 'All Shows'),
],
),
),
floatingActionButton: FloatingActionButton(
onPressed: () => _openAddDialog(),
child: const Icon(Icons.add),
),
body: Column(
children: [
Padding(
padding: const EdgeInsets.all(12),
child: TextField(
onChanged: (v) => setState(() => search = v),
decoration: InputDecoration(
hintText: 'Search Indian or global shows...',
prefixIcon: const Icon(Icons.search),
filled: true,
fillColor: const Color(0xFF14161A),
border: OutlineInputBorder(
borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
),
),
),
Expanded(
child: TabBarView(
children: [
_epList(todayEps),
_epList(outNow),
_epList(upcoming),
_epList(allEps),
_allShowsList(),
],
),
),
],
),
),
);
}
Widget epList(List<Map<String, dynamic>> list) {
if (list.isEmpty) {
return const Center(
child: Text('No episodes in this section.', style: TextStyle(color: Colors.grey)));
}
return ListView.builder(
padding: const EdgeInsets.all(12),
itemCount: list.length,
itemBuilder: (, i) {
final ShowItem s = list[i]['show'];
final int ep = list[i]['ep'];
final DateTime time = list[i]['time'];
final diff = time.difference(DateTime.now());
final isOut = diff.isNegative;
final isWatched = s.watched.contains(ep);
return Card(
margin: const EdgeInsets.only(bottom: 10),
shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
child: ListTile(
title: Text('s.title • Ep ep', style: const TextStyle(fontWeight: FontWeight.bold)),
subtitle:
Text('s.platform • {DateFormat('EEE, MMM d • hh:mm a').format(time)} IST'),
trailing: Row(
mainAxisSize: MainAxisSize.min,
children: [
Text(
isOut ? 'OUT NOW' : 'diff.inHoursh {diff.inMinutes % 60}m',
style: TextStyle(
color: isOut ? const Color(0xFF10B981) : const Color(0xFF6366F1),
fontWeight: FontWeight.bold,
fontSize: 12),
),
IconButton(
icon: Icon(isWatched ? Icons.check_circle : Icons.radio_button_unchecked,
color: isWatched ? const Color(0xFF10B981) : Colors.grey),
onPressed: () {
setState(() {
isWatched ? s.watched.remove(ep) : s.watched.add(ep);
});
_saveData();
},
),
],
),
),
);
},
);
}
Widget allShowsList() {
return ListView.builder(
padding: const EdgeInsets.all(12),
itemCount: shows.length,
itemBuilder: (, i) {
final s = shows[i];
return Card(
child: ListTile(
title: Text(s.title, style: const TextStyle(fontWeight: FontWeight.bold)),
subtitle: Text('${s.platform} • s.releaseTime IST ({s.frequency})'),
trailing: Row(
mainAxisSize: MainAxisSize.min,
children: [
IconButton(
icon: Icon(s.isPaused ? Icons.play_arrow : Icons.pause),
onPressed: () {
s.isPaused = !s.isPaused;
_saveData();
},
),
IconButton(icon: const Icon(Icons.edit), onPressed: () => _openAddDialog(s)),
IconButton(
icon: const Icon(Icons.delete, color: Colors.redAccent),
onPressed: () {
shows.removeAt(i);
_saveData();
},
),
],
),
),
);
},
);
}
}

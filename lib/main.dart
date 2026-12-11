import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';

void main() => runApp(const MeloWaveApp());

const Color bg = Color(0xFF101116);
const Color panel = Color(0xFF191B23);
const Color accent = Color(0xFF8B6CFF);
const Color muted = Color(0xFF9699A8);

class MeloWaveApp extends StatelessWidget {
  const MeloWaveApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'MeloWave',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: bg,
      colorScheme: ColorScheme.fromSeed(seedColor: accent, brightness: Brightness.dark),
      useMaterial3: true,
    ),
    home: const PlayerHome(),
  );
}

class Track {
  Track(this.path) : name = path.split(Platform.pathSeparator).last.replaceAll(RegExp(r'\.[^.]+;
  final String path;
  final String name;
}

class PlayerHome extends StatefulWidget {
  const PlayerHome({super.key});
  @override
  State<PlayerHome> createState() => _PlayerHomeState();
}

class _PlayerHomeState extends State<PlayerHome> {
  final AudioPlayer player = AudioPlayer();
  final List<Track> tracks = [];
  int selected = 0;
  bool shuffle = false;
  LoopMode loopMode = LoopMode.off;
  String section = '为你推荐';
  String searchQuery = '';
  double volume = .75;

  @override
  void dispose() {
    player.dispose();
    super.dispose();
  }

  Future<void> importMusic() async {
    final result = await FilePicker.platform.pickFiles(type: FileType.audio, allowMultiple: true);
    if (result == null) return;
    final added = result.files.where((f) => f.path != null).map((f) => Track(f.path!)).toList();
    if (added.isEmpty) {
      notice('没有取得音频文件路径，请检查文件访问权限。');
      return;
    }
    setState(() => tracks.addAll(added));
    await loadPlaylist();
    notice('已导入 ${added.length} 首歌曲');
  }

  Future<void> loadPlaylist() async {
    if (tracks.isEmpty) return;
    final sources = tracks.map((t) => AudioSource.uri(Uri.file(t.path))).toList();
    await player.setAudioSources(sources, initialIndex: selected.clamp(0, tracks.length - 1).toInt());
  }

  Future<void> playAt(int index) async {
    if (index < 0 || index >= tracks.length) return;
    selected = index;
    if (player.sequence.isEmpty) await loadPlaylist();
    await player.seek(Duration.zero, index: index);
    await player.play();
    if (mounted) setState(() {});
  }

  void notice(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  String time(Duration? d) {
    if (d == null) return '00:00';
    return '${d.inMinutes.remainder(60).toString().padLeft(2, '0')}:${d.inSeconds.remainder(60).toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(child: Column(children: [
      topBar(),
      Expanded(child: Row(children: [
        if (MediaQuery.sizeOf(context).width > 720) sidebar(),
        Expanded(child: mainContent()),
        if (MediaQuery.sizeOf(context).width > 1100) infoPanel(),
      ])),
      bottomPlayer(),
    ])),
  );

  Widget topBar() => Container(
    height: 64, padding: const EdgeInsets.symmetric(horizontal: 22),
    decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: Colors.white10))),
    child: Row(children: [
      const Icon(Icons.graphic_eq_rounded, color: accent, size: 29),
      const SizedBox(width: 9),
      const Text('MeloWave', style: TextStyle(fontSize: 21, fontWeight: FontWeight.w800)),
      const SizedBox(width: 24),
      Expanded(child: Container(
        constraints: const BoxConstraints(maxWidth: 480), height: 38,
        decoration: BoxDecoration(color: const Color(0xFF222530), borderRadius: BorderRadius.circular(22)),
        child: const TextField(decoration: InputDecoration(
          hintText: '搜索本地音乐（在线音乐服务后续接入）',
          hintStyle: TextStyle(color: muted, fontSize: 12),
          prefixIcon: Icon(Icons.search, color: muted, size: 18),
          border: InputBorder.none, contentPadding: EdgeInsets.only(top: 9),
        ), onChanged: (value) => setState(() => searchQuery = value)),
      )),
      const SizedBox(width: 12),
      const Icon(Icons.settings_outlined, color: muted),
    ]),
  );

  Widget sidebar() => Container(
    width: 195, padding: const EdgeInsets.fromLTRB(14, 24, 10, 12),
    decoration: const BoxDecoration(border: Border(right: BorderSide(color: Colors.white10))),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      sideLabel('发现音乐'),
      nav(Icons.home_rounded, '为你推荐'),
      nav(Icons.trending_up_rounded, '排行榜'),
      nav(Icons.album_rounded, '专辑'),
      const SizedBox(height: 24),
      sideLabel('我的音乐'),
      nav(Icons.library_music_rounded, '本地音乐'),
      nav(Icons.favorite_border_rounded, '我喜欢'),
      nav(Icons.history_rounded, '最近播放'),
      const Spacer(),
      const Text('MELOWAVE 0.1.0', style: TextStyle(color: muted, fontSize: 10)),
    ]),
  );

  Widget sideLabel(String text) => Padding(
    padding: const EdgeInsets.only(left: 11, bottom: 9),
    child: Text(text, style: const TextStyle(color: muted, fontSize: 11, fontWeight: FontWeight.w600)),
  );

  Widget nav(IconData icon, String label) {
    final active = section == label;
    return Padding(padding: const EdgeInsets.only(bottom: 5), child: InkWell(
      borderRadius: BorderRadius.circular(9),
      onTap: () => setState(() => section = label),
      child: Container(height: 41, padding: const EdgeInsets.symmetric(horizontal: 11),
        decoration: BoxDecoration(color: active ? accent.withOpacity(.18) : Colors.transparent, borderRadius: BorderRadius.circular(9)),
        child: Row(children: [
          Icon(icon, size: 18, color: active ? accent : muted),
          const SizedBox(width: 10),
          Text(label, style: TextStyle(color: active ? Colors.white : muted, fontSize: 13, fontWeight: active ? FontWeight.w600 : FontWeight.normal)),
        ]),
      ),
    ));
  }

  Widget mainContent() => SingleChildScrollView(
    padding: const EdgeInsets.fromLTRB(26, 25, 26, 24),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(section, style: const TextStyle(fontSize: 27, fontWeight: FontWeight.w800)),
      const SizedBox(height: 6),
      const Text('让每一段旋律，都有自己的空间。', style: TextStyle(color: muted, fontSize: 13)),
      const SizedBox(height: 23),
      hero(),
      const SizedBox(height: 27),
      Row(children: [
        const Text('我的本地曲库', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700)),
        const Spacer(),
        TextButton.icon(onPressed: importMusic, icon: const Icon(Icons.add, size: 17), label: const Text('导入音乐')),
      ]),
      const SizedBox(height: 10),
      if (tracks.isEmpty) emptyLibrary() else trackList(),
    ]),
  );

  Widget hero() => Container(
    width: double.infinity, height: 185, padding: const EdgeInsets.all(24),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(19),
      gradient: const LinearGradient(colors: [Color(0xFF34265F), Color(0xFF202A48), Color(0xFF18202C)], begin: Alignment.topLeft, end: Alignment.bottomRight),
    ),
    child: Row(children: [
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [
        const Text('YOUR MUSIC. YOUR MOMENT.', style: TextStyle(color: Color(0xFFC8BBFF), fontSize: 10, letterSpacing: 2, fontWeight: FontWeight.bold)),
        const SizedBox(height: 11),
        const Text('听见属于你的节奏', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
        const SizedBox(height: 7),
        const Text('导入本地音乐，开启 MeloWave。', style: TextStyle(color: Colors.white70, fontSize: 12)),
        const SizedBox(height: 12),
        FilledButton.icon(onPressed: importMusic, style: FilledButton.styleFrom(backgroundColor: accent), icon: const Icon(Icons.folder_open, size: 16), label: const Text('选择音乐文件')),
      ])),
      const Icon(Icons.graphic_eq_rounded, size: 95, color: Color(0x66D5C9FF)),
    ]),
  );

  Widget emptyLibrary() => Container(
    width: double.infinity, padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 18),
    decoration: BoxDecoration(color: panel, borderRadius: BorderRadius.circular(15), border: Border.all(color: Colors.white10)),
    child: const Column(children: [
      Icon(Icons.library_music_outlined, size: 40, color: muted),
      SizedBox(height: 11),
      Text('曲库还是空的', style: TextStyle(fontWeight: FontWeight.w600)),
      SizedBox(height: 5),
      Text('点击“导入音乐”，选择设备中的音频文件。', style: TextStyle(color: muted, fontSize: 12)),
    ]),
  );

  Widget trackList() {
    final visible = tracks.asMap().entries.where((entry) => entry.value.name.toLowerCase().contains(searchQuery.toLowerCase())).toList();
    if (visible.isEmpty) return emptyLibrary();
    return Container(
    decoration: BoxDecoration(color: panel, borderRadius: BorderRadius.circular(14)),
    child: Column(children: List.generate(visible.length, (row) {
      final i = visible[row].key;
      final t = visible[row].value;
      final active = i == selected;
      return ListTile(
        dense: true,
        leading: Container(width: 36, height: 36, decoration: BoxDecoration(color: active ? accent.withOpacity(.22) : const Color(0xFF222530), borderRadius: BorderRadius.circular(8)),
          child: Icon(active ? Icons.equalizer_rounded : Icons.music_note_rounded, color: active ? accent : muted, size: 19)),
        title: Text(t.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13, color: active ? const Color(0xFFC6B9FF) : Colors.white)),
        subtitle: const Text('本地文件', style: TextStyle(color: muted, fontSize: 10)),
        trailing: IconButton(icon: const Icon(Icons.play_circle_outline, color: muted), onPressed: () => playAt(i)),
        onTap: () => playAt(i),
      );
    })),
  );
  }

  Widget infoPanel() => Container(
    width: 235, padding: const EdgeInsets.all(18),
    decoration: const BoxDecoration(border: Border(left: BorderSide(color: Colors.white10))),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('播放信息', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
      const SizedBox(height: 20),
      Container(height: 180, width: double.infinity,
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(14), gradient: const LinearGradient(colors: [Color(0xFF33265B), Color(0xFF202431)])),
        child: const Icon(Icons.album_rounded, size: 80, color: Color(0xFFB7A5FF))),
      const SizedBox(height: 16),
      Text(tracks.isEmpty ? '尚未播放歌曲' : tracks[selected].name, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700)),
      const SizedBox(height: 5),
      const Text('本地音乐 · MeloWave', style: TextStyle(color: muted, fontSize: 11)),
      const SizedBox(height: 28),
      const Center(child: Text('歌词显示区域', style: TextStyle(color: muted, fontSize: 12))),
      const SizedBox(height: 10),
      const Text('后续版本将支持 LRC 同步歌词与桌面歌词。', textAlign: TextAlign.center, style: TextStyle(color: muted, fontSize: 10, height: 1.6)),
    ]),
  );

  Widget bottomPlayer() => Container(
    height: 86, padding: const EdgeInsets.symmetric(horizontal: 18),
    decoration: const BoxDecoration(color: panel, border: Border(top: BorderSide(color: Colors.white10))),
    child: Row(children: [
      const Icon(Icons.album_rounded, color: accent, size: 35),
      const SizedBox(width: 9),
      SizedBox(width: 150, child: Text(tracks.isEmpty ? '选择一首歌曲' : tracks[selected].name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600))),
      const Spacer(),
      IconButton(onPressed: () { shuffle = !shuffle; player.setShuffleModeEnabled(shuffle); setState(() {}); }, icon: Icon(Icons.shuffle, color: shuffle ? accent : muted, size: 18)),
      IconButton(onPressed: tracks.isEmpty ? null : player.seekToPrevious, icon: const Icon(Icons.skip_previous_rounded, size: 26)),
      Container(width: 41, height: 41, decoration: const BoxDecoration(color: accent, shape: BoxShape.circle),
        child: StreamBuilder<PlayerState>(stream: player.playerStateStream, builder: (context, snap) {
          final playing = snap.data?.playing ?? false;
          return IconButton(onPressed: tracks.isEmpty ? importMusic : () async {
            if (playing) { await player.pause(); } else { if (player.sequence.isEmpty) await loadPlaylist(); await player.play(); }
          }, icon: Icon(playing ? Icons.pause_rounded : Icons.play_arrow_rounded, color: Colors.white, size: 24));
        })),
      IconButton(onPressed: tracks.isEmpty ? null : player.seekToNext, icon: const Icon(Icons.skip_next_rounded, size: 26)),
      IconButton(onPressed: () { loopMode = loopMode == LoopMode.off ? LoopMode.all : loopMode == LoopMode.all ? LoopMode.one : LoopMode.off; player.setLoopMode(loopMode); setState(() {}); },
        icon: Icon(loopMode == LoopMode.one ? Icons.repeat_one : Icons.repeat, color: loopMode == LoopMode.off ? muted : accent, size: 18)),
      const Spacer(),
      StreamBuilder<Duration>(stream: player.positionStream, builder: (context, pos) {
        final position = pos.data ?? Duration.zero;
        return StreamBuilder<Duration?>(stream: player.durationStream, builder: (context, dur) {
          final duration = dur.data ?? Duration.zero;
          final max = duration.inMilliseconds.toDouble().clamp(1.0, double.infinity).toDouble();
          return SizedBox(width: 220, child: Row(children: [
            Text(time(position), style: const TextStyle(color: muted, fontSize: 10)),
            Expanded(child: Slider(value: position.inMilliseconds.toDouble().clamp(0.0, max).toDouble(), max: max, activeColor: accent, inactiveColor: const Color(0xFF303341),
              onChanged: duration == Duration.zero ? null : (v) => player.seek(Duration(milliseconds: v.round())))),
            Text(time(duration), style: const TextStyle(color: muted, fontSize: 10)),
          ]));
        });
      }),
      const SizedBox(width: 8),
      const Icon(Icons.volume_up_outlined, color: muted, size: 18),
      SizedBox(width: 75, child: Slider(value: volume, activeColor: accent, inactiveColor: const Color(0xFF303341), onChanged: (v) { setState(() => volume = v); player.setVolume(v); })),
    ]),
  );
}
), '');
  final String path;
  final String name;
}

class PlayerHome extends StatefulWidget {
  const PlayerHome({super.key});
  @override
  State<PlayerHome> createState() => _PlayerHomeState();
}

class _PlayerHomeState extends State<PlayerHome> {
  final AudioPlayer player = AudioPlayer();
  final List<Track> tracks = [];
  int selected = 0;
  bool shuffle = false;
  LoopMode loopMode = LoopMode.off;
  String section = '为你推荐';

  @override
  void dispose() {
    player.dispose();
    super.dispose();
  }

  Future<void> importMusic() async {
    final result = await FilePicker.platform.pickFiles(type: FileType.audio, allowMultiple: true);
    if (result == null) return;
    final added = result.files.where((f) => f.path != null).map((f) => Track(f.path!)).toList();
    if (added.isEmpty) {
      notice('没有取得音频文件路径，请检查文件访问权限。');
      return;
    }
    setState(() => tracks.addAll(added));
    await loadPlaylist();
    notice('已导入 ${added.length} 首歌曲');
  }

  Future<void> loadPlaylist() async {
    if (tracks.isEmpty) return;
    final sources = tracks.map((t) => AudioSource.uri(Uri.file(t.path))).toList();
    await player.setAudioSources(sources, initialIndex: selected.clamp(0, tracks.length - 1).toInt());
  }

  Future<void> playAt(int index) async {
    if (index < 0 || index >= tracks.length) return;
    selected = index;
    if (player.sequence.isEmpty) await loadPlaylist();
    await player.seek(Duration.zero, index: index);
    await player.play();
    if (mounted) setState(() {});
  }

  void notice(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  String time(Duration? d) {
    if (d == null) return '00:00';
    return '${d.inMinutes.remainder(60).toString().padLeft(2, '0')}:${d.inSeconds.remainder(60).toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(child: Column(children: [
      topBar(),
      Expanded(child: Row(children: [
        if (MediaQuery.sizeOf(context).width > 720) sidebar(),
        Expanded(child: mainContent()),
        if (MediaQuery.sizeOf(context).width > 1100) infoPanel(),
      ])),
      bottomPlayer(),
    ])),
  );

  Widget topBar() => Container(
    height: 64, padding: const EdgeInsets.symmetric(horizontal: 22),
    decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: Colors.white10))),
    child: Row(children: [
      const Icon(Icons.graphic_eq_rounded, color: accent, size: 29),
      const SizedBox(width: 9),
      const Text('MeloWave', style: TextStyle(fontSize: 21, fontWeight: FontWeight.w800)),
      const SizedBox(width: 24),
      Expanded(child: Container(
        constraints: const BoxConstraints(maxWidth: 480), height: 38,
        decoration: BoxDecoration(color: const Color(0xFF222530), borderRadius: BorderRadius.circular(22)),
        child: const TextField(decoration: InputDecoration(
          hintText: '搜索本地音乐（在线音乐服务后续接入）',
          hintStyle: TextStyle(color: muted, fontSize: 12),
          prefixIcon: Icon(Icons.search, color: muted, size: 18),
          border: InputBorder.none, contentPadding: EdgeInsets.only(top: 9),
        )),
      )),
      const SizedBox(width: 12),
      const Icon(Icons.settings_outlined, color: muted),
    ]),
  );

  Widget sidebar() => Container(
    width: 195, padding: const EdgeInsets.fromLTRB(14, 24, 10, 12),
    decoration: const BoxDecoration(border: Border(right: BorderSide(color: Colors.white10))),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      sideLabel('发现音乐'),
      nav(Icons.home_rounded, '为你推荐'),
      nav(Icons.trending_up_rounded, '排行榜'),
      nav(Icons.album_rounded, '专辑'),
      const SizedBox(height: 24),
      sideLabel('我的音乐'),
      nav(Icons.library_music_rounded, '本地音乐'),
      nav(Icons.favorite_border_rounded, '我喜欢'),
      nav(Icons.history_rounded, '最近播放'),
      const Spacer(),
      const Text('MELOWAVE 0.1.0', style: TextStyle(color: muted, fontSize: 10)),
    ]),
  );

  Widget sideLabel(String text) => Padding(
    padding: const EdgeInsets.only(left: 11, bottom: 9),
    child: Text(text, style: const TextStyle(color: muted, fontSize: 11, fontWeight: FontWeight.w600)),
  );

  Widget nav(IconData icon, String label) {
    final active = section == label;
    return Padding(padding: const EdgeInsets.only(bottom: 5), child: InkWell(
      borderRadius: BorderRadius.circular(9),
      onTap: () => setState(() => section = label),
      child: Container(height: 41, padding: const EdgeInsets.symmetric(horizontal: 11),
        decoration: BoxDecoration(color: active ? accent.withOpacity(.18) : Colors.transparent, borderRadius: BorderRadius.circular(9)),
        child: Row(children: [
          Icon(icon, size: 18, color: active ? accent : muted),
          const SizedBox(width: 10),
          Text(label, style: TextStyle(color: active ? Colors.white : muted, fontSize: 13, fontWeight: active ? FontWeight.w600 : FontWeight.normal)),
        ]),
      ),
    ));
  }

  Widget mainContent() => SingleChildScrollView(
    padding: const EdgeInsets.fromLTRB(26, 25, 26, 24),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(section, style: const TextStyle(fontSize: 27, fontWeight: FontWeight.w800)),
      const SizedBox(height: 6),
      const Text('让每一段旋律，都有自己的空间。', style: TextStyle(color: muted, fontSize: 13)),
      const SizedBox(height: 23),
      hero(),
      const SizedBox(height: 27),
      Row(children: [
        const Text('我的本地曲库', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700)),
        const Spacer(),
        TextButton.icon(onPressed: importMusic, icon: const Icon(Icons.add, size: 17), label: const Text('导入音乐')),
      ]),
      const SizedBox(height: 10),
      if (tracks.isEmpty) emptyLibrary() else trackList(),
    ]),
  );

  Widget hero() => Container(
    width: double.infinity, height: 185, padding: const EdgeInsets.all(24),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(19),
      gradient: const LinearGradient(colors: [Color(0xFF34265F), Color(0xFF202A48), Color(0xFF18202C)], begin: Alignment.topLeft, end: Alignment.bottomRight),
    ),
    child: Row(children: [
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [
        const Text('YOUR MUSIC. YOUR MOMENT.', style: TextStyle(color: Color(0xFFC8BBFF), fontSize: 10, letterSpacing: 2, fontWeight: FontWeight.bold)),
        const SizedBox(height: 11),
        const Text('听见属于你的节奏', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
        const SizedBox(height: 7),
        const Text('导入本地音乐，开启 MeloWave。', style: TextStyle(color: Colors.white70, fontSize: 12)),
        const SizedBox(height: 12),
        FilledButton.icon(onPressed: importMusic, style: FilledButton.styleFrom(backgroundColor: accent), icon: const Icon(Icons.folder_open, size: 16), label: const Text('选择音乐文件')),
      ])),
      const Icon(Icons.graphic_eq_rounded, size: 95, color: Color(0x66D5C9FF)),
    ]),
  );

  Widget emptyLibrary() => Container(
    width: double.infinity, padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 18),
    decoration: BoxDecoration(color: panel, borderRadius: BorderRadius.circular(15), border: Border.all(color: Colors.white10)),
    child: const Column(children: [
      Icon(Icons.library_music_outlined, size: 40, color: muted),
      SizedBox(height: 11),
      Text('曲库还是空的', style: TextStyle(fontWeight: FontWeight.w600)),
      SizedBox(height: 5),
      Text('点击“导入音乐”，选择设备中的音频文件。', style: TextStyle(color: muted, fontSize: 12)),
    ]),
  );

  Widget trackList() => Container(
    decoration: BoxDecoration(color: panel, borderRadius: BorderRadius.circular(14)),
    child: Column(children: List.generate(tracks.length, (i) {
      final t = tracks[i];
      final active = i == selected;
      return ListTile(
        dense: true,
        leading: Container(width: 36, height: 36, decoration: BoxDecoration(color: active ? accent.withOpacity(.22) : const Color(0xFF222530), borderRadius: BorderRadius.circular(8)),
          child: Icon(active ? Icons.equalizer_rounded : Icons.music_note_rounded, color: active ? accent : muted, size: 19)),
        title: Text(t.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13, color: active ? const Color(0xFFC6B9FF) : Colors.white)),
        subtitle: const Text('本地文件', style: TextStyle(color: muted, fontSize: 10)),
        trailing: IconButton(icon: const Icon(Icons.play_circle_outline, color: muted), onPressed: () => playAt(i)),
        onTap: () => playAt(i),
      );
    })),
  );

  Widget infoPanel() => Container(
    width: 235, padding: const EdgeInsets.all(18),
    decoration: const BoxDecoration(border: Border(left: BorderSide(color: Colors.white10))),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('播放信息', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
      const SizedBox(height: 20),
      Container(height: 180, width: double.infinity,
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(14), gradient: const LinearGradient(colors: [Color(0xFF33265B), Color(0xFF202431)])),
        child: const Icon(Icons.album_rounded, size: 80, color: Color(0xFFB7A5FF))),
      const SizedBox(height: 16),
      Text(tracks.isEmpty ? '尚未播放歌曲' : tracks[selected].name, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700)),
      const SizedBox(height: 5),
      const Text('本地音乐 · MeloWave', style: TextStyle(color: muted, fontSize: 11)),
      const SizedBox(height: 28),
      const Center(child: Text('歌词显示区域', style: TextStyle(color: muted, fontSize: 12))),
      const SizedBox(height: 10),
      const Text('后续版本将支持 LRC 同步歌词与桌面歌词。', textAlign: TextAlign.center, style: TextStyle(color: muted, fontSize: 10, height: 1.6)),
    ]),
  );

  Widget bottomPlayer() => Container(
    height: 86, padding: const EdgeInsets.symmetric(horizontal: 18),
    decoration: const BoxDecoration(color: panel, border: Border(top: BorderSide(color: Colors.white10))),
    child: Row(children: [
      const Icon(Icons.album_rounded, color: accent, size: 35),
      const SizedBox(width: 9),
      SizedBox(width: 150, child: Text(tracks.isEmpty ? '选择一首歌曲' : tracks[selected].name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600))),
      const Spacer(),
      IconButton(onPressed: () { shuffle = !shuffle; player.setShuffleModeEnabled(shuffle); setState(() {}); }, icon: Icon(Icons.shuffle, color: shuffle ? accent : muted, size: 18)),
      IconButton(onPressed: tracks.isEmpty ? null : player.seekToPrevious, icon: const Icon(Icons.skip_previous_rounded, size: 26)),
      Container(width: 41, height: 41, decoration: const BoxDecoration(color: accent, shape: BoxShape.circle),
        child: StreamBuilder<PlayerState>(stream: player.playerStateStream, builder: (context, snap) {
          final playing = snap.data?.playing ?? false;
          return IconButton(onPressed: tracks.isEmpty ? importMusic : () async {
            if (playing) { await player.pause(); } else { if (player.sequence.isEmpty) await loadPlaylist(); await player.play(); }
          }, icon: Icon(playing ? Icons.pause_rounded : Icons.play_arrow_rounded, color: Colors.white, size: 24));
        })),
      IconButton(onPressed: tracks.isEmpty ? null : player.seekToNext, icon: const Icon(Icons.skip_next_rounded, size: 26)),
      IconButton(onPressed: () { loopMode = loopMode == LoopMode.off ? LoopMode.all : loopMode == LoopMode.all ? LoopMode.one : LoopMode.off; player.setLoopMode(loopMode); setState(() {}); },
        icon: Icon(loopMode == LoopMode.one ? Icons.repeat_one : Icons.repeat, color: loopMode == LoopMode.off ? muted : accent, size: 18)),
      const Spacer(),
      StreamBuilder<Duration>(stream: player.positionStream, builder: (context, pos) {
        final position = pos.data ?? Duration.zero;
        return StreamBuilder<Duration?>(stream: player.durationStream, builder: (context, dur) {
          final duration = dur.data ?? Duration.zero;
          final max = duration.inMilliseconds.toDouble().clamp(1.0, double.infinity).toDouble();
          return SizedBox(width: 220, child: Row(children: [
            Text(time(position), style: const TextStyle(color: muted, fontSize: 10)),
            Expanded(child: Slider(value: position.inMilliseconds.toDouble().clamp(0.0, max).toDouble(), max: max, activeColor: accent, inactiveColor: const Color(0xFF303341),
              onChanged: duration == Duration.zero ? null : (v) => player.seek(Duration(milliseconds: v.round())))),
            Text(time(duration), style: const TextStyle(color: muted, fontSize: 10)),
          ]));
        });
      }),
      const SizedBox(width: 8),
      const Icon(Icons.volume_up_outlined, color: muted, size: 18),
      SizedBox(width: 75, child: Slider(value: .75, activeColor: accent, inactiveColor: const Color(0xFF303341), onChanged: (v) => player.setVolume(v))),
    ]),
  );
}

import 'dart:io';

void main(List<String> args) {
  if (args.isNotEmpty) {
    final f = File(args[0]);
    final lines = f.readAsLinesSync();
    for (var i = 0; i < lines.length; i++) {
      if (lines[i].contains('Colors.')) {
        print('${i + 1}: ${lines[i].trim()}');
      }
    }
    return;
  }
  final files =
      Directory('lib').listSync(recursive: true).whereType<File>().where((f) {
    final p = f.path.replaceAll(r'\', '/');
    return p.endsWith('.dart') &&
        !p.contains('lib/ui/tokens/') &&
        !p.endsWith('lib/core/juice.dart');
  });

  final list = <MapEntry<String, int>>[];
  for (final f in files) {
    final c = RegExp(r'Colors\.').allMatches(f.readAsStringSync()).length;
    if (c > 0) list.add(MapEntry(f.path.replaceAll(r'\', '/'), c));
  }
  list.sort((a, b) => b.value.compareTo(a.value));
  print('Total Colors: ${list.fold<int>(0, (sum, e) => sum + e.value)}');
  for (final e in list.take(25)) {
    print('${e.value.toString().padLeft(4)} ${e.key}');
  }
}

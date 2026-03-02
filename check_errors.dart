import 'dart:io';

void main() async {
  final result = await Process.run('flutter', ['analyze', '--machine'], runInShell: true);
  final lines = result.stdout.toString().split('\n');
  final errors = <String>[];
  
  for (final line in lines) {
    if (line.trim().isEmpty) continue;
    final parts = line.split('|');
    if (parts.length > 7 && (parts[0].contains('error') || parts[0].contains('warning'))) {
      final severity = parts[0];
      final type = parts[1];
      final name = parts[2];
      final file = parts[3];
      final lineNum = parts[4];
      final col = parts[5];
      final message = parts[7];
      if (severity.contains('error')) {
        errors.add('ERROR: $file:$lineNum:$col - $message');
      }
    }
  }
  
  if (errors.isEmpty) {
    print('No errors found!');
  } else {
    for (var e in errors) {
      print(e);
    }
  }
}

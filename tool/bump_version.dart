import 'dart:io';

/// Bumps major (default) or minor version in pubspec.yaml, resets patch to 0,
/// and sets build number to (total git commits + 1) so upgrades never regress.
///
/// Usage:
///   `dart run tool/bump_version.dart`            # 1.0.x -> 2.0.0+`<next_build>`
///   `dart run tool/bump_version.dart minor`      # 1.0.x -> 1.1.0+`<next_build>`
///   `dart run tool/bump_version.dart --commit`   # also stages & commits
void main(List<String> args) {
  final isMinor = args.contains('minor');
  final shouldCommit = args.contains('--commit');

  final pubspecFile = File('pubspec.yaml');
  if (!pubspecFile.existsSync()) {
    stderr.writeln('Error: pubspec.yaml not found in current directory.');
    exit(1);
  }

  final content = pubspecFile.readAsStringSync();
  final match = RegExp(
    r'^version:\s*(\d+)\.(\d+)\.(\d+)(?:\+(\d+))?\s*$',
    multiLine: true,
  ).firstMatch(content);
  if (match == null) {
    stderr.writeln('Error: could not parse version line in pubspec.yaml.');
    exit(1);
  }

  final major = int.parse(match.group(1)!);
  final minor = int.parse(match.group(2)!);

  final gitCountRes = Process.runSync('git', ['rev-list', '--count', 'HEAD']);
  final commitCount = gitCountRes.exitCode == 0
      ? (int.tryParse(gitCountRes.stdout.toString().trim()) ?? 0)
      : 0;
  final nextBuild = commitCount + 1;

  final nextMajor = isMinor ? major : major + 1;
  final nextMinor = isMinor ? minor + 1 : 0;
  final nextVersion = '$nextMajor.$nextMinor.0+$nextBuild';

  final updated = content.replaceRange(
    match.start,
    match.end,
    'version: $nextVersion',
  );
  pubspecFile.writeAsStringSync(updated);
  stdout.writeln('Updated pubspec.yaml -> version: $nextVersion');

  if (shouldCommit) {
    final addRes = Process.runSync('git', ['add', 'pubspec.yaml']);
    if (addRes.exitCode != 0) {
      stderr.writeln(addRes.stderr);
      exit(addRes.exitCode);
    }
    final tagLabel = 'v$nextMajor.$nextMinor.0';
    final commitRes = Process.runSync('git', [
      'commit',
      '-m',
      'chore: bump version to $tagLabel',
    ]);
    if (commitRes.exitCode != 0) {
      stderr.writeln(commitRes.stderr);
      exit(commitRes.exitCode);
    }
    stdout.writeln('Committed: chore: bump version to $tagLabel');
    stdout.writeln('Run `git push` to trigger CI build for $tagLabel.');
  } else {
    stdout.writeln(
      'Next: git add pubspec.yaml && git commit -m "chore: bump version to v$nextMajor.$nextMinor.0" && git push',
    );
  }
}

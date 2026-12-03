import 'dart:io';

import 'package:perf_tool/perf_tool.dart';

Future<void> main(List<String> args) async {
  final code = await runPerfCli(args);
  await stdout.flush();
  await stderr.flush();
  exit(code);
}

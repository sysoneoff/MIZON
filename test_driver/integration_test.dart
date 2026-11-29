import 'dart:convert';
import 'dart:io';
import 'package:integration_test/integration_test_driver.dart';

Future<void> main() async {
  await integrationDriver(
    responseDataCallback: (data) async {
      final directory = Directory('evidence');
      await directory.create(recursive: true);
      await File(
        '${directory.path}/device-integration.json',
      ).writeAsString(const JsonEncoder.withIndent('  ').convert(data));
    },
  );
}

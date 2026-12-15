import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Taşma testleri gerçek harf genişlikleriyle yapılsın diye yazı tiplerini yükler.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  TestWidgetsFlutterBinding.ensureInitialized();
  for (final (family, files) in const [
    ('Baloo2', ['Baloo2-600', 'Baloo2-700']),
    ('Nunito', ['Nunito-500', 'Nunito-700', 'Nunito-800']),
  ]) {
    final loader = FontLoader(family);
    for (final f in files) {
      loader.addFont(
        File(
          'assets/fonts/$f.ttf',
        ).readAsBytes().then((b) => ByteData.sublistView(b)),
      );
    }
    await loader.load();
  }
  await testMain();
}

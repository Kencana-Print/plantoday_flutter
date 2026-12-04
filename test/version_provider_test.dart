import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:plantoday_flutter/providers/version_provider.dart';

class _BakedVersionNotifier extends VersionNotifier {
  int checks = 0;

  @override
  String get bakedVersion => '9.8.7+65';

  @override
  Future<void> checkForUpdate({bool force = false}) async => checks++;
}

void main() {
  testWidgets('versi tanam langsung tampil dan pengecekan update berjalan', (
    tester,
  ) async {
    PackageInfo.setMockInitialValues(
      appName: 'PlanToday',
      packageName: 'plantoday_flutter',
      version: '9.8.7',
      buildNumber: '65',
      buildSignature: '',
    );
    final notifier = _BakedVersionNotifier();
    final container = ProviderContainer(
      overrides: [versionProvider.overrideWith(() => notifier)],
    );

    expect(container.read(versionProvider).fullCurrentVersion, '9.8.7+65');
    await tester.pump();
    expect(notifier.checks, 1);

    await tester.pump(const Duration(minutes: 5));
    expect(notifier.checks, 2);
    container.dispose();
  });
}

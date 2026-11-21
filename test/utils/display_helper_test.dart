import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:obs_blade/utils/display_helper.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const MethodChannel channel = MethodChannel('com.oblynx.app/display');
  final List<MethodCall> log = <MethodCall>[];

  setUp(() {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    log.clear();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (MethodCall methodCall) async {
          log.add(methodCall);
          switch (methodCall.method) {
            case 'setHighRefreshRate':
              return true;
            case 'getRefreshRateInfo':
              return {
                'currentRefreshRate': 120.0,
                'maxRefreshRate': 120.0,
                'supportedRates': [60.0, 90.0, 120.0],
              };
            default:
              return null;
          }
        });
  });

  tearDown(() {
    debugDefaultTargetPlatformOverride = null;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  test('setHighRefreshRate sends enabled argument across channel', () async {
    final result = await DisplayHelper.setHighRefreshRate(true);
    expect(result, isTrue);
    expect(log, hasLength(1));
    expect(log.first.method, 'setHighRefreshRate');
    expect(log.first.arguments, {'enabled': true});
  });

  test('setHighRefreshRate with false passes false argument', () async {
    final result = await DisplayHelper.setHighRefreshRate(false);
    expect(result, isTrue);
    expect(log, hasLength(1));
    expect(log.first.method, 'setHighRefreshRate');
    expect(log.first.arguments, {'enabled': false});
  });

  test('getRefreshRateInfo queries platform and returns map', () async {
    final info = await DisplayHelper.getRefreshRateInfo();
    expect(info, isNotNull);
    expect(info!['currentRefreshRate'], 120.0);
    expect(info['maxRefreshRate'], 120.0);
    expect(info['supportedRates'], [60.0, 90.0, 120.0]);
  });
}

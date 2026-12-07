import 'dart:async';

import 'package:bhakti/features/notifications/data/voice_service.dart';
import 'package:flutter_test/flutter_test.dart';

class _Audio implements AudioPlayback {
  _Audio({this.fail = false});

  bool fail;
  final Completer<void> gate = Completer<void>();
  bool hold = false;
  final played = <String>[];

  @override
  Future<void> playUrl(String url) async {
    played.add(url);
    if (hold) await gate.future;
    if (fail) throw StateError('network');
  }

  @override
  Future<void> stop() async {
    if (!gate.isCompleted) gate.complete();
  }
}

class _Device implements DeviceSpeaker {
  _Device([this.status = VoiceStatus.done]);

  final VoiceStatus status;
  final spoken = <String>[];

  @override
  Future<VoiceStatus> speak(String text, {required String lang}) async {
    spoken.add(text);
    return status;
  }

  @override
  Future<void> stop() async {}
}

void main() {
  const url = 'https://audio.test/a.mp3';

  test('server audio is played and the device voice stays silent', () async {
    final audio = _Audio();
    final device = _Device();
    final r = await CompositeVoiceService(
      audio: audio,
      device: device,
    ).speak('text', lang: 'mr', audioUrl: url);
    expect(r.source, VoiceSource.server);
    expect(audio.played, [url]);
    expect(device.spoken, isEmpty);
  });

  test('no server audio: device voice reads the text', () async {
    final device = _Device();
    final r = await CompositeVoiceService(
      audio: _Audio(),
      device: device,
    ).speak('text', lang: 'mr');
    expect(r.source, VoiceSource.device);
    expect(device.spoken, ['text']);
  });

  test(
    'server audio fails (offline): falls back to the device voice',
    () async {
      final device = _Device();
      final r = await CompositeVoiceService(
        audio: _Audio(fail: true),
        device: device,
      ).speak('text', lang: 'mr', audioUrl: url);
      expect(r.source, VoiceSource.device);
      expect(device.spoken, ['text']);
    },
  );

  test('fallback reports a missing device voice', () async {
    final r = await CompositeVoiceService(
      audio: _Audio(fail: true),
      device: _Device(VoiceStatus.languageMissing),
    ).speak('text', lang: 'mr', audioUrl: url);
    expect(r.status, VoiceStatus.languageMissing);
  });

  test('Stop during server audio does not start the device voice', () async {
    final audio = _Audio(fail: true)..hold = true;
    final device = _Device();
    final svc = CompositeVoiceService(audio: audio, device: device);
    final pending = svc.speak('text', lang: 'mr', audioUrl: url);
    await Future<void>.delayed(Duration.zero);
    await svc.stop();
    await pending;
    expect(device.spoken, isEmpty);
  });
}

import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_application_1/services/intent_parser.dart';

void main() {
  group('parseUserTextToIntent', () {
    final now = DateTime(2026, 1, 20, 10, 0); // Tuesday

    test('tomorrow 3pm meeting -> event with tomorrow 15:00', () {
      final intent = parseUserTextToIntent('tomorrow 3pm meeting', now);
      expect(intent.kind, ItemKind.event);
      expect(intent.startLocal, DateTime(now.year, now.month, now.day + 1, 15, 0));
    });

    test('明天下午3点 开会 -> event with tomorrow 15:00', () {
      final intent = parseUserTextToIntent('明天下午3点 开会', now);
      expect(intent.kind, ItemKind.event);
      expect(intent.startLocal, DateTime(now.year, now.month, now.day + 1, 15, 0));
    });

    test('周一 10:00 会议 -> event on next Monday 10:00', () {
      final intent = parseUserTextToIntent('周一 10:00 会议', now);
      expect(intent.kind, ItemKind.event);
      expect(intent.startLocal?.weekday, DateTime.monday);
      expect(intent.startLocal?.hour, 10);
      expect(intent.startLocal!.isAfter(now), isTrue);
    });

    test('3月12日 15:00 约见 -> event this year or next', () {
      final intent = parseUserTextToIntent('3月12日 15:00 约见', now);
      expect(intent.kind, ItemKind.event);
      expect(intent.startLocal?.month, 3);
      expect(intent.startLocal?.day, 12);
      expect(intent.startLocal?.hour, 15);
    });

    test('今天买牛奶 -> task with optional today date', () {
      final intent = parseUserTextToIntent('今天买牛奶', now);
      expect(intent.kind, ItemKind.task);
      expect(intent.startLocal?.year, now.year);
    });

    test('15:30 提醒我提交报告 -> task tomorrow if time passed', () {
      final lateNow = DateTime(now.year, now.month, now.day, 16, 0);
      final intent = parseUserTextToIntent('15:30 提醒我提交报告', lateNow);
      expect(intent.kind, ItemKind.task);
      expect(intent.startLocal, DateTime(now.year, now.month, now.day + 1, 15, 30));
    });
  });
}

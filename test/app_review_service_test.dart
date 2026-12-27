import 'package:flutter_test/flutter_test.dart';
import 'package:skins_pg2_flutter/data/services/app_review_service.dart';

void main() {
  group('AppReviewService eligibility rules', () {
    final service = AppReviewService();

    test('allows prompt when no prior prompts exist', () {
      expect(
        service.isEligibleForPrompt(
          promptTimestampsMs: const [],
          now: DateTime(2026, 12, 27),
        ),
        isTrue,
      );
    });

    test('blocks prompt during 120-day cooldown', () {
      final now = DateTime(2026, 12, 27);
      final recentPrompt = now.subtract(const Duration(days: 30)).millisecondsSinceEpoch;
      expect(
        service.isEligibleForPrompt(
          promptTimestampsMs: [recentPrompt],
          now: now,
        ),
        isFalse,
      );
    });

    test('allows prompt after 120-day cooldown when under 3/year cap', () {
      final now = DateTime(2026, 12, 27);
      final oldPrompt = now.subtract(const Duration(days: 130)).millisecondsSinceEpoch;
      expect(
        service.isEligibleForPrompt(
          promptTimestampsMs: [oldPrompt],
          now: now,
        ),
        isTrue,
      );
    });

    test('blocks prompt when 3 prompts already shown in the last 365 days', () {
      final now = DateTime(2026, 12, 27);
      final prompts = [
        now.subtract(const Duration(days: 360)).millisecondsSinceEpoch,
        now.subtract(const Duration(days: 250)).millisecondsSinceEpoch,
        now.subtract(const Duration(days: 130)).millisecondsSinceEpoch,
      ];
      expect(
        service.isEligibleForPrompt(
          promptTimestampsMs: prompts,
          now: now,
        ),
        isFalse,
      );
    });
  });
}

import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:in_app_review/in_app_review.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// App Store-compliant rating & review service using Apple's native
/// `SKStoreReviewController` (via `in_app_review`).
///
/// Follows Apple App Store Review Guidelines (no review gating, no custom
/// pre-screen popup, no incentives, max 3 prompts per 365 days).
class AppReviewService {
  AppReviewService({
    InAppReview? inAppReview,
    DateTime Function()? clock,
  })  : _inAppReview = inAppReview ?? InAppReview.instance,
        _clock = clock ?? DateTime.now;

  static const String appStoreId = '6852786946';

  static const int minLaunchesBeforePrompt = 3;
  static const int cooldownDays = 120;
  static const int maxPromptsPerYear = 3;

  static const _kLaunchCountKey = 'grau_review_launch_count';
  static const _kPromptTimestampsKey = 'grau_review_prompt_timestamps';

  final InAppReview _inAppReview;
  final DateTime Function() _clock;

  bool get _isSupportedPlatform =>
      !kIsWeb && (Platform.isIOS || Platform.isAndroid || Platform.isMacOS);

  /// Records an app launch and requests the native review dialog only when
  /// eligible (launch >= 3, cooldown elapsed, < 3 prompts in last 365 days).
  Future<bool> recordLaunchAndMaybeRequestReview() async {
    final prefs = await SharedPreferences.getInstance();
    final launches = (prefs.getInt(_kLaunchCountKey) ?? 0) + 1;
    await prefs.setInt(_kLaunchCountKey, launches);

    if (launches < minLaunchesBeforePrompt) return false;
    return _maybeRequestNativeReview(prefs);
  }

  /// Triggers a review eligibility check after a positive completed action
  /// (such as finishing a skin download). Still respects cooldown & annual cap.
  Future<bool> maybeRequestReviewAfterAction() async {
    final prefs = await SharedPreferences.getInstance();
    final launches = prefs.getInt(_kLaunchCountKey) ?? 0;
    if (launches < 2) return false;
    return _maybeRequestNativeReview(prefs);
  }

  /// Pure eligibility check (also used directly in unit tests).
  bool isEligibleForPrompt({
    required List<int> promptTimestampsMs,
    required DateTime now,
  }) {
    final yearAgoMs =
        now.subtract(const Duration(days: 365)).millisecondsSinceEpoch;
    final recent = promptTimestampsMs.where((ts) => ts >= yearAgoMs).toList()
      ..sort();

    if (recent.length >= maxPromptsPerYear) return false;

    if (recent.isNotEmpty) {
      final last = DateTime.fromMillisecondsSinceEpoch(recent.last);
      if (now.difference(last).inDays < cooldownDays) return false;
    }

    return true;
  }

  Future<bool> _maybeRequestNativeReview(SharedPreferences prefs) async {
    final now = _clock();
    final raw = prefs.getStringList(_kPromptTimestampsKey) ?? const [];
    final timestamps = raw
        .map(int.tryParse)
        .whereType<int>()
        .toList();

    if (!isEligibleForPrompt(promptTimestampsMs: timestamps, now: now)) {
      return false;
    }

    if (!_isSupportedPlatform) return false;

    try {
      final available = await _inAppReview.isAvailable();
      if (!available) return false;

      await _inAppReview.requestReview();

      final yearAgoMs =
          now.subtract(const Duration(days: 365)).millisecondsSinceEpoch;
      final updated = [
        ...timestamps.where((ts) => ts >= yearAgoMs),
        now.millisecondsSinceEpoch,
      ];
      await prefs.setStringList(
        _kPromptTimestampsKey,
        updated.map((e) => e.toString()).toList(),
      );
      return true;
    } catch (e) {
      debugPrint('AppReviewService.requestReview error: $e');
      return false;
    }
  }

  /// Opens the official App Store review page for a manual user tap.
  Future<void> openStoreListing() async {
    if (!_isSupportedPlatform) return;
    try {
      await _inAppReview.openStoreListing(appStoreId: appStoreId);
    } catch (e) {
      debugPrint('AppReviewService.openStoreListing error: $e');
    }
  }
}

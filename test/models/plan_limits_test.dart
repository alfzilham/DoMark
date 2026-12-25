import 'dart:convert';
import 'dart:io';

import 'package:domark/models/plan_limits.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('batas Dart sama dengan web/src/data/plans.json', () {
    final json =
        jsonDecode(File('web/src/data/plans.json').readAsStringSync())
            as Map<String, dynamic>;
    expect(json['offlineEntitlementDays'], kOfflineEntitlement.inDays);
    expect(json['guest']['totalFiles'], PlanLimits.guest.totalFiles);
    expect(json['guest']['maxFileMb'], PlanLimits.guest.maxFileMb);
    for (final limits in [PlanLimits.free, PlanLimits.plus, PlanLimits.pro]) {
      final plan = json[limits.tier.name] as Map<String, dynamic>;
      expect(plan['maxFileMb'], limits.maxFileMb, reason: limits.tier.name);
      expect(
        plan['dailyFiles'] ?? kUnlimitedFiles,
        limits.dailyFiles,
        reason: limits.tier.name,
      );
    }
  });
}

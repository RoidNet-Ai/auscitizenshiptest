import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'purchase_service.dart';

/// Returns true when the Pro feature may be used. Otherwise opens the paywall.
bool requirePro(BuildContext context, WidgetRef ref) {
  if (ref.read(unlockedProvider)) return true;
  context.push('/paywall');
  return false;
}

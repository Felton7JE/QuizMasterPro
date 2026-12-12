import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

/// Utilitário de acessibilidade para anúncios via TalkBack no Android.
class AccessibilityUtils {
  static void announce(BuildContext context, String message) {
    final text = message.trim();
    if (text.isEmpty) return;
    if (MediaQuery.maybeSupportsAnnounceOf(context) == false) return;
    final view = View.maybeOf(context);
    if (view == null) return;
    SemanticsService.sendAnnouncement(view, text, TextDirection.ltr);
  }
}

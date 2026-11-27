import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// Lightweight, non-blocking feedback messages.
abstract final class AppToast {
  static void show(String message) => _show(message, isError: false);
  static void error(String message) => _show(message, isError: true);

  static void _show(String message, {required bool isError}) {
    if (Get.context == null) return;
    Get.closeCurrentSnackbar();
    Get.rawSnackbar(
      messageText: Text(
        message,
        style: const TextStyle(color: Colors.white, fontSize: 14),
      ),
      icon: Icon(
        isError
            ? Icons.error_outline_rounded
            : Icons.check_circle_outline_rounded,
        color: isError ? const Color(0xFFFF6B6B) : const Color(0xFF6FCF7C),
      ),
      backgroundColor: const Color(0xFF1C1C1E),
      borderRadius: 14,
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 96),
      duration: const Duration(seconds: 2),
      snackPosition: SnackPosition.BOTTOM,
      animationDuration: const Duration(milliseconds: 250),
    );
  }
}

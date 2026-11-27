import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shortnewsbd/Config/Colors.dart';

class CustomSnackBar {
  static void _show({
    required String title,
    required String message,
    required Color backgroundColor,
    required IconData icon,
  }) {
    Get.snackbar(
      title,
      message,
      snackPosition: SnackPosition.TOP,
      backgroundColor: backgroundColor,
      colorText: onBrandColor,
      icon: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: onBrandColor.withValues(alpha: 0.2),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(icon, color: onBrandColor, size: 24),
      ),
      borderRadius: 12,
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      duration: const Duration(seconds: 3),
      isDismissible: true,
      dismissDirection: DismissDirection.horizontal,
      forwardAnimationCurve: Curves.easeOutBack,
      boxShadows: [
        BoxShadow(
          color: backgroundColor.withValues(alpha: 0.3),
          blurRadius: 12,
          offset: const Offset(0, 4),
        ),
      ],
      titleText: Text(
        title,
        style: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.bold,
          color: onBrandColor,
        ),
      ),
      messageText: Text(
        message,
        style: TextStyle(
          fontSize: 14,
          color: onBrandColor.withValues(alpha: 0.95),
        ),
      ),
    );
  }

  static void showSuccess({required String message, String title = "Success"}) {
    _show(
      title: title,
      message: message,
      backgroundColor: successColor,
      icon: Icons.check_circle_rounded,
    );
  }

  static void showError({required String message, String title = "Error"}) {
    _show(
      title: title,
      message: message,
      backgroundColor: errorColor,
      icon: Icons.error_rounded,
    );
  }

  static void showInfo({required String message, String title = "Info"}) {
    _show(
      title: title,
      message: message,
      backgroundColor: infoColor,
      icon: Icons.info_rounded,
    );
  }

  static void showWarning({required String message, String title = "Warning"}) {
    _show(
      title: title,
      message: message,
      backgroundColor: warningColor,
      icon: Icons.warning_rounded,
    );
  }
}

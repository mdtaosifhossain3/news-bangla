import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/utils/bangla_format.dart';
import '../controllers/notification_controller.dart';
import '../navigation/app_nav.dart';
import '../theme/app_palette.dart';

/// Header bell with an unread badge; opens the notification center.
class NotificationBell extends StatelessWidget {
  const NotificationBell({super.key});

  @override
  Widget build(BuildContext context) {
    final ctrl = Get.find<NotificationController>();
    final p = context.palette;
    return Obx(() {
      final count = ctrl.unread.value;
      return IconButton(
        tooltip: count > 0 ? '$countটি নতুন নোটিফিকেশন' : 'নোটিফিকেশন',
        onPressed: AppNav.openNotifications,
        icon: Badge(
          isLabelVisible: count > 0,
          backgroundColor: p.danger,
          textColor: Colors.white,
          offset: const Offset(6, -6),
          label: Text(count > 9 ? '৯+' : BanglaFormat.number(count)),
          child: Icon(
            count > 0
                ? Icons.notifications_rounded
                : Icons.notifications_none_rounded,
            color: p.ink,
            size: 26,
          ),
        ),
      );
    });
  }
}

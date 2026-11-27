import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../controllers/library_controller.dart';
import '../../navigation/app_nav.dart';
import '../../widgets/article_cards.dart';
import '../../widgets/common.dart';

class HistoryPage extends StatelessWidget {
  const HistoryPage({super.key});

  @override
  Widget build(BuildContext context) {
    final lib = Get.find<LibraryController>();
    return Scaffold(
      appBar: AppBar(
        title: const Text('পড়ার ইতিহাস'),
        actions: [
          Obx(
            () => lib.history.isEmpty
                ? const SizedBox.shrink()
                : TextButton(
                    onPressed: () => _confirmClear(context, lib),
                    child: const Text('মুছুন'),
                  ),
          ),
        ],
      ),
      body: Obx(() {
        final items = lib.history.toList();
        if (items.isEmpty) {
          return const StateMessage(
            icon: Icons.history_rounded,
            title: 'ইতিহাস খালি',
            message: 'যে খবরগুলো পড়বেন সেগুলো এখানে দেখাবে',
          );
        }
        return ListView.builder(
          padding: EdgeInsets.only(
            bottom: MediaQuery.paddingOf(context).bottom + 16,
          ),
          itemCount: items.length,
          itemBuilder: (_, i) => CompactArticleTile(
            key: ValueKey(items[i].id),
            article: items[i],
            onTap: () => AppNav.openArticle(items[i]),
          ),
        );
      }),
    );
  }

  Future<void> _confirmClear(
    BuildContext context,
    LibraryController lib,
  ) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('ইতিহাস মুছবেন?'),
        content: const Text('পড়ার সম্পূর্ণ ইতিহাস মুছে যাবে।'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('না'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('মুছুন'),
          ),
        ],
      ),
    );
    if (ok == true) lib.clearHistory();
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'media_in_progress_shelf.dart';

class MangaInProgressShelf extends ConsumerWidget {
  const MangaInProgressShelf({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      const MediaInProgressShelf(isManga: true);
}

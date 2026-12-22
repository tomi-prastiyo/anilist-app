import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'media_in_progress_shelf.dart';

class AnimeInProgressShelf extends ConsumerWidget {
  const AnimeInProgressShelf({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      const MediaInProgressShelf(isManga: false);
}

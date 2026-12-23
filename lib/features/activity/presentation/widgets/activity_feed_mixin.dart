import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/activity_repository.dart';
import 'activity_actions.dart';

/// Shared state, mutations, and cross-screen sync listeners for Activity feeds.
mixin ActivityFeedMixin<T extends ConsumerStatefulWidget> on ConsumerState<T> {
  List<Map<String, dynamic>> activities = [];
  final Set<int> togglingLikeIds = {};
  final Set<int> togglingSubIds = {};
  int lastSeenMutationRev = 0;

  void initActivityFeedSync() {
    lastSeenMutationRev = ref.read(activityMutatedRevisionProvider);
  }

  void registerActivitySyncListeners({
    required VoidCallback onExternalMutation,
  }) {
    ref.listen<({int id, bool isLiked, int likeCount})?>(
      activityLikeSyncProvider,
      (_, next) {
        if (next == null || !mounted) return;
        final idx = activities.indexWhere((a) => a['id'] == next.id);
        if (idx != -1 &&
            (activities[idx]['isLiked'] != next.isLiked ||
                activities[idx]['likeCount'] != next.likeCount)) {
          setState(() {
            activities[idx]['isLiked'] = next.isLiked;
            activities[idx]['likeCount'] = next.likeCount;
          });
        }
      },
    );

    ref.listen<({int id, bool isSubscribed})?>(
      activitySubscriptionSyncProvider,
      (_, next) {
        if (next == null || !mounted) return;
        final idx = activities.indexWhere((a) => a['id'] == next.id);
        if (idx != -1 && activities[idx]['isSubscribed'] != next.isSubscribed) {
          setState(() {
            activities[idx]['isSubscribed'] = next.isSubscribed;
          });
        }
      },
    );

    ref.listen<int>(activityMutatedRevisionProvider, (_, next) {
      if (!mounted || next == lastSeenMutationRev) return;
      lastSeenMutationRev = next;
      onExternalMutation();
    });
  }

  Future<void> deleteActivityAt(int index) async {
    final activity = activities[index];
    final id = activity['id'] as int?;
    if (id == null) return;

    await ActivityActions.confirmAndDelete(
      context: context,
      ref: ref,
      activityId: id,
      isMounted: () => mounted,
      onOptimisticRemove: () {
        lastSeenMutationRev = ref.read(activityMutatedRevisionProvider) + 1;
        setState(() => activities.removeAt(index));
      },
      onRevert: () => setState(
        () => activities.insert(index.clamp(0, activities.length), activity),
      ),
    );
  }

  Future<void> toggleLikeAt(int index) async {
    final activity = activities[index];
    await ActivityActions.toggleLike(
      context: context,
      ref: ref,
      activity: activity,
      inFlightIds: togglingLikeIds,
      isMounted: () => mounted,
      applyUpdate: (isLiked, likeCount) {
        setState(() {
          activity['isLiked'] = isLiked;
          activity['likeCount'] = likeCount;
        });
      },
    );
  }

  Future<void> toggleSubscriptionAt(int index) async {
    final activity = activities[index];
    await ActivityActions.toggleSubscription(
      context: context,
      ref: ref,
      activity: activity,
      inFlightIds: togglingSubIds,
      isMounted: () => mounted,
      applyUpdate: (isSubscribed) {
        setState(() {
          activity['isSubscribed'] = isSubscribed;
        });
      },
    );
  }

  Future<void> openCreateStatus({
    required Color accentColor,
    required String? activeActivityType,
    required VoidCallback onSwitchToTextAndReload,
  }) async {
    final created = await ActivityActions.openComposer(
      context: context,
      ref: ref,
      accentColor: accentColor,
    );
    if (created == null || !mounted) return;
    lastSeenMutationRev = ref.read(activityMutatedRevisionProvider);
    if (activeActivityType == null || activeActivityType == 'TEXT') {
      setState(() {
        activities.insert(0, created);
      });
    } else {
      onSwitchToTextAndReload();
    }
  }

  Future<void> openEditStatusAt(int index, Color accentColor) async {
    final activity = activities[index];
    final id = activity['id'] as int?;
    if (id == null) return;
    final updated = await ActivityActions.openComposer(
      context: context,
      ref: ref,
      accentColor: accentColor,
      initialActivityId: id,
      initialText: activity['text'] as String? ?? '',
    );
    if (updated == null || !mounted) return;
    lastSeenMutationRev = ref.read(activityMutatedRevisionProvider);
    setState(() {
      activities[index] = {
        ...activity,
        ...updated,
      };
    });
  }
}

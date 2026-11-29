import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_client.dart';

final activityRepositoryProvider = Provider<ActivityRepository>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  return ActivityRepository(apiClient);
});

/// Broadcasts authoritative like/unlike updates between HomeActivityFeed and ActivityScreen.
final activityLikeSyncProvider =
    StateProvider<({int id, bool isLiked, int likeCount})?>((ref) => null);

/// Broadcasts reply-subscription toggles between HomeActivityFeed and ActivityScreen.
final activitySubscriptionSyncProvider =
    StateProvider<({int id, bool isSubscribed})?>((ref) => null);

/// Incremented whenever an activity is created, edited, or deleted so Home and
/// Profile Activity tabs stay synchronized.
final activityMutatedRevisionProvider = StateProvider<int>((ref) => 0);

class ActivityRepository {
  final ApiClient _apiClient;

  ActivityRepository(this._apiClient);

  static const String activityListQuery = r'''
    query ActivityListQuery($page: Int, $userId: Int, $isFollowing: Boolean, $type: ActivityType) {
      Page(page: $page, perPage: 20) {
        pageInfo {
          currentPage
          hasNextPage
        }
        activities(userId: $userId, isFollowing: $isFollowing, type: $type, sort: [ID_DESC]) {
          __typename
          ... on TextActivity {
            id
            text(asHtml: false)
            textHtml: text(asHtml: true)
            replyCount
            likeCount
            isLiked
            isSubscribed
            createdAt
            user {
              id
              name
              avatar {
                medium
              }
            }
            likes {
              id
              name
              avatar {
                medium
              }
              isFollowing
              isFollower
            }
          }
          ... on ListActivity {
            id
            status
            progress
            replyCount
            likeCount
            isLiked
            isSubscribed
            createdAt
            user {
              id
              name
              avatar {
                medium
              }
            }
            media {
              id
              type
              format
              isAdult
              title {
                userPreferred
                romaji
                english
                native
              }
              bannerImage
              coverImage {
                medium
                large
              }
            }
            likes {
              id
              name
              avatar {
                medium
              }
              isFollowing
              isFollower
            }
          }
        }
      }
    }
  ''';

  static const String saveTextActivityMutation = r'''
    mutation SaveTextActivityMutation($id: Int, $text: String) {
      SaveTextActivity(id: $id, text: $text) {
        __typename
        id
        text(asHtml: false)
        textHtml: text(asHtml: true)
        replyCount
        likeCount
        isLiked
        isSubscribed
        createdAt
        user {
          id
          name
          avatar {
            medium
          }
        }
        likes {
          id
          name
          avatar {
            medium
          }
          isFollowing
          isFollower
        }
      }
    }
  ''';

  static const String toggleActivitySubscriptionMutation = r'''
    mutation ToggleActivitySubscriptionMutation($activityId: Int, $subscribe: Boolean) {
      ToggleActivitySubscription(activityId: $activityId, subscribe: $subscribe) {
        __typename
        ... on TextActivity {
          id
          isSubscribed
        }
        ... on ListActivity {
          id
          isSubscribed
        }
        ... on MessageActivity {
          id
          isSubscribed
        }
      }
    }
  ''';

  static const String activityRepliesQuery = r'''
    query ActivityRepliesQuery($activityId: Int, $page: Int) {
      Page(page: $page, perPage: 25) {
        pageInfo {
          total
          hasNextPage
          currentPage
        }
        activityReplies(activityId: $activityId) {
          id
          text(asHtml: false)
          likeCount
          isLiked
          createdAt
          user {
            id
            name
            avatar {
              medium
            }
          }
        }
      }
    }
  ''';

  static const String saveActivityReplyMutation = r'''
    mutation SaveActivityReplyMutation($activityId: Int, $text: String) {
      SaveActivityReply(activityId: $activityId, text: $text) {
        id
        text(asHtml: false)
        likeCount
        isLiked
        createdAt
        user {
          id
          name
          avatar {
            medium
          }
        }
      }
    }
  ''';

  static const String toggleLikeMutation = r'''
    mutation ToggleLikeMutation($id: Int, $type: LikeableType) {
      ToggleLikeV2(id: $id, type: $type) {
        __typename
        ... on ListActivity {
          id
          likeCount
          isLiked
        }
        ... on TextActivity {
          id
          likeCount
          isLiked
        }
        ... on MessageActivity {
          id
          likeCount
          isLiked
        }
        ... on ActivityReply {
          id
          likeCount
          isLiked
        }
      }
    }
  ''';

  static const String activityDetailQuery = r'''
    query ActivityDetailQuery($id: Int) {
      Activity(id: $id) {
        __typename
        ... on ListActivity {
          id
          status
          progress
          createdAt
          replyCount
          likeCount
          isLiked
          isSubscribed
          user {
            id
            name
            avatar {
              medium
            }
          }
          media {
            id
            type
            format
            title {
              userPreferred
              romaji
              english
              native
            }
            coverImage {
              medium
              large
            }
          }
          likes {
            id
            name
            avatar {
              medium
            }
            isFollowing
            isFollower
          }
        }
        ... on TextActivity {
          id
          text(asHtml: false)
          textHtml: text(asHtml: true)
          createdAt
          replyCount
          likeCount
          isLiked
          isSubscribed
          user {
            id
            name
            avatar {
              medium
            }
          }
          likes {
            id
            name
            avatar {
              medium
            }
            isFollowing
            isFollower
          }
        }
      }
    }
  ''';

  static const String deleteActivityMutation = r'''
    mutation DeleteActivity($id: Int) {
      DeleteActivity(id: $id) {
        deleted
      }
    }
  ''';

  Future<Map<String, dynamic>> fetchActivities({
    required int page,
    int? userId,
    bool? isFollowing,
    String? activityType,
    bool includeAdult = false,
  }) async {
    final variables = <String, dynamic>{
      'page': page,
    };
    if (userId != null && userId > 0) {
      variables['userId'] = userId;
    } else if (isFollowing != null) {
      variables['isFollowing'] = isFollowing;
    }
    if (activityType != null && activityType.isNotEmpty) {
      variables['type'] = activityType;
    }

    final response = await _apiClient.postGraphQL(
      query: activityListQuery,
      variables: variables,
    );
    final pageData = response['Page'] as Map<String, dynamic>? ?? {};
    if (includeAdult) return pageData;

    final rawList = (pageData['activities'] as List?)?.cast<Map<String, dynamic>>();
    if (rawList == null) return pageData;
    final filtered = rawList
        .where((a) => (a['media'] as Map<String, dynamic>?)?['isAdult'] != true)
        .toList();
    return {
      ...pageData,
      'activities': filtered,
    };
  }

  Future<Map<String, dynamic>> saveTextActivity({
    int? id,
    required String text,
  }) async {
    final variables = <String, dynamic>{'text': text};
    if (id != null) variables['id'] = id;
    final response = await _apiClient.postGraphQL(
      query: saveTextActivityMutation,
      variables: variables,
    );
    return response['SaveTextActivity'] as Map<String, dynamic>? ?? {};
  }

  Future<bool?> toggleActivitySubscription({
    required int activityId,
    required bool subscribe,
  }) async {
    final response = await _apiClient.postGraphQL(
      query: toggleActivitySubscriptionMutation,
      variables: {
        'activityId': activityId,
        'subscribe': subscribe,
      },
    );
    return response['ToggleActivitySubscription']?['isSubscribed'] as bool?;
  }

  Future<Map<String, dynamic>?> toggleLike(int activityId) async {
    final response = await _apiClient.postGraphQL(
      query: toggleLikeMutation,
      variables: {
        'id': activityId,
        'type': 'ACTIVITY',
      },
    );
    return response['ToggleLikeV2'] as Map<String, dynamic>?;
  }

  Future<bool> deleteActivity(int activityId) async {
    final response = await _apiClient.postGraphQL(
      query: deleteActivityMutation,
      variables: {'id': activityId},
    );
    return response['DeleteActivity']?['deleted'] as bool? ?? false;
  }

  Future<Map<String, dynamic>> fetchActivityReplies({
    required int activityId,
    int page = 1,
  }) async {
    final response = await _apiClient.postGraphQL(
      query: activityRepliesQuery,
      variables: {
        'activityId': activityId,
        'page': page,
      },
    );
    return response['Page'] as Map<String, dynamic>? ?? {};
  }

  Future<Map<String, dynamic>> saveActivityReply({
    required int activityId,
    required String text,
  }) async {
    final response = await _apiClient.postGraphQL(
      query: saveActivityReplyMutation,
      variables: {
        'activityId': activityId,
        'text': text,
      },
    );
    return response['SaveActivityReply'] as Map<String, dynamic>? ?? {};
  }

  Future<Map<String, dynamic>?> fetchActivityDetail(int activityId) async {
    final response = await _apiClient.postGraphQL(
      query: activityDetailQuery,
      variables: {'id': activityId},
    );
    return response['Activity'] as Map<String, dynamic>?;
  }

  Future<Map<String, dynamic>?> toggleReplyLike(int replyId) async {
    final response = await _apiClient.postGraphQL(
      query: toggleLikeMutation,
      variables: {
        'id': replyId,
        'type': 'ACTIVITY_REPLY',
      },
    );
    return response['ToggleLikeV2'] as Map<String, dynamic>?;
  }
}

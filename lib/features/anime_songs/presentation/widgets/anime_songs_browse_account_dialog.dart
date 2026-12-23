import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../mal_addon/data/mal_api_client.dart';
import '../../../mal_addon/data/mal_models.dart';
import '../../data/anime_songs_repository.dart';

/// Result returned when the user selects another AniList or MAL account.
class BrowseAccountResult {
  final bool isMal;
  final int? userId;
  final String name;
  final List<MalListEntry> malEntries;

  const BrowseAccountResult({
    required this.isMal,
    this.userId,
    required this.name,
    this.malEntries = const [],
  });
}

/// Dialog allowing users to browse theme songs from another AniList or MAL account.
class BrowseAccountDialog extends StatefulWidget {
  final AnimeSongsRepository songsRepo;
  final MalApiClient malClient;

  const BrowseAccountDialog({
    super.key,
    required this.songsRepo,
    required this.malClient,
  });

  @override
  State<BrowseAccountDialog> createState() => _BrowseAccountDialogState();
}

class _BrowseAccountDialogState extends State<BrowseAccountDialog> {
  static const Color _malBlue = Color(0xFF2E51A2);
  final TextEditingController _controller = TextEditingController();
  bool _useMal = false;
  bool _isLookingUp = false;
  String? _errorMsg;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final username = _controller.text.trim();
    if (username.isEmpty) {
      setState(() {
        _errorMsg = _useMal
            ? 'Enter a MyAnimeList username.'
            : 'Enter an AniList username.';
      });
      return;
    }

    setState(() {
      _isLookingUp = true;
      _errorMsg = null;
    });

    if (_useMal) {
      try {
        final entries = await widget.malClient.fetchPublicUserMediaList(
          username: username,
          isManga: false,
        );
        if (!mounted) return;
        if (entries.isEmpty) {
          setState(() {
            _isLookingUp = false;
            _errorMsg = 'No anime found in MAL user "$username"\'s list.';
          });
          return;
        }
        Navigator.of(context).pop(
          BrowseAccountResult(
            isMal: true,
            name: username,
            malEntries: entries,
          ),
        );
      } on DioException catch (e) {
        if (!mounted) return;
        final code = e.response?.statusCode;
        final msg = switch (code) {
          404 => 'MAL user "$username" was not found.',
          403 => 'MAL anime list for "$username" is private.',
          _ => MalApiClient.formatError(e),
        };
        setState(() {
          _isLookingUp = false;
          _errorMsg = msg;
        });
      } catch (_) {
        if (!mounted) return;
        setState(() {
          _isLookingUp = false;
          _errorMsg = 'Could not load MAL user right now.';
        });
      }
      return;
    }

    try {
      final user = await widget.songsRepo.lookupUserByName(username);
      if (!mounted) return;
      if (user == null) {
        setState(() {
          _isLookingUp = false;
          _errorMsg = 'User "$username" was not found.';
        });
        return;
      }
      Navigator.of(context).pop(
        BrowseAccountResult(
          isMal: false,
          userId: user.id,
          name: user.name,
        ),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLookingUp = false;
        _errorMsg = 'Could not look up user right now.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final activeColor = _useMal ? _malBlue : context.appAccent;
    final btnFg = AppColors.foregroundOn(activeColor);
    return AlertDialog(
      backgroundColor: context.appSurface,
      title: const Text(
        'Browse Another Account',
        style: TextStyle(fontWeight: FontWeight.w800),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: ChoiceChip(
                  label: SizedBox(
                    width: double.infinity,
                    child: Text(
                      'AniList',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: !_useMal
                            ? AppColors.foregroundOn(context.appAccent)
                            : context.appTextSecondary,
                      ),
                    ),
                  ),
                  selected: !_useMal,
                  selectedColor: context.appAccent,
                  backgroundColor: context.appCard,
                  showCheckmark: false,
                  onSelected: _isLookingUp
                      ? null
                      : (_) => setState(() {
                            _useMal = false;
                            _errorMsg = null;
                          }),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ChoiceChip(
                  label: SizedBox(
                    width: double.infinity,
                    child: Text(
                      'MyAnimeList',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: _useMal ? Colors.white : context.appTextSecondary,
                      ),
                    ),
                  ),
                  selected: _useMal,
                  selectedColor: _malBlue,
                  backgroundColor: context.appCard,
                  showCheckmark: false,
                  onSelected: _isLookingUp
                      ? null
                      : (_) => setState(() {
                            _useMal = true;
                            _errorMsg = null;
                          }),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            _useMal
                ? 'Enter a MyAnimeList username to browse and play theme songs from their public Anime List.'
                : 'Enter an AniList username to browse and play theme songs from their public Anime List.',
            style: TextStyle(
              fontSize: 12.5,
              color: context.appTextSecondary,
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _controller,
            autofocus: true,
            enabled: !_isLookingUp,
            textInputAction: TextInputAction.search,
            onSubmitted: (_) => _submit(),
            decoration: InputDecoration(
              hintText: _useMal ? 'MAL username...' : 'AniList username...',
              prefixIcon: const Icon(Icons.person_search_rounded, size: 18),
              errorText: _errorMsg,
              isDense: true,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: _isLookingUp ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _isLookingUp ? null : _submit,
          style: ElevatedButton.styleFrom(
            backgroundColor: activeColor,
            foregroundColor: btnFg,
          ),
          child: _isLookingUp
              ? SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: btnFg,
                  ),
                )
              : const Text('View Songs'),
        ),
      ],
    );
  }
}

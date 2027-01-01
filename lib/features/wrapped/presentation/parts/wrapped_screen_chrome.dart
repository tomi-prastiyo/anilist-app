part of '../wrapped_screen.dart';

extension _WrappedScreenChrome on _WrappedScreenState {
  void _showHeroThemeSheet(WrappedSummary summary) {
    final isPriPri = context.isPrincessPrincipal;
    final isMadoka = context.isMadoka;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: isMadoka
          ? MadokaAssets.kaitenSurface
          : (isPriPri ? PriPriAssets.albionSurface : _pSurface),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        if (isMadoka) {
          final currentChar = _resolveMadokaCharacter(summary);
          final autoChar = _resolveAutoMadokaCharacter(summary);
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 10, 18, 20),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.white24,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${MadokaAssets.characters.length} Walpurgis Cast Themes',
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w900,
                                  color: MadokaAssets.velvetPrimary,
                                ),
                              ),
                              Text(
                                'Auto-Synced: ${autoChar.name}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: MadokaAssets.velvetSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        GestureDetector(
                          onTap: () {
                            HapticFeedback.selectionClick();
                            _updateState(() => _madokaOverrideId = null);
                            Navigator.pop(ctx);
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: _madokaOverrideId == null
                                  ? MadokaAssets.baroqueGold
                                  : MadokaAssets.kaitenCard,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: MadokaAssets.baroqueGold
                                    .withValues(alpha: 0.6),
                              ),
                            ),
                            child: Text(
                              '✨ Auto Sync',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w800,
                                color: _madokaOverrideId == null
                                    ? Colors.black
                                    : MadokaAssets.baroqueGold,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 3,
                        childAspectRatio: 0.86,
                        crossAxisSpacing: 8,
                        mainAxisSpacing: 8,
                      ),
                      itemCount: MadokaAssets.characters.length,
                      itemBuilder: (_, idx) {
                        final character = MadokaAssets.characters[idx];
                        final selected = currentChar.id == character.id;
                        final isMatch = character.id == autoChar.id;
                        return GestureDetector(
                          onTap: () {
                            HapticFeedback.selectionClick();
                            _updateState(
                              () => _madokaOverrideId = character.id,
                            );
                            Navigator.pop(ctx);
                          },
                          child: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: MadokaAssets.kaitenCard,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: selected
                                    ? character.accentColor
                                    : MadokaAssets.baroqueGold
                                        .withValues(alpha: 0.18),
                                width: selected ? 2.2 : 1.0,
                              ),
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Container(
                                  width: 54,
                                  height: 54,
                                  padding: const EdgeInsets.all(2),
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: character.accentColor,
                                      width: 1.6,
                                    ),
                                  ),
                                  child: ClipOval(
                                    child: Image.asset(
                                      character.avatarAsset,
                                      fit: BoxFit.cover,
                                      alignment: Alignment.center,
                                      cacheWidth: 128,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  character.shortName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                    color: selected
                                        ? character.accentColor
                                        : MadokaAssets.velvetPrimary,
                                  ),
                                ),
                                Text(
                                  isMatch
                                      ? '★ Auto Match'
                                      : character.roleTitle
                                          .split('•')
                                          .first
                                          .trim(),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 9.5,
                                    fontWeight: isMatch
                                        ? FontWeight.w800
                                        : FontWeight.w500,
                                    color: isMatch
                                        ? MadokaAssets.baroqueGold
                                        : MadokaAssets.velvetSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
          );
        }
        if (isPriPri) {
          final currentAgent = _resolvePriPriAgent(summary);
          final autoAgent = _resolveAutoPriPriAgent(summary);
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 10, 18, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.white24,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              '5 White Pigeon Agents',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w900,
                                color: PriPriAssets.parchmentPrimary,
                              ),
                            ),
                            Text(
                              'Auto-Synced: ${autoAgent.name}',
                              style: const TextStyle(
                                fontSize: 12,
                                color: PriPriAssets.parchmentSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      GestureDetector(
                        onTap: () {
                          HapticFeedback.selectionClick();
                          _updateState(() => _agentOverrideId = null);
                          Navigator.pop(ctx);
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: _agentOverrideId == null
                                ? PriPriAssets.antiqueBrass
                                : PriPriAssets.albionCard,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: PriPriAssets.antiqueBrass.withValues(alpha: 0.6),
                            ),
                          ),
                          child: Text(
                            '✨ Auto Sync',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                              color: _agentOverrideId == null
                                  ? Colors.black
                                  : PriPriAssets.antiqueBrass,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 3,
                      childAspectRatio: 0.86,
                      crossAxisSpacing: 8,
                      mainAxisSpacing: 8,
                    ),
                    itemCount: PriPriAssets.agents.length,
                    itemBuilder: (_, idx) {
                      final agent = PriPriAssets.agents[idx];
                      final selected = currentAgent.id == agent.id;
                      final isMatch = agent.id == autoAgent.id;
                      return GestureDetector(
                        onTap: () {
                          HapticFeedback.selectionClick();
                          _updateState(() => _agentOverrideId = agent.id);
                          Navigator.pop(ctx);
                        },
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: PriPriAssets.albionCard,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: selected
                                  ? agent.accentColor
                                  : PriPriAssets.antiqueBrass.withValues(alpha: 0.18),
                              width: selected ? 2.2 : 1.0,
                            ),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                width: 54,
                                height: 54,
                                padding: const EdgeInsets.all(2),
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(color: agent.accentColor, width: 1.6),
                                ),
                                child: ClipOval(
                                  child: Image.asset(
                                    agent.avatarAsset,
                                    fit: BoxFit.cover,
                                    alignment: Alignment.center,
                                    cacheWidth: 128,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                agent.shortName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                  color: selected
                                      ? agent.accentColor
                                      : PriPriAssets.parchmentPrimary,
                                ),
                              ),
                              Text(
                                isMatch
                                    ? '★ Auto Match'
                                    : agent.roleTitle.split('•').first.trim(),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 9.5,
                                  fontWeight: isMatch ? FontWeight.w800 : FontWeight.w500,
                                  color: isMatch
                                      ? PriPriAssets.antiqueBrass
                                      : PriPriAssets.parchmentSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          );
        }
        String chapter = 'All';
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            final filtered = YuYuYuAssets.byChapter(chapter);
            final currentHero = _resolveHero(summary);
            return SafeArea(
              child: DraggableScrollableSheet(
                initialChildSize: 0.72,
                minChildSize: 0.45,
                maxChildSize: 0.90,
                expand: false,
                builder: (_, scrollCtrl) {
                  return Column(
                    children: [
                      const SizedBox(height: 10),
                      Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: Colors.white24,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(18, 12, 18, 8),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    '22 YuYuYu Hero Themes',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w900,
                                      color: Colors.white,
                                    ),
                                  ),
                                  Text(
                                    'Auto-Synced: ${YuYuYuAssets.byId(summary.matchedHeroId).name}',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: _pTextSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            GestureDetector(
                              onTap: () {
                                HapticFeedback.selectionClick();
                                _updateState(() => _heroOverrideId = null);
                                Navigator.pop(ctx);
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                decoration: BoxDecoration(
                                  color: _heroOverrideId == null
                                      ? _pGold
                                      : _pCard,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: _pGold.withValues(alpha: 0.6),
                                  ),
                                ),
                                child: Text(
                                  '✨ Auto Sync',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w800,
                                    color: _heroOverrideId == null
                                        ? const Color(0xFF160824)
                                        : _pGold,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(
                        height: 36,
                        child: ListView.separated(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          scrollDirection: Axis.horizontal,
                          itemCount: YuYuYuAssets.chapterFilters.length,
                          separatorBuilder: (_, _) => const SizedBox(width: 6),
                          itemBuilder: (_, idx) {
                            final ch = YuYuYuAssets.chapterFilters[idx];
                            final active = ch == chapter;
                            return GestureDetector(
                              onTap: () => setSheetState(() => chapter = ch),
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                decoration: BoxDecoration(
                                  color: active
                                      ? currentHero.accentColor
                                      : _pCard,
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(
                                    color: active
                                        ? Colors.transparent
                                        : Colors.white.withValues(alpha: 0.14),
                                  ),
                                ),
                                child: Text(
                                  ch,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                    color: active
                                        ? const Color(0xFF160824)
                                        : _pTextSecondary,
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 10),
                      Expanded(
                        child: GridView.builder(
                          controller: scrollCtrl,
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 3,
                            childAspectRatio: 0.86,
                            crossAxisSpacing: 8,
                            mainAxisSpacing: 8,
                          ),
                          itemCount: filtered.length,
                          itemBuilder: (_, idx) {
                            final h = filtered[idx];
                            final selected = currentHero.id == h.id;
                            return GestureDetector(
                              onTap: () {
                                HapticFeedback.selectionClick();
                                _updateState(() => _heroOverrideId = h.id);
                                Navigator.pop(ctx);
                              },
                              child: Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: _pCard,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: selected
                                        ? h.accentColor
                                        : Colors.white.withValues(alpha: 0.12),
                                    width: selected ? 2.2 : 1.0,
                                  ),
                                ),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Expanded(
                                      child: Image.asset(
                                        h.chibiAsset,
                                        fit: BoxFit.contain,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      h.shortName,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w800,
                                        color: selected ? h.accentColor : Colors.white,
                                      ),
                                    ),
                                    Text(
                                      '${h.chapterGroup}${h.id == summary.matchedHeroId ? ' • Match' : ''}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: h.id == summary.matchedHeroId
                                            ? FontWeight.w800
                                            : FontWeight.w500,
                                        color: h.id == summary.matchedHeroId
                                            ? _pGold
                                            : _pTextSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  );
                },
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildYearLoadingCanvas(YuYuYuHeroine hero) {
    final profile = _resolveProfile(_summary);
    final accent = profile.accent;
    final targetLabel = _selectedYear?.toString() ?? 'All-Time';
    final backLabel = _previousYear?.toString() ?? 'All-Time';
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 320),
          child: Container(
            padding: const EdgeInsets.fromLTRB(22, 24, 22, 20),
            decoration: BoxDecoration(
              color: _pCard,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: accent.withValues(alpha: 0.45),
                width: 1.2,
              ),
              boxShadow: [
                BoxShadow(
                  color: accent.withValues(alpha: 0.14),
                  blurRadius: 28,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 92,
                  height: 92,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: accent.withValues(alpha: 0.14),
                    border: Border.all(color: accent.withValues(alpha: 0.5), width: 1.5),
                  ),
                  alignment: Alignment.center,
                  child: profile.usesCircularAvatar
                      ? ClipOval(
                          child: Image.asset(
                            profile.primaryAsset,
                            width: 84,
                            height: 84,
                            fit: BoxFit.cover,
                          ),
                        )
                      : Image.asset(
                          hero.chibiAsset,
                          width: 72,
                          height: 72,
                          fit: BoxFit.contain,
                        ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Crafting $targetLabel Wrapped...',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 16.5,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  _activityLoadStatus ?? 'Syncing activity history...',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: accent,
                  ),
                ),
                const SizedBox(height: 14),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    minHeight: 4,
                    backgroundColor: Colors.white.withValues(alpha: 0.12),
                    valueColor: AlwaysStoppedAnimation<Color>(accent),
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'You can switch years or go back anytime.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 11.5,
                    height: 1.35,
                    color: _pTextSecondary,
                  ),
                ),
                if (_hasPreviousYear) ...[
                  const SizedBox(height: 16),
                  OutlinedButton.icon(
                    onPressed: _cancelYearLoad,
                    icon: const Icon(Icons.close_rounded, size: 15),
                    label: Text(
                      'Back to $backLabel',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: accent,
                      side: BorderSide(color: accent.withValues(alpha: 0.5)),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTopBar(WrappedSummary summary, YuYuYuHeroine hero) {
    final profile = _resolveProfile(summary);
    final accent = profile.accent;
    final yearsList = <int?>[...summary.availableYears, null];
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(6, 6, 12, 4),
          child: Row(
            children: [
              IconButton(
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.arrow_back_rounded, color: Colors.white, size: 22),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints.tightFor(width: 36, height: 36),
                tooltip: 'Back',
              ),
              const SizedBox(width: 2),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        '${profile.titlePrefix} ${_selectedYear?.toString() ?? 'All-Time'}',
                        maxLines: 1,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        '${summary.userName} • ${profile.shortName}',
                        maxLines: 1,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: accent,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              GestureDetector(
                onTap: () => _showHeroThemeSheet(summary),
                child: Builder(
                  builder: (context) {
                    final p = _resolveProfile(summary);
                    return Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
                      decoration: BoxDecoration(
                        color: p.card,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: p.accent.withValues(alpha: 0.6)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (p.usesCircularAvatar)
                            ClipOval(
                              child: Image.asset(
                                p.primaryAsset,
                                width: 20,
                                height: 20,
                                fit: BoxFit.cover,
                              ),
                            )
                          else
                            Image.asset(p.primaryAsset, width: 20, height: 20),
                          const SizedBox(width: 4),
                          Text(
                            p.switcherButtonLabel,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: p.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(width: 5),
              GestureDetector(
                onTap: () {
                  _updateState(() {
                    final nextBento = !_showBentoView;
                    _showBentoView = nextBento;
                    if (!nextBento) {
                      _currentSlide = 0;
                    }
                  });
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (!mounted || _isLoadingYearActivity) return;
                    _triggerSlideAnimations();
                  });
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                  decoration: BoxDecoration(
                    color: _showBentoView ? accent : _pCard,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: accent.withValues(alpha: 0.5)),
                  ),
                  child: Text(
                    _showBentoView ? 'Story' : 'Bento',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w900,
                      color: _showBentoView ? profile.onAccent : Colors.white,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        // Year Filter Strip
        SizedBox(
          height: 34,
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            scrollDirection: Axis.horizontal,
            itemCount: yearsList.length,
            separatorBuilder: (_, _) => const SizedBox(width: 6),
            itemBuilder: (_, idx) {
              final y = yearsList[idx];
              final isSelected = _selectedYear == y;
              return GestureDetector(
                onTap: () => _selectYear(y),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: isSelected ? accent : _pCard,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: isSelected
                          ? Colors.transparent
                          : Colors.white.withValues(alpha: 0.14),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (isSelected && _isLoadingYearActivity) ...[
                        SizedBox(
                          width: 11,
                          height: 11,
                          child: CircularProgressIndicator(
                            strokeWidth: 1.8,
                            color: profile.onAccent,
                          ),
                        ),
                        const SizedBox(width: 6),
                      ],
                      Text(
                        y?.toString() ?? 'All-Time',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          color: isSelected
                              ? profile.onAccent
                              : _pTextSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 6),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              for (int i = 0; i < WrappedMediaScope.values.length; i++) ...[
                if (i > 0) const SizedBox(width: 6),
                Expanded(
                  child: Builder(
                    builder: (_) {
                      final scope = WrappedMediaScope.values[i];
                      final active = _selectedScope == scope;
                      return GestureDetector(
                        key: ValueKey('wrapped_scope_${scope.name}'),
                        onTap: () => _selectMediaScope(scope),
                        child: Container(
                          height: 28,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: active
                                ? accent.withValues(alpha: 0.22)
                                : _pCard,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: active
                                  ? accent
                                  : Colors.white.withValues(alpha: 0.14),
                              width: active ? 1.4 : 1.0,
                            ),
                          ),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              scope.label,
                              maxLines: 1,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: active
                                    ? FontWeight.w900
                                    : FontWeight.w700,
                                color: active ? accent : _pTextSecondary,
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 6),
        if (!summary.mediaScope.isMangaOnly) _buildSoundtrackBar(summary, hero),
      ],
    );
  }

  Widget _buildSoundtrackBar(WrappedSummary summary, YuYuYuHeroine hero) {
    final accent = _resolveProfile(summary).accent;
    final track = _currentTrack;
    return AnimatedSize(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOut,
      child: track == null
          ? const SizedBox.shrink()
          : ValueListenableBuilder<ThemeAudioState>(
              valueListenable: ThemeAudioService.instance.state,
              builder: (context, audioState, _) {
                final isCurrent = audioState.trackId == track.trackId;
                final isLoading = isCurrent && audioState.status == ThemeAudioStatus.loading;
                final isPlaying = isCurrent && audioState.status == ThemeAudioStatus.playing;
                final badgeColor =
                    track.isOpening ? const Color(0xFF00B4D8) : const Color(0xFFE040FB);
                final safeIdx = _currentTrackIndex.clamp(0, _playlist.length - 1);

                return Container(
                  margin: const EdgeInsets.fromLTRB(16, 0, 16, 6),
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                  decoration: BoxDecoration(
                    color: _pCard.withValues(alpha: 0.94),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: isPlaying
                          ? accent.withValues(alpha: 0.65)
                          : Colors.white.withValues(alpha: 0.14),
                    ),
                  ),
                  child: Row(
                    children: [
                      IconButton(
                        onPressed: _toggleSoundtrackPlayPause,
                        tooltip: (isPlaying || isLoading)
                            ? 'Pause soundtrack'
                            : 'Play soundtrack',
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints.tightFor(width: 32, height: 32),
                        icon: isLoading
                            ? SizedBox(
                                width: 15,
                                height: 15,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: accent,
                                ),
                              )
                            : Container(
                                width: 26,
                                height: 26,
                                decoration: BoxDecoration(
                                  color: accent.withValues(
                                    alpha: isPlaying ? 0.24 : 0.14,
                                  ),
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  isPlaying
                                      ? Icons.pause_rounded
                                      : Icons.play_arrow_rounded,
                                  size: 18,
                                  color: accent,
                                ),
                              ),
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => _showPlaylistSheet(summary, hero),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 5,
                                      vertical: 1.5,
                                    ),
                                    decoration: BoxDecoration(
                                      color: badgeColor.withValues(alpha: 0.18),
                                      borderRadius: BorderRadius.circular(5),
                                      border: Border.all(
                                        color: badgeColor.withValues(alpha: 0.5),
                                        width: 0.7,
                                      ),
                                    ),
                                    child: Text(
                                      track.shortBadge,
                                      style: TextStyle(
                                        fontSize: 9,
                                        fontWeight: FontWeight.w900,
                                        color: badgeColor,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  WrappedSoundtrackEqualizer(
                                    ambient: _ambientController,
                                    isPlaying: isPlaying,
                                    color: accent,
                                  ),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      track.songName,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w800,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              Text(
                                '${track.artist} · ${track.animeTitle}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 9.8,
                                  fontWeight: FontWeight.w600,
                                  color: _pTextSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      GestureDetector(
                        onTap: () => _showPlaylistSheet(summary, hero),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.queue_music_rounded,
                                size: 12,
                                color: Colors.white70,
                              ),
                              const SizedBox(width: 3),
                              Text(
                                '${safeIdx + 1}/${_playlist.length}',
                                style: const TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white70,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: _playlist.length > 1 ? _playNextTrack : null,
                        tooltip: 'Next track',
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints.tightFor(width: 32, height: 32),
                        icon: Icon(
                          Icons.skip_next_rounded,
                          size: 20,
                          color: _playlist.length > 1
                              ? Colors.white
                              : Colors.white.withValues(alpha: 0.3),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
    );
  }

  void _showPlaylistSheet(WrappedSummary summary, YuYuYuHeroine hero) {
    if (_playlist.isEmpty) return;
    final accent = _resolveProfile(summary).accent;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: _pSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return SafeArea(
          top: false,
          child: ValueListenableBuilder<ThemeAudioState>(
            valueListenable: ThemeAudioService.instance.state,
            builder: (ctx, audioState, _) {
              final subtitle = summary.year == null
                  ? 'All-Time Top Anime Themes (AniSongDB)'
                  : '${summary.periodLabel} New Anime OP/ED · Top Anime Fallback';
              return Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: Colors.white24,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Icon(Icons.music_note_rounded, color: accent, size: 20),
                        const SizedBox(width: 8),
                        const Expanded(
                          child: Text(
                            'Wrapped Soundtrack',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w900,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        Text(
                          '${_playlist.length} tracks',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: _pTextSecondary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 11.5,
                        color: _pTextSecondary,
                      ),
                    ),
                    const SizedBox(height: 12),
                    ConstrainedBox(
                      constraints: BoxConstraints(
                        maxHeight: MediaQuery.sizeOf(ctx).height * 0.48,
                      ),
                      child: ListView.separated(
                        shrinkWrap: true,
                        itemCount: _playlist.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 8),
                        itemBuilder: (_, idx) {
                          final item = _playlist[idx];
                          final isSelected = idx == _currentTrackIndex;
                          final isPlaying = isSelected &&
                              audioState.trackId == item.trackId &&
                              audioState.status == ThemeAudioStatus.playing;
                          final isLoading = isSelected &&
                              audioState.trackId == item.trackId &&
                              audioState.status == ThemeAudioStatus.loading;
                          final badgeColor = item.isOpening
                              ? const Color(0xFF00B4D8)
                              : const Color(0xFFE040FB);
                          final sourceColor = item.fromNewAnime
                              ? _pGold
                              : accent;

                          return InkWell(
                            borderRadius: BorderRadius.circular(14),
                            onTap: () {
                              Navigator.pop(ctx);
                              _consecutiveAudioErrors = 0;
                              _playTrackAt(idx, fadeInMs: 1200);
                            },
                            child: Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? accent.withValues(alpha: 0.14)
                                    : _pCard,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: isSelected
                                      ? accent.withValues(alpha: 0.7)
                                      : Colors.white.withValues(alpha: 0.1),
                                ),
                              ),
                              child: Row(
                                children: [
                                  AppNetworkImage(
                                    imageUrl: item.coverUrl,
                                    width: 38,
                                    height: 52,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Container(
                                              padding: const EdgeInsets.symmetric(
                                                horizontal: 5,
                                                vertical: 1.5,
                                              ),
                                              decoration: BoxDecoration(
                                                color: badgeColor.withValues(alpha: 0.2),
                                                borderRadius: BorderRadius.circular(5),
                                              ),
                                              child: Text(
                                                item.shortBadge,
                                                style: TextStyle(
                                                  fontSize: 9,
                                                  fontWeight: FontWeight.w900,
                                                  color: badgeColor,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 5),
                                            Container(
                                              padding: const EdgeInsets.symmetric(
                                                horizontal: 5,
                                                vertical: 1.5,
                                              ),
                                              decoration: BoxDecoration(
                                                color: sourceColor.withValues(alpha: 0.18),
                                                borderRadius: BorderRadius.circular(5),
                                              ),
                                              child: Text(
                                                item.fromNewAnime ? 'NEW' : 'TOP',
                                                style: TextStyle(
                                                  fontSize: 8.5,
                                                  fontWeight: FontWeight.w900,
                                                  color: sourceColor,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 6),
                                            Expanded(
                                              child: Text(
                                                item.songName,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(
                                                  fontSize: 12.5,
                                                  fontWeight: FontWeight.w800,
                                                  color: Colors.white,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 3),
                                        Text(
                                          item.artist,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w600,
                                            color: _pTextSecondary,
                                          ),
                                        ),
                                        Text(
                                          item.animeTitle,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 10.5,
                                            fontWeight: FontWeight.w700,
                                            color: accent,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  if (isLoading)
                                    SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: accent,
                                      ),
                                    )
                                  else
                                    Icon(
                                      isPlaying
                                          ? Icons.graphic_eq_rounded
                                          : Icons.play_circle_outline_rounded,
                                      color: isSelected
                                          ? accent
                                          : Colors.white54,
                                      size: 22,
                                    ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        );
      },
    );
  }

  List<_WrappedChapter> _buildChapters(
    WrappedSummary summary,
    YuYuYuHeroine hero,
    String titleLanguage,
  ) {
    final profile = _resolveProfile(summary);
    final accent = profile.accent;
    final chapters = <_WrappedChapter>[];

    final coverHook = switch (summary.mediaScope) {
      WrappedMediaScope.anime =>
        'Your ${summary.periodLabel} anime film is ready.',
      WrappedMediaScope.manga =>
        'Your ${summary.periodLabel} manga chronicle is ready.',
      WrappedMediaScope.both =>
        'Your ${summary.periodLabel} anime & manga film is ready.',
    };
    chapters.add(
      _WrappedChapter(
        slug: 'cover',
        hookText: coverHook,
        artworkUrl: summary.topAnime.firstOrNull?.coverUrl ??
            summary.topManga.firstOrNull?.coverUrl ??
            summary.bannerUrl,
        builder: (snap) => _buildCoverChapter(summary, hero, snap),
      ),
    );

    if (summary.mediaScope.includesAnime) {
      chapters.add(
        _WrappedChapter(
          slug: 'totals',
          hookText:
              'You pressed play ${summary.episodesWatched} times across ${summary.animeCompleted} anime.',
          artworkUrl: summary.topAnime.elementAtOrNull(1)?.coverUrl ??
              summary.topAnime.firstOrNull?.coverUrl ??
              summary.bannerUrl,
          builder: (snap) => _buildAnimeTotalsChapter(summary, hero, snap),
        ),
      );
    }

    if (summary.mediaScope.isMangaOnly) {
      chapters.add(
        _WrappedChapter(
          slug: 'manga_totals',
          hookText:
              'You turned ${summary.chaptersRead} chapters across ${summary.mangaCompleted} manga.',
          artworkUrl: summary.topManga.firstOrNull?.coverUrl ?? summary.bannerUrl,
          secondaryColor: _pGold,
          builder: (snap) => _buildMangaTotalsChapter(summary, snap),
        ),
      );
    }

    chapters.add(
      _WrappedChapter(
        slug: 'udon',
        hookText: summary.mediaScope.isMangaOnly
            ? 'What does ${summary.chaptersRead} chapters (~${summary.hoursWatched.round()}h) of reading look like?'
            : 'What does ${summary.hoursWatched.round()} hours of anime look like?',
        artworkUrl: summary.topAnime.elementAtOrNull(2)?.coverUrl ??
            summary.topManga.elementAtOrNull(1)?.coverUrl ??
            summary.topAnime.firstOrNull?.coverUrl ??
            summary.topManga.firstOrNull?.coverUrl ??
            summary.bannerUrl,
        builder: (snap) => _buildUdonLoreChapter(summary, hero, snap),
      ),
    );

    chapters.add(
      _WrappedChapter(
        slug: 'calendar',
        hookText: 'Your watchlist pulsed across ${summary.daysActive} days.',
        artworkUrl: summary.topAnime.elementAtOrNull(3)?.coverUrl ??
            summary.topManga.firstOrNull?.coverUrl ??
            summary.bannerUrl,
        secondaryColor: const Color(0xFF38BDF8),
        builder: (snap) => _buildCalendarChapter(summary, hero, snap),
      ),
    );

    chapters.add(
      _WrappedChapter(
        slug: 'social',
        hookText: summary.biggestFanLikes > 0
            ? '${summary.biggestFanName} cheered loudest in your ${profile.groupLabel}.'
            : 'Your ${profile.groupLabel} journey in ${summary.periodLabel}.',
        artworkUrl: summary.topAnime.elementAtOrNull(4)?.coverUrl ??
            summary.bannerUrl ??
            summary.topAnime.firstOrNull?.coverUrl,
        builder: (snap) => _buildSocialPulseChapter(summary, hero, snap),
      ),
    );

    if (summary.firstCompleted != null || summary.lastCompleted != null) {
      chapters.add(
        _WrappedChapter(
          slug: 'bookends',
          hookText: 'Where your ${summary.periodLabel} opened, and where it closed.',
          artworkUrl: summary.firstCompleted?.coverUrl ??
              summary.lastCompleted?.coverUrl ??
              summary.topAnime.firstOrNull?.coverUrl,
          builder: (snap) => _buildBookendsChapter(summary, hero, titleLanguage, snap),
        ),
      );
    }

    if (summary.hottestTake != null || summary.guiltyPleasure != null) {
      chapters.add(
        _WrappedChapter(
          slug: 'hottake',
          hookText: 'One series sparked your boldest rating gap.',
          artworkUrl: summary.hottestTake?.entry.coverUrl ??
              summary.guiltyPleasure?.coverUrl ??
              summary.topAnime.firstOrNull?.coverUrl,
          secondaryColor: _pGold,
          builder: (snap) => _buildHotTakeChapter(summary, hero, titleLanguage, snap),
        ),
      );
    }

    chapters.add(
      _WrappedChapter(
        slug: 'monthly',
        hookText: 'Month by month, ${summary.peakMonthLabel} crowned your pace.',
        artworkUrl: summary.topAnime.elementAtOrNull(2)?.coverUrl ??
            summary.topAnime.firstOrNull?.coverUrl ??
            summary.bannerUrl,
        builder: (snap) => _buildMonthlyChapter(summary, hero, snap),
      ),
    );

    chapters.add(
      _WrappedChapter(
        slug: 'pace',
        hookText: 'Instant 1-day sprints meet patient backlog gems.',
        artworkUrl: summary.topAnime.elementAtOrNull(3)?.coverUrl ??
            summary.topAnime.elementAtOrNull(1)?.coverUrl ??
            summary.bannerUrl,
        secondaryColor: const Color(0xFF67E8F9),
        builder: (snap) => _buildPaceAndDecadesChapter(summary, hero, snap),
      ),
    );

    chapters.add(
      _WrappedChapter(
        slug: 'radar',
        hookText: 'Twelve genres shaped your signature taste aura.',
        artworkUrl: summary.topAnime.elementAtOrNull(1)?.coverUrl ??
            summary.bannerUrl ??
            summary.topAnime.firstOrNull?.coverUrl,
        builder: (snap) => _buildRadarChapter(summary, hero, snap),
      ),
    );

    chapters.add(
      _WrappedChapter(
        slug: 'formats',
        hookText: 'Formats & story themes woven through your year.',
        artworkUrl: summary.topAnime.firstOrNull?.coverUrl ??
            summary.topManga.firstOrNull?.coverUrl ??
            summary.bannerUrl,
        builder: (snap) => _buildFormatsAndTagsChapter(summary, hero, snap),
      ),
    );

    chapters.add(
      _WrappedChapter(
        slug: 'scores',
        hookText: 'Your strictness—and the studios behind every score.',
        artworkUrl: summary.topAnime.elementAtOrNull(4)?.coverUrl ??
            summary.topAnime.firstOrNull?.coverUrl ??
            summary.bannerUrl,
        secondaryColor: _pGold,
        builder: (snap) => _buildScoresAndStudiosChapter(summary, hero, snap),
      ),
    );

    if (summary.mediaScope.includesAnime &&
        summary.year != null &&
        summary.topNewAnime.isNotEmpty) {
      chapters.add(
        _WrappedChapter(
          slug: 'best_new_anime',
          hookText: 'Brand-new ${summary.year} releases that hooked you.',
          artworkUrl: summary.topNewAnime.first.coverUrl,
          secondaryColor: const Color(0xFF67E8F9),
          builder: (snap) => _buildCollectionShowcaseChapter(
            eyebrow: 'NEW RELEASES • ${summary.year}',
            title: 'Best New Anime ${summary.year}',
            items: summary.topNewAnime,
            accent: const Color(0xFF67E8F9),
            titleLanguage: titleLanguage,
            snap: snap,
          ),
        ),
      );
    }

    if (summary.mediaScope.includesAnime &&
        summary.year != null &&
        summary.topRewatchAnime.isNotEmpty) {
      chapters.add(
        _WrappedChapter(
          slug: 'rewatch_anime',
          hookText: 'Beloved worlds you came back to in ${summary.year}.',
          artworkUrl: summary.topRewatchAnime.first.coverUrl,
          secondaryColor: _pGold,
          builder: (snap) => _buildCollectionShowcaseChapter(
            eyebrow: 'COMFORT REWATCHES • ${summary.year}',
            title: 'Top Rewatches ${summary.year}',
            items: summary.topRewatchAnime,
            accent: _pGold,
            titleLanguage: titleLanguage,
            snap: snap,
          ),
        ),
      );
    }

    if (summary.mediaScope.includesAnime && summary.topAnime.isNotEmpty) {
      chapters.add(
        _WrappedChapter(
          slug: 'top5_anime',
          hookText: 'Out of ${summary.animeCompleted} anime, one wore the crown.',
          artworkUrl: summary.topAnime.first.coverUrl,
          secondaryColor: _pGold,
          builder: (snap) => _buildTop5CrownChapter(
            eyebrow: 'HALL OF FAME • ANIME',
            title: 'Top 5 Anime',
            items: summary.topAnime,
            accent: accent,
            titleLanguage: titleLanguage,
            snap: snap,
          ),
        ),
      );
    }

    if (summary.mediaScope == WrappedMediaScope.both &&
        (summary.chaptersRead > 0 ||
            summary.mangaCompleted > 0 ||
            summary.topManga.isNotEmpty)) {
      chapters.add(
        _WrappedChapter(
          slug: 'manga_totals',
          hookText: 'Beyond anime, your ${summary.periodLabel} Manga chapter.',
          artworkUrl: summary.topManga.firstOrNull?.coverUrl ?? summary.bannerUrl,
          secondaryColor: _pGold,
          builder: (snap) => _buildMangaTotalsChapter(summary, snap),
        ),
      );
    }

    if (summary.mediaScope.includesManga &&
        summary.year != null &&
        summary.topNewManga.isNotEmpty) {
      chapters.add(
        _WrappedChapter(
          slug: 'new_manga',
          hookText: 'Fresh ${summary.year} manga pages discovered.',
          artworkUrl: summary.topNewManga.first.coverUrl,
          secondaryColor: _pGold,
          builder: (snap) => _buildCollectionShowcaseChapter(
            eyebrow: 'NEW MANGA DISCOVERIES • ${summary.year}',
            title: 'New Manga ${summary.year}',
            items: summary.topNewManga,
            accent: _pGoldSoft,
            titleLanguage: titleLanguage,
            snap: snap,
          ),
        ),
      );
    }

    if (summary.mediaScope.includesManga &&
        summary.year != null &&
        summary.topRereadManga.isNotEmpty) {
      chapters.add(
        _WrappedChapter(
          slug: 'reread_manga',
          hookText: 'Favorite manga volumes reread in ${summary.year}.',
          artworkUrl: summary.topRereadManga.first.coverUrl,
          secondaryColor: _pGold,
          builder: (snap) => _buildCollectionShowcaseChapter(
            eyebrow: 'MANGA REREADS • ${summary.year}',
            title: 'Reread Manga ${summary.year}',
            items: summary.topRereadManga,
            accent: _pGold,
            titleLanguage: titleLanguage,
            snap: snap,
          ),
        ),
      );
    }

    if (summary.mediaScope.includesManga && summary.topManga.isNotEmpty) {
      chapters.add(
        _WrappedChapter(
          slug: 'top5_manga',
          hookText: 'Your highest-rated manga stories of ${summary.periodLabel}.',
          artworkUrl: summary.topManga.first.coverUrl,
          secondaryColor: _pGold,
          builder: (snap) => _buildTop5CrownChapter(
            eyebrow: 'HALL OF FAME • MANGA',
            title: 'Top 5 Manga',
            items: summary.topManga,
            accent: _pGold,
            titleLanguage: titleLanguage,
            snap: snap,
          ),
        ),
      );
    }

    chapters.add(
      _WrappedChapter(
        slug: 'persona',
        hookText: '${profile.personaHookPrefix} at Rank ${summary.heroRank}.',
        artworkUrl: summary.bannerUrl,
        builder: (snap) => _buildPersonaChapter(summary, hero, snap),
      ),
    );

    chapters.add(
      _WrappedChapter(
        slug: 'finale',
        hookText: 'Your complete ${profile.titlePrefix} archive.',
        builder: (snap) => _buildFinalePosterChapter(summary, hero, titleLanguage, snap),
      ),
    );

    _lastChapterCount = chapters.length;
    return chapters;
  }

  Widget _buildStoryMode(
    WrappedSummary summary,
    YuYuYuHeroine hero,
    String titleLanguage,
  ) {
    final chapters = _buildChapters(summary, hero, titleLanguage);
    final profile = _resolveProfile(summary);
    final accent = profile.accent;
    final safeSlide = _currentSlide.clamp(0, chapters.length - 1);
    final snap = _isExporting;
    final count = chapters.length;

    return Column(
      children: [
        // Dynamic segmented Stories progress bar + compact Auto-Story toggle
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 12, 4),
          child: Row(
            children: [
              Expanded(
                child: Row(
                  children: List.generate(count, (i) {
                    final isPast = i < safeSlide;
                    final isCurrent = i == safeSlide;
                    final segMargin = i == count - 1 ? 0.0 : (count > 12 ? 2.5 : 4.0);
                    return Expanded(
                      child: GestureDetector(
                        onTap: () {
                          if (!_pageController.hasClients) return;
                          _pageController.animateToPage(
                            i,
                            duration: const Duration(milliseconds: 260),
                            curve: Curves.easeOut,
                          );
                        },
                        child: Container(
                          height: 3.5,
                          margin: EdgeInsets.only(right: segMargin),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: AnimatedBuilder(
                            animation: _storyTimerController,
                            builder: (context, _) {
                              final fill = isPast
                                  ? 1.0
                                  : isCurrent
                                      ? ((!_storyAutoPlay || safeSlide >= count - 1)
                                          ? 1.0
                                          : _storyTimerController.value)
                                      : 0.0;
                              return FractionallySizedBox(
                                alignment: Alignment.centerLeft,
                                widthFactor: fill.clamp(0.0, 1.0),
                                child: Container(color: accent),
                              );
                            },
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              ),
              const SizedBox(width: 6),
              Tooltip(
                message: _storyAutoPlay ? 'Pause auto-story' : 'Play auto-story',
                child: InkWell(
                  onTap: _toggleStoryAutoPlay,
                  borderRadius: BorderRadius.circular(12),
                  child: Padding(
                    padding: const EdgeInsets.all(4),
                    child: Icon(
                      _storyAutoPlay
                          ? Icons.pause_rounded
                          : Icons.play_arrow_rounded,
                      size: 16,
                      color: accent,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: GestureDetector(
            behavior: HitTestBehavior.translucent,
            onLongPressStart: (_) {
              if (!_storyAutoPlay || safeSlide >= count - 1) return;
              _updateState(() => _isStoryHoldPaused = true);
              _storyTimerController.stop();
            },
            onLongPressEnd: (_) {
              if (!_isStoryHoldPaused) return;
              _updateState(() => _isStoryHoldPaused = false);
              if (_storyAutoPlay && safeSlide < count - 1) {
                _storyTimerController.forward();
              }
            },
            onLongPressCancel: () {
              if (!_isStoryHoldPaused) return;
              _updateState(() => _isStoryHoldPaused = false);
              if (_storyAutoPlay && safeSlide < count - 1) {
                _storyTimerController.forward();
              }
            },
            child: PageView.builder(
              controller: _pageController,
              itemCount: count,
              onPageChanged: (idx) {
                _updateState(() => _currentSlide = idx);
                _triggerSlideAnimations();
              },
              itemBuilder: (context, idx) {
                final ch = chapters[idx];
                return _wrapChapter(
                  chapter: ch,
                  hero: hero,
                  summary: summary,
                  snap: snap,
                );
              },
            ),
          ),
        ),
        // Narrow-safe Bottom Nav Bar
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 6, 12, 12),
          child: Row(
            children: [
              OutlinedButton(
                onPressed: safeSlide == 0
                    ? null
                    : () => _pageController.previousPage(
                          duration: const Duration(milliseconds: 250),
                          curve: Curves.easeOut,
                        ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: BorderSide(color: Colors.white.withValues(alpha: 0.2)),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                  minimumSize: const Size(0, 34),
                ),
                child: const Text(
                  '← Prev',
                  maxLines: 1,
                  style: TextStyle(fontSize: 11.5),
                ),
              ),
              Expanded(
                child: Center(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      '${safeSlide + 1} / $count',
                      maxLines: 1,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: _pTextSecondary,
                      ),
                    ),
                  ),
                ),
              ),
              _storyExportIconButton(
                icon: Icons.download_rounded,
                tooltip: 'Save / Batch Download',
                fillColor: _pGold,
                iconColor: profile.onSecondary,
                onTap: _isExporting
                    ? null
                    : () => _showExportOptionsSheet(summary, hero, titleLanguage),
              ),
              const SizedBox(width: 5),
              _storyExportIconButton(
                icon: Icons.share_rounded,
                tooltip: 'Share Slide',
                fillColor: accent,
                iconColor: profile.onAccent,
                onTap: _isExporting ? null : () => _handleExport(share: true),
              ),
              const SizedBox(width: 6),
              ElevatedButton(
                onPressed: () {
                  if (safeSlide < count - 1) {
                    _pageController.nextPage(
                      duration: const Duration(milliseconds: 250),
                      curve: Curves.easeOut,
                    );
                  } else {
                    _updateState(() => _showBentoView = true);
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: accent,
                  foregroundColor: profile.onAccent,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                  minimumSize: const Size(0, 34),
                ),
                child: Text(
                  safeSlide < count - 1 ? 'Next →' : 'Full Bento →',
                  maxLines: 1,
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _storyExportIconButton({
    required IconData icon,
    required String tooltip,
    required Color fillColor,
    required Color iconColor,
    required VoidCallback? onTap,
  }) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: onTap == null ? fillColor.withValues(alpha: 0.45) : fillColor,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: SizedBox(
            width: 34,
            height: 34,
            child: _isExporting
                ? Padding(
                    padding: const EdgeInsets.all(8),
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: iconColor,
                    ),
                  )
                : Icon(icon, size: 17, color: iconColor),
          ),
        ),
      ),
    );
  }

  Widget _buildStoryStageCard({
    required _WrappedChapter chapter,
    required YuYuYuHeroine hero,
    required WrappedSummary summary,
    required bool snap,
  }) {
    final profile = _resolveProfile(summary);
    final accent = profile.accent;
    final body = chapter.builder(snap);
    final stagedBody = chapter.slug == 'cover'
        ? body
        : YtmTwoPhaseReveal(
            animation: _slideAnimController,
            hookText: chapter.hookText,
            snap: snap,
            climaxChild: body,
          );

    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: Container(
        width: 400,
        constraints: const BoxConstraints(minHeight: 540),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: accent.withValues(alpha: 0.42),
            width: 1.25,
          ),
        ),
        child: YtmGlassFilmStage(
          ambient: _ambientController,
          artworkUrl: chapter.artworkUrl,
          fallbackAsset: profile.usesCircularAvatar
              ? profile.backdropAsset
              : hero.chibiAsset,
          accentColor: accent,
          secondaryColor: chapter.secondaryColor,
          bgColor: profile.bg,
          isPriPri: profile.isPriPri,
          themeStyle: profile.style,
          snap: snap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              mainAxisSize: MainAxisSize.min,
              children: [
                stagedBody,
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Flexible(
                      child: YtmGlassSurface(
                        borderColor: accent,
                        borderRadius: 999,
                        fillAlpha: 0.08,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 5,
                        ),
                        child: Text(
                          '${profile.shareEmoji} ${profile.titlePrefix} ${summary.periodWithScopeLabel} • ${summary.userName} • ${profile.shortName}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: profile.textPrimary,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _wrapChapter({
    required _WrappedChapter chapter,
    required YuYuYuHeroine hero,
    required WrappedSummary summary,
    required bool snap,
  }) {
    if (chapter.slug == 'finale') {
      return SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(12, 6, 12, 12),
        child: chapter.builder(snap),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 10),
      child: MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: TextScaler.noScaling),
        child: SizedBox(
          width: double.infinity,
          child: FittedBox(
            fit: BoxFit.fitWidth,
            alignment: Alignment.topCenter,
            child: RepaintBoundary(
              key: _boundaryKeyForSlug(chapter.slug),
              child: _buildStoryStageCard(
                chapter: chapter,
                hero: hero,
                summary: summary,
                snap: snap,
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _showExportOptionsSheet(
    WrappedSummary summary,
    YuYuYuHeroine hero,
    String titleLanguage,
  ) {
    final profile = _resolveProfile(summary);
    final storyCount = _buildChapters(summary, hero, titleLanguage)
        .where((c) => c.slug != 'finale')
        .length;
    var includeWide = false;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: profile.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            final batchCount = storyCount + 1 + (includeWide ? 1 : 0);
            return SafeArea(
              top: false,
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(18, 10, 18, 16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: Colors.white24,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'Export ${profile.titlePrefix}',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                        color: profile.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${summary.periodWithScopeLabel} • Saved to Pictures/Mankai',
                      style: TextStyle(
                        fontSize: 12,
                        color: profile.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 14),
                    ListTile(
                      key: const ValueKey('wrapped_export_single'),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                        side: BorderSide(
                          color: Colors.white.withValues(alpha: 0.12),
                        ),
                      ),
                      tileColor: profile.card,
                      leading: Icon(
                        Icons.image_outlined,
                        color: profile.secondaryAccent,
                      ),
                      title: Text(
                        _showBentoView ? 'Save Current Poster' : 'Save This Slide',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                          color: profile.textPrimary,
                        ),
                      ),
                      subtitle: Text(
                        'Exports only the currently visible PNG',
                        style: TextStyle(
                          fontSize: 11.5,
                          color: profile.textSecondary,
                        ),
                      ),
                      onTap: () {
                        Navigator.pop(sheetCtx);
                        _handleExport(share: false);
                      },
                    ),
                    const SizedBox(height: 8),
                    Container(
                      decoration: BoxDecoration(
                        color: profile.card,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: profile.accent.withValues(alpha: 0.55),
                        ),
                      ),
                      child: Column(
                        children: [
                          ListTile(
                            key: const ValueKey('wrapped_export_batch_all'),
                            leading: Icon(
                              Icons.download_for_offline_rounded,
                              color: profile.accent,
                            ),
                            title: Text(
                              'Download All Slides (Batch)',
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w800,
                                color: profile.textPrimary,
                              ),
                            ),
                            subtitle: Text(
                              'Saves $batchCount ordered PNGs ($storyCount slides + Portrait Bento${includeWide ? ' + Wide' : ''})',
                              style: TextStyle(
                                fontSize: 11.5,
                                color: profile.textSecondary,
                              ),
                            ),
                            onTap: () {
                              Navigator.pop(sheetCtx);
                              _handleBatchExport(
                                includeStorySlides: true,
                                includePortraitBento: true,
                                includeWidescreenBento: includeWide,
                              );
                            },
                          ),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 0, 12, 8),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    'Include Widescreen Bento',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: profile.textSecondary,
                                    ),
                                  ),
                                ),
                                Switch.adaptive(
                                  value: includeWide,
                                  activeTrackColor: profile.accent,
                                  onChanged: (v) =>
                                      setSheetState(() => includeWide = v),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    ListTile(
                      key: const ValueKey('wrapped_export_bento_pair'),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                        side: BorderSide(
                          color: Colors.white.withValues(alpha: 0.12),
                        ),
                      ),
                      tileColor: profile.card,
                      leading: Icon(
                        Icons.view_quilt_rounded,
                        color: profile.secondaryAccentSoft,
                      ),
                      title: Text(
                        'Save Bento Posters Only',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                          color: profile.textPrimary,
                        ),
                      ),
                      subtitle: Text(
                        'Saves Portrait + Widescreen Bento (2 PNGs)',
                        style: TextStyle(
                          fontSize: 11.5,
                          color: profile.textSecondary,
                        ),
                      ),
                      onTap: () {
                        Navigator.pop(sheetCtx);
                        _handleBatchExport(
                          includeStorySlides: false,
                          includePortraitBento: true,
                          includeWidescreenBento: true,
                        );
                      },
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildBatchProgressOverlay(WrappedThemeProfile profile) {
    final pct = _batchTotal > 0 ? (_batchCompleted / _batchTotal).clamp(0.0, 1.0) : 0.0;
    return Positioned.fill(
      child: ColoredBox(
        color: Colors.black.withValues(alpha: 0.72),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 310),
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 24),
              padding: const EdgeInsets.fromLTRB(22, 22, 22, 18),
              decoration: BoxDecoration(
                color: profile.card,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: profile.accent.withValues(alpha: 0.6),
                  width: 1.4,
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (profile.usesCircularAvatar)
                    ClipOval(
                      child: Image.asset(
                        profile.primaryAsset,
                        width: 64,
                        height: 64,
                        fit: BoxFit.cover,
                      ),
                    )
                  else
                    Image.asset(
                      profile.primaryAsset,
                      width: 64,
                      height: 64,
                      fit: BoxFit.contain,
                    ),
                  const SizedBox(height: 12),
                  Text(
                    _batchTotal > 0
                        ? 'Saving $_batchCompleted / $_batchTotal'
                        : 'Preparing Batch...',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                      color: profile.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _batchStatusLabel,
                    maxLines: 2,
                    textAlign: TextAlign.center,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: profile.accent,
                    ),
                  ),
                  const SizedBox(height: 14),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: LinearProgressIndicator(
                      value: _batchCompleted > 0 ? pct : null,
                      minHeight: 6,
                      backgroundColor: Colors.white.withValues(alpha: 0.14),
                      valueColor: AlwaysStoppedAnimation<Color>(profile.accent),
                    ),
                  ),
                  const SizedBox(height: 14),
                  OutlinedButton.icon(
                    onPressed: _cancelBatchExport
                        ? null
                        : () => _updateState(() => _cancelBatchExport = true),
                    icon: const Icon(Icons.close_rounded, size: 16),
                    label: Text(_cancelBatchExport ? 'Cancelling...' : 'Cancel'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: profile.textPrimary,
                      side: BorderSide(
                        color: Colors.white.withValues(alpha: 0.25),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _chapterEyebrow(String label, Color color) {
    return Text(
      label,
      style: TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w900,
        letterSpacing: 1.2,
        color: color,
      ),
    );
  }


  Widget _buildBentoWorkspace(
    WrappedSummary summary,
    YuYuYuHeroine hero,
    String titleLanguage,
  ) {
    final ownUserId = _ownAuthenticatedUserId();
    final profile = _resolveProfile(summary);
    final poster = RepaintBoundary(
      key: _showBentoView ? _posterBoundaryKey : null,
      child: WrappedBentoPoster(
        summary: summary,
        hero: hero,
        themeProfile: profile,
        isWidescreen: _bentoWidescreen,
        titleLanguage: titleLanguage,
      ),
    );

    return Column(
      children: [
        // Controls strip: Layout toggle + Save + Share (+ Post to AniList)
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 2, 12, 8),
          child: Row(
            children: [
              Expanded(
                flex: 5,
                child: _modeChip(
                  label: 'Portrait (9:16)',
                  selected: !_bentoWidescreen,
                  accent: profile.accent,
                  onTap: () => _updateState(() => _bentoWidescreen = false),
                ),
              ),
              const SizedBox(width: 5),
              Expanded(
                flex: 6,
                child: _modeChip(
                  label: 'Widescreen Bento',
                  selected: _bentoWidescreen,
                  accent: profile.accent,
                  onTap: () => _updateState(() => _bentoWidescreen = true),
                ),
              ),
              const SizedBox(width: 6),
              Tooltip(
                message: 'Save / Batch Download',
                child: SizedBox(
                  width: 34,
                  height: 34,
                  child: ElevatedButton(
                    onPressed: _isExporting
                        ? null
                        : () => _showExportOptionsSheet(
                              summary,
                              hero,
                              titleLanguage,
                            ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _pGold,
                      foregroundColor: profile.onSecondary,
                      shape: const CircleBorder(),
                      padding: EdgeInsets.zero,
                    ),
                    child: _isExporting
                        ? SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: profile.onSecondary,
                            ),
                          )
                        : const Icon(Icons.download_rounded, size: 17),
                  ),
                ),
              ),
              const SizedBox(width: 5),
              Tooltip(
                message: 'Share',
                child: SizedBox(
                  width: 34,
                  height: 34,
                  child: ElevatedButton(
                    onPressed: _isExporting ? null : () => _handleExport(share: true),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: profile.accent,
                      foregroundColor: profile.onAccent,
                      shape: const CircleBorder(),
                      padding: EdgeInsets.zero,
                    ),
                    child: const Icon(Icons.share_rounded, size: 16),
                  ),
                ),
              ),
              if (ownUserId != null) ...[
                const SizedBox(width: 5),
                Tooltip(
                  message: 'Post to AniList',
                  child: SizedBox(
                    width: 34,
                    height: 34,
                    child: ElevatedButton(
                      onPressed: _isExporting
                          ? null
                          : () => _openPostToAniListSheet(
                                summary,
                                hero,
                                titleLanguage,
                                ownUserId,
                              ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _pCard,
                        foregroundColor: profile.accent,
                        shape: CircleBorder(
                          side: BorderSide(
                            color: profile.accent.withValues(alpha: 0.7),
                          ),
                        ),
                        padding: EdgeInsets.zero,
                      ),
                      child: const Icon(Icons.campaign_rounded, size: 17),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        // Quick horizontal strip of active theme companions (22 Heroes, 5 Agents, or 8 Madoka Characters)
        SizedBox(
          height: 52,
          child: context.isMadoka
              ? ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  scrollDirection: Axis.horizontal,
                  itemCount: MadokaAssets.characters.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 6),
                  itemBuilder: (_, idx) {
                    final character = MadokaAssets.characters[idx];
                    final selected = character.id == profile.id;
                    return GestureDetector(
                      onTap: () {
                        HapticFeedback.selectionClick();
                        _updateState(() => _madokaOverrideId = character.id);
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: selected
                              ? character.accentColor.withValues(alpha: 0.22)
                              : MadokaAssets.kaitenCard,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: selected
                                ? character.accentColor
                                : MadokaAssets.baroqueGold
                                    .withValues(alpha: 0.22),
                            width: selected ? 1.8 : 1.0,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            ClipOval(
                              child: Image.asset(
                                character.avatarAsset,
                                width: 32,
                                height: 32,
                                fit: BoxFit.cover,
                                cacheWidth: 96,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              character.shortName,
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w800,
                                color: selected
                                    ? character.accentColor
                                    : MadokaAssets.velvetPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                )
              : context.isPrincessPrincipal
              ? ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  scrollDirection: Axis.horizontal,
                  itemCount: PriPriAssets.agents.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 6),
                  itemBuilder: (_, idx) {
                    final agent = PriPriAssets.agents[idx];
                    final selected = agent.id == profile.id;
                    return GestureDetector(
                      onTap: () {
                        HapticFeedback.selectionClick();
                        _updateState(() => _agentOverrideId = agent.id);
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: selected
                              ? agent.accentColor.withValues(alpha: 0.22)
                              : PriPriAssets.albionCard,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: selected
                                ? agent.accentColor
                                : PriPriAssets.antiqueBrass.withValues(alpha: 0.20),
                            width: selected ? 1.8 : 1.0,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            ClipOval(
                              child: Image.asset(
                                agent.avatarAsset,
                                width: 32,
                                height: 32,
                                fit: BoxFit.cover,
                                cacheWidth: 96,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              agent.shortName,
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w800,
                                color: selected
                                    ? agent.accentColor
                                    : PriPriAssets.parchmentPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                )
              : ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            scrollDirection: Axis.horizontal,
            itemCount: YuYuYuAssets.heroines.length,
            separatorBuilder: (_, _) => const SizedBox(width: 6),
            itemBuilder: (_, idx) {
              final h = YuYuYuAssets.heroines[idx];
              final selected = h.id == hero.id;
              return GestureDetector(
                onTap: () {
                  HapticFeedback.selectionClick();
                  _updateState(() => _heroOverrideId = h.id);
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: selected
                        ? h.accentColor.withValues(alpha: 0.22)
                        : _pCard,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: selected
                          ? h.accentColor
                          : Colors.white.withValues(alpha: 0.12),
                      width: selected ? 1.8 : 1.0,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Image.asset(h.chibiAsset, width: 32, height: 32, fit: BoxFit.contain),
                      const SizedBox(width: 5),
                      Text(
                        h.shortName,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          color: selected ? h.accentColor : Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: _bentoWidescreen
              ? InteractiveViewer(
                  minScale: 1.0,
                  maxScale: 3.5,
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(10),
                    child: SizedBox(
                      width: double.infinity,
                      child: FittedBox(
                        fit: BoxFit.fitWidth,
                        alignment: Alignment.topCenter,
                        child: poster,
                      ),
                    ),
                  ),
                )
              : SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(12, 4, 12, 20),
                  child: SizedBox(
                    width: double.infinity,
                    child: FittedBox(
                      fit: BoxFit.fitWidth,
                      alignment: Alignment.topCenter,
                      child: poster,
                    ),
                  ),
                ),
        ),
      ],
    );
  }

  Widget _modeChip({
    required String label,
    required bool selected,
    required Color accent,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? accent : _pCard,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? Colors.transparent : Colors.white.withValues(alpha: 0.16),
          ),
        ),
        child: Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              maxLines: 1,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w800,
                color: selected ? AppColors.foregroundOn(accent) : Colors.white,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

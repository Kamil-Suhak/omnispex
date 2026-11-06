import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/omnispex_models.dart';
import '../providers/app_state_provider.dart';
import '../theme/omnispex_colors.dart';
import '../theme/omnispex_typography.dart';

class InBattleScreen extends ConsumerStatefulWidget {
  const InBattleScreen({super.key});

  @override
  ConsumerState<InBattleScreen> createState() => _InBattleScreenState();
}

class _InBattleScreenState extends ConsumerState<InBattleScreen> {
  void _showResetConfirmDialog(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: OmnispexColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: OmnispexColors.border),
        ),
        title: Text('Reset Tabletop Match?', style: OmnispexTypography.h3),
        content: Text(
          'All round scores, CP counts, and logs will be reset to default.',
          style: OmnispexTypography.bodyMuted,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel', style: TextStyle(color: OmnispexColors.textMuted)),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: OmnispexColors.redIneffective,
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              ref.read(activeMatchStateProvider.notifier).resetMatch();
              Navigator.pop(ctx);
            },
            child: const Text('Reset'),
          ),
        ],
      ),
    );
  }

  void _showSaveMatchDialog(BuildContext context, MatchStateUi match) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: OmnispexColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: OmnispexColors.border),
        ),
        title: Text('Save to Match History', style: OmnispexTypography.h3),
        content: Text(
          'Record this match in your personal history with ${match.attackerTotalScore} - ${match.defenderTotalScore} final score?',
          style: OmnispexTypography.bodyMuted,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel', style: TextStyle(color: OmnispexColors.textMuted)),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: OmnispexColors.amber,
              foregroundColor: Colors.black,
            ),
            onPressed: () {
              final result = match.attackerTotalScore > match.defenderTotalScore
                  ? MatchResultUi.win
                  : (match.attackerTotalScore < match.defenderTotalScore
                      ? MatchResultUi.loss
                      : MatchResultUi.draw);

              final record = MatchRecordUi(
                id: 'match-${DateTime.now().millisecondsSinceEpoch}',
                gameSystem: GameSystemUi.warhammer40k,
                dateIso: DateTime.now().toIso8601String().substring(0, 10),
                playerFaction: match.attackerName,
                opponentFaction: match.defenderName,
                opponentName: match.defenderName,
                playerScore: match.attackerTotalScore,
                opponentScore: match.defenderTotalScore,
                result: result,
                isDetailed: true,
                wh40kDetails: Wh40kMatchDetailsUi(
                  rounds: List.generate(5, (i) => Wh40kRoundScoreUi(
                    round: i + 1,
                    playerPrimary: match.attackerPrimaryRounds[i],
                    playerSecondary: (match.attackerSecondaryTotal / 5).round(),
                    opponentPrimary: match.defenderPrimaryRounds[i],
                    opponentSecondary: (match.defenderSecondaryTotal / 5).round(),
                  )),
                  playerBattleReadyBonus: match.attackerPainted,
                  opponentBattleReadyBonus: match.defenderPainted,
                ),
                createdAtIso: DateTime.now().toIso8601String(),
                updatedAtIso: DateTime.now().toIso8601String(),
              );

              ref.read(personalStoreProvider.notifier).upsertMatch(record);
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Match saved to history'),
                  backgroundColor: OmnispexColors.surface,
                ),
              );
            },
            child: const Text('Save Record'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final match = ref.watch(activeMatchStateProvider);
    final notifier = ref.read(activeMatchStateProvider.notifier);
    final screenWidth = MediaQuery.of(context).size.width;
    final isDesktop = screenWidth >= 800;

    return Scaffold(
      backgroundColor: OmnispexColors.background,
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 960),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildHeaderBar(context, match, notifier, screenWidth),
                const SizedBox(height: 16),
                _buildScoreboard(match, notifier),
                const SizedBox(height: 16),
                if (isDesktop)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: _buildCpConsole(match, notifier)),
                      const SizedBox(width: 16),
                      Expanded(child: _buildSecondaryConsole(match, notifier)),
                    ],
                  )
                else ...[
                  _buildCpConsole(match, notifier),
                  const SizedBox(height: 16),
                  _buildSecondaryConsole(match, notifier),
                ],
                const SizedBox(height: 16),
                _buildPrimaryRoundsTable(match, notifier, isDesktop),
                if (match.cpLog.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  _buildCpLog(match),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeaderBar(
    BuildContext context,
    MatchStateUi match,
    ActiveMatchNotifier notifier,
    double screenWidth,
  ) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: OmnispexColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: OmnispexColors.border),
      ),
      child: Wrap(
        spacing: 12,
        runSpacing: 12,
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          // Segmented Round Selector
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('ROUND', style: OmnispexTypography.label),
              const SizedBox(width: 8),
              Container(
                decoration: BoxDecoration(
                  color: OmnispexColors.surfaceCard,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: OmnispexColors.border),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: List.generate(5, (index) {
                    final roundNum = index + 1;
                    final isCurrent = match.currentRound == roundNum;
                    return InkWell(
                      onTap: () => notifier.setRound(roundNum),
                      borderRadius: BorderRadius.circular(6),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: isCurrent ? OmnispexColors.amber : Colors.transparent,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          '$roundNum',
                          style: OmnispexTypography.monoData.copyWith(
                            color: isCurrent ? Colors.black : OmnispexColors.textPrimary,
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              ),
            ],
          ),

          // Turn Controller & Actions
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              InkWell(
                onTap: () => notifier.toggleTurn(),
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: OmnispexColors.surfaceCard,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: OmnispexColors.border),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: match.isAttackerTurn
                              ? OmnispexColors.amber
                              : OmnispexColors.accent,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        match.isAttackerTurn ? 'Attacker Turn' : 'Defender Turn',
                        style: OmnispexTypography.body.copyWith(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: OmnispexColors.amber,
                  foregroundColor: Colors.black,
                  minimumSize: const Size(100, 40),
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                ),
                onPressed: () => notifier.nextTurn(),
                icon: const Icon(Icons.skip_next, size: 18),
                label: const Text('Next Turn', style: TextStyle(fontWeight: FontWeight.bold)),
              ),
              const SizedBox(width: 4),
              PopupMenuButton<String>(
                icon: const Icon(Icons.more_vert, color: OmnispexColors.textMuted),
                color: OmnispexColors.surface,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                  side: const BorderSide(color: OmnispexColors.border),
                ),
                onSelected: (val) {
                  if (val == 'reset') _showResetConfirmDialog(context);
                  if (val == 'save') _showSaveMatchDialog(context, match);
                },
                itemBuilder: (ctx) => [
                  const PopupMenuItem(
                    value: 'save',
                    child: Row(
                      children: [
                        Icon(Icons.save_outlined, size: 18),
                        SizedBox(width: 8),
                        Text('Save to History'),
                      ],
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'reset',
                    child: Row(
                      children: [
                        Icon(Icons.refresh, size: 18, color: OmnispexColors.redIneffective),
                        SizedBox(width: 8),
                        Text('Reset Match', style: TextStyle(color: OmnispexColors.redIneffective)),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildScoreboard(MatchStateUi match, ActiveMatchNotifier notifier) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: OmnispexColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: OmnispexColors.border),
      ),
      child: Column(
        children: [
          Row(
            children: [
              // Attacker Score Block
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      match.attackerName.toUpperCase(),
                      style: OmnispexTypography.label.copyWith(color: OmnispexColors.amber),
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${match.attackerTotalScore}',
                      style: OmnispexTypography.h1.copyWith(
                        fontSize: 44,
                        color: OmnispexColors.textPrimary,
                        height: 1.1,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Primary: ${match.attackerPrimaryTotal}/50 • Secondary: ${match.attackerSecondaryTotal}/40',
                      style: OmnispexTypography.monoData.copyWith(
                        fontSize: 11,
                        color: OmnispexColors.textMuted,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 8),
                    InkWell(
                      onTap: () => notifier.togglePainted(isAttacker: true),
                      borderRadius: BorderRadius.circular(4),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            match.attackerPainted ? Icons.check_box : Icons.check_box_outline_blank,
                            size: 16,
                            color: match.attackerPainted
                                ? OmnispexColors.amber
                                : OmnispexColors.textMuted,
                          ),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              'Battle Ready (+10 VP)',
                              style: OmnispexTypography.bodyMuted.copyWith(fontSize: 11),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // Minimal Vertical Divider
              Container(
                height: 80,
                width: 1,
                color: OmnispexColors.border,
                margin: const EdgeInsets.symmetric(horizontal: 16),
              ),

              // Defender Score Block
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      match.defenderName.toUpperCase(),
                      style: OmnispexTypography.label.copyWith(color: OmnispexColors.accent),
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${match.defenderTotalScore}',
                      style: OmnispexTypography.h1.copyWith(
                        fontSize: 44,
                        color: OmnispexColors.textPrimary,
                        height: 1.1,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Primary: ${match.defenderPrimaryTotal}/50 • Secondary: ${match.defenderSecondaryTotal}/40',
                      style: OmnispexTypography.monoData.copyWith(
                        fontSize: 11,
                        color: OmnispexColors.textMuted,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 8),
                    InkWell(
                      onTap: () => notifier.togglePainted(isAttacker: false),
                      borderRadius: BorderRadius.circular(4),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Flexible(
                            child: Text(
                              'Battle Ready (+10 VP)',
                              style: OmnispexTypography.bodyMuted.copyWith(fontSize: 11),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Icon(
                            match.defenderPainted ? Icons.check_box : Icons.check_box_outline_blank,
                            size: 16,
                            color: match.defenderPainted
                                ? OmnispexColors.accent
                                : OmnispexColors.textMuted,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCpConsole(MatchStateUi match, ActiveMatchNotifier notifier) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: OmnispexColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: OmnispexColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('COMMAND POINTS (CP)', style: OmnispexTypography.label),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _buildCpControl(
                  label: match.attackerName,
                  cp: match.attackerCp,
                  isAttacker: true,
                  accentColor: OmnispexColors.amber,
                  notifier: notifier,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _buildCpControl(
                  label: match.defenderName,
                  cp: match.defenderCp,
                  isAttacker: false,
                  accentColor: OmnispexColors.accent,
                  notifier: notifier,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCpControl({
    required String label,
    required int cp,
    required bool isAttacker,
    required Color accentColor,
    required ActiveMatchNotifier notifier,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
      decoration: BoxDecoration(
        color: OmnispexColors.surfaceCard,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        children: [
          Text(
            label,
            style: OmnispexTypography.body.copyWith(
              color: accentColor,
              fontWeight: FontWeight.w600,
              fontSize: 13,
            ),
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 8),
          Text(
            '$cp',
            style: OmnispexTypography.monoDataLarge.copyWith(fontSize: 36),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                style: IconButton.styleFrom(
                  backgroundColor: OmnispexColors.surface,
                  foregroundColor: OmnispexColors.textPrimary,
                  minimumSize: const Size(36, 36),
                  padding: EdgeInsets.zero,
                ),
                icon: const Icon(Icons.remove, size: 16),
                onPressed: () => notifier.adjustCp(
                  isAttacker: isAttacker,
                  delta: -1,
                  reason: 'Stratagem Spend',
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                style: IconButton.styleFrom(
                  backgroundColor: OmnispexColors.surface,
                  foregroundColor: OmnispexColors.textPrimary,
                  minimumSize: const Size(36, 36),
                  padding: EdgeInsets.zero,
                ),
                icon: const Icon(Icons.add, size: 16),
                onPressed: () => notifier.adjustCp(
                  isAttacker: isAttacker,
                  delta: 1,
                  reason: 'Turn Gain',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSecondaryConsole(MatchStateUi match, ActiveMatchNotifier notifier) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: OmnispexColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: OmnispexColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('SECONDARY MISSIONS (MAX 40)', style: OmnispexTypography.label),
          const SizedBox(height: 12),
          _buildSecondaryPlayerRow(
            playerName: match.attackerName,
            color: OmnispexColors.amber,
            slot1Score: match.attackerSecondary1Score,
            slot2Score: match.attackerSecondary2Score,
            onSlot1Changed: (v) => notifier.setSecondaryScore(isAttacker: true, slot: 1, score: v),
            onSlot2Changed: (v) => notifier.setSecondaryScore(isAttacker: true, slot: 2, score: v),
          ),
          const SizedBox(height: 12),
          const Divider(height: 1, color: OmnispexColors.border),
          const SizedBox(height: 12),
          _buildSecondaryPlayerRow(
            playerName: match.defenderName,
            color: OmnispexColors.accent,
            slot1Score: match.defenderSecondary1Score,
            slot2Score: match.defenderSecondary2Score,
            onSlot1Changed: (v) => notifier.setSecondaryScore(isAttacker: false, slot: 1, score: v),
            onSlot2Changed: (v) => notifier.setSecondaryScore(isAttacker: false, slot: 2, score: v),
          ),
        ],
      ),
    );
  }

  Widget _buildSecondaryPlayerRow({
    required String playerName,
    required Color color,
    required int slot1Score,
    required int slot2Score,
    required ValueChanged<int> onSlot1Changed,
    required ValueChanged<int> onSlot2Changed,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          playerName,
          style: OmnispexTypography.body.copyWith(
            color: color,
            fontWeight: FontWeight.w600,
            fontSize: 13,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: _buildSecondarySlot(
                label: 'Slot 1',
                score: slot1Score,
                onChanged: onSlot1Changed,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _buildSecondarySlot(
                label: 'Slot 2',
                score: slot2Score,
                onChanged: onSlot2Changed,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildSecondarySlot({
    required String label,
    required int score,
    required ValueChanged<int> onChanged,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: OmnispexColors.surfaceCard,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label, style: OmnispexTypography.label),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                style: IconButton.styleFrom(
                  minimumSize: const Size(28, 28),
                  padding: EdgeInsets.zero,
                ),
                icon: const Icon(Icons.remove, size: 14),
                onPressed: () => onChanged((score - 1).clamp(0, 20)),
              ),
              Text(
                '$score',
                textAlign: TextAlign.center,
                style: OmnispexTypography.monoData.copyWith(fontWeight: FontWeight.bold),
              ),
              IconButton(
                style: IconButton.styleFrom(
                  minimumSize: const Size(28, 28),
                  padding: EdgeInsets.zero,
                ),
                icon: const Icon(Icons.add, size: 14),
                onPressed: () => onChanged((score + 1).clamp(0, 20)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPrimaryRoundsTable(
    MatchStateUi match,
    ActiveMatchNotifier notifier,
    bool isDesktop,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: OmnispexColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: OmnispexColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('PRIMARY OBJECTIVES PER ROUND (MAX 50)', style: OmnispexTypography.label),
          const SizedBox(height: 12),
          ...List.generate(5, (index) {
            final roundNum = index + 1;
            final isCurrent = match.currentRound == roundNum;
            final attScore = match.attackerPrimaryRounds[index];
            final defScore = match.defenderPrimaryRounds[index];

            return Container(
              margin: const EdgeInsets.symmetric(vertical: 4),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: isCurrent
                    ? OmnispexColors.surfaceCard
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: isCurrent ? OmnispexColors.amber : OmnispexColors.border,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'ROUND $roundNum',
                        style: OmnispexTypography.monoData.copyWith(
                          fontWeight: FontWeight.bold,
                          color: isCurrent ? OmnispexColors.amber : OmnispexColors.textPrimary,
                        ),
                      ),
                      if (isCurrent)
                        Text(
                          'ACTIVE ROUND',
                          style: OmnispexTypography.label.copyWith(color: OmnispexColors.amber),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (isDesktop)
                    Row(
                      children: [
                        Expanded(
                          child: _buildRapidPrimarySelector(
                            playerName: match.attackerName,
                            color: OmnispexColors.amber,
                            score: attScore,
                            onChanged: (val) => notifier.setPrimaryScore(
                              isAttacker: true,
                              roundIndex: index,
                              score: val,
                            ),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: _buildRapidPrimarySelector(
                            playerName: match.defenderName,
                            color: OmnispexColors.accent,
                            score: defScore,
                            onChanged: (val) => notifier.setPrimaryScore(
                              isAttacker: false,
                              roundIndex: index,
                              score: val,
                            ),
                          ),
                        ),
                      ],
                    )
                  else ...[
                    _buildRapidPrimarySelector(
                      playerName: match.attackerName,
                      color: OmnispexColors.amber,
                      score: attScore,
                      onChanged: (val) => notifier.setPrimaryScore(
                        isAttacker: true,
                        roundIndex: index,
                        score: val,
                      ),
                    ),
                    const SizedBox(height: 8),
                    _buildRapidPrimarySelector(
                      playerName: match.defenderName,
                      color: OmnispexColors.accent,
                      score: defScore,
                      onChanged: (val) => notifier.setPrimaryScore(
                        isAttacker: false,
                        roundIndex: index,
                        score: val,
                      ),
                    ),
                  ],
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildRapidPrimarySelector({
    required String playerName,
    required Color color,
    required int score,
    required ValueChanged<int> onChanged,
  }) {
    const presets = [0, 5, 10, 15];
    return Row(
      children: [
        SizedBox(
          width: 80,
          child: Text(
            playerName,
            style: OmnispexTypography.bodyMuted.copyWith(color: color, fontSize: 12),
            overflow: TextOverflow.ellipsis,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Row(
            children: presets.map((preset) {
              final isSelected = score == preset;
              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: InkWell(
                    onTap: () => onChanged(preset),
                    borderRadius: BorderRadius.circular(6),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: isSelected ? color : OmnispexColors.surface,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: isSelected ? color : OmnispexColors.border,
                        ),
                      ),
                      child: Text(
                        '$preset',
                        style: OmnispexTypography.monoData.copyWith(
                          color: isSelected ? Colors.black : OmnispexColors.textPrimary,
                          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  Widget _buildCpLog(MatchStateUi match) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: OmnispexColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: OmnispexColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('CP ACTIVITY LOG', style: OmnispexTypography.label),
          const SizedBox(height: 8),
          ...match.cpLog.take(6).map((entry) {
            final isGain = entry.contains('+');
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  Container(
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: isGain ? OmnispexColors.greenKill : OmnispexColors.redIneffective,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      entry,
                      style: OmnispexTypography.monoData.copyWith(
                        fontSize: 12,
                        color: OmnispexColors.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}

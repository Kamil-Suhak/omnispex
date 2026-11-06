import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/omnispex_models.dart';
import '../providers/app_state_provider.dart';
import '../services/bsdata_service.dart';
import '../theme/omnispex_colors.dart';
import '../theme/omnispex_typography.dart';

final collectionFactionFilterProvider =
    StateProvider<String>((ref) => 'All Factions');
final collectionSearchQueryProvider = StateProvider<String>((ref) => '');

class WishlistScreen extends ConsumerWidget {
  const WishlistScreen({super.key});

  void _showUpsertCollectionDialog(
    BuildContext context,
    WidgetRef ref, [
    WishlistItemUi? existing,
  ]) {
    final nameCtrl = TextEditingController(text: existing?.unitName ?? '');
    final factionCtrl = TextEditingController(
      text: existing?.factionName ??
          (ref.read(collectionFactionFilterProvider) != 'All Factions'
              ? ref.read(collectionFactionFilterProvider)
              : 'Adeptus Astartes'),
    );
    final pointsCtrl = TextEditingController(
      text: (existing?.pointsPerUnit ?? 100).toString(),
    );
    final desiredCtrl = TextEditingController(
      text: (existing?.quantityDesired ?? 5).toString(),
    );
    final notesCtrl = TextEditingController(text: existing?.notes ?? '');

    int unbuilt = existing?.unbuilt ?? (existing == null ? 5 : 0);
    int assembled = existing?.assembled ?? 0;
    int primed = existing?.primed ?? 0;
    int battleReady = existing?.battleReady ?? 0;
    int paradeReady = existing?.paradeReady ?? 0;
    var priority = existing?.priority ?? WishlistPriorityUi.medium;

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          return AlertDialog(
            backgroundColor: OmnispexColors.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: const BorderSide(color: OmnispexColors.border),
            ),
            title: Text(
              existing == null ? 'Add Unit to Collection' : 'Edit Collection Unit',
              style: OmnispexTypography.h3,
            ),
            content: SingleChildScrollView(
              child: SizedBox(
                width: 480,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextField(
                      controller: nameCtrl,
                      style: OmnispexTypography.body,
                      decoration: InputDecoration(
                        labelText: 'Unit Name',
                        labelStyle: OmnispexTypography.label,
                        filled: true,
                        fillColor: OmnispexColors.surfaceCard,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: const BorderSide(color: OmnispexColors.border),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: factionCtrl,
                      style: OmnispexTypography.body,
                      decoration: InputDecoration(
                        labelText: 'Faction Name',
                        labelStyle: OmnispexTypography.label,
                        filled: true,
                        fillColor: OmnispexColors.surfaceCard,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: const BorderSide(color: OmnispexColors.border),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: pointsCtrl,
                            keyboardType: TextInputType.number,
                            style: OmnispexTypography.monoData,
                            decoration: InputDecoration(
                              labelText: 'Points per Unit',
                              labelStyle: OmnispexTypography.label,
                              filled: true,
                              fillColor: OmnispexColors.surfaceCard,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                                borderSide: const BorderSide(color: OmnispexColors.border),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextField(
                            controller: desiredCtrl,
                            keyboardType: TextInputType.number,
                            style: OmnispexTypography.monoData,
                            decoration: InputDecoration(
                              labelText: 'Target Models',
                              labelStyle: OmnispexTypography.label,
                              filled: true,
                              fillColor: OmnispexColors.surfaceCard,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                                borderSide: const BorderSide(color: OmnispexColors.border),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text('HOBBY BREAKDOWN (MODELS)', style: OmnispexTypography.label),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: OmnispexColors.surfaceCard,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Column(
                        children: [
                          _buildDialogStageRow('Unbuilt (Sprue)', unbuilt, (v) {
                            setDialogState(() => unbuilt = v);
                          }),
                          const SizedBox(height: 8),
                          _buildDialogStageRow('Assembled', assembled, (v) {
                            setDialogState(() => assembled = v);
                          }),
                          const SizedBox(height: 8),
                          _buildDialogStageRow('Primed', primed, (v) {
                            setDialogState(() => primed = v);
                          }),
                          const SizedBox(height: 8),
                          _buildDialogStageRow('Battle Ready', battleReady, (v) {
                            setDialogState(() => battleReady = v);
                          }),
                          const SizedBox(height: 8),
                          _buildDialogStageRow('Parade Ready', paradeReady, (v) {
                            setDialogState(() => paradeReady = v);
                          }),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: notesCtrl,
                      style: OmnispexTypography.body,
                      decoration: InputDecoration(
                        labelText: 'Hobby Notes / Loadouts',
                        labelStyle: OmnispexTypography.label,
                        filled: true,
                        fillColor: OmnispexColors.surfaceCard,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: const BorderSide(color: OmnispexColors.border),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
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
                  final name = nameCtrl.text.trim();
                  if (name.isEmpty) return;

                  final now = DateTime.now().toIso8601String();
                  final pts = int.tryParse(pointsCtrl.text.trim()) ?? 100;
                  final desired = int.tryParse(desiredCtrl.text.trim()) ?? 1;
                  final totalOwned = unbuilt + assembled + primed + battleReady + paradeReady;

                  final item = WishlistItemUi(
                    id: existing?.id ?? 'item-${DateTime.now().millisecondsSinceEpoch}',
                    factionId: factionCtrl.text.trim().toLowerCase().replaceAll(' ', '-'),
                    factionSlug: factionCtrl.text.trim().toLowerCase().replaceAll(' ', '-'),
                    factionName: factionCtrl.text.trim(),
                    unitId: existing?.unitId ?? name.toLowerCase().replaceAll(' ', '_'),
                    unitName: name,
                    quantityDesired: desired,
                    quantityOwned: totalOwned,
                    pointsPerUnit: pts,
                    priority: priority,
                    state: (battleReady + paradeReady) >= desired
                        ? AcquisitionStateUi.battleReady
                        : (totalOwned >= desired
                            ? AcquisitionStateUi.assembled
                            : AcquisitionStateUi.wishlist),
                    notes: notesCtrl.text.trim(),
                    updatedAtIso: now,
                    unbuilt: unbuilt,
                    assembled: assembled,
                    primed: primed,
                    battleReady: battleReady,
                    paradeReady: paradeReady,
                  );

                  ref.read(personalStoreProvider.notifier).upsertWishlistItem(item);
                  Navigator.pop(ctx);
                },
                child: const Text('Save Unit'),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildDialogStageRow(
    String label,
    int count,
    ValueChanged<int> onChanged,
  ) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: OmnispexTypography.bodyMuted),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              style: IconButton.styleFrom(minimumSize: const Size(32, 32)),
              padding: EdgeInsets.zero,
              icon: const Icon(Icons.remove, size: 16),
              onPressed: () => onChanged((count - 1).clamp(0, 999)),
            ),
            SizedBox(
              width: 32,
              child: Text(
                '$count',
                textAlign: TextAlign.center,
                style: OmnispexTypography.monoData.copyWith(fontWeight: FontWeight.bold),
              ),
            ),
            IconButton(
              style: IconButton.styleFrom(minimumSize: const Size(32, 32)),
              padding: EdgeInsets.zero,
              icon: const Icon(Icons.add, size: 16),
              onPressed: () => onChanged((count + 1).clamp(0, 999)),
            ),
          ],
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(catalogueRevisionEpochProvider);
    final store = ref.watch(personalStoreProvider);
    final factionFilter = ref.watch(collectionFactionFilterProvider);
    final query = ref.watch(collectionSearchQueryProvider).toLowerCase();

    final allItems = store.wishlistItems;
    final filteredItems = allItems.where((i) {
      if (factionFilter != 'All Factions' && i.factionName != factionFilter) {
        return false;
      }
      if (query.isNotEmpty) {
        final matchesName = i.unitName.toLowerCase().contains(query);
        final matchesFaction = i.factionName.toLowerCase().contains(query);
        final matchesNotes = i.notes.toLowerCase().contains(query);
        if (!matchesName && !matchesFaction && !matchesNotes) return false;
      }
      return true;
    }).toList();

    // Summary calculations
    final totalModelsOwned = filteredItems.fold<int>(
      0,
      (sum, item) => sum + item.totalModelsOwned,
    );
    final totalModelsPainted = filteredItems.fold<int>(
      0,
      (sum, item) => sum + item.totalModelsPainted,
    );
    final totalUnbuilt = filteredItems.fold<int>(
      0,
      (sum, item) => sum + item.unbuilt,
    );
    final completionPct = totalModelsOwned > 0
        ? ((totalModelsPainted / totalModelsOwned) * 100).round()
        : 0;

    final availableFactions = <String>{
      'All Factions',
      ...allItems.map((i) => i.factionName),
      ...BsDataService.availableFactions.where((f) => f != 'All Factions'),
    }.toList();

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
                // Header Bar
                _buildHeader(context, ref),
                const SizedBox(height: 16),

                // Metrics Row
                Row(
                  children: [
                    Expanded(
                      child: _buildMetricTile(
                        label: 'MODELS OWNED',
                        value: '$totalModelsOwned',
                        accentColor: OmnispexColors.accent,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildMetricTile(
                        label: 'PAINT COMPLETION',
                        value: '$completionPct%',
                        accentColor: OmnispexColors.greenKill,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildMetricTile(
                        label: 'PILE OF SHAME',
                        value: '$totalUnbuilt',
                        accentColor: OmnispexColors.amber,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Filters Bar
                _buildFiltersBar(ref, availableFactions, factionFilter, isDesktop),
                const SizedBox(height: 16),

                // Collection Cards
                if (filteredItems.isEmpty)
                  _buildEmptyState(context, ref)
                else
                  ...filteredItems.map(
                    (item) => _buildCollectionUnitCard(context, ref, item),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, WidgetRef ref) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: OmnispexColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: OmnispexColors.border),
      ),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 12,
        runSpacing: 12,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('MINIATURE COLLECTION', style: OmnispexTypography.h2),
              const SizedBox(height: 2),
              Text(
                'Track physical miniatures across assembly and painting stages',
                style: OmnispexTypography.bodyMuted,
              ),
            ],
          ),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: OmnispexColors.amber,
              foregroundColor: Colors.black,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            ),
            onPressed: () => _showUpsertCollectionDialog(context, ref),
            icon: const Icon(Icons.add, size: 18),
            label: const Text('Add Unit', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  Widget _buildMetricTile({
    required String label,
    required String value,
    required Color accentColor,
  }) {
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
          Text(label, style: OmnispexTypography.label),
          const SizedBox(height: 8),
          Text(
            value,
            style: OmnispexTypography.h1.copyWith(
              color: accentColor,
              fontSize: 28,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFiltersBar(
    WidgetRef ref,
    List<String> factions,
    String selectedFaction,
    bool isDesktop,
  ) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: OmnispexColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: OmnispexColors.border),
      ),
      child: isDesktop
          ? Row(
              children: [
                Expanded(
                  flex: 3,
                  child: TextField(
                    style: OmnispexTypography.body,
                    decoration: InputDecoration(
                      hintText: 'Search units, factions, notes...',
                      hintStyle: const TextStyle(color: OmnispexColors.textMuted),
                      prefixIcon: const Icon(Icons.search, size: 18, color: OmnispexColors.textMuted),
                      filled: true,
                      fillColor: OmnispexColors.surfaceCard,
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: const BorderSide(color: OmnispexColors.border),
                      ),
                    ),
                    onChanged: (val) =>
                        ref.read(collectionSearchQueryProvider.notifier).state = val,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: DropdownButtonFormField<String>(
                    initialValue: selectedFaction,
                    isExpanded: true,
                    dropdownColor: OmnispexColors.surface,
                    style: OmnispexTypography.body,
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: OmnispexColors.surfaceCard,
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: const BorderSide(color: OmnispexColors.border),
                      ),
                    ),
                    items: factions.map((f) {
                      return DropdownMenuItem(
                        value: f,
                        child: Text(f, overflow: TextOverflow.ellipsis),
                      );
                    }).toList(),
                    onChanged: (val) {
                      if (val != null) {
                        ref.read(collectionFactionFilterProvider.notifier).state = val;
                      }
                    },
                  ),
                ),
              ],
            )
          : Column(
              children: [
                TextField(
                  style: OmnispexTypography.body,
                  decoration: InputDecoration(
                    hintText: 'Search units, factions, notes...',
                    hintStyle: const TextStyle(color: OmnispexColors.textMuted),
                    prefixIcon: const Icon(Icons.search, size: 18, color: OmnispexColors.textMuted),
                    filled: true,
                    fillColor: OmnispexColors.surfaceCard,
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: const BorderSide(color: OmnispexColors.border),
                    ),
                  ),
                  onChanged: (val) =>
                      ref.read(collectionSearchQueryProvider.notifier).state = val,
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  initialValue: selectedFaction,
                  isExpanded: true,
                  dropdownColor: OmnispexColors.surface,
                  style: OmnispexTypography.body,
                  decoration: InputDecoration(
                    filled: true,
                    fillColor: OmnispexColors.surfaceCard,
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: const BorderSide(color: OmnispexColors.border),
                    ),
                  ),
                  items: factions.map((f) {
                    return DropdownMenuItem(
                      value: f,
                      child: Text(f, overflow: TextOverflow.ellipsis),
                    );
                  }).toList(),
                  onChanged: (val) {
                    if (val != null) {
                      ref.read(collectionFactionFilterProvider.notifier).state = val;
                    }
                  },
                ),
              ],
            ),
    );
  }

  Widget _buildCollectionUnitCard(
    BuildContext context,
    WidgetRef ref,
    WishlistItemUi item,
  ) {
    final notifier = ref.read(personalStoreProvider.notifier);
    final totalOwned = item.totalModelsOwned;
    final totalPainted = item.totalModelsPainted;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: OmnispexColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: OmnispexColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Unit Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(item.unitName, style: OmnispexTypography.h3),
                    const SizedBox(height: 2),
                    Text(
                      '${item.factionName}  •  ${item.pointsPerUnit} pts/unit',
                      style: OmnispexTypography.bodyMuted.copyWith(fontSize: 12),
                    ),
                  ],
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '$totalPainted / $totalOwned Painted',
                    style: OmnispexTypography.monoData.copyWith(
                      color: totalPainted == totalOwned && totalOwned > 0
                          ? OmnispexColors.greenKill
                          : OmnispexColors.textPrimary,
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    icon: const Icon(Icons.edit_outlined, size: 18),
                    onPressed: () => _showUpsertCollectionDialog(context, ref, item),
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete_outline, size: 18, color: OmnispexColors.redIneffective),
                    onPressed: () => notifier.deleteWishlistItem(item.id),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Horizontal Progress Bar
          _buildStageProgressBar(item),
          const SizedBox(height: 12),

          // 5-Stage Steppers
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _buildStageStepper(
                  label: 'Unbuilt',
                  count: item.unbuilt,
                  color: OmnispexColors.textMuted,
                  onChanged: (val) {
                    notifier.upsertWishlistItem(item.copyWith(unbuilt: val));
                  },
                ),
                const SizedBox(width: 8),
                _buildStageStepper(
                  label: 'Assembled',
                  count: item.assembled,
                  color: OmnispexColors.accent,
                  onChanged: (val) {
                    notifier.upsertWishlistItem(item.copyWith(assembled: val));
                  },
                ),
                const SizedBox(width: 8),
                _buildStageStepper(
                  label: 'Primed',
                  count: item.primed,
                  color: OmnispexColors.purple,
                  onChanged: (val) {
                    notifier.upsertWishlistItem(item.copyWith(primed: val));
                  },
                ),
                const SizedBox(width: 8),
                _buildStageStepper(
                  label: 'Battle Ready',
                  count: item.battleReady,
                  color: OmnispexColors.greenKill,
                  onChanged: (val) {
                    notifier.upsertWishlistItem(item.copyWith(battleReady: val));
                  },
                ),
                const SizedBox(width: 8),
                _buildStageStepper(
                  label: 'Parade Ready',
                  count: item.paradeReady,
                  color: OmnispexColors.amber,
                  onChanged: (val) {
                    notifier.upsertWishlistItem(item.copyWith(paradeReady: val));
                  },
                ),
              ],
            ),
          ),
          if (item.notes.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              item.notes,
              style: OmnispexTypography.bodyMuted.copyWith(fontSize: 12),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildStageProgressBar(WishlistItemUi item) {
    final total = item.totalModelsOwned;
    if (total == 0) {
      return Container(
        height: 6,
        decoration: BoxDecoration(
          color: OmnispexColors.surfaceCard,
          borderRadius: BorderRadius.circular(3),
        ),
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(3),
      child: SizedBox(
        height: 6,
        child: Row(
          children: [
            if (item.paradeReady > 0)
              Expanded(
                flex: item.paradeReady,
                child: Container(color: OmnispexColors.amber),
              ),
            if (item.battleReady > 0)
              Expanded(
                flex: item.battleReady,
                child: Container(color: OmnispexColors.greenKill),
              ),
            if (item.primed > 0)
              Expanded(
                flex: item.primed,
                child: Container(color: OmnispexColors.purple),
              ),
            if (item.assembled > 0)
              Expanded(
                flex: item.assembled,
                child: Container(color: OmnispexColors.accent),
              ),
            if (item.unbuilt > 0)
              Expanded(
                flex: item.unbuilt,
                child: Container(color: OmnispexColors.border),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildStageStepper({
    required String label,
    required int count,
    required Color color,
    required ValueChanged<int> onChanged,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: OmnispexColors.surfaceCard,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label, style: OmnispexTypography.label.copyWith(color: color, fontSize: 11)),
          const SizedBox(width: 4),
          IconButton(
            style: IconButton.styleFrom(minimumSize: const Size(28, 28)),
            padding: EdgeInsets.zero,
            icon: const Icon(Icons.remove, size: 14),
            onPressed: () => onChanged((count - 1).clamp(0, 999)),
          ),
          SizedBox(
            width: 24,
            child: Text(
              '$count',
              textAlign: TextAlign.center,
              style: OmnispexTypography.monoData.copyWith(
                fontWeight: FontWeight.bold,
                fontSize: 12,
              ),
            ),
          ),
          IconButton(
            style: IconButton.styleFrom(minimumSize: const Size(28, 28)),
            padding: EdgeInsets.zero,
            icon: const Icon(Icons.add, size: 14),
            onPressed: () => onChanged((count + 1).clamp(0, 999)),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context, WidgetRef ref) {
    return Container(
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: OmnispexColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: OmnispexColors.border),
      ),
      child: Center(
        child: Column(
          children: [
            const Icon(Icons.inventory_2_outlined, size: 40, color: OmnispexColors.textMuted),
            const SizedBox(height: 12),
            Text('No units in this collection view', style: OmnispexTypography.h3),
            const SizedBox(height: 4),
            Text(
              'Add your first unit using the button above to start tracking painting progress.',
              style: OmnispexTypography.bodyMuted,
            ),
          ],
        ),
      ),
    );
  }
}

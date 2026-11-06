import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/omnispex_models.dart';
import '../providers/app_state_provider.dart';
import '../services/personal_data_service.dart';
import '../theme/omnispex_colors.dart';
import '../theme/omnispex_typography.dart';

class ImportRosterDialog extends ConsumerStatefulWidget {
  const ImportRosterDialog({super.key});

  @override
  ConsumerState<ImportRosterDialog> createState() => _ImportRosterDialogState();
}

class _ImportRosterDialogState extends ConsumerState<ImportRosterDialog> {
  final TextEditingController _codeCtrl = TextEditingController();
  bool _isLoading = false;
  String? _error;
  ArmyListUi? _fetchedRoster;

  @override
  void dispose() {
    _codeCtrl.dispose();
    super.dispose();
  }

  Future<void> _fetchRoster() async {
    final code = _codeCtrl.text.trim().toUpperCase();
    if (code.length != 6) {
      setState(() => _error = 'Please enter a valid 6-character share code.');
      return;
    }

    setState(() {
      _isLoading = true;
      _error = null;
      _fetchedRoster = null;
    });

    try {
      final roster = await PersonalDataService.getSharedRoster(shareCode: code);
      if (mounted) {
        if (roster == null) {
          setState(() {
            _error = 'Roster not found or share code has expired.';
            _isLoading = false;
          });
        } else {
          setState(() {
            _fetchedRoster = roster;
            _isLoading = false;
          });
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = 'Failed to fetch roster: $e';
          _isLoading = false;
        });
      }
    }
  }

  void _importRoster() {
    if (_fetchedRoster == null) return;
    // Generate fresh local ID to avoid collisions
    final imported = _fetchedRoster!.copyWith(
      id: 'list-imported-${DateTime.now().millisecondsSinceEpoch}',
      updatedAtIso: DateTime.now().toIso8601String(),
    );

    ref.read(personalStoreProvider.notifier).upsertArmyList(imported);
    ref.read(activeArmyListIdProvider.notifier).state = imported.id;

    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Imported "${imported.name}" into personal lists.'),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: OmnispexColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: OmnispexColors.border),
      ),
      title: Text('Import Roster by Code', style: OmnispexTypography.h3),
      content: SizedBox(
        width: 400,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Enter the 6-character share code provided by another player or device.',
              style: OmnispexTypography.bodyMuted.copyWith(fontSize: 12),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _codeCtrl,
                    textCapitalization: TextCapitalization.characters,
                    maxLength: 6,
                    style: OmnispexTypography.monoDataLarge.copyWith(
                      letterSpacing: 4,
                      fontSize: 20,
                    ),
                    decoration: InputDecoration(
                      hintText: 'CODE32',
                      counterText: '',
                      filled: true,
                      fillColor: OmnispexColors.surfaceCard,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: const BorderSide(color: OmnispexColors.border),
                      ),
                    ),
                    onSubmitted: (_) => _fetchRoster(),
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: OmnispexColors.amber,
                    foregroundColor: Colors.black,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  ),
                  onPressed: _isLoading ? null : _fetchRoster,
                  child: _isLoading
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.black),
                        )
                      : const Text('Fetch', style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ],
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: OmnispexColors.surfaceCard,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: OmnispexColors.redIneffective),
                ),
                child: Text(
                  _error!,
                  style: OmnispexTypography.bodyMuted.copyWith(
                    color: OmnispexColors.redIneffective,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
            if (_fetchedRoster != null) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: OmnispexColors.surfaceCard,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: OmnispexColors.amber),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _fetchedRoster!.name,
                      style: OmnispexTypography.h3.copyWith(fontSize: 16),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${_fetchedRoster!.factionName} • ${_fetchedRoster!.totalPoints} / ${_fetchedRoster!.pointsLimit} PTS',
                      style: OmnispexTypography.bodyMuted.copyWith(fontSize: 12),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${_fetchedRoster!.units.length} Units • ${_fetchedRoster!.detachments.length} Detachment(s)',
                      style: OmnispexTypography.monoData.copyWith(
                        fontSize: 12,
                        color: OmnispexColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel', style: TextStyle(color: OmnispexColors.textMuted)),
        ),
        if (_fetchedRoster != null)
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: OmnispexColors.amber,
              foregroundColor: Colors.black,
            ),
            onPressed: _importRoster,
            child: const Text('Import Roster', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
      ],
    );
  }
}

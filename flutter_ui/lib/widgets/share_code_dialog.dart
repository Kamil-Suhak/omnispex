import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/omnispex_models.dart';
import '../services/personal_data_service.dart';
import '../theme/omnispex_colors.dart';
import '../theme/omnispex_typography.dart';

class ShareCodeDialog extends StatefulWidget {
  final ArmyListUi list;

  const ShareCodeDialog({super.key, required this.list});

  @override
  State<ShareCodeDialog> createState() => _ShareCodeDialogState();
}

class _ShareCodeDialogState extends State<ShareCodeDialog> {
  bool _isLoading = true;
  String? _shareCode;
  String? _error;

  @override
  void initState() {
    super.initState();
    _generateCode();
  }

  Future<void> _generateCode() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final res = await PersonalDataService.shareRoster(list: widget.list);
      final code = res?['share_code']?.toString();
      if (mounted) {
        setState(() {
          _shareCode = code;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = 'Failed to generate share code: $e';
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: OmnispexColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: OmnispexColors.border),
      ),
      title: Text('Share Army Roster', style: OmnispexTypography.h3),
      content: SizedBox(
        width: 380,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Text(
              widget.list.name,
              style: OmnispexTypography.body.copyWith(fontWeight: FontWeight.w600),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 4),
            Text(
              '${widget.list.factionName} • ${widget.list.totalPoints} PTS',
              style: OmnispexTypography.bodyMuted.copyWith(fontSize: 12),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            if (_isLoading)
              const Padding(
                padding: EdgeInsets.all(24),
                child: CircularProgressIndicator(color: OmnispexColors.amber),
              )
            else if (_error != null)
              Container(
                padding: const EdgeInsets.all(12),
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
                  textAlign: TextAlign.center,
                ),
              )
            else ...[
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                decoration: BoxDecoration(
                  color: OmnispexColors.surfaceCard,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: OmnispexColors.amber),
                ),
                child: SelectableText(
                  _shareCode ?? '------',
                  style: OmnispexTypography.monoDataLarge.copyWith(
                    fontSize: 34,
                    letterSpacing: 6,
                    fontWeight: FontWeight.bold,
                    color: OmnispexColors.amber,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Anyone with this 6-character code can import your roster on any device.',
                style: OmnispexTypography.bodyMuted.copyWith(fontSize: 12),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: OmnispexColors.textPrimary,
                      side: const BorderSide(color: OmnispexColors.border),
                    ),
                    onPressed: () {
                      if (_shareCode != null) {
                        Clipboard.setData(ClipboardData(text: _shareCode!));
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Code copied to clipboard'),
                            duration: Duration(seconds: 2),
                          ),
                        );
                      }
                    },
                    icon: const Icon(Icons.copy, size: 16),
                    label: const Text('Copy Code'),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Close', style: TextStyle(color: OmnispexColors.textMuted)),
        ),
      ],
    );
  }
}

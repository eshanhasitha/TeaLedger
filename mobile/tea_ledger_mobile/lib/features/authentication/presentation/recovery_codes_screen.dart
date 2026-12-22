import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/recovery_repository.dart';
import '../models/recovery_status.dart';

class RecoveryCodesScreen extends ConsumerStatefulWidget {
  const RecoveryCodesScreen({super.key, this.isSinhala = false});

  final bool isSinhala;

  @override
  ConsumerState<RecoveryCodesScreen> createState() =>
      _RecoveryCodesScreenState();
}

class _RecoveryCodesScreenState extends ConsumerState<RecoveryCodesScreen> {
  static const _navy = Color(0xFF193358);
  static const _green = Color(0xFF19764C);

  final _passwordController = TextEditingController();

  RecoveryStatus? _status;

  List<String> _codes = [];

  bool _loading = true;
  bool _generating = false;
  bool _saved = false;

  String? _error;

  String _tr(String en, String si) => widget.isSinhala ? si : en;

  @override
  void initState() {
    super.initState();
    _loadStatus();
  }

  Future<void> _loadStatus() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final status = await ref.read(recoveryRepositoryProvider).getStatus();

      if (!mounted) return;

      setState(() => _status = status);
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _error = _tr(
          'Unable to load recovery status.',
          'ප්‍රතිසාධන තත්ත්වය ලබාගත නොහැක.',
        );
      });
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _generateCodes() async {
    if (_generating) return;

    if (_passwordController.text.isEmpty) {
      setState(() {
        _error = _tr(
          'Enter your current password.',
          'වත්මන් මුරපදය ඇතුළත් කරන්න.',
        );
      });
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(_tr('Generate recovery codes?', 'ප්‍රතිසාධන කේත සාදන්නද?')),
        content: Text(
          _tr(
            'All previous recovery codes will become invalid.',
            'පෙර ප්‍රතිසාධන කේත සියල්ල අවලංගු වේ.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(_tr('Cancel', 'අවලංගු කරන්න')),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(_tr('Generate', 'සාදන්න')),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() {
      _generating = true;
      _error = null;
    });

    try {
      final codes = await ref
          .read(recoveryRepositoryProvider)
          .generateCodes(currentPassword: _passwordController.text);

      if (!mounted) return;

      _passwordController.clear();

      setState(() {
        _codes = codes;
        _saved = false;

        _status = RecoveryStatus(
          isConfigured: codes.isNotEmpty,
          remainingCodes: codes.length,
        );
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _error = _tr(
          'Unable to generate codes. Check your password '
              'or try again later.',
          'කේත සෑදීමට නොහැක. මුරපදය පරීක්ෂා කරන්න.',
        );
      });
    } finally {
      if (mounted) {
        setState(() => _generating = false);
      }
    }
  }

  @override
  void dispose() {
    _passwordController.dispose();
    _codes = [];
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: _navy,
        title: Text(_tr('Recovery Codes', 'ප්‍රතිසාධන කේත')),
      ),
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : RefreshIndicator(
                onRefresh: _loadStatus,
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    Card(
                      color: Colors.white,
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(Icons.security, color: _green, size: 32),
                            const SizedBox(height: 12),
                            Text(
                              _tr('Password recovery', 'මුරපද ප්‍රතිසාධනය'),
                              style: const TextStyle(
                                color: _navy,
                                fontSize: 18,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              _status == null
                                  ? _tr(
                                      'Status unavailable',
                                      'තත්ත්වය ලබාගත නොහැක',
                                    )
                                  : _status!.isConfigured
                                  ? _tr(
                                      'Recovery codes configured',
                                      'ප්‍රතිසාධන කේත සකසා ඇත',
                                    )
                                  : _tr(
                                      'Recovery codes not configured',
                                      'ප්‍රතිසාධන කේත සකසා නැත',
                                    ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              '${_status?.remainingCodes ?? 0}',
                              style: const TextStyle(
                                fontSize: 32,
                                color: _green,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              _tr(
                                'Unused recovery codes',
                                'භාවිත නොකළ ප්‍රතිසාධන කේත',
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    if (_codes.isEmpty) ...[
                      Text(
                        _tr(
                          'Confirm your current password',
                          'වත්මන් මුරපදය තහවුරු කරන්න',
                        ),
                        style: const TextStyle(
                          color: _navy,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _passwordController,
                        enabled: !_generating,
                        obscureText: true,
                        autocorrect: false,
                        enableSuggestions: false,
                        decoration: InputDecoration(
                          labelText: _tr('Current password', 'වත්මන් මුරපදය'),
                          filled: true,
                          fillColor: Colors.white,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      SizedBox(
                        height: 48,
                        child: ElevatedButton(
                          onPressed: _generating ? null : _generateCodes,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _navy,
                            foregroundColor: Colors.white,
                          ),
                          child: _generating
                              ? const SizedBox(
                                  height: 20,
                                  width: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : Text(
                                  _tr('Generate new codes', 'නව කේත සාදන්න'),
                                ),
                        ),
                      ),
                    ],
                    if (_error != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        _error!,
                        style: const TextStyle(color: Color(0xFFB42318)),
                      ),
                    ],
                    if (_codes.isNotEmpty) ...[
                      Text(
                        _tr(
                          'Save your recovery codes',
                          'ප්‍රතිසාධන කේත සුරකින්න',
                        ),
                        style: const TextStyle(
                          fontSize: 20,
                          color: _navy,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _tr(
                          'These codes are displayed only once. '
                              'Write them down and keep them safe. '
                              'Do not share them with anyone.',
                          'මෙම කේත එක් වරක් පමණක් පෙන්වයි. '
                              'ආරක්ෂිතව ලියා තබා ගන්න. '
                              'කිසිවෙකු සමඟ බෙදා නොගන්න.',
                        ),
                      ),
                      const SizedBox(height: 12),
                      ..._codes.asMap().entries.map(
                        (entry) => Card(
                          color: Colors.white,
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: SelectableText(
                              '${entry.key + 1}. ${entry.value}',
                              style: const TextStyle(
                                fontFamily: 'monospace',
                                fontSize: 13,
                                color: _navy,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ),
                      CheckboxListTile(
                        value: _saved,
                        onChanged: (value) {
                          setState(() {
                            _saved = value ?? false;
                          });
                        },
                        title: Text(
                          _tr(
                            'I have saved my recovery codes.',
                            'මම ප්‍රතිසාධන කේත සුරැකුවෙමි.',
                          ),
                        ),
                      ),
                      ElevatedButton(
                        onPressed: !_saved
                            ? null
                            : () {
                                setState(() {
                                  _codes = [];
                                  _saved = false;
                                });
                              },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _navy,
                          foregroundColor: Colors.white,
                        ),
                        child: Text(_tr('Done', 'අවසන්')),
                      ),
                    ],
                    const SizedBox(height: 16),
                    Text(
                      _tr(
                        'Keep your recovery codes somewhere safe '
                            'outside this application.',
                        'ප්‍රතිසාධන කේත යෙදුමෙන් පිටත '
                            'ආරක්ෂිත ස්ථානයක තබා ගන්න.',
                      ),
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}

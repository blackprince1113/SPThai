import 'package:flutter/material.dart';
import 'package:superthai/core/services/data_service.dart';
import 'package:superthai/features/lessons/data/lesson_repository.dart';
import 'package:superthai/ui/widgets/common/shared_core_widgets.dart';

enum BackupMode { backup, restore }

enum BackupState { idle, running, completed, error }

class BackupScreen extends StatefulWidget {
  const BackupScreen({super.key});

  @override
  State<BackupScreen> createState() => _BackupScreenState();
}

class _BackupScreenState extends State<BackupScreen> {
  BackupMode _mode = BackupMode.backup;
  BackupState _state = BackupState.idle;
  double _progress = 0.0;
  String _statusMessage = '';
  BackupResult? _backupResult;
  RestoreResult? _restoreResult;
  String? _errorMessage;

  Future<void> _startBackup() async {
    setState(() {
      _mode = BackupMode.backup;
      _state = BackupState.running;
      _progress = 0.0;
      _statusMessage = 'Preparing backup...';
      _backupResult = null;
      _restoreResult = null;
      _errorMessage = null;
    });

    try {
      final res = await DataService.instance.backupLessonPlans(
        onProgress: (p, status) {
          if (mounted) {
            setState(() {
              _progress = p;
              _statusMessage = status;
            });
          }
        },
      );

      if (mounted) {
        setState(() {
          _state = BackupState.completed;
          _progress = 1.0;
          _backupResult = res;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _state = BackupState.error;
          _errorMessage = e.toString();
        });
      }
    }
  }

  Future<void> _startRestore() async {
    final confirmed = await _showRestoreConfirmationDialog();
    if (!confirmed || !mounted) return;

    setState(() {
      _mode = BackupMode.restore;
      _state = BackupState.running;
      _progress = 0.0;
      _statusMessage = 'Preparing restore...';
      _backupResult = null;
      _restoreResult = null;
      _errorMessage = null;
    });

    try {
      final res = await DataService.instance.restoreBackupLessonPlans(
        onProgress: (p, status) {
          if (mounted) {
            setState(() {
              _progress = p;
              _statusMessage = status;
            });
          }
        },
      );

      if (mounted) {
        setState(() {
          _state = BackupState.completed;
          _progress = 1.0;
          _restoreResult = res;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _state = BackupState.error;
          _errorMessage = e.toString();
        });
      }
    }
  }

  Future<bool> _showRestoreConfirmationDialog() async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        title: const Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: Colors.deepOrange),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                'Confirm Restore Backup',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
        content: const Text(
          'This action will overwrite lesson_plans_v2 with data from backup_lesson_plans, and then automatically create a fresh backup.\n\nAre you sure you want to proceed?',
        ),
        actionsPadding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        actions: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.deepOrange,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: () => Navigator.of(context).pop(true),
                child: const Text(
                  'RESTORE NOW',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.grey.shade700,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  side: BorderSide(color: Colors.grey.shade400),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text(
                  'CANCEL',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
    return result ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final activeColor =
        _mode == BackupMode.backup ? Colors.indigo : Colors.deepOrange;

    return PopScope(
      canPop: _state != BackupState.running,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && _state == BackupState.running) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                '${_mode == BackupMode.backup ? "Backup" : "Restore"} in progress. Please wait...',
              ),
              duration: const Duration(seconds: 2),
            ),
          );
        }
      },
      child: Scaffold(
        appBar: const ThaiAppBar(
          title: "Backup & Restore",
          showProfile: false,
          centerTitle: true,
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (_state == BackupState.idle) _buildIdleView(),
              if (_state == BackupState.running) _buildRunningView(theme, activeColor),
              if (_state == BackupState.completed) _buildCompletedView(theme, activeColor),
              if (_state == BackupState.error) _buildErrorView(theme, activeColor),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildIdleView() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Descriptions container for both options
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.indigo.withValues(alpha: 0.04),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.indigo.withValues(alpha: 0.12)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Backup Description
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: const BoxDecoration(
                      color: Colors.indigo,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.backup_table_rounded,
                      size: 24,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Backup Data',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.indigo,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Scan all lesson_plans_v2 data and copy changed items to backup_lesson_plans.',
                          style: TextStyle(
                            fontSize: 13,
                            color: Colors.grey.shade700,
                            height: 1.3,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Divider(height: 1),
              ),
              // Restore Description
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: const BoxDecoration(
                      color: Colors.deepOrange,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.settings_backup_restore_rounded,
                      size: 24,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Restore Backup',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.deepOrange,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Restore backup_lesson_plans to lesson_plans_v2 and re-backup to refresh backup_lesson_plans.',
                          style: TextStyle(
                            fontSize: 13,
                            color: Colors.grey.shade700,
                            height: 1.3,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 28),
        // Two action buttons stacked vertically from top to bottom
        Column(
          children: [
            SizedBox(
              width: double.infinity,
              child: ThaiButton(
                text: "START BACKUP",
                color: Colors.indigo,
                onPressed: _startBackup,
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ThaiButton(
                text: "RESTORE BACKUP",
                color: Colors.deepOrange,
                onPressed: _startRestore,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildRunningView(ThemeData theme, Color activeColor) {
    final percentage = (_progress * 100).clamp(0, 100).toInt();
    final actionLabel =
        _mode == BackupMode.backup ? 'Backing up data' : 'Restoring data';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  strokeWidth: 3,
                  color: activeColor,
                ),
              ),
              const SizedBox(width: 12),
              Text(
                '$actionLabel... ($percentage%)',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: activeColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: _progress,
              minHeight: 14,
              backgroundColor: activeColor.withValues(alpha: 0.1),
              color: activeColor,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            _statusMessage,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              color: theme.textTheme.bodyMedium?.color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCompletedView(ThemeData theme, Color activeColor) {
    final backupRes = _backupResult;
    final restoreRes = _restoreResult;

    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Colors.green.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: Colors.green.withValues(alpha: 0.3)),
          ),
          child: Column(
            children: [
              const Icon(
                Icons.check_circle_rounded,
                size: 64,
                color: Colors.green,
              ),
              const SizedBox(height: 12),
              Text(
                _mode == BackupMode.backup
                    ? 'Backup Completed Successfully!'
                    : 'Restore & Re-Backup Completed!',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Colors.green,
                ),
              ),
              const SizedBox(height: 20),
              if (_mode == BackupMode.backup && backupRes != null) ...[
                _buildStatRow(
                  icon: Icons.library_books_rounded,
                  label: 'Total Lesson Plans',
                  value: '${backupRes.totalSourcePlans} plans',
                ),
                const Divider(height: 20),
                _buildStatRow(
                  icon: Icons.edit_note_rounded,
                  label: 'Updated Lesson Plans',
                  value: '${backupRes.updatedPlans} items',
                ),
                const Divider(height: 20),
                _buildStatRow(
                  icon: Icons.list_alt_rounded,
                  label: 'Updated Steps',
                  value: '${backupRes.updatedSteps} items',
                ),
                if (backupRes.deletedPlans > 0 || backupRes.deletedSteps > 0) ...[
                  const Divider(height: 20),
                  _buildStatRow(
                    icon: Icons.delete_sweep_rounded,
                    label: 'Deleted Stale Items',
                    value:
                        '${backupRes.deletedPlans} plans (${backupRes.deletedSteps} steps)',
                  ),
                ],
                const Divider(height: 20),
                _buildStatRow(
                  icon: Icons.speed_rounded,
                  label: 'Unchanged Items (Skipped)',
                  value: '${backupRes.skippedCount} items',
                ),
              ],
              if (_mode == BackupMode.restore && restoreRes != null) ...[
                _buildStatRow(
                  icon: Icons.library_books_rounded,
                  label: 'Total Backup Plans',
                  value: '${restoreRes.totalBackupPlans} plans',
                ),
                const Divider(height: 20),
                _buildStatRow(
                  icon: Icons.restore_rounded,
                  label: 'Restored Lesson Plans',
                  value: '${restoreRes.restoredPlans} items',
                ),
                const Divider(height: 20),
                _buildStatRow(
                  icon: Icons.list_alt_rounded,
                  label: 'Restored Steps',
                  value: '${restoreRes.restoredSteps} items',
                ),
                if (restoreRes.deletedPlans > 0 ||
                    restoreRes.deletedSteps > 0) ...[
                  const Divider(height: 20),
                  _buildStatRow(
                    icon: Icons.delete_sweep_rounded,
                    label: 'Deleted Stale Items',
                    value:
                        '${restoreRes.deletedPlans} plans (${restoreRes.deletedSteps} steps)',
                  ),
                ],
                const Divider(height: 20),
                _buildStatRow(
                  icon: Icons.backup_rounded,
                  label: 'Re-backup Updated Plans',
                  value: '${restoreRes.backupResult.updatedPlans} items',
                ),
                const Divider(height: 20),
                _buildStatRow(
                  icon: Icons.check_rounded,
                  label: 'Re-backup Updated Steps',
                  value: '${restoreRes.backupResult.updatedSteps} items',
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 28),
        ThaiButton(
          text: _mode == BackupMode.backup ? "BACK UP AGAIN" : "RESTORE AGAIN",
          color: activeColor,
          onPressed: _mode == BackupMode.backup ? _startBackup : _startRestore,
        ),
        const SizedBox(height: 12),
        TextButton(
          onPressed: () {
            setState(() {
              _state = BackupState.idle;
            });
          },
          child: const Text('BACK TO MENU'),
        ),
      ],
    );
  }

  Widget _buildStatRow({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Row(
      children: [
        Icon(icon, size: 20, color: Colors.grey.shade700),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey.shade800,
            ),
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  Widget _buildErrorView(ThemeData theme, Color activeColor) {
    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Colors.red.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: Colors.red.withValues(alpha: 0.3)),
          ),
          child: Column(
            children: [
              const Icon(
                Icons.error_outline_rounded,
                size: 64,
                color: Colors.red,
              ),
              const SizedBox(height: 12),
              Text(
                _mode == BackupMode.backup ? 'Backup Failed' : 'Restore Failed',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.red,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                _errorMessage ?? 'An unknown error occurred.',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 14),
              ),
            ],
          ),
        ),
        const SizedBox(height: 28),
        ThaiButton(
          text: _mode == BackupMode.backup ? "RETRY BACKUP" : "RETRY RESTORE",
          color: activeColor,
          onPressed: _mode == BackupMode.backup ? _startBackup : _startRestore,
        ),
        const SizedBox(height: 12),
        TextButton(
          onPressed: () {
            setState(() {
              _state = BackupState.idle;
            });
          },
          child: const Text('BACK TO MENU'),
        ),
      ],
    );
  }
}

import 'package:trustcue_mobile/features/localization/presentation/translations/app_translations.dart';
import 'package:flutter/material.dart';

/// User choice for deleting reports.
enum DeleteReportChoice { cancel, deviceOnly, deviceAndCloud }

/// Modal dialog requesting explicit confirmation prior to deleting a locally saved report.
///
/// Principles:
/// - Explicit user confirmation required.
/// - Clear copy stating data is permanently removed from device storage.
/// - When cloud sync is active, distinguishes device-only deletion from cloud tombstone deletion.
/// - Never performs unintended or silent deletions.
class DeleteConfirmationDialog extends StatelessWidget {
  final bool isSyncEnabled;
  final int count;

  const DeleteConfirmationDialog({
    super.key,
    this.isSyncEnabled = false,
    this.count = 1,
  });

  /// Displays the confirmation dialog and returns the chosen [DeleteReportChoice].
  static Future<DeleteReportChoice> show(
    BuildContext context, {
    bool isSyncEnabled = false,
    int count = 1,
  }) async {
    final result = await showDialog<DeleteReportChoice>(
      context: context,
      barrierDismissible: true,
      builder: (context) =>
          DeleteConfirmationDialog(isSyncEnabled: isSyncEnabled, count: count),
    );
    return result ?? DeleteReportChoice.cancel;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isPlural = count > 1;
    final titleText = isPlural
        ? 'Delete $count saved reports?'
        : 'Delete saved report?';
    final keepText = isPlural ? 'Keep reports' : 'Keep report';
    final bodyText = isSyncEnabled
        ? (isPlural
              ? 'These $count selected reports may have backups on your cloud account.\n\n'
                    '• Delete from device only: Removes local text and findings while preserving cloud backup summaries.\n'
                    '• Delete from device & cloud: Permanently removes the reports from this device and wipes cloud backups.'
              : 'This report is backed up to your cloud account.\n\n'
                    '• Delete from device only: Removes local text and findings while preserving the cloud backup summary.\n'
                    '• Delete from device & cloud: Permanently removes the report from this device and wipes the cloud backup.')
        : (isPlural
              ? 'This removes $count selected reports from this device.\n\n'
                    'Reviewed text and associated indicator findings will be permanently deleted from local storage.'
              : 'This removes the saved report from this device.\n\n'
                    'Reviewed text and associated indicator findings will be permanently deleted from local storage.');

    return AlertDialog(
      title: Row(
        children: [
          Icon(Icons.delete_outline, color: theme.colorScheme.error, size: 24),
          const SizedBox(width: 8),
          Expanded(child: Text(titleText)),
        ],
      ),
      content: SingleChildScrollView(
        child: Text(bodyText, style: theme.textTheme.bodyMedium),
      ),
      actionsOverflowButtonSpacing: 8,
      actions: isSyncEnabled
          ? [
              TextButton(
                onPressed: () =>
                    Navigator.of(context).pop(DeleteReportChoice.cancel),
                child: Text(keepText),
              ),
              OutlinedButton(
                onPressed: () =>
                    Navigator.of(context).pop(DeleteReportChoice.deviceOnly),
                child: Text(trOr('ui_device_only_4d9344', 'Device only')),
              ),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: theme.colorScheme.error,
                  foregroundColor: theme.colorScheme.onError,
                ),
                onPressed: () =>
                    Navigator.of(context)
                        .pop(DeleteReportChoice.deviceAndCloud),
                child: Text(trOr('ui_device_cloud_c896c3', 'Device & Cloud')),
              ),
            ]
          : [
              TextButton(
                onPressed: () =>
                    Navigator.of(context).pop(DeleteReportChoice.cancel),
                child: Text(keepText),
              ),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: theme.colorScheme.error,
                  foregroundColor: theme.colorScheme.onError,
                ),
                onPressed: () =>
                    Navigator.of(context).pop(DeleteReportChoice.deviceOnly),
                child: Text(
                  trOr('ui_delete_from_device_aaaaec', 'Delete from device'),
                ),
              ),
            ],
    );
  }
}

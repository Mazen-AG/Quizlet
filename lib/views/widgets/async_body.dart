import 'package:flutter/material.dart';

/// Loading spinner, error message with retry, or an empty-state text.
class StatusMessage extends StatelessWidget {
  const StatusMessage({
    super.key,
    this.loading = false,
    this.error,
    this.empty,
    this.onRetry,
  });

  final bool loading;
  final String? error;
  final String? empty;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (loading) {
      return const Padding(
        padding: EdgeInsets.all(24),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    final text = error ?? empty;
    if (text == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        spacing: 12,
        children: [
          Icon(
            error != null ? Icons.error_outline : Icons.inbox_outlined,
            color: error != null
                ? theme.colorScheme.error
                : theme.colorScheme.onSurfaceVariant,
          ),
          Text(text, textAlign: TextAlign.center),
          if (error != null && onRetry != null)
            OutlinedButton(onPressed: onRetry, child: const Text('Try again')),
        ],
      ),
    );
  }
}

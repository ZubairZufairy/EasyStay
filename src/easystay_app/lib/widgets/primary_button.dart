import 'package:flutter/material.dart';

class PrimaryButton extends StatelessWidget {
  final String label;
  final String? semanticsLabel;
  final VoidCallback? onPressed;
  final bool isLoading;

  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.semanticsLabel,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveOnPressed = isLoading ? null : onPressed;

    return Semantics(
      button: true,
      enabled: effectiveOnPressed != null,
      label: semanticsLabel ?? label,
      child: SizedBox(
        width: double.infinity,
        height: 48,
        child: FilledButton(
          onPressed: effectiveOnPressed,
          style: FilledButton.styleFrom(
            minimumSize: const Size.fromHeight(48),
          ),
          child: isLoading
              ? SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.2,
                    color: Theme.of(context).colorScheme.onPrimary,
                  ),
                )
              : Text(label),
        ),
      ),
    );
  }
}
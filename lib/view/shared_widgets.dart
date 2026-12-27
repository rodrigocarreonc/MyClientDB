import 'package:flutter/material.dart';
import 'package:myclientdb/model/db_connection.dart';
import 'package:myclientdb/view/app_colors.dart';

/// Colored line at the very top of the screen; goes in AppBar.flexibleSpace.
class EnvironmentStrip extends StatelessWidget {
  final Environment environment;
  const EnvironmentStrip(this.environment, {super.key});

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topCenter,
    child: Semantics(
      label: environment.label,
      child: Container(height: 5, color: environment.color),
    ),
  );
}

/// Width of any character of a monospace [style].
double codeCharWidth(TextStyle style, TextScaler scaler) {
  final painter = TextPainter(
    text: TextSpan(text: 'M', style: style),
    textDirection: TextDirection.ltr,
    textScaler: scaler,
  )..layout();
  final width = painter.width;
  painter.dispose();
  return width;
}

/// Square outlined button used in the app bars.
class OutlinedIconButton extends StatelessWidget {
  final String tooltip;
  final IconData icon;
  final VoidCallback onPressed;

  const OutlinedIconButton({
    super.key,
    required this.tooltip,
    required this.icon,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) => IconButton.outlined(
    tooltip: tooltip,
    onPressed: onPressed,
    style: IconButton.styleFrom(
      backgroundColor: Colors.white,
      foregroundColor: AppColors.muted,
      side: const BorderSide(color: AppColors.border),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
    ),
    icon: Icon(icon, size: 20),
  );
}

class SearchField extends StatelessWidget {
  final String hint;
  final bool autofocus;
  final ValueChanged<String> onChanged;

  const SearchField({
    super.key,
    required this.hint,
    this.autofocus = false,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(8),
      borderSide: const BorderSide(color: AppColors.border),
    );
    return TextField(
      autofocus: autofocus,
      onChanged: onChanged,
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(color: AppColors.muted),
        prefixIcon: const Icon(Icons.search, size: 20, color: AppColors.muted),
        filled: true,
        fillColor: Colors.white,
        isDense: true,
        border: border,
        enabledBorder: border,
      ),
    );
  }
}

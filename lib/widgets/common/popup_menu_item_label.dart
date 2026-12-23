import 'package:flutter/material.dart';

/// Icon and label for a popup menu row.
///
/// The label can shrink, so a long item stays inside the menu when the
/// screen is narrower than the text.
class PopupMenuItemLabel extends StatelessWidget {
  const PopupMenuItemLabel({
    super.key,
    required this.icon,
    required this.label,
    this.iconColor,
  });

  final IconData icon;
  final String label;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Icon(icon, size: 20, color: iconColor),
        const SizedBox(width: 10),
        Flexible(
          child: Text(label),
        ),
      ],
    );
  }
}

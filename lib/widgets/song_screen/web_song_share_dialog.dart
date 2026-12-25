import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Web share choices: copy the song link, or copy the song text.
class WebSongShareDialog extends StatelessWidget {
  final String pageUrl;
  final String songText;

  const WebSongShareDialog({
    Key? key,
    required this.pageUrl,
    required this.songText,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Distribuie'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.link),
            title: const Text('Copiază linkul'),
            subtitle: Text(
              pageUrl,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            onTap: () => _copy(context, pageUrl, 'Link copiat'),
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.notes),
            title: const Text('Copiază textul'),
            onTap: () => _copy(context, songText, 'Text copiat'),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Anulează'),
        ),
      ],
    );
  }

  Future<void> _copy(
    BuildContext context,
    String value,
    String confirmation,
  ) async {
    final messenger = ScaffoldMessenger.maybeOf(context);
    await Clipboard.setData(ClipboardData(text: value));
    if (context.mounted) {
      Navigator.pop(context);
    }
    messenger?.showSnackBar(SnackBar(content: Text(confirmation)));
  }
}

Future<void> showWebSongShareDialog({
  required BuildContext context,
  required String pageUrl,
  required String songText,
}) {
  return showDialog<void>(
    context: context,
    builder: (context) => WebSongShareDialog(
      pageUrl: pageUrl,
      songText: songText,
    ),
  );
}

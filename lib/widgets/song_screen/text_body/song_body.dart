import 'package:ccc_flutter/blocs/settings/show_key_signatures/show_key_signatures_cubit.dart';
import 'package:ccc_flutter/blocs/settings/show_play_history/show_play_history.dart';
import 'package:ccc_flutter/models/song.dart';
import 'package:ccc_flutter/widgets/song_screen/text_body/play_history_details.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'formatted_text.dart';
import 'key_signature.dart';

class SongBody extends StatelessWidget {
  final Song song;
  final double textSize;
  final ScrollController scrollController;

  final Map<String, TextStyle> _lyricsFormatting = {
    r"[0-9]+\.": TextStyle(fontWeight: FontWeight.bold),
    r"(Refren|R\b[^ăâîșțĂÂÎȘȚ])":
        TextStyle(fontWeight: FontWeight.bold, fontStyle: FontStyle.italic),
    r"[^0-9%\n]*\(bis\)":
        TextStyle(fontWeight: FontWeight.w500, fontStyle: FontStyle.italic),
  };

  SongBody({
    required this.song,
    required this.textSize,
    required this.scrollController,
  });

  @override
  Widget build(BuildContext context) {
    final textFont = TextStyle(
      fontSize: textSize,
      color: Theme.of(context).textTheme.titleLarge!.color,
    );

    final metaTextFont = TextStyle(
      fontSize: textSize * 0.75,
      color: Theme.of(context).textTheme.titleLarge!.color!.withAlpha(190),
      fontStyle: FontStyle.italic,
    );

    final showKeySignatures = context.watch<ShowKeySignaturesCubit>().state;
    final showPlayHistory = context.watch<ShowPlayHistoryCubit>().state;

    final lyrics = Padding(
        padding: EdgeInsets.fromLTRB(10.0, 20.0, 10.0, 10.0),
        child: RichText(
            text: TextSpan(children: [
          showKeySignatures ? getPitchTextSpan(metaTextFont) : TextSpan(),
          getFormattedTextSpan(song.text, textFont, _lyricsFormatting),
          TextSpan(text: "\n\n\n"),
          getMetaFieldsTextSpan(metaTextFont),
        ])));

    return LayoutBuilder(
      builder: (context, constraints) {
        // At least one screen tall, so a short song keeps play history on the
        // bottom. Once the lyrics and credits need the space, the extra gap
        // disappears and history stays directly under "Text" / "Muzică".
        final minHeight =
            constraints.maxHeight.isFinite ? constraints.maxHeight : 0.0;
        return SingleChildScrollView(
          controller: scrollController,
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: minHeight),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                lyrics,
                if (showPlayHistory)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(10.0, 0, 10.0, 24.0),
                    child: PlayHistoryDetails(song: song, textSize: textSize),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  TextSpan getMetaFieldsTextSpan(TextStyle style) {
    var metaFields = <TextSpan>[];
    final metaHeaderStyle = style.copyWith(fontWeight: FontWeight.bold);
    if (song.author != null) {
      metaFields.add(TextSpan(children: [
        TextSpan(text: "Text: ", style: metaHeaderStyle),
        TextSpan(text: song.author, style: style),
        TextSpan(text: "\n")
      ]));
    }
    if (song.composer != null) {
      metaFields.add(TextSpan(children: [
        TextSpan(text: "Muzică: ", style: metaHeaderStyle),
        TextSpan(text: song.composer, style: style),
        TextSpan(text: "\n")
      ]));
    }
    if (song.originalTitle != null) {
      metaFields.add(TextSpan(children: [
        TextSpan(text: "Titlu original: ", style: metaHeaderStyle),
        TextSpan(text: song.originalTitle, style: style),
        TextSpan(text: "\n")
      ]));
    }
    if (song.references != null) {
      metaFields.add(TextSpan(children: [
        TextSpan(text: "Referințe biblice: ", style: metaHeaderStyle),
        TextSpan(text: song.references, style: style),
        TextSpan(text: "\n")
      ]));
    }

    return TextSpan(children: metaFields);
  }

  TextSpan getPitchTextSpan(TextStyle style) {
    if (song.pitch != null) {
      return TextSpan(children: [
        TextSpan(text: "Tonalitate recomandată: ", style: style),
        WidgetSpan(
            child: KeySignature(pitch: song.pitch!),
            alignment: PlaceholderAlignment.middle),
        TextSpan(text: "\n\n\n"),
      ]);
    }

    return TextSpan();
  }
}

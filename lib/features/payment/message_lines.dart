import 'package:flutter/widgets.dart';

import '../../theme/typography.dart';

/// Teks per baris dengan tinggi baris yang tepat. Flutter membulatkan tinggi
/// baris ke piksel utuh, jadi struk yang panjang bisa makin meleset dari
/// mockup. Selisihnya dipotong di tiap baris.
class _Lines extends StatelessWidget {
  const _Lines(this.lines, {required this.lineHeight, this.softWrap = true});
  final List<TextSpan> lines;
  final double lineHeight;
  final bool softWrap;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisSize: MainAxisSize.min,
    children: [
      for (final l in lines)
        Align(
          alignment: Alignment.centerLeft,
          widthFactor: 1,
          heightFactor: lineHeight / lineHeight.round(),
          child: Text.rich(l, softWrap: softWrap),
        ),
    ],
  );
}

/// Isi struk berlebar sama, tanpa tiga backtick.
class ReceiptLines extends StatelessWidget {
  const ReceiptLines(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => _Lines(
    [
      for (final l in text.split('\n'))
        TextSpan(text: l, style: mono(11.5, height: 1.45)),
    ],
    lineHeight: 11.5 * 1.45,
    softWrap: false,
  );
}

/// Pesan dengan `*tebal*` dan `_miring_` WhatsApp yang sudah jadi.
class FormattedLines extends StatelessWidget {
  const FormattedLines(this.text, {super.key});
  final String text;

  static TextSpan _format(String line) {
    final base = ui(13, height: 1.5);
    final spans = <TextSpan>[];
    var at = 0;
    for (final m in RegExp(r'\*([^*]+)\*|_([^_]+)_').allMatches(line)) {
      if (m.start > at) spans.add(TextSpan(text: line.substring(at, m.start)));
      spans.add(
        m[1] != null
            ? TextSpan(
                text: m[1],
                style: ui(13, weight: FontWeight.w700, height: 1.5),
              )
            : TextSpan(
                text: m[2],
                style: base.copyWith(fontStyle: FontStyle.italic),
              ),
      );
      at = m.end;
    }
    if (at < line.length) spans.add(TextSpan(text: line.substring(at)));
    return TextSpan(style: base, children: spans);
  }

  @override
  Widget build(BuildContext context) => _Lines([
    for (final l in text.split('\n')) _format(l),
  ], lineHeight: 13 * 1.5);
}

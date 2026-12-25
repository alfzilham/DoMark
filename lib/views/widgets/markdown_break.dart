import 'package:markdown/markdown.dart' as md;

/// `<br>` (ditulis konverter di dalam sel tabel) menjadi baris baru saat
/// pratinjau. Berkas Markdown-nya sendiri tidak berubah.
class BreakTagSyntax extends md.InlineSyntax {
  BreakTagSyntax() : super(r'<br\s*/?>');

  @override
  bool onMatch(md.InlineParser parser, Match match) {
    parser.addNode(md.Element.empty('br'));
    return true;
  }
}

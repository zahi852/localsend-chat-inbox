final _url = RegExp(r'''(?:https?://|www\.)[^\s<>"'，。！？；：、（）【】]+''', caseSensitive: false);
final _trailingPunctuation = RegExp(r'[.,;:!?]+$');

Iterable<({String text, Uri? url})> receiveTextParts(String text) sync* {
  var start = 0;
  for (final match in _url.allMatches(text)) {
    final raw = match.group(0)!;
    var link = raw.replaceFirst(_trailingPunctuation, '');
    while (link.endsWith(')') && '('.allMatches(link).length < ')'.allMatches(link).length) {
      link = link.substring(0, link.length - 1);
    }
    final uri = Uri.tryParse(link.toLowerCase().startsWith('www.') ? 'https://$link' : link);
    if (uri == null || uri.host.isEmpty || uri.userInfo.isNotEmpty || (uri.scheme != 'http' && uri.scheme != 'https')) continue;
    if (match.start > start) yield (text: text.substring(start, match.start), url: null);
    yield (text: link, url: uri);
    start = match.start + link.length;
  }
  if (start < text.length) yield (text: text.substring(start), url: null);
}

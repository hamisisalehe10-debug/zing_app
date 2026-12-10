class QuickGrade {
  final double score;
  final List<String> missing;
  const QuickGrade(this.score, this.missing);
}

const _stop = {
  'the','and','are','was','were','for','with','that','this','from','have','has','had','not','but',
  'can','its','their','they','them','which','what','when','where','who','how','why','will','would',
  'also','into','than','then','such','been','being','any','all','one','may','more','most','each',
  'ni','na','ya','wa','kwa','za','la','cha','vya','katika','hii','huo','hiyo','kuwa','pia','au'
};

List<String> _tok(String t) => t
    .toLowerCase()
    .replaceAll(RegExp(r'[^\p{L}\p{N}\s]', unicode: true), ' ')
    .split(RegExp(r'\s+'))
    .where((w) => w.isNotEmpty)
    .toList();

String _stem(String w) {
  for (final s in ['ing', 'ed', 'es', 'ly', 's']) {
    if (w.length > s.length + 3 && w.endsWith(s)) return w.substring(0, w.length - s.length);
  }
  return w;
}

bool _isNum(String w) => RegExp(r'\d').hasMatch(w);

QuickGrade quickGrade(String answer, String model, num pts, {String question = ''}) {
  final p = pts <= 0 ? 2 : pts.toDouble();
  if (answer.trim().length < 2) return const QuickGrade(0, []);
  final qs = _tok(question).map(_stem).toSet();
  Map<String, String> pick(bool dropQ) {
    final m = <String, String>{};
    for (final w in _tok(model)) {
      if (_stop.contains(w)) continue;
      if (w.length < 3 && !_isNum(w)) continue;
      final s = _stem(w);
      if (dropQ && qs.contains(s)) continue;
      m.putIfAbsent(s, () => w);
    }
    return m;
  }

  var keys = pick(true);
  if (keys.isEmpty) keys = pick(false);
  if (keys.isEmpty) return const QuickGrade(0, []);
  final ans = _tok(answer).map(_stem).toSet();
  final missing = <String>[];
  var hit = 0;
  keys.forEach((s, orig) {
    var ok = ans.contains(s);
    if (!ok && !_isNum(s) && s.length >= 5) {
      ok = ans.any((a) => a.length >= 5 && a.substring(0, 5) == s.substring(0, 5));
    }
    if (ok) {
      hit++;
    } else {
      missing.add(orig);
    }
  });
  final cov = hit / keys.length;
  final need = keys.length <= 2 ? 1.0 : 0.75;
  final frac = (cov / need).clamp(0.0, 1.0);
  final sc = ((p * frac) * 2).round() / 2;
  return QuickGrade((sc > p ? p : sc).toDouble(), missing);
}

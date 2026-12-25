// HaSwa - Kocha wa mdahalo
import 'package:flutter/material.dart';
import 'api.dart';

class CoachScreen extends StatefulWidget {
  final dynamic id;
  const CoachScreen({super.key, required this.id});
  @override
  State<CoachScreen> createState() => _CoachState();
}

class _CoachState extends State<CoachScreen> {
  final _text = TextEditingController();
  String _advice = '', _feedback = '', _err = '';
  bool _busy = false;
  dynamic _left = 5;

  @override
  void initState() {
    super.initState();
    _ask('coach');
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _ask(String a) async {
    setState(() {
      _busy = true;
      _err = '';
    });
    dynamic r;
    try {
      r = await Api.post('/api/debate.php?a=$a', {'id': widget.id, 'text': _text.text});
    } catch (_) {}
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (r is Map && r['ok'] == true) {
        if (r['advice'] != null) _advice = '${r['advice']}';
        if (r['feedback'] != null) _feedback = '${r['feedback']}';
        _left = r['left'];
      } else {
        _err = r is Map && r['error'] != null ? '${r['error']}' : 'Hakuna mtandao. Jaribu tena.';
      }
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Kocha wa mdahalo')),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          if (_busy) const LinearProgressIndicator(),
          if (_err.isNotEmpty) Text(_err, style: const TextStyle(color: Colors.red)),
          if (_advice.isEmpty && !_busy)
            OutlinedButton(onPressed: () => _ask('coach'), child: const Text('Omba ushauri')),
          if (_advice.isNotEmpty) ...[
            SelectableText(_advice),
            const SizedBox(height: 16),
            TextField(
              controller: _text,
              minLines: 4,
              maxLines: 10,
              decoration: const InputDecoration(labelText: 'Andika upya hoja yako', border: OutlineInputBorder()),
            ),
            const SizedBox(height: 8),
            ElevatedButton(onPressed: _busy ? null : () => _ask('coach_retry'), child: Text('Jaribu tena ($_left)')),
            if (_feedback.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 14), child: SelectableText(_feedback)),
          ],
        ]),
      );
}

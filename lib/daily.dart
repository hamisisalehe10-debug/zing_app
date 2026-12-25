import 'package:flutter/material.dart';
import 'api.dart';

class DailyScreen extends StatefulWidget {
  const DailyScreen({super.key});
  @override
  State<DailyScreen> createState() => _DailyState();
}

class _DailyState extends State<DailyScreen> {
  Map<String, dynamic>? data;
  String? error;
  bool busy = false;
  final Map<int, String> picked = {};

  @override
  void initState() {
    super.initState();
    _take(Api.get('/api/daily.php'));
  }

  Future<void> _take(Future<dynamic> call) async {
    setState(() => busy = true);
    final d = Map<String, dynamic>.from(await call as Map);
    if (!mounted) return;
    setState(() {
      busy = false;
      error = d['error']?.toString();
      if (error == null) data = d;
    });
  }

  @override
  Widget build(BuildContext context) {
    final d = data;
    final qs = (d?['questions'] as List?) ?? [];
    final done = d?['score'] != null;
    return Scaffold(
        appBar: AppBar(title: const Text('Leo')),
        body: ListView(padding: const EdgeInsets.all(12), children: [
          if (busy) const LinearProgressIndicator(),
          if (error != null) Text(error!),
          if (d != null) ...[
            Card(
                child: ListTile(
                    title: Text('Neno la Siku: ${d['word']['w']}'),
                    subtitle: Text('${d['word']['m']}\n${d['word']['e']}'))),
            const SizedBox(height: 12),
            Text('Changamoto ya Siku  🔥 ${d['streak']}',
                style: Theme.of(context).textTheme.titleLarge),
            for (var i = 0; i < qs.length; i++) ...[
              Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text('${i + 1}. ${qs[i]['q']}')),
              for (final o in qs[i]['options'] as List)
                ListTile(
                    dense: true,
                    leading: Icon(done
                        ? (o == qs[i]['right']
                            ? Icons.check_circle
                            : picked[i] == o ? Icons.cancel : Icons.circle_outlined)
                        : (picked[i] == o
                            ? Icons.radio_button_checked
                            : Icons.radio_button_off)),
                    title: Text('$o'),
                    onTap: done ? null : () => setState(() => picked[i] = '$o')),
            ],
            const SizedBox(height: 12),
            if (done)
              Text('Umepata ${d['score']}/5. Rudi kesho!')
            else
              FilledButton(
                  onPressed: busy || picked.length < qs.length
                      ? null
                      : () => _take(Api.post('/api/daily.php', {
                            'day': d['day'],
                            'answers': [for (var i = 0; i < qs.length; i++) picked[i]]
                          })),
                  child: const Text('Tuma majibu')),
          ],
        ]));
  }
}

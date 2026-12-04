import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'api.dart' show baseUrl;

const _other = '__OTHER__';

Future<List<String>> _geoGet(Map<String, String> q) async {
  try {
    final u = Uri.parse(baseUrl).replace(path: '/api/geo.php', queryParameters: q);
    final c = HttpClient()..connectionTimeout = const Duration(seconds: 15);
    final rq = await c.getUrl(u);
    final rs = await rq.close();
    final body = await rs.transform(utf8.decoder).join();
    c.close();
    final j = jsonDecode(body);
    if (j is Map && j['ok'] == true) return List<String>.from(j['items'] as List);
  } catch (_) {}
  return <String>[];
}

class _PickSheet extends StatefulWidget {
  final String title;
  final List<String> items;
  final String? extra;
  const _PickSheet({required this.title, required this.items, this.extra});
  @override
  State<_PickSheet> createState() => _PickSheetState();
}

class _PickSheetState extends State<_PickSheet> {
  String _q = '';
  @override
  Widget build(BuildContext context) {
    final list = widget.items.where((e) => e.toLowerCase().contains(_q.toLowerCase())).toList();
    final h = MediaQuery.of(context).size.height * 0.8;
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
        child: SizedBox(
          height: h,
          child: Column(children: [
            const SizedBox(height: 14),
            Text(widget.title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
            Padding(
              padding: const EdgeInsets.all(12),
              child: TextField(
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.search),
                  hintText: 'Search',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                ),
                onChanged: (v) => setState(() => _q = v),
              ),
            ),
            Expanded(
              child: ListView.builder(
                itemCount: list.length,
                itemBuilder: (_, i) => ListTile(
                  title: Text(list[i]),
                  onTap: () => Navigator.pop(context, list[i]),
                ),
              ),
            ),
            if (widget.extra != null)
              ListTile(
                leading: const Icon(Icons.edit),
                title: Text(widget.extra!),
                onTap: () => Navigator.pop(context, _other),
              ),
          ]),
        ),
      ),
    );
  }
}

class GeoPicker extends StatefulWidget {
  final String region, district, school;
  final void Function(String region, String district, String school) onChanged;
  const GeoPicker({
    super.key,
    this.region = '',
    this.district = '',
    this.school = '',
    required this.onChanged,
  });
  @override
  State<GeoPicker> createState() => _GeoPickerState();
}

class _GeoPickerState extends State<GeoPicker> {
  List<String> _regions = [], _districts = [], _schools = [];
  String _r = '', _d = '', _s = '';
  bool _lr = false, _ld = false, _ls = false, _custom = false;
  final _ctl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _r = widget.region;
    _d = widget.district;
    _s = widget.school;
    _boot();
  }

  @override
  void dispose() {
    _ctl.dispose();
    super.dispose();
  }

  void _emit() => widget.onChanged(_r, _d, _custom ? _ctl.text.trim() : _s);

  Future<void> _boot() async {
    setState(() => _lr = true);
    _regions = await _geoGet({'a': 'regions'});
    if (_r.isNotEmpty) {
      _districts = await _geoGet({'a': 'districts', 'region': _r});
      if (_d.isNotEmpty) {
        _schools = await _geoGet({'a': 'schools', 'region': _r, 'district': _d});
        if (_s.isNotEmpty && !_schools.contains(_s)) {
          _custom = true;
          _ctl.text = _s;
        }
      }
    }
    if (mounted) setState(() => _lr = false);
  }

  Future<void> _pickRegion() async {
    final v = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _PickSheet(title: 'Region', items: _regions),
    );
    if (v == null || v == _r) return;
    setState(() {
      _r = v; _d = ''; _s = ''; _custom = false; _ctl.clear();
      _districts = []; _schools = []; _ld = true;
    });
    _emit();
    final ds = await _geoGet({'a': 'districts', 'region': v});
    if (!mounted) return;
    setState(() { _districts = ds; _ld = false; });
  }

  Future<void> _pickDistrict() async {
    final v = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _PickSheet(title: 'District', items: _districts),
    );
    if (v == null || v == _d) return;
    setState(() {
      _d = v; _s = ''; _custom = false; _ctl.clear(); _schools = []; _ls = true;
    });
    _emit();
    final ss = await _geoGet({'a': 'schools', 'region': _r, 'district': v});
    if (!mounted) return;
    setState(() { _schools = ss; _ls = false; if (ss.isEmpty) _custom = true; });
  }

  Future<void> _pickSchool() async {
    if (_schools.isEmpty) return;
    final v = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _PickSheet(
        title: 'School',
        items: _schools,
        extra: 'My school is not listed',
      ),
    );
    if (v == null) return;
    setState(() {
      if (v == _other) {
        _custom = true; _s = '';
      } else {
        _custom = false; _s = v; _ctl.clear();
      }
    });
    _emit();
  }

  Widget _box(String label, String value, String hint, bool loading, bool enabled, VoidCallback onTap) {
    final empty = value.isEmpty;
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: TextStyle(fontSize: 14, color: Colors.grey.shade700)),
        const SizedBox(height: 8),
        InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: enabled && !loading ? onTap : null,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            decoration: BoxDecoration(
              border: Border.all(color: Colors.grey.shade400),
              borderRadius: BorderRadius.circular(14),
              color: enabled ? null : Colors.grey.shade100,
            ),
            child: Row(children: [
              Expanded(
                child: Text(
                  empty ? hint : value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 16, color: empty ? Colors.grey : null),
                ),
              ),
              loading
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.keyboard_arrow_down),
            ]),
          ),
        ),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _box('Region', _r, 'Select region', _lr, true, _pickRegion),
      _box('District', _d, 'Select district', _ld, _r.isNotEmpty, _pickDistrict),
      _box('School', _custom ? 'Not listed' : _s, 'Select school', _ls, _d.isNotEmpty, _pickSchool),
      if (_custom)
        Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: TextField(
            controller: _ctl,
            textCapitalization: TextCapitalization.characters,
            decoration: InputDecoration(
              labelText: 'School name',
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
            ),
            onChanged: (_) => _emit(),
          ),
        ),
    ]);
  }
}

import 'package:flutter/material.dart';
import 'api.dart';
import 'gate.dart';

Future<void> confirmDeleteAccount(BuildContext context) async {
  final ctl = TextEditingController();
  String? err;
  bool busy = false;
  final nav = Navigator.of(context);
  final done = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setS) => AlertDialog(
        title: const Text('Delete account?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
                'This permanently deletes your profile, progress and posts. This cannot be undone.'),
            const SizedBox(height: 14),
            const Text('Type DELETE to confirm:'),
            const SizedBox(height: 6),
            TextField(
              controller: ctl,
              autofocus: true,
              textCapitalization: TextCapitalization.characters,
              decoration: const InputDecoration(
                  border: OutlineInputBorder(), hintText: 'DELETE'),
            ),
            if (err != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(err!, style: const TextStyle(color: Colors.red)),
              ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: busy ? null : () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          TextButton(
            onPressed: busy
                ? null
                : () async {
                    if (ctl.text.trim() != 'DELETE') {
                      setS(() => err = 'Please type DELETE exactly.');
                      return;
                    }
                    setS(() {
                      busy = true;
                      err = null;
                    });
                    final r = await Api.post('/api/auth.php',
                        {'action': 'delete_account', 'confirm': 'DELETE'});
                    if (r['ok'] == true) {
                      Navigator.pop(ctx, true);
                    } else {
                      setS(() {
                        busy = false;
                        err = (r['error'] ?? 'Could not delete the account.')
                            .toString();
                      });
                    }
                  },
            child: Text(busy ? 'Deleting...' : 'Delete',
                style: const TextStyle(
                    color: Colors.red, fontWeight: FontWeight.w900)),
          ),
        ],
      ),
    ),
  );
  if (done == true) {
    nav.pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const Gate()), (_) => false);
  }
}

class DeleteAccountButton extends StatelessWidget {
  const DeleteAccountButton({super.key});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Center(
          child: TextButton.icon(
            onPressed: () => confirmDeleteAccount(context),
            icon: const Icon(Icons.delete_outline, color: Color(0xFFD64545)),
            label: const Text('Delete account',
                style: TextStyle(
                    color: Color(0xFFD64545),
                    fontWeight: FontWeight.w800,
                    fontSize: 16)),
          ),
        ),
      );
}

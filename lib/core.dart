import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

const designChannel = MethodChannel('qorvex/apps');
Future<List<Map>>? _apps;
Future<List<Map>> installedApps() => _apps ??=
    designChannel.invokeListMethod<Map>('list').then((l) => l ?? <Map>[]);

Future<String?> askName(BuildContext context,
    [String initial = '', String title = 'الاسم']) {
  var value = initial;
  return showDialog<String>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(title),
      content: TextFormField(
          initialValue: initial, autofocus: true, onChanged: (v) => value = v),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c), child: const Text('إلغاء')),
        FilledButton(
            onPressed: () {
              if (value.trim().isNotEmpty) Navigator.pop(c, value.trim());
            },
            child: const Text('حفظ')),
      ],
    ),
  );
}

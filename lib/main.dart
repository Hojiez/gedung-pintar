import 'package:material_ui/material_ui.dart';

void main() => runApp(const GedungPintarApp());

/// Placeholder root widget. Replaced in a later step.
class GedungPintarApp extends StatelessWidget {
  const GedungPintarApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      home: Scaffold(body: Center(child: Text('Gedung Pintar'))),
    );
  }
}

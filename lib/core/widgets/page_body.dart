import 'package:flutter/material.dart';

class PageBody extends StatelessWidget {
  const PageBody({super.key, required this.children});
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topCenter,
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 760),
      child: ListView(padding: const EdgeInsets.all(24), children: children),
    ),
  );
}

class WellnessCard extends StatelessWidget {
  const WellnessCard({super.key, required this.child, this.color});
  final Widget child;
  final Color? color;
  @override
  Widget build(BuildContext context) => Card(
    color: color,
    child: Padding(padding: const EdgeInsets.all(24), child: child),
  );
}

const comfortDisclaimer =
    'These activities support comfort and healthy screen habits. They do not treat pseudomyopia, reverse myopia, or restore vision.';
const urgentGuidance =
    'Sudden vision loss, severe eye pain, new flashes, or a curtain over your vision need urgent professional care. Seek emergency eye care now rather than using this app.';

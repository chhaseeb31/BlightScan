import 'package:material_ui/material_ui.dart';

import '../localization/app_text.dart';

class DemoBanner extends StatelessWidget {
  const DemoBanner({super.key});
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.secondaryContainer,
      borderRadius: BorderRadius.circular(14),
    ),
    child: const Row(
      children: [
        Icon(Icons.science_outlined, size: 20),
        SizedBox(width: 10),
        Expanded(
          child: AppText('Demo preview · sample content, not a diagnosis'),
        ),
      ],
    ),
  );
}

import 'package:material_ui/material_ui.dart';

import '../../core/config/app_config.dart';
import '../../core/l10n/strings.dart';
import '../../core/widgets/common.dart';

/// Sources, licence attribution and the non-affiliation statement.
class AboutPage extends StatelessWidget {
  const AboutPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: Text(l('about_title'))),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(l('about_body'), style: t.bodyLarge?.copyWith(height: 1.5)),
          const SizedBox(height: 20),
          OutlinedButton.icon(
            onPressed: () => openUrl(AppConfig.officialBookUrl),
            icon: const Icon(Icons.picture_as_pdf),
            label: Text(l('open_book')),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: () => openUrl(AppConfig.officialTestUrl),
            icon: const Icon(Icons.open_in_new),
            label: Text(l('open_official_test')),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: () => openUrl(AppConfig.licenceUrl),
            icon: const Icon(Icons.gavel),
            label: const Text('CC BY 4.0'),
          ),
        ],
      ),
    );
  }
}

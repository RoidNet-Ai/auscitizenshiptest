import 'package:material_ui/material_ui.dart';

import '../../core/config/app_config.dart';
import '../../core/l10n/strings.dart';
import '../../core/widgets/common.dart';

class TestDayPage extends StatelessWidget {
  const TestDayPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final t = Theme.of(context).textTheme;
    Widget block(String title, String body) => Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: t.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
              const SizedBox(height: 6),
              Text(body, style: t.bodyMedium?.copyWith(height: 1.4)),
            ],
          ),
        ),
      ),
    );
    return Scaffold(
      appBar: AppBar(title: Text(l('test_day_title'))),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          block(l('td_format'), l('td_format_body')),
          block(l('td_prepare'), l('td_prepare_body')),
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l('td_pledge'), style: t.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
                    const SizedBox(height: 6),
                    Directionality(
                      textDirection: TextDirection.ltr,
                      child: Text(l('td_pledge_text'), style: t.bodyLarge?.copyWith(fontStyle: FontStyle.italic, height: 1.4)),
                    ),
                    const SizedBox(height: 6),
                    Text(l('td_pledge_note'), style: t.bodySmall),
                  ],
                ),
              ),
            ),
          ),
          block(l('td_ceremony'), l('td_ceremony_body')),
          Text(l('td_links'), style: t.titleMedium),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: () => openUrl(AppConfig.officialTestUrl),
            icon: const Icon(Icons.open_in_new),
            label: Text(l('open_official_test')),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: () => openUrl(AppConfig.officialBookUrl),
            icon: const Icon(Icons.picture_as_pdf),
            label: Text(l('open_book')),
          ),
        ],
      ),
    );
  }
}

import 'package:material_ui/material_ui.dart';
import 'package:myportofolio_mobile/models/experience.dart';
import 'package:myportofolio_mobile/services/api_client.dart';
import 'package:myportofolio_mobile/theme/portfolio_theme.dart';
import 'package:provider/provider.dart';

/// Shows the complete information for one portfolio experience.
class ExperienceDetailScreen extends StatelessWidget {
  const ExperienceDetailScreen({required this.experience, super.key});

  final Experience experience;

  @override
  Widget build(BuildContext context) {
    final thumbnailUrl = context.read<ApiClient>().resolveMediaUrl(
      experience.thumbnail ?? '',
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Experience Details')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (thumbnailUrl != null) ...[
                  ClipRRect(
                    borderRadius: BorderRadius.circular(22),
                    child: AspectRatio(
                      aspectRatio: 16 / 9,
                      child: Image.network(
                        thumbnailUrl,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => const _ImageFallback(),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                ],
                Row(
                  children: [
                    _CategoryBadge(
                      label: experience.categoryLabel.isEmpty
                          ? experience.category
                          : experience.categoryLabel,
                    ),
                    const SizedBox(width: 10),
                    if (experience.isOngoing)
                      const _CategoryBadge(label: 'Ongoing'),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  experience.title,
                  style: Theme.of(context).textTheme.headlineMedium
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Text(
                  experience.organization,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    color: PortfolioPalette.brownDark,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 24),
                _DetailSection(
                  title: 'Timeline',
                  content:
                      '${experience.startedOn} to ${experience.endedOn ?? 'Present'}',
                ),
                _DetailSection(
                  title: 'About This Experience',
                  content: experience.description,
                ),
                _ResponsibilitySection(items: experience.responsibilities),
                _DetailSection(
                  title: 'Community Stars',
                  content: experience.starCount == 1
                      ? '1 person starred this experience.'
                      : '${experience.starCount} people starred this experience.',
                ),
                if (experience.starredByNames.trim().isNotEmpty)
                  _DetailSection(
                    title: 'Starred By',
                    content: experience.starredByNames,
                  ),
                if (experience.createdAt != null)
                  _DetailSection(
                    title: 'Added to Portfolio',
                    content: experience.createdAt!,
                  ),
                if (experience.id != null)
                  _DetailSection(title: 'Record ID', content: experience.id!),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CategoryBadge extends StatelessWidget {
  const _CategoryBadge({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: PortfolioPalette.nudeCream,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label.toUpperCase(),
        style: const TextStyle(
          color: PortfolioPalette.brownDark,
          fontSize: 12,
          fontWeight: FontWeight.bold,
          letterSpacing: 0.8,
        ),
      ),
    );
  }
}

class _DetailSection extends StatelessWidget {
  const _DetailSection({required this.title, required this.content});

  final String title;
  final String content;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text(content, style: const TextStyle(height: 1.5)),
        ],
      ),
    );
  }
}

class _ResponsibilitySection extends StatelessWidget {
  const _ResponsibilitySection({required this.items});

  final List<String> items;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Responsibilities',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),
          ...items.map(
            (item) => Padding(
              padding: const EdgeInsets.only(bottom: 9),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 7),
                    child: Icon(
                      Icons.circle,
                      color: PortfolioPalette.brown,
                      size: 7,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(item, style: const TextStyle(height: 1.5)),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ImageFallback extends StatelessWidget {
  const _ImageFallback();

  @override
  Widget build(BuildContext context) {
    return const ColoredBox(
      color: PortfolioPalette.nudeCream,
      child: Center(
        child: Icon(
          Icons.image_not_supported_outlined,
          color: PortfolioPalette.brownDark,
          size: 42,
        ),
      ),
    );
  }
}

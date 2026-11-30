import 'package:material_ui/material_ui.dart';
import 'package:myportofolio_mobile/models/experience.dart';
import 'package:myportofolio_mobile/services/api_client.dart';
import 'package:myportofolio_mobile/services/auth_state.dart';
import 'package:myportofolio_mobile/theme/portfolio_theme.dart';
import 'package:myportofolio_mobile/widgets/auth_guard.dart';
import 'package:provider/provider.dart';

/// Shows the complete information for one portfolio experience.
class ExperienceDetailScreen extends StatefulWidget {
  const ExperienceDetailScreen({required this.experience, super.key});

  final Experience experience;

  @override
  State<ExperienceDetailScreen> createState() => _ExperienceDetailScreenState();
}

class _ExperienceDetailScreenState extends State<ExperienceDetailScreen> {
  bool _isDeleting = false;

  @override
  Widget build(BuildContext context) {
    final experience = widget.experience;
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
                if (context.watch<AuthState>().isLoggedIn) ...[
                  const Divider(height: 32),
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: OutlinedButton.icon(
                      onPressed: _isDeleting ? null : _confirmDelete,
                      icon: _isDeleting
                          ? const SizedBox.square(
                              dimension: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.delete_outline),
                      label: Text(
                        _isDeleting
                            ? 'Deleting Experience...'
                            : 'Delete Experience',
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _confirmDelete() async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete this experience?'),
        content: Text(
          'This will permanently remove ${widget.experience.title} from your portfolio.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (shouldDelete != true || !mounted) return;
    if (!await ensureLoggedIn(context) || !mounted) return;

    setState(() => _isDeleting = true);
    try {
      await _deleteWithAuthentication();
      if (mounted) Navigator.pop(context, true);
    } on ApiException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.message)));
      }
    } finally {
      if (mounted) setState(() => _isDeleting = false);
    }
  }

  Future<void> _deleteWithAuthentication() async {
    final experienceId = widget.experience.id;
    if (experienceId == null) {
      throw const ApiException('This experience has no record ID.');
    }

    final authState = context.read<AuthState>();
    final apiClient = context.read<ApiClient>();

    try {
      await apiClient.deleteExperience(experienceId, token: authState.token!);
    } on ApiException catch (error) {
      if (error.statusCode != 401) rethrow;

      try {
        await authState.logout();
      } on ApiException {
        // The local token is cleared even when server logout fails.
      }
      if (!mounted || !await ensureLoggedIn(context)) rethrow;

      await apiClient.deleteExperience(experienceId, token: authState.token!);
    }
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

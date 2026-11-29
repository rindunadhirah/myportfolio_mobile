import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:myportofolio_mobile/models/experience.dart';
import 'package:myportofolio_mobile/screens/experience_detail_screen.dart';
import 'package:myportofolio_mobile/screens/experience_form.dart';
import 'package:myportofolio_mobile/services/api_client.dart';
import 'package:myportofolio_mobile/theme/portfolio_theme.dart';
import 'package:myportofolio_mobile/widgets/auth_guard.dart';
import 'package:myportofolio_mobile/widgets/left_drawer.dart';
import 'package:provider/provider.dart';

/// Loads and displays portfolio experiences from the Django API.
class ExperienceListScreen extends StatefulWidget {
  const ExperienceListScreen({super.key});

  @override
  State<ExperienceListScreen> createState() => _ExperienceListScreenState();
}

class _ExperienceListScreenState extends State<ExperienceListScreen> {
  static const _categories = <String, String>{
    '': 'All categories',
    'internship': 'Internship',
    'program': 'Program',
    'research': 'Research',
    'volunteer': 'Volunteer',
    'part-time': 'Part-Time',
    'full-time': 'Full-Time',
    'freelance': 'Freelance',
  };

  final _searchController = TextEditingController();
  late Future<List<Experience>> _experiencesFuture;
  String _selectedCategory = '';

  @override
  void initState() {
    super.initState();
    _experiencesFuture = _loadExperiences();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<List<Experience>> _loadExperiences() {
    return context.read<ApiClient>().getExperiences(
      search: _searchController.text,
      category: _selectedCategory,
    );
  }

  Future<void> _reload() async {
    final nextRequest = _loadExperiences();
    setState(() => _experiencesFuture = nextRequest);

    try {
      await nextRequest;
    } on ApiException {
      // FutureBuilder displays the error state for this request.
    }
  }

  void _clearFilters() {
    _searchController.clear();
    _selectedCategory = '';
    unawaited(_reload());
  }

  Future<void> _openExperienceForm() async {
    if (!await ensureLoggedIn(context) || !mounted) return;

    final wasCreated = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const ExperienceFormPage()),
    );
    if (wasCreated == true && mounted) await _reload();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('My Experience')),
      drawer: const LeftDrawer(),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openExperienceForm,
        icon: const Icon(Icons.add),
        label: const Text('Add Experience'),
      ),
      body: Column(
        children: [
          _ExperienceFilters(
            searchController: _searchController,
            selectedCategory: _selectedCategory,
            categories: _categories,
            onSearch: _reload,
            onCategoryChanged: (category) {
              _selectedCategory = category;
              unawaited(_reload());
            },
            onClear: _clearFilters,
          ),
          Expanded(
            child: FutureBuilder<List<Experience>>(
              future: _experiencesFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (snapshot.hasError) {
                  return _ExperienceMessage(
                    icon: Icons.cloud_off_outlined,
                    title: 'Experience could not be loaded',
                    message:
                        'Check that the Django server is running, then retry.',
                    buttonLabel: 'Try Again',
                    onPressed: _reload,
                  );
                }

                final experiences = snapshot.data ?? const <Experience>[];
                if (experiences.isEmpty) {
                  return RefreshIndicator(
                    onRefresh: _reload,
                    child: _EmptyExperienceList(
                      hasFilters:
                          _searchController.text.trim().isNotEmpty ||
                          _selectedCategory.isNotEmpty,
                      onClear: _clearFilters,
                    ),
                  );
                }

                return RefreshIndicator(
                  onRefresh: _reload,
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                    itemCount: experiences.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 14),
                    itemBuilder: (context, index) => _ExperienceListCard(
                      experience: experiences[index],
                      onDeleted: _reload,
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _ExperienceFilters extends StatelessWidget {
  const _ExperienceFilters({
    required this.searchController,
    required this.selectedCategory,
    required this.categories,
    required this.onSearch,
    required this.onCategoryChanged,
    required this.onClear,
  });

  final TextEditingController searchController;
  final String selectedCategory;
  final Map<String, String> categories;
  final Future<void> Function() onSearch;
  final ValueChanged<String> onCategoryChanged;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final searchField = TextField(
            controller: searchController,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              labelText: 'Search experience',
              hintText: 'Role or organization',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: IconButton(
                tooltip: 'Clear filters',
                onPressed: onClear,
                icon: const Icon(Icons.clear),
              ),
            ),
            onSubmitted: (_) => onSearch(),
          );

          final categoryField = DropdownButtonFormField<String>(
            initialValue: selectedCategory,
            decoration: const InputDecoration(
              labelText: 'Category',
              prefixIcon: Icon(Icons.filter_list),
            ),
            items: categories.entries
                .map(
                  (entry) => DropdownMenuItem(
                    value: entry.key,
                    child: Text(entry.value),
                  ),
                )
                .toList(),
            onChanged: (value) => onCategoryChanged(value ?? ''),
          );

          if (constraints.maxWidth < 620) {
            return Column(
              children: [
                searchField,
                const SizedBox(height: 12),
                categoryField,
              ],
            );
          }

          return Row(
            children: [
              Expanded(flex: 2, child: searchField),
              const SizedBox(width: 12),
              Expanded(child: categoryField),
            ],
          );
        },
      ),
    );
  }
}

class _ExperienceListCard extends StatelessWidget {
  const _ExperienceListCard({
    required this.experience,
    required this.onDeleted,
  });

  final Experience experience;
  final Future<void> Function() onDeleted;

  @override
  Widget build(BuildContext context) {
    final thumbnailUrl = context.read<ApiClient>().resolveMediaUrl(
      experience.thumbnail ?? '',
    );

    return Card(
      clipBehavior: Clip.antiAlias,
      color: PortfolioPalette.navy,
      child: InkWell(
        onTap: () async {
          final wasDeleted = await Navigator.push<bool>(
            context,
            MaterialPageRoute(
              builder: (_) => ExperienceDetailScreen(experience: experience),
            ),
          );
          if (wasDeleted == true) await onDeleted();
        },
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (thumbnailUrl != null) ...[
                ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: Image.network(
                    thumbnailUrl,
                    width: 88,
                    height: 88,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => const SizedBox.shrink(),
                  ),
                ),
                const SizedBox(width: 16),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      (experience.categoryLabel.isEmpty
                              ? experience.category
                              : experience.categoryLabel)
                          .toUpperCase(),
                      style: const TextStyle(
                        color: PortfolioPalette.nudeCream,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      experience.title,
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: PortfolioPalette.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      experience.organization,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: PortfolioPalette.nudeCream,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 9),
                    Text(
                      '${experience.startedOn} to ${experience.endedOn ?? 'Present'}',
                      style: const TextStyle(
                        color: PortfolioPalette.brown,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const Padding(
                padding: EdgeInsets.only(left: 8, top: 30),
                child: Icon(
                  Icons.arrow_forward_ios,
                  color: PortfolioPalette.white,
                  size: 18,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyExperienceList extends StatelessWidget {
  const _EmptyExperienceList({required this.hasFilters, required this.onClear});

  final bool hasFilters;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(24),
      children: [
        const SizedBox(height: 90),
        const Icon(
          Icons.work_history_outlined,
          color: PortfolioPalette.brown,
          size: 54,
        ),
        const SizedBox(height: 16),
        Text(
          hasFilters ? 'No matching experience' : 'No experience yet',
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        Text(
          hasFilters
              ? 'Try another keyword or category.'
              : 'Pull down to check again.',
          textAlign: TextAlign.center,
        ),
        if (hasFilters) ...[
          const SizedBox(height: 18),
          Center(
            child: TextButton.icon(
              onPressed: onClear,
              icon: const Icon(Icons.filter_alt_off_outlined),
              label: const Text('Clear Filters'),
            ),
          ),
        ],
      ],
    );
  }
}

class _ExperienceMessage extends StatelessWidget {
  const _ExperienceMessage({
    required this.icon,
    required this.title,
    required this.message,
    required this.buttonLabel,
    required this.onPressed,
  });

  final IconData icon;
  final String title;
  final String message;
  final String buttonLabel;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: PortfolioPalette.brown, size: 54),
            const SizedBox(height: 16),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: onPressed,
              icon: const Icon(Icons.refresh),
              label: Text(buttonLabel),
            ),
          ],
        ),
      ),
    );
  }
}

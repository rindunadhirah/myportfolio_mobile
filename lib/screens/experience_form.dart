import 'package:material_ui/material_ui.dart';
import 'package:myportofolio_mobile/models/experience.dart';
import 'package:myportofolio_mobile/services/api_client.dart';
import 'package:myportofolio_mobile/services/auth_state.dart';
import 'package:myportofolio_mobile/utils/form_validators.dart';
import 'package:myportofolio_mobile/widgets/auth_guard.dart';
import 'package:myportofolio_mobile/widgets/date_form_field.dart';
import 'package:myportofolio_mobile/widgets/form_intro.dart';
import 'package:myportofolio_mobile/widgets/left_drawer.dart';
import 'package:provider/provider.dart';

class ExperienceFormPage extends StatefulWidget {
  const ExperienceFormPage({super.key});

  @override
  State<ExperienceFormPage> createState() => _ExperienceFormPageState();
}

class _ExperienceFormPageState extends State<ExperienceFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _organizationController = TextEditingController();
  final _startDateController = TextEditingController();
  final _endDateController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _responsibilitiesController = TextEditingController();
  final _thumbnailController = TextEditingController();

  static const _categories = <String, String>{
    'internship': 'Internship',
    'program': 'Program',
    'research': 'Research',
    'volunteer': 'Volunteer',
    'part-time': 'Part-Time',
    'full-time': 'Full-Time',
    'freelance': 'Freelance',
  };

  String _category = _categories.keys.first;
  DateTime? _startDate;
  DateTime? _endDate;
  bool _isOngoing = false;
  bool _isSubmitting = false;

  @override
  void dispose() {
    _titleController.dispose();
    _organizationController.dispose();
    _startDateController.dispose();
    _endDateController.dispose();
    _descriptionController.dispose();
    _responsibilitiesController.dispose();
    _thumbnailController.dispose();
    super.dispose();
  }

  InputDecoration _fieldDecoration({
    required String label,
    required String hint,
    required IconData icon,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      prefixIcon: Icon(icon),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
    );
  }

  String _formatDate(DateTime date) {
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '${date.year}-$month-$day';
  }

  Future<void> _selectStartDate() async {
    final selectedDate = await showDatePicker(
      context: context,
      initialDate: _startDate ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
    );

    if (selectedDate == null) return;
    setState(() {
      _startDate = selectedDate;
      _startDateController.text = _formatDate(selectedDate);
    });
  }

  Future<void> _selectEndDate() async {
    final selectedDate = await showDatePicker(
      context: context,
      initialDate: _endDate ?? _startDate ?? DateTime.now(),
      firstDate: _startDate ?? DateTime(2000),
      lastDate: DateTime.now(),
    );

    if (selectedDate == null) return;
    setState(() {
      _endDate = selectedDate;
      _endDateController.text = _formatDate(selectedDate);
    });
  }

  String? _validateStartDate(String? value) {
    if (_startDate == null) return 'Choose a start date.';
    return null;
  }

  String? _validateEndDate(String? value) {
    if (_isOngoing) return null;
    if (_endDate == null) return 'Choose an end date.';
    if (_startDate != null && _endDate!.isBefore(_startDate!)) {
      return 'End date cannot be earlier than start date.';
    }
    return null;
  }

  void _setOngoing(bool value) {
    setState(() {
      _isOngoing = value;
      if (value) {
        _endDate = null;
        _endDateController.clear();
      }
    });
  }

  Future<void> _saveExperience() async {
    if (!_formKey.currentState!.validate()) return;
    if (!await ensureLoggedIn(context) || !mounted) return;

    FocusScope.of(context).unfocus();
    setState(() => _isSubmitting = true);

    final experience = Experience(
      title: _titleController.text.trim(),
      organization: _organizationController.text.trim(),
      description: _descriptionController.text.trim(),
      responsibilities: _splitLines(_responsibilitiesController.text),
      category: _category,
      thumbnail: _thumbnailController.text.trim().isEmpty
          ? null
          : _thumbnailController.text.trim(),
      startedOn: _startDateController.text,
      endedOn: _isOngoing ? null : _endDateController.text,
    );

    try {
      final savedExperience = await _createWithAuthentication(experience);
      if (!mounted) return;
      await _showSuccessDialog(savedExperience);
      if (mounted) {
        _resetForm();
        if (Navigator.canPop(context)) Navigator.pop(context, true);
      }
    } on ApiException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.message)));
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Future<Experience> _createWithAuthentication(Experience experience) async {
    final authState = context.read<AuthState>();
    final apiClient = context.read<ApiClient>();

    try {
      return await apiClient.createExperience(
        experience,
        token: authState.token!,
      );
    } on ApiException catch (error) {
      if (error.statusCode != 401) rethrow;

      try {
        await authState.logout();
      } on ApiException {
        // The local token is cleared even when server logout fails.
      }
      if (!mounted || !await ensureLoggedIn(context)) rethrow;

      return apiClient.createExperience(experience, token: authState.token!);
    }
  }

  Future<void> _showSuccessDialog(Experience experience) async {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Experience added successfully!'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Title: ${experience.title}'),
            Text('Organization: ${experience.organization}'),
            Text('Category: ${_categories[experience.category]}'),
            Text('Start Date: ${experience.startedOn}'),
            Text('End Date: ${experience.endedOn ?? 'Ongoing'}'),
            Text('Description: ${experience.description}'),
            Text('Responsibilities: ${experience.responsibilities.join(', ')}'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  void _resetForm() {
    for (final controller in [
      _titleController,
      _organizationController,
      _startDateController,
      _endDateController,
      _descriptionController,
      _responsibilitiesController,
      _thumbnailController,
    ]) {
      controller.clear();
    }
    setState(() {
      _category = _categories.keys.first;
      _startDate = null;
      _endDate = null;
      _isOngoing = false;
    });
    _formKey.currentState!.reset();
  }

  List<String> _splitLines(String value) => value
      .split('\n')
      .map((item) => item.trim())
      .where((item) => item.isNotEmpty)
      .toList();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Add an Experience',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        backgroundColor: Theme.of(context).colorScheme.primary,
        foregroundColor: Colors.white,
      ),
      drawer: const LeftDrawer(),
      body: Form(
        key: _formKey,
        autovalidateMode: AutovalidateMode.onUserInteraction,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const FormIntro(
                    title: 'Share an experience',
                    description: 'Add a role or program that has shaped how you learn, collaborate, and contribute.',
                    icon: Icons.work_history_outlined,
                  ),
                  const SizedBox(height: 24),
                  TextFormField(
                    key: const Key('experience-title'),
                    controller: _titleController,
                    textInputAction: TextInputAction.next,
                    decoration: _fieldDecoration(
                      label: 'Experience Title',
                      hint: 'Example: Product Management Intern',
                      icon: Icons.work_outline,
                    ),
                    validator: (value) => FormValidators.requiredText(
                      value,
                      'experience title',
                      minLength: 3,
                      maxLength: 100,
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    key: const Key('experience-organization'),
                    controller: _organizationController,
                    textInputAction: TextInputAction.next,
                    decoration: _fieldDecoration(
                      label: 'Organization',
                      hint: 'Enter the organization name',
                      icon: Icons.business_outlined,
                    ),
                    validator: (value) => FormValidators.requiredText(
                      value,
                      'organization',
                      minLength: 2,
                      maxLength: 100,
                    ),
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    key: const Key('experience-category'),
                    initialValue: _category,
                    decoration: _fieldDecoration(
                      label: 'Experience Category',
                      hint: 'Choose a category',
                      icon: Icons.category_outlined,
                    ),
                    items: _categories.entries
                        .map(
                          (entry) => DropdownMenuItem(
                            value: entry.key,
                            child: Text(entry.value),
                          ),
                        )
                        .toList(),
                    onChanged: (value) {
                      if (value != null) setState(() => _category = value);
                    },
                  ),
                  const SizedBox(height: 16),
                  DateFormField(
                    fieldKey: const Key('experience-start-date'),
                    controller: _startDateController,
                    label: 'Start Date',
                    hint: 'Choose the start date',
                    onTap: _selectStartDate,
                    validator: _validateStartDate,
                  ),
                  const SizedBox(height: 12),
                  SwitchListTile.adaptive(
                    key: const Key('experience-ongoing'),
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Ongoing Experience'),
                    subtitle: const Text(
                      'Turn this on if the experience has not ended.',
                    ),
                    value: _isOngoing,
                    onChanged: _setOngoing,
                  ),
                  const SizedBox(height: 12),
                  DateFormField(
                    fieldKey: const Key('experience-end-date'),
                    controller: _endDateController,
                    label: 'End Date',
                    hint: _isOngoing ? 'Ongoing' : 'Choose the end date',
                    onTap: _selectEndDate,
                    validator: _validateEndDate,
                    enabled: !_isOngoing,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    key: const Key('experience-description'),
                    controller: _descriptionController,
                    maxLines: 4,
                    decoration: _fieldDecoration(
                      label: 'Description',
                      hint: 'Describe the role and what you learned',
                      icon: Icons.description_outlined,
                    ),
                    validator: (value) => FormValidators.requiredText(
                      value,
                      'description',
                      minLength: 10,
                      maxLength: 500,
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    key: const Key('experience-responsibilities'),
                    controller: _responsibilitiesController,
                    maxLines: 5,
                    decoration: _fieldDecoration(
                      label: 'Responsibilities',
                      hint: 'Write one responsibility per line',
                      icon: Icons.task_alt_outlined,
                    ),
                    validator: (value) => FormValidators.requiredText(
                      value,
                      'responsibility summary',
                      minLength: 10,
                      maxLength: 500,
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    key: const Key('experience-thumbnail'),
                    controller: _thumbnailController,
                    keyboardType: TextInputType.url,
                    decoration: _fieldDecoration(
                      label: 'Thumbnail URL (Optional)',
                      hint: 'https://example.com/photo.png',
                      icon: Icons.image_outlined,
                    ),
                    validator: FormValidators.optionalUrl,
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    height: 52,
                    child: ElevatedButton.icon(
                      key: const Key('save-experience'),
                      onPressed: _isSubmitting ? null : _saveExperience,
                      icon: _isSubmitting
                          ? const SizedBox.square(
                              dimension: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.cloud_upload_outlined),
                      label: Text(
                        _isSubmitting
                            ? 'Saving Experience...'
                            : 'Save Experience',
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

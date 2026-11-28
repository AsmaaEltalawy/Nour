part of 'client_visits_screen.dart';

class _NewVisitDetails {
  const _NewVisitDetails({required this.type});

  final String type;
}

class _VisitSection {
  const _VisitSection({
    required this.keyName,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.fields,
  });

  final String keyName;
  final String title;
  final String subtitle;
  final IconData icon;
  final List<_SectionField> fields;
}

class _SectionField {
  const _SectionField(
    this.label,
    this.hint, {
    this.maxLines = 1,
    this.required = true,
  });

  final String label;
  final String hint;
  final int maxLines;
  final bool required;
}

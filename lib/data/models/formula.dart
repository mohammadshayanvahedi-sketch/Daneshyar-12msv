// ===== Formula (فرمول) model =====
class Formula {
  const Formula({
    required this.id,
    required this.subjectId,
    required this.name,
    required this.expression,
    this.description = '',
  });

  final String id;
  final String subjectId;
  final String name;
  final String expression;
  final String description;
}

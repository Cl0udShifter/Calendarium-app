import 'failures.dart';
import 'result.dart';

final class SanitizedReminderText {
  const SanitizedReminderText({
    required this.title,
    required this.notes,
  });

  final String title;
  final String? notes;
}

abstract final class ReminderValidator {
  static const int maxTitleLength = 120;
  static const int maxNotesLength = 500;

  static Result<SanitizedReminderText, CoreFailure> validateText({
    required String title,
    String? notes,
  }) {
    final trimmedTitle = title.trim();
    if (trimmedTitle.isEmpty) {
      return const Err(
        ValidationFailure(
          field: 'title',
          code: CoreErrorCode.emptyTitle,
          message: 'O titulo do lembrete e obrigatorio.',
        ),
      );
    }
    if (trimmedTitle.length > maxTitleLength) {
      return const Err(
        ValidationFailure(
          field: 'title',
          code: CoreErrorCode.titleTooLong,
          message: 'O titulo deve ter no maximo $maxTitleLength caracteres.',
        ),
      );
    }

    final trimmedNotes = notes?.trim();
    if (trimmedNotes != null && trimmedNotes.length > maxNotesLength) {
      return const Err(
        ValidationFailure(
          field: 'notes',
          code: CoreErrorCode.notesTooLong,
          message: 'As notas devem ter no maximo $maxNotesLength caracteres.',
        ),
      );
    }

    return Ok(
      SanitizedReminderText(
        title: trimmedTitle,
        notes: (trimmedNotes == null || trimmedNotes.isEmpty)
            ? null
            : trimmedNotes,
      ),
    );
  }
}

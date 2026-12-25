import '../../data/models/curriculum.dart';
import '../../data/models/teacher.dart';

String normalizeClassroomScope(String? value) {
  if (value == null) return '';
  return value
      .trim()
      .replaceAll('ي', 'ی')
      .replaceAll('ك', 'ک')
      .replaceAll('۰', '0')
      .replaceAll('۱', '1')
      .replaceAll('۲', '2')
      .replaceAll('۳', '3')
      .replaceAll('۴', '4')
      .replaceAll('۵', '5')
      .replaceAll('۶', '6')
      .replaceAll('۷', '7')
      .replaceAll('۸', '8')
      .replaceAll('۹', '9')
      .replaceAll(RegExp(r'\s+'), ' ')
      .toLowerCase();
}


List<AcademicGrade> teacherAllowedGrades(TeacherAccount? teacher) {
  if (teacher == null) return const [];
  return AcademicGrade.values.where((grade) {
    final values = teacher.grades.map((value) => value.trim().toLowerCase());
    return values.contains(grade.number.toString()) ||
        values.contains(grade.id.toLowerCase()) ||
        values.contains(grade.title.toLowerCase()) ||
        values.contains(grade.label.toLowerCase());
  }).toList();
}

List<AcademicTrack> teacherAllowedTracks(TeacherAccount? teacher) {
  if (teacher == null) return const [];
  return AcademicTrack.values.where((track) {
    final values = teacher.tracks.map((value) => value.trim().toLowerCase());
    return values.contains(track.id) ||
        values.contains(track.title.toLowerCase()) ||
        values.contains(track.shortTitle.toLowerCase());
  }).toList();
}

bool studentMatchesCurriculumScope(
  Map<String, dynamic>? profile,
  CurriculumSubject subject,
) {
  if (profile == null) return false;
  final grade = profile['grade'];
  final track = profile['track']?.toString();
  return grade == subject.grade.number && track == subject.track.id;
}

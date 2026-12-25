// Offline study plan entry. Older stored records remain readable.
class PlannerEntry {
  const PlannerEntry({required this.id, required this.day, required this.time, required this.title, required this.subjectId, this.done = false, this.note = '', this.date = '', this.endTime = '', this.durationMinutes = 0});
  final String id, day, time, title, subjectId, note, date, endTime;
  final bool done;
  final int durationMinutes;
  PlannerEntry copyWith({String? title, String? time, String? day, String? subjectId, bool? done, String? note, String? date, String? endTime, int? durationMinutes}) => PlannerEntry(id:id, day:day??this.day, time:time??this.time, title:title??this.title, subjectId:subjectId??this.subjectId, done:done??this.done, note:note??this.note, date:date??this.date, endTime:endTime??this.endTime, durationMinutes:durationMinutes??this.durationMinutes);
  Map<String,dynamic> toJson()=>{'id':id,'day':day,'time':time,'title':title,'subjectId':subjectId,'done':done,'note':note,'date':date,'endTime':endTime,'durationMinutes':durationMinutes};
  factory PlannerEntry.fromJson(Map<String,dynamic> j)=>PlannerEntry(id:j['id'] as String, day:(j['day'] as String?)??'', time:(j['time'] as String?)??'', title:(j['title'] as String?)??'', subjectId:(j['subjectId'] as String?)??'biology', done:j['done'] as bool? ?? false, note:j['note'] as String? ?? '', date:j['date'] as String? ?? '', endTime:j['endTime'] as String? ?? '', durationMinutes:(j['durationMinutes'] as num?)?.toInt() ?? 0);
}

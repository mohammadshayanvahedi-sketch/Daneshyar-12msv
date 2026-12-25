// ===== Educational video model (VIP 12) =====
// Videos reference approved hosting links or embedded players. Playback is
// only claimed when the URL is a playable media/embed source.

class VideoItem {
  const VideoItem({
    required this.id,
    required this.title,
    required this.url,
    this.description,
    this.embedUrl,
    this.subjectId,
    this.grade,
    this.track,
    this.classId,
    this.thumbnailUrl,
    this.published = true,
    this.creator,
    this.createdAt,
  });

  final String id;
  final String title;
  final String url;
  final String? description;
  final String? embedUrl;
  final String? subjectId;
  final int? grade;
  final String? track;
  final String? classId;
  final String? thumbnailUrl;
  final bool published;
  final String? creator;
  final String? createdAt;

  bool get isEmbeddable =>
      (embedUrl != null && embedUrl!.isNotEmpty) ||
      url.contains('youtube.com') ||
      url.contains('youtu.be') ||
      url.contains('aparat.com') ||
      url.contains('vimeo.com');

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'url': url,
        'description': description,
        'embedUrl': embedUrl,
        'subjectId': subjectId,
        'grade': grade,
        'track': track,
        'classId': classId,
        'thumbnailUrl': thumbnailUrl,
        'published': published,
        'creator': creator,
        'createdAt': createdAt,
      };

  factory VideoItem.fromJson(Map<String, dynamic> json) {
    return VideoItem(
      id: json['id'] as String,
      title: json['title'] as String? ?? '',
      url: json['url'] as String? ?? '',
      description: json['description'] as String?,
      embedUrl: json['embedUrl'] as String?,
      subjectId: json['subjectId'] as String?,
      grade: json['grade'] as int?,
      track: json['track'] as String?,
      classId: json['classId'] as String?,
      thumbnailUrl: json['thumbnailUrl'] as String?,
      published: json['published'] as bool? ?? true,
      creator: json['creator'] as String?,
      createdAt: json['createdAt'] as String?,
    );
  }

  VideoItem copyWith({
    String? title,
    String? url,
    String? description,
    String? embedUrl,
    String? subjectId,
    int? grade,
    String? track,
    String? classId,
    String? thumbnailUrl,
    bool? published,
    String? creator,
  }) =>
      VideoItem(
        id: id,
        title: title ?? this.title,
        url: url ?? this.url,
        description: description ?? this.description,
        embedUrl: embedUrl ?? this.embedUrl,
        subjectId: subjectId ?? this.subjectId,
        grade: grade ?? this.grade,
        track: track ?? this.track,
        classId: classId ?? this.classId,
        thumbnailUrl: thumbnailUrl ?? this.thumbnailUrl,
        published: published ?? this.published,
        creator: creator ?? this.creator,
        createdAt: createdAt,
      );
}

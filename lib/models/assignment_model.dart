class SubmissionModel {
  final String id;
  final String studentId;
  final String status; // 'pending', 'approved', 'revision'
  final String? feedbackNotes;
  final int? xpAwarded;
  final List<String> images;
  final DateTime? submittedAt;

  int? get pointsAwarded => xpAwarded;

  SubmissionModel({
    required this.id,
    this.studentId = '',
    required this.status,
    this.feedbackNotes,
    this.xpAwarded,
    this.images = const [],
    this.submittedAt,
  });

  factory SubmissionModel.fromJson(Map<String, dynamic> json) {
    var rawImgs = json['images'] as List? ?? json['submittedImages'] as List? ?? [];
    return SubmissionModel(
      id: json['id']?.toString() ?? '',
      studentId: json['studentId']?.toString() ?? json['userId']?.toString() ?? '',
      status: json['status'] ?? 'pending',
      feedbackNotes: json['feedback'] ?? json['feedbackNotes'] ?? json['mentorNotes'],
      xpAwarded: json['xpAwarded'] ?? json['points'],
      images: rawImgs.map((e) => e.toString()).toList(),
      submittedAt: json['createdAt'] != null ? DateTime.tryParse(json['createdAt']) : null,
    );
  }
}

class AssignmentModel {
  final String id;
  final String title;
  final String description;
  final int xpReward;
  final String level;
  final String dueDate;
  final SubmissionModel? mySubmission;
  final List<SubmissionModel> submissions;

  int get points => xpReward;

  AssignmentModel({
    required this.id,
    required this.title,
    required this.description,
    this.xpReward = 250,
    this.level = 'L1',
    this.dueDate = '2026-12-31',
    this.mySubmission,
    this.submissions = const [],
  });

  factory AssignmentModel.fromJson(Map<String, dynamic> json) {
    var subs = (json['submissions'] as List?)
            ?.map((s) => SubmissionModel.fromJson(s as Map<String, dynamic>))
            .toList() ??
        [];
    var mySub = json['mySubmission'] != null || json['submission'] != null
        ? SubmissionModel.fromJson(json['mySubmission'] ?? json['submission'])
        : null;
    if (mySub != null && subs.isEmpty) {
      subs = [mySub];
    }
    return AssignmentModel(
      id: json['id']?.toString() ?? '',
      title: json['title'] ?? 'Artwork Task',
      description: json['description'] ?? '',
      xpReward: (json['xpReward'] is num)
          ? (json['xpReward'] as num).toInt()
          : (json['points'] is num ? (json['points'] as num).toInt() : 250),
      level: json['level'] ?? 'L1',
      dueDate: json['dueDate']?.toString() ??
          json['deadline']?.toString() ??
          '2026-12-31',
      mySubmission: mySub,
      submissions: subs,
    );
  }
}

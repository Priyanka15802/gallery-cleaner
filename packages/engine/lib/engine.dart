/// The real engine. Everything else in this package is private to it.
library;

// Only for the lab app: the owner's own exam (B66).
export 'src/exam/exam_report.dart';
export 'src/exam/own_exam.dart' show ExamDays, ExamPaper, OwnExam;
export 'src/real_engine.dart' show RealEngine;
export 'src/reminders/real_reminders.dart' show RealReminders;
// The phone starts this by its name. A release build has only what is imported
// from here, so without this line it would not be found.
export 'src/scan/closed_search.dart' show finishSearch;
export 'src/scan/pace.dart' show Pace;

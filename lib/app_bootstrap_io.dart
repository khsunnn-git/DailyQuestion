import "data/local_db/local_database.dart";
import "features/bucket/bucket_backup_service.dart";
import "features/home/daily_checkin_backup_service.dart";
import "features/home/daily_checkin_store.dart";
import "features/home/home_character_backup_service.dart";
import "features/question/today_question_store.dart";
import "features/question/user_answer_backup_service.dart";
import "features/report/ai_report_regeneration_service.dart";
import "features/report/self_manual_backup_service.dart";

Future<void> initializeAppDependencies() async {
  await LocalDatabase.instance.initialize();
  await TodayQuestionStore.instance.initialize();
  await DailyCheckinStore.instance.initialize();
  await startUserAnswerBackupService();
  await startDailyCheckinBackupService();
  await startHomeCharacterBackupService();
  await startBucketBackupService();
  await startSelfManualBackupService();
  await startAiReportRegenerationService();
}

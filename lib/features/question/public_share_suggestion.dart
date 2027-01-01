import "../moderation/public_record_moderation.dart";

/// 저장한 뒤 "익명으로 나눠볼까요?"를 물어볼 수 있는 가벼운 질문 갈래.
///
/// daily_questions 문서의 primaryCategory 값과 같아야 한다.
const Set<String> publicShareSuggestionCategories = <String>{
  "요즘 관심사",
  "상상해보기",
};

/// 오늘 새로 쓴 비공개 답변 중 가벼운 질문일 때만 공개를 권한다.
///
/// 마음이나 고민을 묻는 질문, 타인의 기록에 올릴 수 없는 답변에는 묻지 않는다.
bool shouldSuggestPublicShare({
  required String? questionCategory,
  required String answer,
  required bool isPublic,
  required bool isToday,
}) {
  if (isPublic || !isToday) {
    return false;
  }
  if (!publicShareSuggestionCategories.contains(questionCategory?.trim())) {
    return false;
  }
  return PublicRecordModeration.classifyForUpload(answer).status ==
      ModerationStatus.published;
}

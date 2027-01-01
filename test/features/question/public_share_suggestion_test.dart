import "package:dailyquestion/features/question/public_share_suggestion.dart";
import "package:flutter_test/flutter_test.dart";

void main() {
  bool suggest({
    String? category = "요즘 관심사",
    String answer = "요즘 도자기 영상을 자주 봐요",
    bool isPublic = false,
    bool isToday = true,
  }) {
    return shouldSuggestPublicShare(
      questionCategory: category,
      answer: answer,
      isPublic: isPublic,
      isToday: isToday,
    );
  }

  test("asks only for light questions", () {
    expect(suggest(), isTrue);
    expect(suggest(category: "상상해보기"), isTrue);
    expect(suggest(category: "지금 마음"), isFalse);
    expect(suggest(category: null), isFalse);
  });

  test("does not ask for public, past or risky answers", () {
    expect(suggest(isPublic: true), isFalse);
    expect(suggest(isToday: false), isFalse);
    expect(suggest(answer: "죽고 싶다는 생각이 들었다"), isFalse);
  });
}

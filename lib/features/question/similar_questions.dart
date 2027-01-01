import "question_aliases.dart";

/// 시기를 두고 다시 묻는 비슷한 질문 묶음. 리포트의 '비슷한 질문, 다른 대답'에 쓴다.
class SimilarQuestionGroup {
  const SimilarQuestionGroup({
    required this.label,
    required this.manualTopic,
    required this.questions,
  });

  /// "좋아하는 음식을 1월에도 한 번 물어봤어요."처럼 쓰는 이름. 조사까지 적는다.
  final String label;

  /// '나 사용 설명서'에 저장할 때의 주제.
  final String manualTopic;
  final List<String> questions;
}

const List<SimilarQuestionGroup> similarQuestionGroups = <SimilarQuestionGroup>[
  SimilarQuestionGroup(
    label: "좋아하는 음식을",
    manualTopic: "좋아하는 것",
    questions: <String>["가장 좋아하는 음식은 무엇인가요?", "평생 딱 하나의 음식만 먹을 수 있다면?"],
  ),
  SimilarQuestionGroup(
    label: "요즘 듣는 음악을",
    manualTopic: "좋아하는 것",
    questions: <String>[
      "요즘 반복해서 듣는 노래 한 곡은?",
      "요즘 가장 자주 듣는 노래는 무엇인가요?",
      "요즘은 어떤 음악을 듣고 있나요?",
    ],
  ),
  SimilarQuestionGroup(
    label: "편하게 느끼는 곳을",
    manualTopic: "힘이 되는 방법",
    questions: <String>[
      "나만의 힐링 장소가 있나요?",
      "내가 자주 찾는 공간은 어디인가요?",
      "최근 마음에 들었던 공간이나 장소는?",
      "내가 가장 편안하게 느끼는 공간은?",
    ],
  ),
  SimilarQuestionGroup(
    label: "떠나고 싶은 곳을",
    manualTopic: "좋아하는 것",
    questions: <String>[
      "지금 당장 떠날 수 있다면 어디로 가고 싶나요?",
      "혼자 떠난다면 어디로 가고 싶나요?",
      "휴가를 어디로 가고 싶은가요?",
      "꼭 가보고 싶은 여행지는 어디인가요?",
      "지금 바로 떠난다면 어디로, 누구를 만나러 갈까요?",
    ],
  ),
  SimilarQuestionGroup(
    label: "웃게 되는 순간을",
    manualTopic: "좋아하는 것",
    questions: <String>[
      "요즘 가장 나를 많이 웃게 하는 건 무엇인가요?",
      "최근 웃음을 터뜨렸던 순간은 언제인가요?",
      "요즘 나를 웃게 만든 밈이나 장면은?",
      "요즘 나를 웃게 만드는 콘텐츠는?",
    ],
  ),
  SimilarQuestionGroup(
    label: "쉬는 방법을",
    manualTopic: "힘이 되는 방법",
    questions: <String>[
      "피곤할 때 나만의 휴식 방법은?",
      "다 내려놓고 쉬고 싶은 날엔 무엇을 하나요?",
      "하루 중 숨 돌리는 시간은 언제인가요?",
      "내가 좋아하는 휴식 방식은?",
    ],
  ),
  SimilarQuestionGroup(
    label: "기분을 푸는 방법을",
    manualTopic: "힘이 되는 방법",
    questions: <String>[
      "스트레스 받을 때 해소방법은?",
      "기분이 가라앉은 날, 나를 일으키는 건 뭔가요?",
      "스트레스 받을 때 하는 행동은?",
    ],
  ),
  SimilarQuestionGroup(
    label: "나의 강점을",
    manualTopic: "내가 가진 힘",
    questions: <String>[
      "나의 강점은 무엇인가요?",
      "내가 자주 칭찬받는 부분은?",
      "사람들이 나에게 자주 부탁하는 일은?",
      "관계 속에서 나의 장점은 무엇인가요?",
    ],
  ),
  SimilarQuestionGroup(
    label: "배우는 것을",
    manualTopic: "내가 가진 힘",
    questions: <String>["내가 요즘 배우고 있는게 있나요?", "배우고 싶은게 있나요?"],
  ),
  SimilarQuestionGroup(
    label: "요즘 관심사를",
    manualTopic: "좋아하는 것",
    questions: <String>[
      "최근 새롭게 좋아하게 된 것은 무엇인가요?",
      "나의 가장 큰 관심사는?",
      "올해 새로 생긴 관심사는?",
      "요즘 빠져있는 것이 있나요?",
    ],
  ),
  SimilarQuestionGroup(
    label: "요즘 보는 것을",
    manualTopic: "좋아하는 것",
    questions: <String>[
      "요즘 자주 보는 콘텐츠는 어떤게 있나요?",
      "최근 재밌게 보고 있는 드라마는?",
      "잠들기 전 자꾸 보게 되는 건?",
    ],
  ),
  SimilarQuestionGroup(
    label: "고마운 일을",
    manualTopic: "소중한 것",
    questions: <String>[
      "오늘 가장 감사했던 일은?",
      "감사하게 느끼는 순간이 있나요?",
      "최근에 받은 작은 친절이 있나요?",
      "최근 누군가 덕분에 마음이 놓였던 적이 있나요?",
    ],
  ),
  SimilarQuestionGroup(
    label: "떠오르는 사람을",
    manualTopic: "함께하고 싶은 사람",
    questions: <String>[
      "내가 먼저 연락하고 싶은 사람이 있나요?",
      "요즘 자주 떠오르는 사람이나 장면은?",
      "오늘 딱 한 사람에게 연락한다면, 누구에게 뭐라고 할까요?",
      "지금 연락하고 싶은 친구는?",
    ],
  ),
  SimilarQuestionGroup(
    label: "카페 취향을",
    manualTopic: "좋아하는 것",
    questions: <String>[
      "내가 좋아하는 카페 분위기는 어떤가요?",
      "나만의 카페를 연다면 어떤 컨셉일까요?",
      "카페가면 항상 시키는 메뉴가 있나요?",
    ],
  ),
  SimilarQuestionGroup(
    label: "뿌듯한 일을",
    manualTopic: "내가 가진 힘",
    questions: <String>[
      "요즘 생각하는 나의 기특한 점을 적어보아요",
      "스스로 뿌듯할 때는 언제인가요?",
      "올해 가장 잘한 일은?",
      "스스로 기특한 점은?",
    ],
  ),
  SimilarQuestionGroup(
    label: "이루고 싶은 것을",
    manualTopic: "내가 가진 힘",
    questions: <String>[
      "새해의 소망이 있다면?",
      "올해 도전하고 싶은 목표가 있나요?",
      "최근 나를 움직이게 하는 목표는 무엇인가요?",
      "무엇을 가장 이루고 싶나요?",
    ],
  ),
  SimilarQuestionGroup(
    label: "걷는 길을",
    manualTopic: "힘이 되는 방법",
    questions: <String>["좋아하는 산책 코스가 있나요?", "내가 좋아하는 길의 모습은?"],
  ),
  SimilarQuestionGroup(
    label: "소중한 시간을",
    manualTopic: "소중한 것",
    questions: <String>[
      "내가 가장 아끼는 시간은?",
      "내가 삶에서 더 많은 시간을 쓰고 싶은 것은?",
      "지금 나에게 가장 중요한 건?",
    ],
  ),
];

final Map<String, SimilarQuestionGroup> _groupByQuestion =
    <String, SimilarQuestionGroup>{
      for (final SimilarQuestionGroup group in similarQuestionGroups)
        for (final String question in group.questions) question: group,
    };

SimilarQuestionGroup? similarQuestionGroupOf(String? question) =>
    _groupByQuestion[canonicalQuestionText(question)];

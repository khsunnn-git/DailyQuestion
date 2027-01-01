/* eslint-disable max-len, camelcase */
/* 실행: node --test report_v2.test.js */
const test = require("node:test");
const assert = require("node:assert");
const v2 = require("./report_v2");

const day = (date_key, answer, question = "질문") => ({date_key, answer, question, mood_score: 4});
const blank = {headline: "", insight: "", findings: [], pair_notes: [], groups: [], period_words: [], period_sentence: "", changes: [], bucket_picks: [], bucket_reason: ""};

test("위험 표현이 있는 글은 GPT에 보내지 않는다", () => {
  const input = v2.buildReportInput({days: [day("20270201", "귤을 먹었다"), day("20270202", "죽고 싶다")]}, "weekly");
  assert.deepStrictEqual(input.days.map((d) => d.date_key), ["20270201"]);
});

test("글에 근거가 없는 발견과 낱말을 버린다", () => {
  const payload = {days: [day("20270201", "전기장판 켜고 귤"), day("20270202", "산책"), day("20270203", "커피")]};
  const report = v2.sanitizeReport({
    ...blank,
    headline: "집에서 쉬는 시간을 좋아하는 사람이에요",
    findings: [
      {topic: "좋아하는 것", title: "전기장판과 귤", date_key: "20270201", words: ["귤", "만화책"]},
      {topic: "좋아하는 것", title: "없는 날의 글", date_key: "20270209", words: []},
    ],
  }, payload, "weekly");
  assert.strictEqual(report.headline, "집에서 쉬는 시간을 좋아하는 사람이에요");
  assert.deepStrictEqual(report.findings, [
    {topic: "좋아하는 것", title: "전기장판과 귤", date_key: "20270201", words: ["귤"]},
  ]);
});

test("횟수로 판단하는 문장과 형식이 다른 제목을 버린다", () => {
  const payload = {days: [day("20270201", "a1"), day("20270202", "b1"), day("20270203", "c1")]};
  const report = v2.sanitizeReport({...blank, headline: "부지런해요", insight: "산책을 자주 하셨어요."}, payload, "weekly");
  assert.strictEqual(report.headline, "");
  assert.strictEqual(report.insight, "");
});

test("3일 미만이면 인사이트를 비우고 발견은 1개만 남긴다", () => {
  const payload = {days: [day("20270201", "귤"), day("20270202", "차")]};
  const finding = (date_key, title) => ({topic: "좋아하는 것", title, date_key, words: []});
  const report = v2.sanitizeReport({...blank, insight: "귤과 차를 쓰셨어요.", findings: [finding("20270201", "귤"), finding("20270202", "차")]}, payload, "weekly");
  assert.strictEqual(report.insight, "");
  assert.strictEqual(report.findings.length, 1);
});

test("올해의 변화는 한 달 이상 떨어진 글만 쓴다", () => {
  const payload = {days: [day("20270105", "운전면허 따기"), day("20270120", "필기 합격"), day("20271201", "면허 땄다")]};
  const change = (before_date, after_date) => ({kind: "해낸 일", title: "운전면허를 땄어요", before_date, after_date});
  const report = v2.sanitizeReport({...blank, changes: [change("20270105", "20270120"), change("20270105", "20271201")]}, payload, "yearly");
  assert.deepStrictEqual(report.changes.map((c) => c.after_date), ["20271201"]);
});

test("버킷리스트는 앱의 추천 목록과 글에 나온 주제만 쓴다", () => {
  const payload = {days: [day("20270201", "여행 가고 싶다")], bucket_catalog: ["혼자 해외여행 도전해보기"]};
  const report = v2.sanitizeReport({...blank, bucket_reason: "여행 얘기를 쓰셔서 골라봤어요", bucket_picks: [
    {title: "혼자 해외여행 도전해보기", topic: "여행"},
    {title: "없는 항목", topic: "여행"},
  ]}, payload, "weekly");
  assert.deepStrictEqual(report.bucket_picks, [{title: "혼자 해외여행 도전해보기", topic: "여행"}]);
});

test("기간 칸은 앱과 같은 규칙으로 나눈다", () => {
  assert.strictEqual(v2.bucketKey("monthly", "20270107"), "1주");
  assert.strictEqual(v2.bucketKey("monthly", "20270131"), "4주");
  assert.strictEqual(v2.bucketKey("yearly", "20271201"), "겨울");
});

test("가장 힘든 기분을 고른 해에는 비교 대신 위로를 보낸다", () => {
  const entries = v2.annualEntries({entries: [
    {year: 2027, answer: "제발 무사히만", mood_score: 1},
    {year: 2026, answer: "이직 성공하기", mood_score: 4},
  ]});
  const result = v2.sanitizeAnnual({tone: "normal", headline: "많이 힘드셨군요", changed: "달라졌어요", same: "", manual_topic: "소중한 것", manual_title: "x", words: [{year: 2026, word: "이직"}], summary: "", to_now: "무사히 지나가면 좋겠어요.", from_past: ""}, entries);
  assert.strictEqual(result.tone, "heavy");
  assert.strictEqual(result.changed, "");
  assert.deepStrictEqual(result.words, []);
  assert.strictEqual(result.to_now, "무사히 지나가면 좋겠어요.");
});

/* eslint-disable require-jsdoc, max-len -- 한국어 프롬프트 문장은 줄을 나누면 읽기 어려워서 */
/**
 * 새 리포트(버전 2)와 연간 기록 비교.
 * 여기에는 네트워크를 쓰지 않는 함수만 둔다. OpenAI 호출은 index.js에서 한다.
 */

const MANUAL_TOPICS = ["힘이 되는 방법", "좋아하는 것", "소중한 것", "내가 가진 힘", "함께하고 싶은 사람"];
const GROUP_LABELS = ["하고 싶은 것", "좋아하는 것", "관심 있는 것", "쉬는 방법", "해낸 일", "떠올린 사람"];
const CHANGE_KINDS = ["해낸 일", "생각의 변화", ...MANUAL_TOPICS];

// 상담 안내가 필요한 표현. 앱(public_record_moderation.dart)과 같은 목록을 쓴다.
const HIGH_RISK_TOKENS = ["죽고 싶", "죽고싶", "자해", "극단적 선택", "극단적인 선택", "목숨"];
// 질문이 매일 다르므로 횟수로 판단하는 말, 평가하는 말은 쓰지 않는다.
const BANNED_PATTERN = /자주|가장 많이|\d+\s*번|성장했|극복했|키워드|긍정적으로|나빠졌/;

function text(value) {
  return typeof value === "string" ? value.trim() : "";
}

function list(value) {
  return Array.isArray(value) ? value : [];
}

function isHighRisk(value) {
  const normalized = text(value).toLowerCase();
  return HIGH_RISK_TOKENS.some((token) => normalized.includes(token));
}

function cleanLine(value, maxLength) {
  const line = text(value).replace(/\s+/g, " ");
  return !line || line.length > maxLength || BANNED_PATTERN.test(line) ? "" : line;
}

function dayGap(beforeKey, afterKey) {
  const time = (key) => Date.UTC(Number(key.slice(0, 4)), Number(key.slice(4, 6)) - 1, Number(key.slice(6, 8)));
  return Math.round((time(afterKey) - time(beforeKey)) / 86400000);
}

/**
 * 한 달은 1~4주(29일부터는 4주에 포함), 한 해는 계절로 나눈 칸 이름. 앱과 같은 규칙을 쓴다.
 * @param {string} period
 * @param {string} dateKey YYYYMMDD
 * @return {string}
 */
function bucketKey(period, dateKey) {
  if (period === "monthly") {
    return `${Math.min(4, Math.ceil(Number(dateKey.slice(6, 8)) / 7))}주`;
  }
  if (period === "yearly") {
    const month = Number(dateKey.slice(4, 6));
    if (month >= 3 && month <= 5) return "봄";
    if (month >= 6 && month <= 8) return "여름";
    if (month >= 9 && month <= 11) return "가을";
    return "겨울";
  }
  return "";
}

function answeredDays(payload) {
  return list(payload && payload.days)
      .filter((day) => day && /^\d{8}$/.test(text(day.date_key)) && text(day.answer) && !isHighRisk(day.answer))
      .map((day) => ({
        date_key: text(day.date_key),
        question: text(day.question).replace(/\s+/g, " "),
        answer: text(day.answer).slice(0, 600),
        mood: typeof day.mood_score === "number" ? day.mood_score : null,
      }));
}

function usablePairs(payload) {
  return list(payload && payload.pairs).filter((pair) =>
    pair && text(pair.id) && pair.allow_note === true && text(pair.before) && text(pair.after) &&
    !isHighRisk(pair.before) && !isHighRisk(pair.after));
}

/**
 * GPT에 보내는 입력. 위험 표현이 있는 글은 처음부터 뺀다.
 * @param {object} payload 앱이 보낸 리포트 입력
 * @param {string} period
 * @return {object}
 */
function buildReportInput(payload, period) {
  const days = answeredDays(payload);
  return {
    period,
    start_date: text(payload.start_date),
    end_date: text(payload.end_date),
    days: days.map((day) => ({...day, bucket: bucketKey(period, day.date_key)})),
    pairs: usablePairs(payload).slice(0, 2).map((pair) => ({
      id: text(pair.id),
      question: text(pair.question),
      before: text(pair.before).slice(0, 400),
      after: text(pair.after).slice(0, 400),
    })),
    excluded: list(payload.excluded_findings).filter((x) => typeof x === "string").slice(0, 40),
    bucket_catalog: list(payload.bucket_catalog).filter((x) => typeof x === "string").slice(0, 60),
  };
}

function reportPrompt(period, recordedDays) {
  const label = {weekly: "이번 주", monthly: "이번 달", quarterly: "이번 분기", yearly: "올해"}[period];
  return [
    `너는 하루 한 질문 일기 앱에서 사용자가 ${label}에 쓴 글을 읽고, 사용자가 자기를 더 잘 알게 돕는다.`,
    "",
    "[글을 읽는 규칙]",
    "- 질문은 매일 다르다. 그래서 '자주', '가장 많이', 'N번'처럼 횟수로 판단하는 말을 쓰지 않는다.",
    "- 한 번 쓴 대답도 충분한 근거다. 대답(answer)에 실제로 있는 내용만 쓰고 짐작하지 않는다.",
    "- 질문(question)에 들어 있는 감정 단어는 사용자의 상태가 아니다. 예: '걱정이 생기면?'에 답했다고 걱정이 많은 사람이라고 쓰지 않는다.",
    "- 힘든 마음은 답에 직접 썼거나 mood가 1~2일 때만 말한다. 이때는 먼저 공감하고 긍정으로 바꿔 말하지 않는다. mood는 5가 제일 좋고 1이 제일 힘든 날이다.",
    "- 농담이나 실수를 놀리듯 되받지 않는다. 못한 일이나 부족한 점을 집어 말하지 않는다.",
    "",
    "[말투]",
    "- 따뜻하고 담백한 해요체. 사용자가 한 일은 '쓰셨어요', '하셨어요'처럼 높여 쓴다. 교훈, 과한 칭찬, 비유, 이모지를 쓰지 않는다.",
    "- '성장했어요', '극복했어요', '좋아졌어요', '나빠졌어요'처럼 평가하지 않는다.",
    "",
    "[항목]",
    "- headline: '~ 사람이에요'로 끝나는 한 문장. 공백포함 28자 이내. 대답에서 보이는 그 사람의 좋은 점 1개. 이름이나 '당신은'은 쓰지 않는다. 농담으로 쓴 대답은 근거로 쓰지 않는다. 예: '집에서 쉬는 시간을 좋아하는 사람이에요'",
    recordedDays < 3 ?
      "- insight: 빈 문자열로 둔다." :
      "- insight: 서로 다른 질문의 대답 2개 이상을 이어 보고 알게 된 점. 2문장 이내, 공백포함 70자 이내. findings와 같은 내용을 반복하지 않는다. 예: '여행 가면 시장 구경을, 쉬는 날엔 집에서 보내는 시간을 좋아한다고 쓰셨어요.'",
    `- findings: 발견 ${recordedDays < 3 ? "1개" : "2~3개"}. 근거가 분명한 것만.`,
    `  - topic: ${MANUAL_TOPICS.join(" / ")} 중 하나.`,
    "  - title: 발견한 내용을 담은 명사구. 공백포함 18자 이내. 예: '전기장판과 귤', '포기하지 않고 딴 운전면허'",
    "  - date_key: 근거가 된 글의 date_key 1개.",
    "  - words: 그 대답에 글자 그대로 나온 낱말 0~3개.",
    "  - excluded에 있는 내용과 같은 발견은 쓰지 않는다.",
    "- pair_notes: pairs마다 두 대답에서 달라졌거나 그대로인 점을 한 문장(공백포함 32자 이내)으로. id를 그대로 돌려준다. 할 말이 없으면 뺀다. 예: '아침에 챙기는 일이 하나 더 생겼네요.'",
    period === "monthly" ?
      `- groups: 다른 질문에 쓴 대답을 비슷한 것끼리 묶는다. label은 ${GROUP_LABELS.join(" / ")} 중에서, text는 대답에 나온 말을 쉼표로 이은 것(공백포함 30자 이내). 2~3개.` :
      "- groups: 빈 배열.",
    period === "monthly" || period === "yearly" ?
      "- period_words: days의 bucket마다, 그 칸의 대답에 글자 그대로 나온 낱말 1개(2~5자). key는 bucket 값. 대답이 없는 칸은 뺀다.\n- period_sentence: 그 기간의 기분 흐름을 쓴 글로 담백하게 1문장(공백포함 40자 이내). mood가 거의 없으면 빈 문자열." :
      "- period_words: 빈 배열. period_sentence: 빈 문자열.",
    period === "yearly" ?
      `- changes: 먼저 쓴 글과 나중에 쓴 글이 이어지는 일 최대 3개. kind는 ${CHANGE_KINDS.join(" / ")} 중 하나. title은 공백포함 24자 이내. before_date와 after_date는 두 글의 date_key이고 한 달 이상 떨어져야 한다. 글에 직접 쓴 변화만 쓰고, 힘들어진 변화는 넣지 않는다. 없으면 빈 배열. 예: '소망으로 쓴 운전면허를 땄어요'` :
      "- changes: 빈 배열.",
    "- bucket_picks: 대답에 나온 주제와 맞는 항목을 bucket_catalog에서 글자 그대로 골라 최대 2개. topic은 그 대답에 나온 주제 낱말(2~4자). 맞는 항목이 없으면 빈 배열.",
    "- bucket_reason: bucket_picks의 topic으로 만든 한 문장(공백포함 34자 이내). 예: '여행과 집에서 쉬는 시간을 좋아하셔서 골라봤어요'",
  ].join("\n");
}

function objectSchema(properties) {
  return {type: "object", additionalProperties: false, properties, required: Object.keys(properties)};
}

function arraySchema(properties) {
  return {type: "array", items: objectSchema(properties)};
}

function reportV2Schema() {
  const string = {type: "string"};
  return objectSchema({
    headline: string,
    insight: string,
    findings: arraySchema({
      topic: {type: "string", enum: MANUAL_TOPICS},
      title: string,
      date_key: string,
      words: {type: "array", items: string},
    }),
    pair_notes: arraySchema({id: string, note: string}),
    groups: arraySchema({label: {type: "string", enum: GROUP_LABELS}, text: string}),
    period_words: arraySchema({key: string, word: string}),
    period_sentence: string,
    changes: arraySchema({
      kind: {type: "string", enum: CHANGE_KINDS},
      title: string,
      before_date: string,
      after_date: string,
    }),
    bucket_picks: arraySchema({title: string, topic: string}),
    bucket_reason: string,
  });
}

/**
 * GPT가 돌려준 값을 사용자가 쓴 글과 맞춰 본다. 근거가 없는 항목은 버린다.
 * @param {object} parsed
 * @param {object} payload
 * @param {string} period
 * @return {object}
 */
function sanitizeReport(parsed, payload, period) {
  const days = answeredDays(payload);
  const byDate = new Map(days.map((day) => [day.date_key, day]));
  const allText = days.map((day) => day.answer).join("\n");
  const compact = days.length < 3;

  const headline = cleanLine(parsed.headline, 40);
  const seenDates = new Set();
  const findings = list(parsed.findings).map((item) => {
    const day = byDate.get(text(item && item.date_key));
    const title = cleanLine(item && item.title, 30);
    if (!day || !title || !MANUAL_TOPICS.includes(item.topic) || seenDates.has(day.date_key)) {
      return null;
    }
    seenDates.add(day.date_key);
    return {
      topic: item.topic,
      title,
      date_key: day.date_key,
      words: [...new Set(list(item.words).map(text))]
          .filter((word) => word && word.length <= 12 && day.answer.includes(word))
          .slice(0, 3),
    };
  }).filter(Boolean).slice(0, compact ? 1 : 3);

  const pairIds = new Set(usablePairs(payload).map((pair) => text(pair.id)));
  const catalog = new Set(list(payload.bucket_catalog));
  const picks = list(parsed.bucket_picks)
      .filter((item) => item && catalog.has(item.title) && text(item.topic) && text(item.topic).length <= 6 &&
        allText.includes(text(item.topic)))
      .slice(0, 2)
      .map((item) => ({title: item.title, topic: text(item.topic)}));

  const seenKeys = new Set();
  return {
    headline: headline.endsWith("사람이에요") ? headline : "",
    insight: compact ? "" : cleanLine(parsed.insight, 110),
    findings,
    pair_notes: list(parsed.pair_notes)
        .map((item) => ({id: text(item && item.id), note: cleanLine(item && item.note, 50)}))
        .filter((item) => item.note && pairIds.has(item.id)),
    groups: period !== "monthly" ? [] : list(parsed.groups)
        .map((item) => ({label: text(item && item.label), text: cleanLine(item && item.text, 44)}))
        .filter((item) => GROUP_LABELS.includes(item.label) && item.text &&
          item.text.split(/[,\s]+/).some((word) => word.length >= 2 && allText.includes(word)))
        .slice(0, 3),
    period_words: list(parsed.period_words)
        .map((item) => ({key: text(item && item.key), word: text(item && item.word)}))
        .filter((item) => {
          const found = item.word && item.word.length <= 8 && !seenKeys.has(item.key) &&
            days.some((day) => bucketKey(period, day.date_key) === item.key && day.answer.includes(item.word));
          if (found) seenKeys.add(item.key);
          return Boolean(found);
        }),
    period_sentence: period === "monthly" || period === "yearly" ? cleanLine(parsed.period_sentence, 60) : "",
    changes: period !== "yearly" ? [] : list(parsed.changes)
        .map((item) => ({
          kind: text(item && item.kind),
          title: cleanLine(item && item.title, 34),
          before_date: text(item && item.before_date),
          after_date: text(item && item.after_date),
        }))
        .filter((item) => item.title && CHANGE_KINDS.includes(item.kind) &&
          byDate.has(item.before_date) && byDate.has(item.after_date) &&
          dayGap(item.before_date, item.after_date) >= 30)
        .slice(0, 3),
    bucket_picks: picks,
    bucket_reason: picks.length > 0 ? cleanLine(parsed.bucket_reason, 50) : "",
  };
}

/* ---------- 연간 기록 비교 ---------- */

function annualEntries(body) {
  return list(body && body.entries)
      .filter((entry) => entry && Number.isInteger(entry.year) && text(entry.answer))
      .map((entry) => ({
        year: entry.year,
        answer: text(entry.answer).slice(0, 800),
        mood: typeof entry.mood_score === "number" ? entry.mood_score : null,
      }))
      .sort((a, b) => a.year - b.year)
      .slice(-6);
}

function annualPrompt() {
  return [
    "너는 일기 앱에서 같은 질문에 해마다 쓴 글을 나란히 읽고, 사용자가 달라진 자기를 알아보게 돕는다.",
    "- 글에 실제로 있는 내용만 쓴다. 짐작하지 않는다. 변화에 점수나 좋고 나쁨을 붙이지 않는다.",
    "- 따뜻하고 담백한 해요체로, 사용자가 한 일은 '쓰셨어요'처럼 높여 쓴다. 교훈, 과한 칭찬, 이모지를 쓰지 않는다.",
    "- tone: 가장 최근 해의 글에 힘든 마음을 직접 썼으면 heavy, 아니면 normal. 질문에 힘든 단어가 있다는 이유만으로 heavy로 하지 않는다. mood가 1이면 heavy.",
    "- headline: 화면 맨 위 제목. 공백포함 20자 이내. normal 예: '작년 소망을 이루셨네요', heavy 예: '많이 힘드셨군요'. 이어지는 점이 분명하지 않으면 빈 문자열.",
    "- changed: 달라진 점 1문장(공백포함 50자 이내). same: 그대로인 점 1문장(공백포함 50자 이내), 없으면 빈 문자열. heavy면 둘 다 빈 문자열.",
    `- manual_topic: changed나 same을 대표하는 주제. ${MANUAL_TOPICS.join(" / ")} 중 하나. manual_title: 그 내용을 줄인 명사구(공백포함 18자 이내). heavy면 빈 문자열.`,
    "- words: 해마다 그 글에 글자 그대로 나온 낱말 1개(2~5자). heavy면 빈 배열.",
    "- summary: 글이 3개 이상일 때 처음과 지금을 이은 1문장(공백포함 44자 이내). 아니면 빈 문자열.",
    "- to_now: heavy일 때만. 올해의 나에게 쓴 마음을 그대로 받아주는 말 1~2문장(공백포함 50자 이내). '그래도 긍정적으로', '작년보다 나빠졌어요' 같은 말은 쓰지 않는다. 권유는 1개까지.",
    "- from_past: heavy일 때만. 지난해 글에서 지금 힘이 될 내용을 전하는 1~2문장(공백포함 50자 이내). 없으면 빈 문자열.",
  ].join("\n");
}

function annualSchema() {
  const string = {type: "string"};
  return objectSchema({
    tone: {type: "string", enum: ["normal", "heavy"]},
    headline: string,
    changed: string,
    same: string,
    manual_topic: {type: "string", enum: MANUAL_TOPICS},
    manual_title: string,
    words: arraySchema({year: {type: "integer"}, word: string}),
    summary: string,
    to_now: string,
    from_past: string,
  });
}

function sanitizeAnnual(parsed, entries) {
  const latest = entries[entries.length - 1];
  const heavy = parsed.tone === "heavy" || latest.mood === 1;
  const byYear = new Map(entries.map((entry) => [entry.year, entry.answer]));
  return {
    tone: heavy ? "heavy" : "normal",
    headline: cleanLine(parsed.headline, 30),
    changed: heavy ? "" : cleanLine(parsed.changed, 80),
    same: heavy ? "" : cleanLine(parsed.same, 80),
    manual_topic: MANUAL_TOPICS.includes(parsed.manual_topic) ? parsed.manual_topic : MANUAL_TOPICS[0],
    manual_title: heavy ? "" : cleanLine(parsed.manual_title, 30),
    words: heavy ? [] : list(parsed.words)
        .filter((item) => item && text(item.word) && (byYear.get(item.year) || "").includes(text(item.word)))
        .map((item) => ({year: item.year, word: text(item.word)})),
    summary: heavy || entries.length < 3 ? "" : cleanLine(parsed.summary, 70),
    to_now: heavy ? cleanLine(parsed.to_now, 90) : "",
    from_past: heavy ? cleanLine(parsed.from_past, 90) : "",
  };
}

module.exports = {
  annualEntries,
  annualPrompt,
  annualSchema,
  answeredDays,
  bucketKey,
  buildReportInput,
  isHighRisk,
  reportPrompt,
  reportV2Schema,
  sanitizeAnnual,
  sanitizeReport,
};

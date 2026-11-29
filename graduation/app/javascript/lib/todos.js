// TODO の期限切れ判定・並び順・日付表示。サーバー側（Todo モデル、config/locales/ja.yml）と同じ結果になるようにしている。
//   - 日付は "YYYY-MM-DD" 文字列で扱う（文字列のまま大小比較できる）
//   - 日時（completed_at など）は日本時間（Asia/Tokyo）の日付に変換して扱う

const TIME_ZONE = "Asia/Tokyo"
const DATE_FORMAT = /^\d{4}-\d{2}-\d{2}$/

const tokyoDate = new Intl.DateTimeFormat("en-CA", {
  timeZone: TIME_ZONE,
  year: "numeric",
  month: "2-digit",
  day: "2-digit",
})

// Date / ISO日時文字列 / "YYYY-MM-DD" を、日本時間の "YYYY-MM-DD" に変換する
export function toDateString(value) {
  if (typeof value === "string" && DATE_FORMAT.test(value)) return value
  const date = value instanceof Date ? value : new Date(value)
  if (value == null || Number.isNaN(date.getTime())) throw new RangeError(`日付として解釈できません: ${value}`)
  const parts = Object.fromEntries(tokyoDate.formatToParts(date).map((p) => [p.type, p.value]))
  return `${parts.year}-${parts.month}-${parts.day}`
}

// 日本時間での今日
export function today(now = new Date()) {
  return toDateString(now)
}

export function isCompleted(todo) {
  return todo.completed_at != null
}

// 未達成で、期限が今日より前なら期限切れ（今日が期限の場合はまだ期限内）
export function isOverdue(todo, todayString = today()) {
  return !isCompleted(todo) && Boolean(todo.due_on) && todo.due_on < todayString
}

const time = (v) => new Date(v).getTime()

// 未達成：期限の近い順（期限なしは最後）、同じ期限なら作成の古い順
export function compareIncomplete(a, b) {
  if (a.due_on !== b.due_on) {
    if (!a.due_on) return 1
    if (!b.due_on) return -1
    return a.due_on < b.due_on ? -1 : 1
  }
  return time(a.created_at) - time(b.created_at)
}

// 達成：達成日時の新しい順
export function compareCompleted(a, b) {
  return time(b.completed_at) - time(a.completed_at)
}

// 会議画面のタブ（"open" = 未達成 / "done" = 達成）に表示する TODO を、表示順で返す（元の配列は変更しない）
export function todosForTab(todos, tab) {
  return tab === "done"
    ? todos.filter(isCompleted).sort(compareCompleted)
    : todos.filter((t) => !isCompleted(t)).sort(compareIncomplete)
}

// 日付の表示形式（ja.yml と同じ）
//   "default" → 2026.11.28    "short" → 11月28日
export function formatDate(value, format = "default") {
  const [y, m, d] = toDateString(value).split("-")
  if (format === "short") return `${Number(m)}月${Number(d)}日`
  if (format === "default") return `${y}.${m}.${d}`
  throw new RangeError(`未対応の表示形式です: ${format}`)
}

// 会議画面の「期限 / 達成日」セルの表示
export function dateCellLabel(todo, todayString = today()) {
  if (isCompleted(todo)) return formatDate(todo.completed_at, "short")
  if (!todo.due_on) return "—"
  return formatDate(todo.due_on, "short") + (isOverdue(todo, todayString) ? "（期限超過）" : "")
}

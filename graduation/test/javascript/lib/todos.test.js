import { afterEach, describe, expect, it, vi } from "vitest"
import {
  dateCellLabel,
  formatDate,
  isOverdue,
  toDateString,
  today,
  todosForTab,
} from "../../../app/javascript/lib/todos.js"

const TODAY = "2026-11-28"
const todo = (attrs = {}) => ({ due_on: null, completed_at: null, created_at: "2026-11-01T09:00:00+09:00", ...attrs })

afterEach(() => {
  vi.useRealTimers()
})

describe("期限切れの判定", () => {
  it("期限が昨日の未達成TODOは期限切れ", () => {
    expect(isOverdue(todo({ due_on: "2026-11-27" }), TODAY)).toBe(true)
  })

  it("期限が今日なら、まだ期限切れではない", () => {
    expect(isOverdue(todo({ due_on: "2026-11-28" }), TODAY)).toBe(false)
  })

  it("期限が明日以降なら期限切れではない", () => {
    expect(isOverdue(todo({ due_on: "2026-11-29" }), TODAY)).toBe(false)
  })

  it("期限なしは期限切れにならない", () => {
    expect(isOverdue(todo({ due_on: null }), TODAY)).toBe(false)
    expect(isOverdue(todo({ due_on: "" }), TODAY)).toBe(false)
  })

  it("達成済みなら期限を過ぎていても期限切れにしない", () => {
    expect(isOverdue(todo({ due_on: "2026-11-01", completed_at: "2026-11-05T10:00:00+09:00" }), TODAY)).toBe(false)
  })

  it("月・年をまたいでも正しく比較できる", () => {
    expect(isOverdue(todo({ due_on: "2026-10-31" }), "2026-11-01")).toBe(true)
    expect(isOverdue(todo({ due_on: "2026-12-31" }), "2027-01-01")).toBe(true)
  })

  it("今日の判定は日本時間で行う（UTCではまだ前日の時間帯）", () => {
    // 2026-11-28 08:00 JST = 2026-11-27 23:00 UTC
    vi.useFakeTimers()
    vi.setSystemTime(new Date("2026-11-27T23:00:00Z"))
    expect(today()).toBe("2026-11-28")
    expect(isOverdue(todo({ due_on: "2026-11-27" }))).toBe(true)
  })
})

describe("並び順", () => {
  const items = [
    todo({ title: "期限なし", due_on: null, created_at: "2026-11-01T09:00:00+09:00" }),
    todo({ title: "12/5", due_on: "2026-12-05" }),
    todo({ title: "11/30 後に作成", due_on: "2026-11-30", created_at: "2026-11-03T09:00:00+09:00" }),
    todo({ title: "11/30 先に作成", due_on: "2026-11-30", created_at: "2026-11-02T09:00:00+09:00" }),
    todo({ title: "期限超過 11/20", due_on: "2026-11-20" }),
    todo({ title: "達成 11/25", due_on: "2026-11-24", completed_at: "2026-11-25T10:00:00+09:00" }),
    todo({ title: "達成 11/27", due_on: "2026-11-30", completed_at: "2026-11-27T18:30:00+09:00" }),
    todo({ title: "達成 11/27 朝", due_on: null, completed_at: "2026-11-27T08:00:00+09:00" }),
  ]
  const titles = (list) => list.map((t) => t.title)

  it("未達成タブ：期限の近い順、同じ期限は作成の古い順、期限なしは最後", () => {
    expect(titles(todosForTab(items, "open"))).toEqual([
      "期限超過 11/20",
      "11/30 先に作成",
      "11/30 後に作成",
      "12/5",
      "期限なし",
    ])
  })

  it("達成タブ：達成日時の新しい順（同じ日なら時刻の遅い方が先）", () => {
    expect(titles(todosForTab(items, "done"))).toEqual(["達成 11/27", "達成 11/27 朝", "達成 11/25"])
  })

  it("タブ指定が無い・不明な値なら未達成タブとして扱う", () => {
    expect(titles(todosForTab(items))).toEqual(titles(todosForTab(items, "open")))
    expect(titles(todosForTab(items, "unknown"))).toEqual(titles(todosForTab(items, "open")))
  })

  it("元の配列は並べ替えない", () => {
    const before = titles(items)
    todosForTab(items, "open")
    todosForTab(items, "done")
    expect(titles(items)).toEqual(before)
  })

  it("空の配列は空のまま", () => {
    expect(todosForTab([], "open")).toEqual([])
    expect(todosForTab([], "done")).toEqual([])
  })
})

describe("日付の表示形式", () => {
  it("default は YYYY.MM.DD（会議一覧・開催日）", () => {
    expect(formatDate("2026-11-28")).toBe("2026.11.28")
    expect(formatDate("2026-01-05", "default")).toBe("2026.01.05")
  })

  it("short は M月D日（ゼロ埋めなし。TODOの期限・達成日）", () => {
    expect(formatDate("2026-11-28", "short")).toBe("11月28日")
    expect(formatDate("2026-01-05", "short")).toBe("1月5日")
  })

  it("日時は日本時間の日付で表示する", () => {
    // 2026-11-27 15:30 UTC = 2026-11-28 00:30 JST
    expect(formatDate("2026-11-27T15:30:00Z", "short")).toBe("11月28日")
    expect(formatDate(new Date("2026-11-27T14:59:59Z"), "short")).toBe("11月27日")
    expect(toDateString("2026-12-31T15:00:00Z")).toBe("2027-01-01")
  })

  it("不正な値・未対応の形式はエラーにする", () => {
    expect(() => formatDate("not a date")).toThrow(RangeError)
    expect(() => formatDate(null)).toThrow(RangeError)
    expect(() => formatDate("2026-11-28", "long")).toThrow(RangeError)
  })

  describe("会議画面の「期限 / 達成日」セル", () => {
    it("未達成で期限内なら期限日だけ", () => {
      expect(dateCellLabel(todo({ due_on: "2026-11-30" }), TODAY)).toBe("11月30日")
    })

    it("期限切れなら（期限超過）を付ける", () => {
      expect(dateCellLabel(todo({ due_on: "2026-11-20" }), TODAY)).toBe("11月20日（期限超過）")
    })

    it("期限なしは —", () => {
      expect(dateCellLabel(todo(), TODAY)).toBe("—")
    })

    it("達成済みは達成日（期限超過は付けない）", () => {
      expect(dateCellLabel(todo({ due_on: "2026-11-01", completed_at: "2026-11-25T10:00:00+09:00" }), TODAY)).toBe(
        "11月25日",
      )
    })
  })
})

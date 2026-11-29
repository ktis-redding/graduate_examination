import { describe, expect, it } from "vitest"
import {
  charLength,
  emailSchema,
  fieldErrors,
  isValidDateString,
  meetingSchema,
  passwordSchema,
  todoSchema,
  userSchema,
} from "../../../app/javascript/lib/validations.js"

const errorsOf = (schema, input) => fieldErrors(schema.safeParse(input))

describe("必須チェック", () => {
  it.each([
    ["空文字", ""],
    ["空白のみ", "   "],
    ["全角空白のみ", "　　"],
  ])("名前が%sならエラー", (_label, name) => {
    expect(errorsOf(userSchema, { name, email: "a@example.com" })).toEqual({ name: ["名前を入力してください"] })
  })

  it("項目そのものが無い場合も「入力してください」になる", () => {
    expect(errorsOf(userSchema, {})).toEqual({
      name: ["名前を入力してください"],
      email: ["メールアドレスを入力してください"],
    })
  })

  it("空のメールアドレスは「入力してください」だけを出し、形式エラーは重ねない", () => {
    expect(errorsOf(emailSchema, "")).toEqual({ _: ["メールアドレスを入力してください"] })
  })

  it("会議は会議名と開催日が必須、概要は任意", () => {
    expect(errorsOf(meetingSchema, { title: "", held_on: "" })).toEqual({
      title: ["会議名を入力してください"],
      held_on: ["開催日を入力してください"],
    })
    expect(meetingSchema.safeParse({ title: "定例", held_on: "2026-11-28" }).success).toBe(true)
  })

  it("TODOは内容と担当者が必須", () => {
    expect(errorsOf(todoSchema, { title: "", user_id: "" })).toEqual({
      title: ["TODOの内容を入力してください"],
      user_id: ["担当者を選択してください"],
    })
  })

  it("前後の空白は取り除いた値が返る", () => {
    expect(userSchema.parse({ name: "  田中 美咲  ", email: "a@example.com" }).name).toBe("田中 美咲")
  })
})

describe("文字数チェック", () => {
  it.each([
    [userSchema, "name", 50, "名前は50文字以内で入力してください", { email: "a@example.com" }],
    [meetingSchema, "title", 100, "会議名は100文字以内で入力してください", { held_on: "2026-11-28" }],
    [todoSchema, "title", 200, "TODOの内容は200文字以内で入力してください", { user_id: "1" }],
  ])("%#: 上限ちょうどはOK、1文字超えるとエラー", (schema, field, max, message, rest) => {
    expect(schema.safeParse({ ...rest, [field]: "あ".repeat(max) }).success).toBe(true)
    expect(errorsOf(schema, { ...rest, [field]: "あ".repeat(max + 1) })).toEqual({ [field]: [message] })
  })

  it("絵文字は1文字として数える（Rails の String#length と同じ）", () => {
    expect("👍".length).toBe(2)
    expect(charLength("👍")).toBe(1)
    expect(userSchema.safeParse({ name: "👍".repeat(50), email: "a@example.com" }).success).toBe(true)
  })

  it("前後の空白は文字数に含めない", () => {
    expect(userSchema.safeParse({ name: ` ${"あ".repeat(50)} `, email: "a@example.com" }).success).toBe(true)
  })

  it("パスワードは4〜72文字", () => {
    const check = (password) => passwordSchema.safeParse({ password, password_confirmation: password }).success
    expect(check("abc")).toBe(false)
    expect(check("admin")).toBe(true)
    expect(check("a".repeat(4))).toBe(true)
    expect(check("a".repeat(72))).toBe(true)
    expect(check("a".repeat(73))).toBe(false)
    expect(errorsOf(passwordSchema, { password: "abc", password_confirmation: "abc" })).toEqual({
      password: ["パスワードは4文字以上で入力してください"],
    })
  })

  it("パスワード（確認）が一致しないとエラー", () => {
    expect(errorsOf(passwordSchema, { password: "admin", password_confirmation: "admim" })).toEqual({
      password_confirmation: ["パスワード（確認）とパスワードの入力が一致しません"],
    })
  })
})

describe("メール形式", () => {
  it.each(["admin@example.com", "misaki.tanaka@example.com", "a+b@sub.example.co.jp", "user@localhost"])(
    "%s は正しい形式",
    (email) => {
      expect(emailSchema.safeParse(email).success).toBe(true)
    },
  )

  it.each(["admin", "admin@", "@example.com", "ad min@example.com", "admin@@example.com", "admin@-example.com"])(
    "%s は形式エラー",
    (email) => {
      expect(errorsOf(emailSchema, email)).toEqual({ _: ["メールアドレスの形式が正しくありません"] })
    },
  )
})

describe("メールアドレスの小文字化", () => {
  it("大文字は小文字に変換される", () => {
    expect(emailSchema.parse("Admin@Example.COM")).toBe("admin@example.com")
  })

  it("前後の空白を除いてから小文字化・形式チェックする", () => {
    expect(emailSchema.parse("  Misaki.Tanaka@Example.com  ")).toBe("misaki.tanaka@example.com")
  })

  it("userSchema を通した値も小文字になる（重複チェックで大文字小文字を区別しないため）", () => {
    expect(userSchema.parse({ name: "管理者", email: "ADMIN@EXAMPLE.COM" }).email).toBe("admin@example.com")
  })
})

describe("日付", () => {
  it.each(["2026-11-28", "2026-01-01", "2026-12-31", "2028-02-29"])("%s は有効な日付", (date) => {
    expect(isValidDateString(date)).toBe(true)
  })

  it.each([
    ["存在しない日", "2026-02-30"],
    ["うるう年でない2月29日", "2026-02-29"],
    ["13月", "2026-13-01"],
    ["0日", "2026-11-00"],
    ["区切りがスラッシュ", "2026/11/28"],
    ["ゼロ埋めなし", "2026-1-5"],
    ["日時", "2026-11-28T10:00"],
    ["文字列でない", 20261128],
  ])("%s（%s）は無効", (_label, date) => {
    expect(isValidDateString(date)).toBe(false)
  })

  it("開催日が不正ならエラー", () => {
    expect(errorsOf(meetingSchema, { title: "定例", held_on: "2026-02-30" })).toEqual({
      held_on: ["開催日の形式が正しくありません"],
    })
  })

  it("TODOの期限は任意で、未入力は undefined になる", () => {
    expect(todoSchema.parse({ title: "資料作成", user_id: "1", due_on: "" }).due_on).toBeUndefined()
    expect(todoSchema.parse({ title: "資料作成", user_id: "1" }).due_on).toBeUndefined()
    expect(todoSchema.parse({ title: "資料作成", user_id: "1", due_on: "2026-12-01" }).due_on).toBe("2026-12-01")
  })

  it("TODOの期限が入力されていて不正ならエラー", () => {
    expect(errorsOf(todoSchema, { title: "資料作成", user_id: "1", due_on: "2026-11-31" })).toEqual({
      due_on: ["期限の形式が正しくありません"],
    })
  })
})

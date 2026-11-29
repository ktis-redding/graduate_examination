// フォーム入力の Zod スキーマ。サーバー側（app/models）のバリデーションと同じルール・同じ日本語メッセージにしている。
import { z } from "zod"

// Ruby の String#length と同じく、絵文字なども1文字として数える（JS の .length は UTF-16 単位なのでずれる）
export const charLength = (s) => [...s].length

// Ruby の URI::MailTo::EMAIL_REGEXP と同じ形式
export const EMAIL_REGEXP =
  /^[a-zA-Z0-9.!#$%&'*+/=?^_`{|}~-]+@[a-zA-Z0-9](?:[a-zA-Z0-9-]{0,61}[a-zA-Z0-9])?(?:\.[a-zA-Z0-9](?:[a-zA-Z0-9-]{0,61}[a-zA-Z0-9])?)*$/

const DATE_FORMAT = /^\d{4}-\d{2}-\d{2}$/

// "YYYY-MM-DD" 形式で、実在する日付か（2026-02-30 などは不可）
export function isValidDateString(value) {
  if (typeof value !== "string" || !DATE_FORMAT.test(value)) return false
  const [y, m, d] = value.split("-").map(Number)
  const date = new Date(Date.UTC(y, m - 1, d))
  return date.getUTCFullYear() === y && date.getUTCMonth() === m - 1 && date.getUTCDate() === d
}

const blankMessage = (label) => `${label}を入力してください`

// 必須文字列：前後の空白を除き、空なら「〜を入力してください」、長すぎれば「〜は N文字以内で入力してください」
function requiredString(label, max) {
  return z
    .string({ error: blankMessage(label) })
    .trim()
    .min(1, { error: blankMessage(label), abort: true })
    .refine((s) => charLength(s) <= max, { error: `${label}は${max}文字以内で入力してください` })
}

function requiredDate(label) {
  return z
    .string({ error: blankMessage(label) })
    .trim()
    .min(1, { error: blankMessage(label), abort: true })
    .refine(isValidDateString, { error: `${label}の形式が正しくありません` })
}

// 任意の日付：未入力（""）は undefined として扱う
function optionalDate(label) {
  return z.preprocess(
    (v) => (v == null || (typeof v === "string" && v.trim() === "") ? undefined : v.trim()),
    z
      .string()
      .refine(isValidDateString, { error: `${label}の形式が正しくありません` })
      .optional(),
  )
}

// メールアドレス：前後の空白を除いて小文字化してから形式チェック（User モデルの before_validation と同じ）
export const emailSchema = z
  .string({ error: blankMessage("メールアドレス") })
  .trim()
  .toLowerCase()
  .min(1, { error: blankMessage("メールアドレス"), abort: true })
  .regex(EMAIL_REGEXP, { error: "メールアドレスの形式が正しくありません" })

export const userSchema = z.object({
  name: requiredString("名前", 50),
  email: emailSchema,
})

export const meetingSchema = z.object({
  title: requiredString("会議名", 100),
  held_on: requiredDate("開催日"),
  description: z.string().optional(),
})

export const todoSchema = z.object({
  title: requiredString("TODOの内容", 200),
  user_id: z.string({ error: "担当者を選択してください" }).trim().min(1, { error: "担当者を選択してください" }),
  due_on: optionalDate("期限"),
})

export const passwordSchema = z
  .object({
    password: z
      .string({ error: blankMessage("パスワード") })
      .min(4, { error: "パスワードは4文字以上で入力してください" })
      .max(72, { error: "パスワードは72文字以内で入力してください" }),
    password_confirmation: z.string(),
  })
  .refine((v) => v.password === v.password_confirmation, {
    error: "パスワード（確認）とパスワードの入力が一致しません",
    path: ["password_confirmation"],
  })

// safeParse の結果を { フィールド名: [メッセージ, ...] } にまとめる（画面表示やテストで使う）
export function fieldErrors(result) {
  if (result.success) return {}
  const errors = {}
  for (const issue of result.error.issues) {
    const key = issue.path.join(".") || "_"
    ;(errors[key] ||= []).push(issue.message)
  }
  return errors
}

// Vitest のカバレッジ（coverage/coverage-summary.json）を Markdown の表にする。
// GitHub Actions では $GITHUB_STEP_SUMMARY に書き込み、ジョブのサマリー画面に表示する。それ以外は標準出力へ。
//   npm run test:coverage && npm run coverage:summary
import { appendFileSync, existsSync, readFileSync } from "node:fs"
import { relative } from "node:path"

const SUMMARY_FILE = "coverage/coverage-summary.json"
const METRICS = [
  ["statements", "Statements"],
  ["branches", "Branches"],
  ["functions", "Functions"],
  ["lines", "Lines"],
]

function output(markdown) {
  if (process.env.GITHUB_STEP_SUMMARY) appendFileSync(process.env.GITHUB_STEP_SUMMARY, markdown)
  else process.stdout.write(markdown)
}

if (!existsSync(SUMMARY_FILE)) {
  output("## JavaScript カバレッジ\n\n⚠️ カバレッジが生成されていません（テストが途中で失敗した可能性があります）。\n")
  process.exit(0)
}

const summary = JSON.parse(readFileSync(SUMMARY_FILE, "utf8"))
const pct = (m) => `${m.pct.toFixed(2)}%`
const counts = (m) => `${m.covered} / ${m.total}`
const icon = (value) => (value >= 80 ? "🟢" : value >= 50 ? "🟡" : "🔴")

const { total, ...files } = summary

let md = "## JavaScript カバレッジ\n\n"
md += "| 指標 | カバレッジ | 実行済み / 全体 |\n|---|---:|---:|\n"
for (const [key, label] of METRICS) {
  md += `| ${icon(total[key].pct)} ${label} | **${pct(total[key])}** | ${counts(total[key])} |\n`
}

md += "\n<details><summary>ファイル別</summary>\n\n"
md += `| ファイル | ${METRICS.map(([, label]) => label).join(" | ")} |\n`
md += `|---|${METRICS.map(() => "---:").join("|")}|\n`
for (const [path, metrics] of Object.entries(files).sort(([a], [b]) => a.localeCompare(b))) {
  md += `| \`${relative(process.cwd(), path)}\` | ${METRICS.map(([key]) => pct(metrics[key])).join(" | ")} |\n`
}
md += "\n</details>\n"

output(md)

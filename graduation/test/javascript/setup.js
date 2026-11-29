// 全テスト共通のセットアップ（vitest.config.js の setupFiles から読み込む）
import "@testing-library/jest-dom/vitest" // toBeInTheDocument などのマッチャーを追加
import { afterEach } from "vitest"
import { stopStimulus } from "./helpers/stimulus.js"

afterEach(() => {
  stopStimulus()
  document.body.innerHTML = ""
})

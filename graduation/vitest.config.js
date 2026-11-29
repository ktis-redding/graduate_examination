import { defineConfig } from "vitest/config"

export default defineConfig({
  test: {
    environment: "jsdom",
    include: ["test/javascript/**/*.test.js"],
    setupFiles: ["test/javascript/setup.js"],
    restoreMocks: true,
    coverage: {
      provider: "v8",
      // テストから読み込まれていないファイルも 0% として集計する
      include: ["app/javascript/**/*.js"],
      // importmap の起動・登録だけを行うエントリーファイル（単体テストの対象外）
      exclude: [
        "app/javascript/application.js",
        "app/javascript/controllers/application.js",
        "app/javascript/controllers/index.js",
      ],
      reporter: ["text", "json-summary", "html"], // text = ログに表、json-summary = CI のサマリー用、html = 詳細
      reportsDirectory: "coverage",
    },
  },
})

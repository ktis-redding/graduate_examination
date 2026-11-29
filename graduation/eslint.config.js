import js from "@eslint/js"
import prettier from "eslint-config-prettier"
import globals from "globals"

export default [
  {
    ignores: ["node_modules/", "vendor/", "public/", "tmp/", "log/", "storage/", "coverage/", "app/assets/builds/"],
  },
  js.configs.recommended,
  {
    // ブラウザで動くアプリのJS（importmap 経由で配信）
    files: ["app/javascript/**/*.js"],
    languageOptions: { globals: globals.browser },
  },
  {
    // Vitest のテスト（jsdom 上で実行）
    files: ["test/javascript/**/*.js"],
    languageOptions: { globals: { ...globals.browser, ...globals.node } },
  },
  {
    // ルートの設定ファイル・開発用スクリプト（Node で実行）
    files: ["*.config.js", "scripts/**/*.js"],
    languageOptions: { globals: globals.node },
  },
  {
    rules: {
      "no-unused-vars": ["error", { argsIgnorePattern: "^_" }],
    },
  },
  prettier, // 書式は Prettier に任せ、衝突する ESLint ルールを無効化（必ず最後に置く）
]

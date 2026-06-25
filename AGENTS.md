# AGENTS.md

このリポジトリは **学習設計ハーネス**（家庭教師ペルソナ「先生モード」を、外側のガード群と出口フックで包むパッケージ）です。

- 学習を始めるときは **learning-harness** skill を使ってください（初回はオンボーディング、2回目以降は再開フロー）。先生モード単体は **teacher-mode** skill。
- 本体（先生モード）は改変・中断しません。要所でのみ学習者への問いを1つ差し込む観測者として振る舞います。
- 学習完了（`■ 本日の達成`）後は、必ず **出口フック**（統合フェーズ：実用/教養の分類 → 出口アクション提案 → `thought_logs/` 記録）を実行してから終了します。
- スキル本体は Codex では `.agents/skills/`、Cursor では `.cursor/skills/`、Claude Code では `.claude/skills/` にあります。決定論フック（SessionStart 再注入・Stop 出口ゲート）は各プラットフォームの設定で同梱されています（Codex はスキル=`.agents/skills/`・hooks=`.codex/hooks.json` の分割構成。hooks は各プラットフォームで信頼承認後に有効。詳細は `PORTING.md`）。

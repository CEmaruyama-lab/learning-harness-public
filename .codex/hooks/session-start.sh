#!/bin/sh
# 学習設計ハーネス — Codex CLI SessionStart hook
# stdout のプレーンテキストはそのまま developer context に注入される。
# 起動・再開・clear・compact 後に毎回、ハーネスの起動規律を再注入する。
# 本体（先生モード）は改変しない。これは外側の決定論的リマインダー。
#
# 可搬性: echo は環境差があるため printf を使う。

printf '%s\n' "[learning-harness] このリポジトリは学習設計ハーネスです。学習を始めるときは learning-harness skill を起動してください。起動時の分岐: ./.learning-harness.local.md があれば再開フロー(.agents/skills/learning-harness/resume.md)、無ければオンボーディング(.agents/skills/learning-harness/onboarding.md)。チェックポイントA〜D と出口は各 md を参照。本体(先生モード)は読むだけ・改変しない。"

exit 0

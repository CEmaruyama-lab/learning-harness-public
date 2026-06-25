#!/bin/sh
# 学習設計ハーネス — SessionStart hook
# stdout はそのままセッションのコンテキストに注入される。
# 起動・再開・compact 後に毎回、ハーネスの起動規律を再注入する。
# 本体（先生モード）は改変しない。これは外側の決定論的リマインダー。

printf '%s\n' '[learning-harness] このリポジトリは学習設計ハーネスです。学習を始めるときは /learning-harness を起動してください。起動時の分岐: ./.learning-harness.local.md があれば再開フロー(.claude/skills/learning-harness/resume.md)、無ければオンボーディング(.claude/skills/learning-harness/onboarding.md)。チェックポイントA〜D と出口は各 md を参照。本体(先生モード)は読むだけ・改変しない。'

exit 0

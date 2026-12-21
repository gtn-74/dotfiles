#!/bin/bash
# Claude Code ステータスライン: p10k の dir/vcs 相当 + モデル名 + コンテキスト使用率バー。
# https://code.claude.com/docs/ja/statusline.md
# home-manager が ~/.claude/statusline.sh に配置し、settings.json の statusLine から呼ぶ。

# stdin 全体を変数に読み込む
input=$(cat)

# jq でフィールドを抽出します。"// 0" は null のフォールバックを提供します
MODEL=$(echo "$input" | jq -r '.model.display_name')
PCT=$(echo "$input" | jq -r '.context_window.used_percentage // 0' | cut -d. -f1)

# プログレスバーを構築します：printf -v はスペースを作成し、
# ${var// /▓} は各スペースをブロック文字に置き換えます
BAR_WIDTH=10
FILLED=$((PCT * BAR_WIDTH / 100))
EMPTY=$((BAR_WIDTH - FILLED))
BAR=""
[ "$FILLED" -gt 0 ] && printf -v FILL "%${FILLED}s" && BAR="${FILL// /▓}"
[ "$EMPTY" -gt 0 ] && printf -v PAD "%${EMPTY}s" && BAR="${BAR}${PAD// /░}"

# --- p10k プロンプト由来の部分: dir + vcs（git ブランチ） ---
CWD=$(echo "$input" | jq -r '.workspace.current_dir // .cwd // empty')
[ -z "$CWD" ] && CWD=$PWD
DIR="${CWD/#$HOME/\~}"
# 長いパスは末尾 2 要素だけ表示（p10k の dir 短縮に相当）
DIR=$(echo "$DIR" | awk -F/ '{ if (NF>3) print "…/" $(NF-1) "/" $NF; else print $0 }')

BRANCH=""
if git -C "$CWD" --no-optional-locks rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  BRANCH=$(git -C "$CWD" --no-optional-locks symbolic-ref --short HEAD 2>/dev/null \
    || git -C "$CWD" --no-optional-locks rev-parse --short HEAD 2>/dev/null)
  if [ -n "$(git -C "$CWD" --no-optional-locks status --porcelain 2>/dev/null | head -n1)" ]; then
    BRANCH="$BRANCH*"
  fi
fi

# 色: dir=青, branch=緑, model=シアン
OUT=$(printf '\033[34m%s\033[0m' "$DIR")
[ -n "$BRANCH" ] && OUT="$OUT $(printf '\033[32m %s\033[0m' "$BRANCH")"
OUT="$OUT $(printf '\033[36m[%s]\033[0m' "$MODEL") $BAR $PCT%"

# --- プランの利用上限（Desktop の「現在のセッション」「今週」と同じ値） ---
# rate_limits は Pro/Max の場合のみ、最初の API 応答後に届く。無ければ表示しない
FIVE_H=$(echo "$input" | jq -r '.rate_limits.five_hour.used_percentage // empty | floor')
SEVEN_D=$(echo "$input" | jq -r '.rate_limits.seven_day.used_percentage // empty | floor')
LIMITS=""
[ -n "$FIVE_H" ] && LIMITS="5h:${FIVE_H}%"
[ -n "$SEVEN_D" ] && LIMITS="${LIMITS:+$LIMITS }7d:${SEVEN_D}%"
[ -n "$LIMITS" ] && OUT="$OUT \033[2m|\033[0m $LIMITS"

printf '%b\n' "$OUT"

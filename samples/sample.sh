#!/usr/bin/env bash
# 色分けを見比べるためのサンプル（実行しない前提。値はすべて例）
set -euo pipefail

readonly APP_NAME="demo-app"
declare -a HOSTS=("web1.example.com" "web2.example.com")
declare -A PORTS=([http]=80 [https]=443)
count=0
subnet='192.0.2.0/24' # シングルクォートの中では $展開しない

# 関数・ローカル変数・既定値つきの展開
log() {
  local level="${1:-INFO}"
  shift
  printf '[%s] %s: %s\n' "$(date +%H:%M:%S)" "${level}" "$*" >&2
}

# コマンド置換・算術展開・パラメータ展開
today=$(date +%Y-%m-%d)
legacy=`uname -s`
next=$((count + 1))
file="/var/log/${APP_NAME}.log"
base="${file##*/}"     # 前方の最長一致を削る
stem="${base%.log}"    # 後方の一致を削る
upper="${APP_NAME^^}"  # 大文字にする
echo "${#HOSTS[@]} hosts, https=${PORTS[https]}, next=${next}, stem=${stem}, ${upper}, ${legacy}"

# 条件式（[[ ]]・正規表現・ファイル検査・数値比較）
if [[ -f "$file" && "$today" =~ ^[0-9]{4}-[0-9]{2}-[0-9]{2}$ ]]; then
  log INFO "found $file"
elif (( next > 10 )); then
  log WARN "too many"
else
  log ERROR "missing: $file"
fi

# case・for・while・パイプ
for host in "${HOSTS[@]}"; do
  case "$host" in
    web1.*) role=primary ;;
    web*) role=replica ;;
    *) role=unknown ;;
  esac
  echo "$host -> $role"
done

while IFS=: read -r user _ uid _; do
  [[ $uid -ge 1000 ]] && echo "$user"
done </etc/passwd | sort | head -n 3

# ヒアドキュメント（展開する・しない・タブを削る）
cat <<EOT
App:  ${APP_NAME}
Date: $(date)
EOT

cat <<'RAW'
ここでは $HOME も $(date) も展開されない
RAW

cat <<-INDENTED
	先頭のタブが削られる
	INDENTED

# プロセス置換・リダイレクト・trap・サブシェル
diff <(sort a.txt) <(sort b.txt) 2>/dev/null || true
trap 'log INFO "cleanup"; rm -f "$tmp"' EXIT
tmp=$(mktemp)
( cd /tmp && ls >"$tmp" )
exit 0

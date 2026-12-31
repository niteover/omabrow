#!/bin/bash
# stdin: ссылки, по одной на строке. stdout содержит iCalendar, stderr — по одному статусу на источник.
# В ссылке может быть ключ от личного календаря, а аргументы процесса видны другим
# программам. Поэтому и сюда, и в curl ссылки приходят только через stdin.
set -u
max=4194304
remaining=16777216
work=$(mktemp -d) || exit 1
trap 'rm -rf -- "$work"' EXIT
trap 'exit 1' HUP INT TERM
body=$work/body
headers=$work/headers

# Строка для файла настроек curl: в кавычках, со знаками \ и " под защитой.
quoted() {
  local s=${1//\\/\\\\}
  printf 'url = "%s"\n' "${s//\"/\\\"}"
}

i=0
while IFS= read -r url || [[ -n $url ]]; do
  src=${url/#\~/$HOME}
  status=ok
  if [[ ${src,,} == webcal://* ]]; then
    src=https://${src#*://}
  fi
  case ${src,,} in
    http://*|https://*)
      : > "$headers"
      quoted "$src" | curl --disable -gsL --proto '=http,https' --proto-redir '=http,https' \
        --max-time 20 --max-filesize "$max" -D "$headers" -o - --config - 2>/dev/null \
        | head -c "$((max + 1))" > "$body"
      rc=${PIPESTATUS[1]}
      code=$(awk '/^HTTP\// { c=$2 } END { print c+0 }' "$headers")
      if [[ $rc == 63 || $(wc -c < "$body") -gt $max ]]; then status='too large'
      elif [[ $code != 0 && $code != 200 ]]; then status="HTTP $code"
      elif [[ $rc != 0 || $code == 0 ]]; then status=unreachable
      fi
      ;;
    *)
      if [[ ! -f $src ]] || ! head -c "$((max + 1))" -- "$src" > "$body" 2>/dev/null; then
        status='file not found'
      fi
      ;;
  esac
  if [[ $status == ok ]]; then
    size=$(wc -c < "$body")
    if (( size > max || size + 1 > remaining )); then status='too large'
    elif ! grep -Eqx $'BEGIN:VCALENDAR\r?' "$body"; then status='not a calendar'
    else
      if [[ ${1:-} == --indexed ]]; then
        printf 'X-PULT-SOURCE:%s\n' "$i"
        sed '/^X-PULT-SOURCE:/d' "$body"
      else
        cat "$body"
      fi
      printf '\n'
      remaining=$((remaining - size - 1))
    fi
  fi
  printf '%s %s\n' "$i" "$status" >&2
  i=$((i + 1))
done

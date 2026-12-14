#!/bin/sh
# 링크래빗 프로필 링크 페이지 배포 스크립트
# 사용법:  sh work/link-page/deploy.sh
# 전제: to-krj 계정에 빈 public 저장소 `linkrabbit`이 이미 만들어져 있어야 한다.
set -e
cd "$(dirname "$0")"

REPO="to-krj/linkrabbit"
URL="https://to-krj.github.io/linkrabbit/"

echo "1) 저장소 확인: $REPO"
gh repo view "$REPO" --json name,visibility -q '"   저장소 있음: " + .name + " (" + .visibility + ")"'

echo "2) 원격 연결 및 푸시"
if git remote get-url origin >/dev/null 2>&1; then
  git remote set-url origin "https://github.com/$REPO.git"
else
  git remote add origin "https://github.com/$REPO.git"
fi
git push -u origin main

echo "3) GitHub Pages 활성화 (이미 켜져 있으면 그대로 둠)"
if gh api "repos/$REPO/pages" >/dev/null 2>&1; then
  echo "   이미 활성화됨"
else
  gh api --method POST "repos/$REPO/pages" \
    -f "source[branch]=main" -f "source[path]=/" >/dev/null
  echo "   활성화 요청 완료"
fi

echo "4) 라이브 확인 (최대 5분 대기)"
i=0
while [ $i -lt 30 ]; do
  code=$(python3 - "$URL" <<'PY'
import sys, urllib.request
try:
    req = urllib.request.Request(sys.argv[1], headers={"User-Agent": "Mozilla/5.0"})
    with urllib.request.urlopen(req, timeout=15) as r:
        print(r.status)
except Exception as e:
    print("ERR", e)
PY
)
  echo "   [$i] $URL -> $code"
  case "$code" in
    200) echo "완료: $URL"; exit 0 ;;
  esac
  i=$((i+1))
  sleep 10
done
echo "라이브 확인 실패 — Pages 빌드 상태를 확인하세요: gh api repos/$REPO/pages" >&2
exit 2

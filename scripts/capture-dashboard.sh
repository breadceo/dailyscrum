#!/bin/bash
# Zigbang 대시보드 차트 캡처 스크립트
# Usage: ./capture-dashboard.sh [prefix]
# 출력: {prefix}_wonobil.png, {prefix}_dau.png, {prefix}_inquiry_oneroom.png,
#       {prefix}_inquiry_officetel.png, {prefix}_inquiry_villa.png, {prefix}_agent_profile.png,
#       {prefix}_network_error.png, {prefix}_user_view_ratio.png, {prefix}_talk_dau.png,
#       {prefix}_shortrent_users.png

set -e

# 설정
SESSION="zigbang"
DASHBOARD_URL_1="https://dashboard.zigbang.net/#/site/ZIGBANG/views/_16619237277020/sheet0?:iid=1"
DASHBOARD_URL_2="https://dashboard.zigbang.net/#/site/ZIGBANG/views/_16619237277020/sheet0?:iid=2"
DASHBOARD_URL_3="https://dashboard.zigbang.net/#/site/ZIGBANG/views/_16509526141530/sheet0?:iid=24"
DASHBOARD_URL_4="https://dashboard.zigbang.net/#/site/ZIGBANG/views/_17418443046650/sheet0?:iid=35"
DASHBOARD_URL_5="https://dashboard.zigbang.net/#/site/ZIGBANG/views/_17422687299480/sheet0?:iid=26"
DASHBOARD_URL_6="https://dashboard.zigbang.net/#/site/ZIGBANG/views/BM-/sheet2?:iid=36"
DASHBOARD_URL_7="https://dashboard.zigbang.net/#/site/ZIGBANG/views/TALK_17587047619280/sheet0?:iid=1"
DASHBOARD_URL_8="https://dashboard.zigbang.net/#/site/ZIGBANG/views/_17853023483920/sheet0?:iid=1"
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
OUTPUT_DIR="$SCRIPT_DIR/../output/charts"
AUTH_DIR="$SCRIPT_DIR/../auth"
DATE=$(date +%Y%m%d_%H%M%S)
PREFIX="${1:-chart_$DATE}"
OUTPUT_FILE_1="1_${PREFIX}_wonobil.png"
OUTPUT_FILE_2="2_${PREFIX}_dau.png"
OUTPUT_FILE_3="3_${PREFIX}_inquiry_oneroom.png"
OUTPUT_FILE_4="4_${PREFIX}_inquiry_officetel.png"
OUTPUT_FILE_5="5_${PREFIX}_inquiry_villa.png"
OUTPUT_FILE_6="6_${PREFIX}_agent_profile.png"
OUTPUT_FILE_7="7_${PREFIX}_network_error.png"
OUTPUT_FILE_8="8_${PREFIX}_user_view_ratio.png"
OUTPUT_FILE_9="9_${PREFIX}_talk_dau.png"
OUTPUT_FILE_10="10_${PREFIX}_shortrent_users.png"

# 색상 출력
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

log() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

warn() {
    echo -e "${YELLOW}[WARN]${NC} $1"
}

# 디렉토리 확인 및 기존 파일 삭제
mkdir -p "$OUTPUT_DIR" "$AUTH_DIR"
log "기존 캡처 파일 삭제 중..."
rm -f "$OUTPUT_DIR"/*.png 2>/dev/null || true

# 기존 세션 정리 (Resource temporarily unavailable 오류 방지)
log "기존 세션 정리 중..."
agent-browser --session "$SESSION" close 2>/dev/null || true
sleep 1

# 세션 상태 확인 및 로그인
log "세션 상태 확인 중..."
CURRENT_URL=$(agent-browser --session "$SESSION" get url 2>/dev/null || echo "")

if [[ -z "$CURRENT_URL" || "$CURRENT_URL" == "about:blank" ]]; then
    # 세션이 없거나 빈 페이지면 새로 시작
    log "새 세션 시작 중..."
    agent-browser --session "$SESSION" open "https://dashboard.zigbang.net"
    sleep 4
    CURRENT_URL=$(agent-browser --session "$SESSION" get url 2>/dev/null || echo "")
fi

if [[ "$CURRENT_URL" != *"views"* && "$CURRENT_URL" != *"/site"* ]]; then
    # 로그인 수행
    log "로그인 중..."
    agent-browser --session "$SESSION" fill "input[name='username']" "po" 2>/dev/null || \
    agent-browser --session "$SESSION" fill "\\@e1" "po"

    agent-browser --session "$SESSION" fill "input[name='password']" "#1po" 2>/dev/null || \
    agent-browser --session "$SESSION" fill "\\@e2" "#1po"

    agent-browser --session "$SESSION" click "button[type='submit']" 2>/dev/null || \
    agent-browser --session "$SESSION" click "\\@e3"

    # 로그인 완료 대기 (최대 30초) — 로그인 실패 시 빈 차트를 캡처하지 않고 즉시 중단
    for _ in $(seq 1 15); do
        sleep 2
        CURRENT_URL=$(agent-browser --session "$SESSION" get url 2>/dev/null || echo "")
        [[ "$CURRENT_URL" != *"/signin"* ]] && break
    done

    if [[ "$CURRENT_URL" == *"/signin"* ]]; then
        warn "로그인 실패 — 여전히 signin 페이지입니다 ($CURRENT_URL)"
        agent-browser --session "$SESSION" close 2>/dev/null || true
        exit 1
    fi
    log "로그인 완료: $CURRENT_URL"
fi

# ============================================
# 1. 서비스 일간 요약 탭 (원오빌 전환율 차트)
# ============================================
log "========== 1/10: 원오빌 전환율 차트 =========="
log "차트 페이지로 이동 중..."
agent-browser --session "$SESSION" open "$DASHBOARD_URL_1"
sleep 5

# 페이지 로드 대기
log "페이지 로드 대기 중..."
agent-browser --session "$SESSION" wait 3000

# 플랫폼 필터를 전체로 설정 (라디오 버튼 클릭)
log "플랫폼 필터 설정 중 (전체)..."
agent-browser --session "$SESSION" eval "
(() => {
  const iframe = document.querySelector('iframe');
  const iframeDoc = iframe?.contentDocument;
  if (iframeDoc) {
    const filterTitles = Array.from(iframeDoc.querySelectorAll('.FilterTitle'));
    const platformFilter = filterTitles[2]?.closest('.CategoricalFilter');
    if (platformFilter) {
      const items = Array.from(platformFilter.querySelectorAll('.FIItem'));
      const allItem = items.find(item => item.innerText?.trim() === '전체');
      if (allItem && !allItem.classList.contains('FISelected')) {
        const radio = allItem.querySelector('.FICheckRadio');
        (radio || allItem).click();
      }
      return 'OK';
    }
  }
})();
"

sleep 1

# 서비스 필터를 원오빌로 설정 (라디오 버튼 클릭)
log "서비스 필터 설정 중 (원오빌)..."
agent-browser --session "$SESSION" eval "
(() => {
  const iframe = document.querySelector('iframe');
  const iframeDoc = iframe?.contentDocument;
  if (iframeDoc) {
    const filterTitles = Array.from(iframeDoc.querySelectorAll('.FilterTitle'));
    const serviceFilter = filterTitles[3]?.closest('.CategoricalFilter');
    if (serviceFilter) {
      const items = Array.from(serviceFilter.querySelectorAll('.FIItem'));
      const wonobilItem = items.find(item => item.innerText?.trim() === '원오빌');
      if (wonobilItem && !wonobilItem.classList.contains('FISelected')) {
        const radio = wonobilItem.querySelector('.FICheckRadio');
        (radio || wonobilItem).click();
      }
      return 'OK';
    }
  }
})();
"

# 차트 렌더링 대기
log "차트 렌더링 대기 중..."
sleep 2

# 뷰포트 설정 (상단 4개 차트가 보이도록)
log "뷰포트 설정 중..."
agent-browser --session "$SESSION" set viewport 1440 260

# 상단 차트 영역으로 스크롤
log "차트 영역으로 스크롤 중..."
agent-browser --session "$SESSION" eval "
(() => {
  const iframe = document.querySelector('iframe');
  const iframeDoc = iframe?.contentDocument;
  if (iframeDoc) {
    const zones = Array.from(iframeDoc.querySelectorAll('.tab-zone'));
    const topRow = zones.find(z => {
      const rect = z.getBoundingClientRect();
      return rect.height > 250 && rect.height < 280 && rect.width > 1400;
    });
    if (topRow) topRow.scrollIntoView({ block: 'start', inline: 'start' });
  }
})();
"

sleep 1

# 스크린샷 저장 (상단 4개 차트: 원오빌 유저수, 조회/관심/문의 전환율)
log "스크린샷 저장 중..."
agent-browser --session "$SESSION" screenshot "$OUTPUT_DIR/$OUTPUT_FILE_1"
log "✅ 저장 완료: $OUTPUT_FILE_1"

# ============================================
# 2. 순방문자수 및 신규방문자수 탭 (DAU/WAU/MAU)
# ============================================
log "========== 2/10: DAU/WAU/MAU 차트 =========="

# 뷰포트 복원
agent-browser --session "$SESSION" set viewport 1920 1080

# 두 번째 페이지로 이동
log "두 번째 페이지로 이동 중..."
agent-browser --session "$SESSION" open "$DASHBOARD_URL_2"
sleep 3

# 순방문자수 및 신규방문자수 탭 클릭 (마우스 이벤트)
log "탭 전환 중 (순방문자수 및 신규방문자수)..."
agent-browser --session "$SESSION" eval "
(() => {
  const iframe = document.querySelector('iframe');
  const iframeDoc = iframe?.contentDocument;
  if (iframeDoc) {
    const tabs = Array.from(iframeDoc.querySelectorAll('.dijitTab'));
    const targetTab = tabs[1];
    if (targetTab) {
      const mousedown = new MouseEvent('mousedown', { bubbles: true, cancelable: true, view: iframeDoc.defaultView });
      const mouseup = new MouseEvent('mouseup', { bubbles: true, cancelable: true, view: iframeDoc.defaultView });
      const click = new MouseEvent('click', { bubbles: true, cancelable: true, view: iframeDoc.defaultView });
      targetTab.dispatchEvent(mousedown);
      targetTab.dispatchEvent(mouseup);
      targetTab.dispatchEvent(click);
    }
  }
})();
"
sleep 2

# Plt 필터를 전체로 설정 (마우스 이벤트)
log "Plt 필터 설정 중 (전체)..."
agent-browser --session "$SESSION" eval "
(() => {
  const iframe = document.querySelector('iframe');
  const iframeDoc = iframe?.contentDocument;
  if (iframeDoc) {
    const filterTitles = Array.from(iframeDoc.querySelectorAll('.FilterTitle'));
    const pltFilter = filterTitles[1]?.closest('.CategoricalFilter');
    if (pltFilter) {
      const items = Array.from(pltFilter.querySelectorAll('.FIItem'));
      const allItem = items.find(item => item.innerText?.trim() === '전체');
      if (allItem) {
        const radio = allItem.querySelector('.FICheckRadio') || allItem;
        const mousedown = new MouseEvent('mousedown', { bubbles: true, cancelable: true, view: iframeDoc.defaultView });
        const mouseup = new MouseEvent('mouseup', { bubbles: true, cancelable: true, view: iframeDoc.defaultView });
        const click = new MouseEvent('click', { bubbles: true, cancelable: true, view: iframeDoc.defaultView });
        radio.dispatchEvent(mousedown);
        radio.dispatchEvent(mouseup);
        radio.dispatchEvent(click);
      }
    }
  }
})();
"
sleep 2

# 뷰포트 설정 (상단 4개 차트가 보이도록)
log "뷰포트 설정 중..."
agent-browser --session "$SESSION" set viewport 1440 280

# 상단 차트 영역으로 스크롤
log "차트 영역으로 스크롤 중..."
agent-browser --session "$SESSION" eval "
(() => {
  const iframe = document.querySelector('iframe');
  const iframeDoc = iframe?.contentDocument;
  if (iframeDoc) {
    const zones = Array.from(iframeDoc.querySelectorAll('.tab-zone'));
    const topRow = zones.find(z => {
      const rect = z.getBoundingClientRect();
      return rect.height > 150 && rect.height < 300 && rect.width > 1200;
    });
    if (topRow) topRow.scrollIntoView({ block: 'start', inline: 'start' });
  }
})();
"
sleep 1

# 스크린샷 저장 (DAU/WAU/MAU/일간이탈유저비율)
log "스크린샷 저장 중..."
agent-browser --session "$SESSION" screenshot "$OUTPUT_DIR/$OUTPUT_FILE_2"
log "✅ 저장 완료: $OUTPUT_FILE_2"

# ============================================
# 3-5. item_category별 문의 전환율 (원룸/오피스텔/빌라)
# ============================================

# 뷰포트 복원
agent-browser --session "$SESSION" set viewport 1920 1080

# 세 번째 대시보드로 이동
log "세 번째 페이지로 이동 중..."
agent-browser --session "$SESSION" open "$DASHBOARD_URL_3"
sleep 4

# item_category 필터 클릭 함수
click_item_category() {
    local category="$1"
    agent-browser --session "$SESSION" eval "
(() => {
  const iframe = document.querySelector('iframe');
  const iframeDoc = iframe?.contentDocument;
  if (iframeDoc) {
    const filterTitles = Array.from(iframeDoc.querySelectorAll('.FilterTitle'));
    const itemCategoryFilter = filterTitles[0]?.closest('.CategoricalFilter');
    if (itemCategoryFilter) {
      const items = Array.from(itemCategoryFilter.querySelectorAll('.FIItem'));
      const targetItem = items.find(item => item.innerText?.trim() === '$category');
      if (targetItem) {
        const radio = targetItem.querySelector('.FICheckRadio') || targetItem;
        const mousedown = new MouseEvent('mousedown', { bubbles: true, cancelable: true, view: iframeDoc.defaultView });
        const mouseup = new MouseEvent('mouseup', { bubbles: true, cancelable: true, view: iframeDoc.defaultView });
        const click = new MouseEvent('click', { bubbles: true, cancelable: true, view: iframeDoc.defaultView });
        radio.dispatchEvent(mousedown);
        radio.dispatchEvent(mouseup);
        radio.dispatchEvent(click);
      }
    }
  }
})();
"
}

# 차트 영역으로 스크롤 함수
scroll_to_chart() {
    agent-browser --session "$SESSION" eval "
(() => {
  const iframe = document.querySelector('iframe');
  const iframeDoc = iframe?.contentDocument;
  if (iframeDoc) {
    const zones = Array.from(iframeDoc.querySelectorAll('.tab-zone'));
    const chartZone = zones.find(z => {
      const rect = z.getBoundingClientRect();
      return rect.height > 100 && rect.height < 400 && rect.width > 500;
    });
    if (chartZone) chartZone.scrollIntoView({ block: 'start', inline: 'start' });
  }
})();
"
}

# 3. 원룸
log "========== 3/10: 문의 전환율 (원룸) =========="
click_item_category "원룸"
sleep 2
agent-browser --session "$SESSION" set viewport 1280 320
scroll_to_chart
sleep 1
agent-browser --session "$SESSION" screenshot "$OUTPUT_DIR/$OUTPUT_FILE_3"
log "✅ 저장 완료: $OUTPUT_FILE_3"

# 4. 오피스텔
log "========== 4/10: 문의 전환율 (오피스텔) =========="
agent-browser --session "$SESSION" set viewport 1920 1080
click_item_category "오피스텔"
sleep 2
agent-browser --session "$SESSION" set viewport 1280 320
scroll_to_chart
sleep 1
agent-browser --session "$SESSION" screenshot "$OUTPUT_DIR/$OUTPUT_FILE_4"
log "✅ 저장 완료: $OUTPUT_FILE_4"

# 5. 빌라
log "========== 5/10: 문의 전환율 (빌라) =========="
agent-browser --session "$SESSION" set viewport 1920 1080
click_item_category "빌라"
sleep 2
agent-browser --session "$SESSION" set viewport 1280 320
scroll_to_chart
sleep 1
agent-browser --session "$SESSION" screenshot "$OUTPUT_DIR/$OUTPUT_FILE_5"
log "✅ 저장 완료: $OUTPUT_FILE_5"

# ============================================
# 6. 중개사 프로필 진입경로 막대그래프
# ============================================
log "========== 6/10: 중개사 프로필 진입경로 =========="

# 뷰포트 복원
agent-browser --session "$SESSION" set viewport 1920 1080

# 네 번째 대시보드로 이동
log "네 번째 대시보드로 이동 중..."
agent-browser --session "$SESSION" open "$DASHBOARD_URL_4"
sleep 5

# 페이지 로드 대기
log "페이지 로드 대기 중..."
agent-browser --session "$SESSION" wait 5000

# 막대그래프 영역으로 스크롤
log "막대그래프 영역으로 스크롤 중..."
agent-browser --session "$SESSION" set viewport 1200 620
agent-browser --session "$SESSION" eval "
(() => {
  const iframe = document.querySelector('iframe');
  const iframeDoc = iframe?.contentDocument;
  if (iframeDoc) {
    const zones = Array.from(iframeDoc.querySelectorAll('.tab-zone'));
    const chartZone = zones.find(z => {
      const rect = z.getBoundingClientRect();
      return rect.height > 400 && rect.height < 650 && rect.width > 800;
    });
    if (chartZone) chartZone.scrollIntoView({ block: 'start', inline: 'start' });
  }
})();
"
sleep 3

# 스크린샷 저장
agent-browser --session "$SESSION" screenshot "$OUTPUT_DIR/$OUTPUT_FILE_6"
log "✅ 저장 완료: $OUTPUT_FILE_6"

# ============================================
# 7. 네트워크 연결 오류 팝업 집계 그래프
# ============================================
log "========== 7/10: 네트워크 연결 오류 팝업 =========="

# 뷰포트 복원
agent-browser --session "$SESSION" set viewport 1920 1080

# 다섯 번째 대시보드로 이동
log "다섯 번째 대시보드로 이동 중..."
agent-browser --session "$SESSION" open "$DASHBOARD_URL_5"
sleep 4

# 그래프 영역으로 스크롤
log "그래프 영역으로 스크롤 중..."
agent-browser --session "$SESSION" set viewport 1300 460
agent-browser --session "$SESSION" eval "
(() => {
  const iframe = document.querySelector('iframe');
  const iframeDoc = iframe?.contentDocument;
  if (iframeDoc) {
    const zones = Array.from(iframeDoc.querySelectorAll('.tab-zone'));
    const chartZone = zones.find(z => {
      const text = z.innerText;
      return text && text.includes('네트워크 연결 오류 팝업 집계(그래프)');
    });
    if (chartZone) chartZone.scrollIntoView({ block: 'start', inline: 'start' });
  }
})();
"
sleep 1

# 스크린샷 저장
agent-browser --session "$SESSION" screenshot "$OUTPUT_DIR/$OUTPUT_FILE_7"
log "✅ 저장 완료: $OUTPUT_FILE_7"

# ============================================
# 8. 유저수 대비 비율 / 조회 구성비율
# ============================================
log "========== 8/10: 유저수 대비 비율 / 조회 구성비율 =========="

# 뷰포트 복원
agent-browser --session "$SESSION" set viewport 1920 1080

# 여섯 번째 대시보드로 이동
log "여섯 번째 대시보드로 이동 중..."
agent-browser --session "$SESSION" open "$DASHBOARD_URL_6"
sleep 4

# 차트 영역으로 스크롤
log "차트 영역으로 스크롤 중..."
agent-browser --session "$SESSION" set viewport 1300 400
agent-browser --session "$SESSION" eval "
(() => {
  const iframe = document.querySelector('iframe');
  const iframeDoc = iframe?.contentDocument;
  if (iframeDoc) {
    const zones = Array.from(iframeDoc.querySelectorAll('.tab-zone'));
    const chartZone = zones.find(z => {
      const text = z.innerText;
      return text && text.includes('유저 수 대비 비율');
    });
    if (chartZone) chartZone.scrollIntoView({ block: 'start', inline: 'start' });
  }
})();
"
sleep 1

# 스크린샷 저장
agent-browser --session "$SESSION" screenshot "$OUTPUT_DIR/$OUTPUT_FILE_8"
log "✅ 저장 완료: $OUTPUT_FILE_8"

# ============================================
# 9. TALK DAU 차트
# ============================================
log "========== 9/10: TALK DAU 차트 =========="

# 뷰포트 복원
agent-browser --session "$SESSION" set viewport 1920 1080

# 일곱 번째 대시보드로 이동
log "일곱 번째 대시보드로 이동 중..."
agent-browser --session "$SESSION" open "$DASHBOARD_URL_7"
sleep 4

# DAU 차트 영역으로 스크롤
log "DAU 차트 영역으로 스크롤 중..."
agent-browser --session "$SESSION" set viewport 1380 480
agent-browser --session "$SESSION" eval "
(() => {
  const iframe = document.querySelector('iframe');
  const iframeDoc = iframe?.contentDocument;
  if (iframeDoc) {
    const zones = Array.from(iframeDoc.querySelectorAll('.tab-zone'));
    const dauZone = zones.find(z => {
      const r = z.getBoundingClientRect();
      const text = z.innerText;
      return text && text.startsWith('DAU') && r.height > 400 && r.height < 500;
    });
    if (dauZone) dauZone.scrollIntoView({ block: 'start', inline: 'start' });
  }
})();
"
sleep 1

# 스크린샷 저장
agent-browser --session "$SESSION" screenshot "$OUTPUT_DIR/$OUTPUT_FILE_9"
log "✅ 저장 완료: $OUTPUT_FILE_9"

# ============================================
# 10. 단기임대 주요지표 유저수 추이
# ============================================
log "========== 10/10: 단기임대 주요지표 유저수 추이 =========="

# 뷰포트 복원
agent-browser --session "$SESSION" set viewport 1920 1080

# 여덟 번째 대시보드로 이동
log "여덟 번째 대시보드로 이동 중..."
agent-browser --session "$SESSION" open "$DASHBOARD_URL_8"
sleep 8

# 차트 영역으로 스크롤
log "차트 영역으로 스크롤 중..."
agent-browser --session "$SESSION" set viewport 1340 700
agent-browser --session "$SESSION" eval "
(() => {
  const iframe = document.querySelector('iframe');
  const iframeDoc = iframe?.contentDocument;
  if (iframeDoc) {
    const zones = Array.from(iframeDoc.querySelectorAll('.tab-zone'));
    const chartZone = zones.find(z => (z.innerText || '').trim().startsWith('주요지표 유저수 추이'));
    if (chartZone) chartZone.scrollIntoView({ block: 'start', inline: 'start' });
  }
})();
"
sleep 2

# 스크린샷 저장
agent-browser --session "$SESSION" screenshot "$OUTPUT_DIR/$OUTPUT_FILE_10"
log "✅ 저장 완료: $OUTPUT_FILE_10"

# 브라우저 종료
log "브라우저 종료 중..."
agent-browser --session "$SESSION" close

echo ""
log "============================================"
log "✅ 모든 캡처 완료! (총 10개)"
log "  1. $OUTPUT_DIR/$OUTPUT_FILE_1"
log "  2. $OUTPUT_DIR/$OUTPUT_FILE_2"
log "  3. $OUTPUT_DIR/$OUTPUT_FILE_3"
log "  4. $OUTPUT_DIR/$OUTPUT_FILE_4"
log "  5. $OUTPUT_DIR/$OUTPUT_FILE_5"
log "  6. $OUTPUT_DIR/$OUTPUT_FILE_6"
log "  7. $OUTPUT_DIR/$OUTPUT_FILE_7"
log "  8. $OUTPUT_DIR/$OUTPUT_FILE_8"
log "  9. $OUTPUT_DIR/$OUTPUT_FILE_9"
log " 10. $OUTPUT_DIR/$OUTPUT_FILE_10"
log "============================================"

# Finder로 출력 디렉토리 열기
log "Finder에서 캡처 폴더 열기..."
open "$OUTPUT_DIR"

# Zigbang 대시보드 차트 캡처 자동화 세션

> 이 문서는 세션이 사라졌을 때 컨텍스트를 복원하기 위한 기록입니다.

## 프로젝트 개요

**목표**: Zigbang 대시보드에 로그인하여 특정 옵션을 선택하고 차트를 이미지 파일로 저장하는 자동화 스크립트 구현

**대상 URL**: `https://dashboard.zigbang.net/#/site/ZIGBANG/views/_16619237277020/sheet0?:iid=1`

**기술 스택**:
- Tableau Server 대시보드
- agent-browser (Playwright 기반 CLI 브라우저 자동화 도구)

---

## 현재 상태

### 환경 확인 완료 (2024년 기준)

```bash
# agent-browser 설치 확인됨
$ which agent-browser
/Users/ethan/.local/share/mise/installs/node/20.19.4/bin/agent-browser

$ agent-browser --version
agent-browser 0.7.6
```

### 프로젝트 구조 (이미 생성됨)

```
dailyscrum/
├── .claude/              # Claude 설정
├── auth/                 # 로그인 상태 저장 (gitignore 대상)
│   └── zigbang-auth.json # 로그인 세션 저장 파일
├── output/
│   └── charts/           # 캡처된 차트 저장 위치
├── scripts/
│   └── capture-dashboard.sh  # 메인 실행 스크립트 (구현 필요)
└── SESSION-CONTEXT.md    # 이 파일
```

---

## 구현 계획

### 1단계: 환경 설정 ✅ 완료
- [x] agent-browser 설치 확인
- [x] 프로젝트 디렉토리 구조 생성

### 2단계: 로그인 프로세스 (구현 필요)

#### 2.1 최초 로그인 (수동 + 상태 저장)
```bash
# headed 모드로 브라우저 열기 (화면 표시)
agent-browser --headed navigate "https://dashboard.zigbang.net"

# 로그인 페이지 요소 확인
agent-browser snapshot -i

# 로그인 수행 (ID/PW 방식)
agent-browser fill @e1 "username"
agent-browser fill @e2 "password"
agent-browser click @e3  # 로그인 버튼

# 로그인 완료 대기
agent-browser waitforurl "**/views/**"

# 상태 저장
agent-browser state_save auth/zigbang-auth.json
```

#### 2.2 이후 실행 시 상태 복원
```bash
agent-browser state_load auth/zigbang-auth.json
agent-browser navigate "https://dashboard.zigbang.net/#/site/ZIGBANG/views/..."
```

### 3단계: 옵션 선택 및 차트 캡처 (구현 필요)

```bash
# 페이지 로드 대기
agent-browser waitforloadstate networkidle

# 인터랙티브 요소 확인
agent-browser snapshot -i

# 드롭다운/필터 선택 (요소 ID는 실제 페이지에서 확인 필요)
agent-browser click @e5       # 필터 열기
agent-browser click @e8       # 옵션 선택

# 차트 렌더링 대기
agent-browser wait 2000
agent-browser waitforloadstate networkidle

# 스크린샷 저장
agent-browser screenshot output/charts/dashboard-$(date +%Y%m%d).png --full
```

### 4단계: 자동화 스크립트 (구현 필요)

**scripts/capture-dashboard.sh** 템플릿:
```bash
#!/bin/bash
set -e

DATE=$(date +%Y%m%d_%H%M%S)
OUTPUT_DIR="./output/charts"
AUTH_FILE="./auth/zigbang-auth.json"

# 상태 복원 및 페이지 이동
agent-browser state_load "$AUTH_FILE"
agent-browser navigate "https://dashboard.zigbang.net/#/site/ZIGBANG/views/_16619237277020/sheet0?:iid=1"
agent-browser waitforloadstate networkidle

# 옵션 선택 (TODO: 구체적인 옵션 확인 필요)
# agent-browser click @옵션버튼
# agent-browser waitforloadstate networkidle

# 스크린샷 저장
agent-browser screenshot "$OUTPUT_DIR/chart_$DATE.png" --full

# 브라우저 종료
agent-browser close

echo "차트 저장 완료: $OUTPUT_DIR/chart_$DATE.png"
```

---

## 확인된 사항

| 항목 | 상태 | 내용 |
|------|------|------|
| 로그인 방식 | ✅ 확인됨 | ID/PW 직접 입력 (Tableau 자체 계정) |
| agent-browser | ✅ 설치됨 | 버전 0.7.6 |
| 필터/옵션 선택 | ❓ 미확인 | 어떤 필터를 선택해야 하는지 확인 필요 |
| 저장 형식 | ❓ 미확인 | PNG/PDF 중 선택 필요 |

---

## 다음 단계 (세션 복원 시 여기서 시작)

1. **headed 모드로 브라우저 열어서 로그인 페이지 구조 확인**
   ```bash
   agent-browser --headed navigate "https://dashboard.zigbang.net"
   ```

2. **로그인 후 상태 저장**
   ```bash
   agent-browser state_save auth/zigbang-auth.json
   ```

3. **대시보드 페이지에서 요소 확인**
   ```bash
   agent-browser snapshot -i
   ```

4. **필터/옵션 선택 방법 파악 후 스크립트 완성**

---

## 참고 자료

- [agent-browser 공식 사이트](https://agent-browser.dev/)
- [GitHub - vercel-labs/agent-browser](https://github.com/vercel-labs/agent-browser)
- [Command Reference](https://deepwiki.com/vercel-labs/agent-browser/4-command-reference)

---

## 세션 복원 명령어

새 세션에서 이 작업을 계속하려면:

```
이 파일(SESSION-CONTEXT.md)을 읽고 Zigbang 대시보드 차트 캡처 자동화 작업을 계속해줘.
```

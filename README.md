# 새싹 출석 도우미 (SesacAttend)

교실 모니터의 **QR과 출석코드를 한 번에 비추면**, 앱 안에서 새싹(SeSAC) 출석 페이지를 열고 **출석코드와 회원ID를 자동으로 채워 주는** 개인용 iPhone 앱이에요.
출석하기 버튼은 **항상 사용자가 직접** 눌러요. 앱은 값만 채워요.

![앱 화면](docs/screenshots/overview.png)

> 새싹(SeSAC)이나 서울시가 만든 공식 앱이 아니에요. 수강생 한 명이 출석 입력을 편하게 하려고 만든 개인 도구예요.

---

## 목차

1. [무엇을 해 주나요](#무엇을-해-주나요)
2. [어떻게 동작하나요](#어떻게-동작하나요)
3. [지키는 원칙](#지키는-원칙)
4. [화면](#화면)
5. [출결 기록과 알림](#출결-기록과-알림)
6. [설치하기](#설치하기)
7. [다른 사람 iPhone에 설치하기](#다른-사람-iphone에-설치하기)
8. [개발](#개발)
9. [디자인 자료](#디자인-자료)
10. [알려진 한계와 할 일](#알려진-한계와-할-일)

---

## 무엇을 해 주나요

새싹 출석은 하루 두 번(오전 입실 09:00~09:15, 오후 중간 출결 14:00~14:15)이에요. 원래는 이렇게 해요.

1. 기본 카메라로 모니터의 QR을 찍는다.
2. 열린 출석 페이지에 모니터의 **출석코드 4자리**를 보고 입력한다.
3. **회원ID**를 입력한다.
4. 출석하기를 누른다.

이 앱을 쓰면 이렇게 줄어요.

1. 앱을 열고 모니터를 비춘다. → QR과 출석코드를 같이 읽고, 1초 뒤 출석 페이지가 열리면서 두 칸이 채워져요.
2. 모니터 숫자와 같은지 보고 출석하기를 누른다.

그 밖에 할 수 있는 일:

- **개인 출결 기록**: 출석하면 오늘 오전/오후 칸이 자동으로 '출석'이 돼요. 직접 고칠 수도 있어요.
- **마감 전 알림**: 그 칸에 기록이 없으면 출석 시간이 시작되는 때(09:00, 14:00)에 마감까지 15분 남았다고 알려 줘요.
- **설치 만료 알림**: 무료 Apple ID로 설치한 앱은 7일 뒤 만료돼요. 만료 전날 20:00와 당일 08:00에 알려 줘요.

## 어떻게 동작하나요

```
[카메라]  VisionKit DataScanner
   │  QR → 출석 페이지 주소 (crsTocSn)      ※ 출석코드는 QR에 들어 있지 않아요
   │  텍스트 → QR 오른쪽의 가장 큰 4자리 숫자
   │  같은 숫자가 3번 이상 읽히면 확정
   ▼
[앱 안 웹 화면]  WKWebView로 출석 페이지 열기
   │  페이지가 다 열리면 JS로 #atndcCertNo(코드), #mbrId(아이디)에 값만 넣음
   ▼
[사용자]  모니터 숫자와 비교 → 출석하기 직접 누름
   │
   ▼
[사이트 알림창 문구]  → 성공이면 출결 기록에 '출석' 자동 기록
```

### 왜 웹앱이 아니라 iPhone 앱인가요

처음에는 웹앱 + iframe으로 출석 페이지를 띄우고 바깥에 버튼을 두는 방식을 생각했어요. 그런데 두 가지가 막혀요.

| 막힌 이유 | 설명 |
|---|---|
| iframe 표시 차단 | 출석 페이지가 `X-Frame-Options: DENY`를 보내서 다른 사이트 안에 띄울 수 없어요 |
| 동일 출처 정책 | 띄우더라도, 다른 주소의 페이지 입력칸은 바깥 페이지 JS로 건드릴 수 없어요 |

iPhone 앱의 WKWebView는 앱이 직접 페이지를 여는 거라 두 제한이 없어요. 그래서 "출석 페이지 + 바깥 버튼" 구조를 그대로 만들 수 있어요.
Safari 확장(Userscripts)을 쓰는 방법도 있었지만, 별도 앱 설치 없이 쓰고 싶어서 네이티브 앱으로 정했어요.

### 출석코드는 어떻게 고르나요

모니터에는 차시·교시 제목, 시간 같은 다른 숫자도 보여요. 그래서 이런 규칙으로 걸러요 (`CodeSelector`).

- 정확히 **4자리 숫자**만 (`09:00`, `10925`, `1O92` 같은 건 제외)
- **QR보다 오른쪽**, QR 높이 범위 안에 있는 것
- 그중 **글자가 가장 큰 것**
- QR 위치를 모르면 화면 전체에서 가장 큰 4자리
- 최근 7번 읽은 값 중 **같은 값이 3번 이상이고 60% 이상**일 때만 확정 (`CodeVoter`)
- QR은 보이는데 3초 넘게 숫자가 확정되지 않으면, 후보 숫자를 골라 주거나 직접 입력하는 화면을 띄워요

## 지키는 원칙

| 원칙 | 구현 |
|---|---|
| **자동 제출 금지** | 주입하는 JS에 `click`, `submit`, `fnAtnd`, `atndcExec`, `focus`, `KeyboardEvent`, `fetch(`, `ajax`, `XMLHttpRequest`가 없어야 해요. 단위 테스트로 검사해요 (`FillScriptTests`) |
| **새싹 출석 QR만 연다** | `https` + 호스트가 정확히 `sesac.seoul.kr` + 경로가 정확히 `/sesac/attendance/attendCertForm.do` + `crsTocSn`이 숫자일 때만 열고, 검증한 값으로 주소를 다시 만들어요. `sesac.seoul.kr.evil.com` 같은 주소는 거부해요 (`AttendURL`) |
| **앱 안 웹 화면은 새싹 밖으로 안 나감** | 최상위 화면 이동은 `https://sesac.seoul.kr`만 허용, 새 창 열기는 막아요 |
| **실시간 카메라만** | 사진 앨범·파일로 인식하는 기능은 없어요. 카메라 화면은 저장하거나 전송하지 않아요 |
| **확신이 없으면 빈칸** | 숫자가 확정되지 않으면 코드 칸은 채우지 않아요 |
| **기기 안에만 저장** | 회원ID와 출결 기록은 iPhone 안에만 있어요. 비밀번호는 다루지 않아요. 새싹 서버에 따로 요청(출결 조회 등)을 보내지 않아요 |

## 화면

| 아이디 등록 | 스캐너 | 출석 화면 (자동 입력) | 출결 기록 |
|---|---|---|---|
| ![](docs/screenshots/01-onboarding.png) | ![](docs/screenshots/02-scanner.png) | ![](docs/screenshots/03-attend-filled.png) | ![](docs/screenshots/05-records.png) |

| 기록 수정 | 쉬는 날 추가 | 설정 | 설정 (아래) |
|---|---|---|---|
| ![](docs/screenshots/06-record-edit.png) | ![](docs/screenshots/08-holiday.png) | ![](docs/screenshots/09-settings.png) | ![](docs/screenshots/10-settings-bottom.png) |

> 시뮬레이터 화면이에요. 시뮬레이터에는 카메라가 없어서 스캐너에 "샘플 값으로 열기" 버튼이 보여요 (실기기에는 없음).

## 출결 기록과 알림

### 상태 4가지

| 상태 | 언제 | 알림 |
|---|---|---|
| ✓ 출석 | 사이트가 성공 문구를 띄우면 자동 기록, 또는 직접 표시 | 안 울림 |
| ✕ 결석 | 직접 표시 | 안 울림 |
| ○ 미기록 | 아직 기록 없음 | **울림** |
| — 제외 | 휴강·공휴일 등 직접 지정 | 안 울림 |

- 하루 2칸: 출석을 시도한 시각이 12:00 전이면 **오전**, 이후면 **오후** 칸이에요.
- 사이트가 **실패 문구**(코드 불일치 등)를 띄우면 기록하지 않아요. 미기록으로 남아 다시 시도하면 돼요.
- 사이트 문구로 성공인지 알 수 없으면, 알림창을 닫은 뒤 **"출석이 됐나요?"**를 물어요.
- 칸을 누르면 수정, 줄을 길게 누르면 하루 전체 제외, 오른쪽 위 버튼으로 앞으로의 쉬는 날을 지정할 수 있어요.
- 수강 기간 기본값은 **2026-10-14 ~ 2027-03-05**이에요. 설정에서 바꿀 수 있어요.

### 알림

| 알림 | 시각 | 조건 |
|---|---|---|
| 마감 전 알림 | 09:00 / 14:00 (설정에서 변경) | 평일 · 수강 기간 안 · 그 칸이 미기록일 때 |
| 설치 만료 알림 | 만료 전날 20:00, 만료 당일 08:00 | 서명 파일(`embedded.mobileprovision`)의 만료일 기준 |

- 서버 푸시가 아니라 iPhone이 스스로 울리는 **로컬 알림**이에요. 서버가 필요 없어요.
- 앞으로 14일 치를 미리 예약하고, 앱을 열 때마다 다시 예약해요.
- 마감 전 알림의 버튼: **[지금 출석]** → 스캐너 열기, **[이미 했어요]** → 앱을 열지 않고 출석으로 기록 (기본 카메라로 출석한 날용).
- 알림 아이콘은 iOS가 자동으로 앱 아이콘을 써요.

## 설치하기

### 필요한 것

- Mac + **Xcode 26** 이상
- [XcodeGen](https://github.com/yonaskolb/XcodeGen): `brew install xcodegen`
- iPhone (iOS 17 이상, iPhone XS/XR 이후 기종 — VisionKit DataScanner 지원 기기)
- Apple ID (무료 계정도 돼요)

### 순서

```bash
git clone https://github.com/HalamLee/sesac-attendance.git
cd sesac-attendance
xcodegen generate          # project.yml → SesacAttend.xcodeproj 생성
open SesacAttend.xcodeproj
```

1. **서명 팀 설정**: `project.yml`의 `DEVELOPMENT_TEAM`을 자기 팀 ID로 바꾸고 `xcodegen generate`를 다시 실행해요. (또는 Xcode > SesacAttend 타깃 > Signing & Capabilities에서 Team 선택)
   - 다른 사람이 빌드한다면 `PRODUCT_BUNDLE_IDENTIFIER`(`com.lami.sesacattend`)도 겹치지 않게 바꿔야 해요.
2. **iPhone 연결**: 케이블로 연결 → iPhone에서 "이 컴퓨터를 신뢰" → 암호 입력.
3. **개발자 모드 켜기**: iPhone 설정 > 개인정보 보호 및 보안 > 개발자 모드 → 켜기 → 재시동 → 켜기.
4. Xcode에서 iPhone을 고르고 ▶ 실행. 명령줄로는:
   ```bash
   xcodebuild build -project SesacAttend.xcodeproj -scheme SesacAttend \
     -destination 'platform=iOS,id=<iPhone UDID>' -allowProvisioningUpdates
   xcrun devicectl device install app --device <기기 ID> \
     ~/Library/Developer/Xcode/DerivedData/SesacAttend-*/Build/Products/Debug-iphoneos/SesacAttend.app
   ```
5. **개발자 신뢰** (처음 한 번): iPhone 설정 > 일반 > VPN 및 기기 관리 > 개발자 앱 → 신뢰.
6. 앱을 열고 회원ID 등록, 카메라·알림 권한 허용.

### 7일마다 다시 설치 (무료 Apple ID)

- 무료 계정으로 서명한 앱은 **7일 뒤 열리지 않아요.** 같은 방법으로 ▶를 다시 누르면 7일 연장돼요.
- **다시 설치해도 아이디와 출결 기록은 남아요.**
- 처음 한 번 케이블로 페어링하면, 그다음부터는 같은 Wi-Fi에서 선 없이 설치할 수 있어요.
- 앱의 설정 화면과 출결 기록 화면에 **만료일과 D-n**이 보여요.
- 유료 Apple 개발자 계정($99/년)으로 서명하면 1년 동안 쓸 수 있어요. 코드는 그대로 두고 서명 팀만 바꾸면 돼요.

## 다른 사람 iPhone에 설치하기

| 방법 | 받는 사람이 할 일 | 유효기간 |
|---|---|---|
| 무료 계정 + 내 Mac에 연결 | 처음에 개발자 모드 켜기, 이후 7일마다 내 Mac 근처(같은 Wi-Fi)에서 재설치 | 7일 |
| 유료 계정 + TestFlight | TestFlight 앱 설치 후 초대 링크 열기 | 빌드마다 90일 |
| 유료 계정 + Ad Hoc | 기기 UDID 알려 주고 설치 파일 받기 | 1년 |
| 소스 코드 공유 | 본인 Mac + Xcode로 직접 빌드 (팀 ID, 번들 ID 변경) | 7일 (무료) |

나눠 주기 전에 확인할 것:

- **앱 아이콘**: 지금은 새싹 사이트 로고 심볼을 아이콘으로 써요. 여러 사람에게 퍼지면 공식 앱으로 오해받을 수 있어서, 공유용은 다른 아이콘으로 바꾸는 게 좋아요.
- **수강 기간**: 기본값이 이 과정 기간이에요. 받는 사람은 설정에서 자기 과정 기간으로 바꿔야 해요.
- **운영진 공유**: 여러 명이 쓴다면 "제출은 직접 누르는 입력 보조 도구"라는 점을 운영진에게 먼저 알려 두는 걸 권해요.

## 개발

### 폴더 구조

```
sesac-attendance/
├─ project.yml                 # XcodeGen 설정 (팀 ID, 번들 ID, 권한 문구)
├─ plan.md                     # 기획·구현 계획서 (결정 과정과 진행 상황)
├─ SesacAttend/
│  ├─ App/                     # 앱 진입점, 전역 상태(AppModel), 색·공통 컴포넌트(Theme)
│  ├─ Onboarding/              # S0 아이디 등록
│  ├─ Scan/                    # S1 스캐너: DataScanner, 출석코드 선택·확정, 숫자 흐릿할 때 화면
│  ├─ Attend/                  # S2 출석 화면: 주소 검증, WKWebView 제어, 값 채우기 JS
│  ├─ Records/                 # S4 출결 기록: SwiftData 모델, 상태 규칙, 서울 시간 계산, 화면
│  ├─ Reminder/                # 마감 전·만료 알림 예약 (순수 로직 + UNUserNotificationCenter)
│  ├─ Settings/                # S3 설정, 회원ID 저장, 앱 설정 값
│  └─ Assets.xcassets          # 앱 아이콘, 로고
├─ SesacAttendTests/           # 단위 테스트 44개
├─ SesacAttendUITests/         # 시뮬레이터 화면 흐름 테스트 (스크린샷 저장)
├─ tests/fixtures/             # 실제 모니터 사진 (OCR 테스트용)
├─ design/                     # Claude Design 캔버스 원본과 PNG
├─ docs/screenshots/           # 시뮬레이터 스크린샷
└─ assets/                     # 아이콘 원본
```

### 주요 모듈

| 모듈 | 하는 일 |
|---|---|
| `AttendURL` | QR 문자열 검증, 출석 페이지 주소 재조립, 웹 화면 이동 허용 판단 |
| `CodeSelector` | 인식된 텍스트와 위치 → 출석코드 4자리 선택 |
| `CodeVoter` | 여러 프레임 결과로 출석코드 확정 |
| `StillImageReader` | 정지 이미지에서 Vision으로 QR·텍스트 읽기 (실사진 테스트용) |
| `FillScript` | 입력칸에 값만 넣는 JS 생성 (제출 관련 코드 금지) |
| `WebController` | WKWebView 로드, 값 채우기, 사이트 알림창 중계, 이동 제한 |
| `AttendResultClassifier` | 사이트 알림 문구 → 성공 / 실패 / 알 수 없음 |
| `AttendanceRules` | 자동·수동 기록을 합치는 규칙 |
| `SeoulClock` | 날짜 계산 (Asia/Seoul 고정), 오전/오후 칸 판정 |
| `ReminderPlanner`, `ExpiryPlanner` | 알림 예약 목록 계산 (순수 로직, 테스트 가능) |
| `ProvisioningInfo` | 서명 파일에서 만료일 읽기 |
| `SentenceText` | 한국어 문구를 문장 단위로 줄바꿈 (어절 중간에서 끊지 않음) |

### 테스트

```bash
xcodegen generate
xcodebuild test -project SesacAttend.xcodeproj -scheme SesacAttend \
  -destination 'platform=iOS Simulator,name=iPhone Air'
```

- 단위 테스트 44개 + UI 흐름 테스트 1개. 마지막 실행: **44개 통과, 1개 건너뜀, 실패 0개**.
- 건너뛰는 1개는 실사진 QR 인식이에요. 시뮬레이터의 Vision은 QR을 인식하지 못해서, 실기기에서만 검증해요. (같은 코드를 Mac에서 돌려 실사진의 QR과 `1092`를 읽는 것은 확인했어요.)
- UI 흐름 테스트는 실제 출석 페이지를 열어 두 입력칸에 값이 들어가는지까지 확인해요. **출석하기는 누르지 않아요.**
- 시뮬레이터에서 직접 볼 때는 스캐너의 **"샘플 값으로 열기 (시뮬레이터)"** 버튼으로 출석 화면을 열 수 있어요 (DEBUG + 시뮬레이터에서만 보임).
- 시뮬레이터에는 서명 파일이 없어서, 설치 만료일은 "지금부터 7일 뒤" 샘플 값으로 보여 줘요 (DEBUG + 시뮬레이터에서만).

### 기술 스택

SwiftUI · SwiftData · VisionKit(DataScannerViewController) · Vision · WebKit(WKWebView) · UserNotifications · XcodeGen · XCTest

## 디자인 자료

[Claude Design](https://claude.ai)으로 만든 화면 설계예요. 실제 앱은 이 설계를 기준으로 만들었어요.

| 출석 흐름 | 기록 · 설정 · 알림 |
|---|---|
| ![](design/overview-flow.png) | ![](design/overview-records.png) |

- `design/png/`: 화면별 PNG (420×912, 2배 해상도)
- `design/canvas/`: 캔버스 원본 (`canvas.json` + 화면별 `.dc.html`). 원본 캔버스: https://claude.ai/artifact/5fPNgtnaQphHQXXdcm1Mrn (링크가 있으면 누구나 볼 수 있어요)
- 색: 밝은 화면 바탕 `#F3F5F4` · 글자 `#121A16` · 주색 `#16683F` / 스캐너 바탕 `#0D1310` · 강조 `#3DDC97` / 자동 입력 표시 `#E07B12`
- 디자인과 앱이 다른 점: '숫자가 흐릿할 때' 화면의 찍힌 코드 영역 이미지는 앱에 넣지 않았어요. 손전등 버튼은 빼고 "숫자는 직접 입력하고 열기"로 바꿨어요. 화면 속 기기 아이콘 자리는 실제 앱에서 새싹 로고예요.

## 알려진 한계와 할 일

- [ ] 출석 성공·실패 때 사이트 알림 문구를 실제로 확인하고 `AttendResultClassifier` 키워드 보강
- [ ] 실기기에서 QR+숫자 인식 정확도 20회 이상 검증 (목표: 정답률 98% 이상, 틀린 값이 채워지는 경우 1% 이하)
- [ ] 마감 전 알림, [이미 했어요] 버튼, 만료일 D-n 표시를 실기기에서 확인
- [ ] 무료 서명이 만료된 뒤에도 이미 예약된 로컬 알림이 울리는지 확인
- [ ] 다른 교실·다른 모니터에서도 출석코드가 QR 오른쪽에 있는지 확인
- [ ] 공유용 아이콘, 처음 실행 때 수강 기간 입력받기 (다른 사람에게 나눠 줄 경우)

---

앱 아이콘에 쓴 잎사귀 심볼의 권리는 새싹(SeSAC)에 있어요. 이 저장소는 비공개 개인 용도예요.

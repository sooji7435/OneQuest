<p align="center">
  <img src="docs/icon.png" width="160" alt="OneQuest 앱 아이콘">
</p>

<h1 align="center">OneQuest</h1>

<p align="center"><b>친구와 함께 하루 한 가지 퀘스트를 인증하는 iOS 앱</b></p>

<p align="center">
  <a href="https://apps.apple.com/kr/app/id6778527878"><img src="https://toolbox.marketingtools.apple.com/api/badges/download-on-the-app-store/black/ko-kr?size=250x83" width="200" alt="App Store에서 다운로드"></a>
</p>

## 소개

OneQuest는 친구와 크루를 만들어 매일 같은 퀘스트를 사진으로 인증하는 습관 앱입니다. 혼자서는 오래가지 못하는 습관도 친구와 함께하면 이어갈 수 있을 것 같아 만들었습니다.

## 주요 기능

### 오늘의 퀘스트

<p>
  <img src="docs/home.jpg" width="31%" alt="오늘의 퀘스트와 연속 기록이 보이는 홈 화면">
</p>

- 매일 오전 6시에 새로운 퀘스트가 하나씩 열립니다.
- 카메라로 찍거나 앨범에서 고른 사진과 한 줄 메모로 퀘스트를 인증합니다.
- 매일 인증하면 연속 기록이 쌓입니다.
- 아직 인증하지 않은 날에는 밤 9시에 알림을 보냅니다.

### 크루와 피드

<p>
  <img src="docs/crew.jpg" width="31%" alt="크루원과 오늘 달성률이 보이는 크루 화면">
  <img src="docs/feed.jpg" width="31%" alt="크루원의 오늘 인증이 모이는 피드 화면">
</p>

- 크루를 만들거나 초대 코드 6자리로 참여합니다.
- 카카오톡, 링크, QR 코드로 친구를 초대합니다.
- 크루원의 오늘 인증 여부와 달성률을 확인합니다.
- 크루원의 인증 사진을 모아 보고 댓글을 남깁니다. 새 인증과 댓글은 바로 화면에 나타납니다.
- 크루장은 크루 이름을 바꾸거나 크루를 해체할 수 있습니다.

### 내 정보와 기록

<p>
  <img src="docs/profile.jpg" width="31%" alt="오늘 완료한 퀘스트 수와 설정 메뉴가 있는 내 정보 화면">
</p>

- 지난 인증을 달력으로 보고, 날짜를 누르면 그날의 사진과 메모를 다시 봅니다.
- 현재와 최고 연속 기록, 이번 달 인증 일수와 달성률을 확인합니다.
- 프로필 사진과 닉네임을 바꿉니다.

### 프리미엄

<p>
  <img src="docs/premium.jpg" width="31%" alt="프리미엄 혜택 세 가지와 월 구독 버튼이 있는 화면">
</p>

- 월 구독으로 이용합니다.
- 크루 인원 제한이 없어집니다. 무료 크루는 3명까지 참여할 수 있습니다.
- 크루장이 크루만의 퀘스트를 직접 만듭니다.
- 하루를 놓쳐도 보호권으로 연속 기록을 지킵니다.

## 주의사항

- 하루는 한국 시간 오전 6시에 시작합니다. 새벽 1시에 인증하면 전날의 기록으로 저장됩니다.
- 퀘스트를 인증하려면 크루에 참여해야 합니다. 혼자서도 크루를 만들 수 있습니다.
- 카카오와 Apple 계정으로 로그인할 수 있습니다.

## 개발 정보

| 구분 | 내용 |
| --- | --- |
| 지원 버전 | iOS 17.6 이상 |
| 화면 | SwiftUI, Lottie |
| 구조 | MVVM |
| 비동기 | Swift Concurrency |
| 서버 | Supabase (로그인, 데이터베이스, 사진 저장, Realtime, Edge Functions) |
| 구독·알림 | StoreKit 2, UserNotifications |
| 테스트 | XCTest |
| 외부 라이브러리 | supabase-swift, KakaoSDK, Lottie |

```
OneQuest
├── Core          # 데이터 모델, 날짜 계산, 알림, 구독
├── ViewModel     # 로그인, 퀘스트, 크루, 피드 등 화면 상태
└── Views         # 홈, 크루, 피드, 기록, 설정, 구독
supabase
├── functions     # 계정 삭제, 인증 알림, 댓글 알림
└── migrations    # 데이터베이스 구조
OneQuestTests     # 하루 기준, 날짜 계산 테스트
```

### 실행 방법

1. [Supabase](https://supabase.com)에서 프로젝트를 만들고 `supabase/migrations`의 SQL을 적용합니다.
2. `OneQuest/Info.plist`의 `SUPABASE_URL`, `SUPABASE_ANON_KEY`, `KAKAO_NATIVE_APP_KEY`를 본인의 값으로 바꿉니다.
3. `OneQuest.xcodeproj`를 열고 실행합니다.

## 안내

- 개인정보 처리방침은 앱의 내 정보 화면에서 볼 수 있습니다.
- 이 저장소는 포트폴리오 목적으로 공개했습니다. 코드의 무단 사용과 재배포를 허용하지 않습니다.

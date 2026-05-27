# OneQuest 셋업 가이드 (Supabase + 카카오)

## 1. Supabase 프로젝트 생성

1. https://supabase.com → New project
2. `schema.sql` 내용을 **SQL Editor**에 붙여넣고 실행
3. **Storage** → New bucket → 이름: `certifications` → Public 버킷으로 설정
4. **Database → Replication** → `certifications`, `crew_members` 테이블 Realtime 활성화
5. **Settings → API** → Project URL, anon key 복사

## 2. Info.plist 추가

```xml
<key>SUPABASE_URL</key>
<string>https://xxxxxxxxxxxx.supabase.co</string>
<key>SUPABASE_ANON_KEY</key>
<string>eyJ...</string>

<key>KAKAO_NATIVE_APP_KEY</key>
<string>your_kakao_native_app_key</string>

<key>CFBundleURLTypes</key>
<array>
  <dict>
    <key>CFBundleURLSchemes</key>
    <array>
      <string>kakaoYOUR_KAKAO_NATIVE_APP_KEY</string>
      <string>onequest</string>
    </array>
  </dict>
</array>

<key>LSApplicationQueriesSchemes</key>
<array>
  <string>kakaokompassauth</string>
  <string>storykompassauth</string>
  <string>kakaolink</string>
  <string>kakaotalk</string>
</array>

<key>NSCameraUsageDescription</key>
<string>퀘스트 인증 사진을 찍기 위해 카메라가 필요해요.</string>
<key>NSPhotoLibraryUsageDescription</key>
<string>퀘스트 인증 사진을 선택하기 위해 사진 접근이 필요해요.</string>
```

## 3. SPM 패키지 추가

`File → Add Package Dependencies`

| URL | 라이브러리 |
|-----|----------|
| `https://github.com/supabase/supabase-swift` | Supabase |
| `https://github.com/kakao/kakao-ios-sdk` | KakaoSDKCommon, KakaoSDKAuth, KakaoSDKUser |

## 4. 카카오 개발자 설정

1. https://developers.kakao.com → 내 애플리케이션
2. iOS 플랫폼 추가 → Bundle ID 입력
3. 카카오 로그인 → 활성화
4. 동의항목 → 닉네임, 프로필 사진 체크

## 5. Supabase Edge Functions 배포 (선택)

```bash
npm install -g supabase
supabase login
supabase link --project-ref YOUR_PROJECT_REF

# 매일 퀘스트 자동 생성
supabase functions deploy create-daily-quest

# 크루 전원 달성 알림 (FCM 키 필요)
supabase functions deploy notify-crew
supabase secrets set FCM_SERVER_KEY=your_fcm_server_key
```

Edge Function 스케줄 (Supabase Dashboard → Edge Functions → Schedules):
- Function: `create-daily-quest`
- Schedule: `0 15 * * *` (UTC 15:00 = KST 00:00)

## 6. Xcode Capabilities

`Signing & Capabilities`:
- ✅ Push Notifications
- ✅ Associated Domains → `applinks:onequest.app`

## 파일 구조

```
OneQuest/
├── OneQuestApp.swift                 앱 진입점 (카카오 SDK 초기화)
├── Core/
│   ├── SupabaseClient.swift          Supabase 싱글톤
│   ├── Models.swift                  Codable 모델 (Supabase 스키마 매핑)
│   ├── DesignSystem.swift            색상, 폰트, 공통 컴포넌트
│   └── DeepLinkHandler.swift         크루 초대 딥링크
├── Features/
│   ├── Auth/
│   │   ├── AuthViewModel.swift       카카오 로그인 → Supabase upsert
│   │   └── LoginView.swift
│   ├── Home/
│   │   ├── QuestViewModel.swift      오늘 퀘스트 fetch
│   │   └── CertSheet.swift          사진 인증 (PHPicker + Supabase Storage)
│   ├── Crew/
│   │   └── CrewViewModel.swift       크루 CRUD + Realtime 구독
│   ├── Notification/
│   │   └── NotificationService.swift 로컬 알림 + FCM
│   └── Views.swift                   모든 화면
├── RootView.swift                    인증 게이트 + 탭 라우터
└── Supabase/
    ├── schema.sql                    DB 스키마 + RLS 정책
    └── create-daily-quest.ts         Edge Function
```

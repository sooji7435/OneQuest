import Foundation

// MARK: - Supabase Swift SDK
// SPM: https://github.com/supabase/supabase-swift (from: "2.0.0")
// 추가할 라이브러리: Supabase (전체 포함)

import Supabase

// MARK: - Client

let supabase = SupabaseClient(
    supabaseURL: URL(string: Bundle.main.infoDictionary?["SUPABASE_URL"] as? String ?? "")!,
    supabaseKey: Bundle.main.infoDictionary?["SUPABASE_ANON_KEY"] as? String ?? "",
    options: SupabaseClientOptions(
        auth: SupabaseClientOptions.AuthOptions(
            emitLocalSessionAsInitialSession: true
        )
    )
)

/*
 Info.plist에 추가:
 <key>SUPABASE_URL</key>
 <string>https://xxxxxxxxxxxx.supabase.co</string>
 <key>SUPABASE_ANON_KEY</key>
 <string>eyJ...</string>

 Supabase Dashboard → Settings → API 에서 확인
*/

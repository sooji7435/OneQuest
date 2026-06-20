import Foundation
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

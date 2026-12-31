/**
 * SwiftReply — Supabase Connection Config
 * ---------------------------------------------------------
 * Paste ONLY your Project URL and Publishable (anon) key
 * from Supabase Dashboard → Project Settings → API.
 * NEVER put your `service_role` secret key in frontend code!
 */
window.SWIFTREPLY_SUPABASE_CONFIG = {
  url: 'https://ohrmcbkbixphuegjbmya.supabase.co',       // e.g. 'https://xyzcompany.supabase.co'
  anonKey: 'sb_publishable_ouBoa5Ph89AJAcu-dNcTEg_COyU_HWu', // e.g. 'eyJhbGciOiJIUzI1NiIs...'
  enableRealtimeSync: true,
  syncTable: 'app_state_sync'
};

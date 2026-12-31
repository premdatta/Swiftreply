/**
 * SwiftReply — Supabase Real-Time Bridge
 * Automatically connects when valid URL + Anon Key are set in supabase-config.js.
 * Falls back cleanly to local Demo Mode if not yet configured.
 */
(function () {
  const cfg = window.SWIFTREPLY_SUPABASE_CONFIG || {};
  const isConfigured =
    typeof cfg.url === 'string' &&
    cfg.url.startsWith('https://') &&
    !cfg.url.includes('https://ohrmcbkbixphuegjbmya.supabase.co') &&
    typeof cfg.anonKey === 'string' &&
    cfg.anonKey.length > 20 &&
    !cfg.anonKey.includes('sb_publishable_ouBoa5Ph89AJAcu-dNcTEg_COyU_HWu');

  if (!isConfigured || !window.supabase) {
    console.info('[SwiftReply] Supabase not configured yet — running in Local Demo Mode.');
    window.swiftSupabase = { connected: false, client: null };
    return;
  }

  const client = window.supabase.createClient(cfg.url, cfg.anonKey);
  window.swiftSupabase = { connected: true, client };

  // Subtle status badge in bottom-left corner so owner can confirm live connection
  function showStatusBadge(label, ok) {
    let badge = document.getElementById('sr-supabase-status');
    if (!badge) {
      badge = document.createElement('div');
      badge.id = 'sr-supabase-status';
      badge.style.cssText =
        'position:fixed;bottom:14px;left:14px;z-index:60;display:flex;align-items:center;gap:6px;' +
        'padding:6px 12px;border-radius:9999px;font-size:11px;font-weight:700;' +
        'backdrop-filter:blur(12px);background:rgba(255,255,255,0.82);' +
        'border:1px solid rgba(15,118,110,0.25);color:#0f766e;box-shadow:0 6px 18px rgba(15,23,42,0.08);';
      document.body.appendChild(badge);
    }
    badge.innerHTML =
      `<span style="width:7px;height:7px;border-radius:9999px;background:${ok ? '#10b981' : '#f59e0b'};display:inline-block;"></span>` +
      `<span>${label}</span>`;
  }

  // Push local state snapshot to Supabase (debounced)
  let pushTimer = null;
  function pushPackagesSnapshot() {
    if (!window.state || !Array.isArray(window.state.packages)) return;
    if (pushTimer) clearTimeout(pushTimer);
    pushTimer = setTimeout(async () => {
      try {
        for (const pkg of window.state.packages) {
          await client.from('pricing_packages').upsert({
            id: pkg.id,
            name: pkg.name,
            badge: pkg.badge || 'Plan',
            price: Number(pkg.price) || 0,
            cycle: pkg.cycle || 'month',
            ai_limit: pkg.aiLimit || '',
            agents: pkg.agents || '',
            channels: pkg.channels || '',
            features: Array.isArray(pkg.features) ? pkg.features : [],
            updated_at: new Date().toISOString()
          });
        }
      } catch (err) {
        console.warn('[SwiftReply] Package sync skipped:', err?.message || err);
      }
    }, 600);
  }

  async function initLiveSync() {
    try {
      // 1. Load live pricing packages from Supabase
      const { data: pkgs, error } = await client
        .from('pricing_packages')
        .select('*')
        .order('sort_order', { ascending: true });

      if (error) throw error;

      if (Array.isArray(pkgs) && pkgs.length > 0 && window.state) {
        window.state.packages = pkgs.map(p => ({
          id: p.id,
          name: p.name,
          badge: p.badge,
          price: Number(p.price),
          cycle: p.cycle,
          aiLimit: p.ai_limit,
          agents: p.agents,
          channels: p.channels,
          features: Array.isArray(p.features) ? p.features : []
        }));
        if (typeof window.renderPublicSite === 'function' && !window.state.auth?.loggedIn) {
          window.renderPublicSite();
        }
      }

      // 2. Subscribe to real-time package changes across all browsers
      if (cfg.enableRealtimeSync !== false) {
        client
          .channel('swiftreply-live')
          .on(
            'postgres_changes',
            { event: '*', schema: 'public', table: 'pricing_packages' },
            async () => {
              const { data: fresh } = await client
                .from('pricing_packages')
                .select('*')
                .order('sort_order', { ascending: true });
              if (Array.isArray(fresh) && window.state) {
                window.state.packages = fresh.map(p => ({
                  id: p.id,
                  name: p.name,
                  badge: p.badge,
                  price: Number(p.price),
                  cycle: p.cycle,
                  aiLimit: p.ai_limit,
                  agents: p.agents,
                  channels: p.channels,
                  features: Array.isArray(p.features) ? p.features : []
                }));
                if (typeof window.renderApp === 'function') window.renderApp();
                if (typeof window.renderPublicSite === 'function' && !window.state.auth?.loggedIn) {
                  window.renderPublicSite();
                }
              }
            }
          )
          .subscribe(status => {
            if (status === 'SUBSCRIBED') {
              showStatusBadge('Supabase Live', true);
            }
          });
      } else {
        showStatusBadge('Supabase Connected', true);
      }

      // Expose helper for admin package edits
      window.syncSwiftReplyPackages = pushPackagesSnapshot;
    } catch (err) {
      console.warn('[SwiftReply] Supabase connection check failed:', err?.message || err);
      showStatusBadge('Supabase Setup Pending', false);
    }
  }

  if (document.readyState === 'loading') {
    document.addEventListener('DOMContentLoaded', () => setTimeout(initLiveSync, 250));
  } else {
    setTimeout(initLiveSync, 250);
  }
})();

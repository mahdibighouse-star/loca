// Daily keep-alive: one read on the public listings view keeps the free database project from being paused for inactivity.
// Public values only, set as environment variables on the hosting project (SUPABASE_URL, SUPABASE_ANON_KEY); nothing is
// hard-coded so this fork can never ping someone else's project.
module.exports = async (req, res) => {
  const URL = process.env.SUPABASE_URL, KEY = process.env.SUPABASE_ANON_KEY;
  if (!URL || !KEY) { res.status(200).json({ ok: false, reason: 'not configured', at: new Date().toISOString() }); return; }
  const r = await fetch(URL + '/rest/v1/public_listings?select=id&limit=1', { headers: { apikey: KEY }, signal: AbortSignal.timeout(8000) }).catch(() => null);
  res.status(r && r.ok ? 200 : 502).json({ ok: !!(r && r.ok), at: new Date().toISOString() });
};

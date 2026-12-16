// Çağıranın kendi hesabını siler (docs/06 "Hesap silme").
// Kimlik yalnız oturum belirtecinden (JWT) okunur; istek gövdesi okunmaz.
// service_role anahtarı yalnız burada, sunucudadır.
import { createClient } from 'jsr:@supabase/supabase-js@2';

const reply = (status: number, body: Record<string, unknown>) =>
  new Response(JSON.stringify(body), {
    status,
    headers: { 'Content-Type': 'application/json' },
  });

Deno.serve(async (req) => {
  if (req.method !== 'POST') return reply(405, { error: 'method' });

  const authorization = req.headers.get('Authorization') ?? '';
  const url = Deno.env.get('SUPABASE_URL')!;
  const asUser = createClient(url, Deno.env.get('SUPABASE_ANON_KEY')!, {
    global: { headers: { Authorization: authorization } },
    auth: { persistSession: false },
  });

  const { data: { user } } = await asUser.auth.getUser(
    authorization.replace('Bearer ', ''),
  );
  if (!user) return reply(401, { error: 'unauthorized' });

  // Anlaşılır mesaj için önden sorulur; asıl kuralı veritabanı tetikleyicisi korur.
  const { data: team, error: checkError } = await asUser.rpc(
    'account_deletion_blocker',
  );
  if (checkError) return reply(500, { error: 'check_failed' });
  if (team) return reply(409, { error: 'sole_head_coach', team });

  const admin = createClient(url, Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!, {
    auth: { persistSession: false },
  });
  const { error } = await admin.auth.admin.deleteUser(user.id);
  if (error) return reply(500, { error: 'delete_failed' });

  return reply(200, { deleted: true });
});

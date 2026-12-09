// Manage an existing employee account: change role, activate/deactivate,
// or set a new temporary password. Same authorization as admin-create-user
// (caller's verified email must equal ADMIN_EMAIL AND profile role = admin),
// because all three need the service_role key.
//
// Deactivate also bans the Auth user (ban_duration), so a deactivated
// employee cannot sign in; activate lifts the ban.
//
// NOT YET DEPLOYED. Deploy with the Supabase connector after review.

import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from "jsr:@supabase/supabase-js@2";

const ADMIN_EMAIL = (Deno.env.get("ADMIN_EMAIL") ?? "").toLowerCase();
const SUPABASE_URL = Deno.env.get("SUPABASE_URL")!;
const SERVICE_ROLE_KEY = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;
const ANON_KEY = Deno.env.get("SUPABASE_ANON_KEY")!;
const ALLOWED_ROLES = ["field_rep", "manager", "admin"];

const cors = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};
const json = (body: unknown, status = 200) =>
  new Response(JSON.stringify(body), {
    status,
    headers: { ...cors, "Content-Type": "application/json" },
  });

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: cors });
  if (req.method !== "POST") return json({ error: "Method not allowed" }, 405);

  const authHeader = req.headers.get("Authorization");
  if (!authHeader) return json({ error: "Missing Authorization header" }, 401);

  const callerClient = createClient(SUPABASE_URL, ANON_KEY, {
    global: { headers: { Authorization: authHeader } },
  });
  const { data: callerData, error: callerError } = await callerClient.auth.getUser();
  if (callerError || !callerData.user) return json({ error: "Invalid session" }, 401);
  const callerEmail = (callerData.user.email ?? "").toLowerCase();
  if (!ADMIN_EMAIL || callerEmail !== ADMIN_EMAIL) return json({ error: "Not authorized" }, 403);

  const admin = createClient(SUPABASE_URL, SERVICE_ROLE_KEY);
  const { data: callerProfile } = await admin
    .from("profiles").select("role").eq("id", callerData.user.id).single();
  if (callerProfile?.role !== "admin") return json({ error: "Not authorized" }, 403);

  let body: { action?: string; user_id?: string; role?: string; active?: boolean; password?: string };
  try {
    body = await req.json();
  } catch {
    return json({ error: "Invalid JSON body" }, 400);
  }
  const { action, user_id } = body;
  if (!user_id) return json({ error: "user_id is required" }, 400);
  if (user_id === callerData.user.id && action !== "reset_password") {
    return json({ error: "Tidak bisa mengubah peran atau status akun sendiri." }, 400);
  }

  switch (action) {
    case "set_role": {
      if (!ALLOWED_ROLES.includes(body.role ?? "")) return json({ error: "Peran tidak dikenal." }, 400);
      const { error } = await admin.from("profiles").update({ role: body.role }).eq("id", user_id);
      if (error) return json({ error: error.message }, 400);
      return json({ ok: true });
    }
    case "set_active": {
      const active = body.active === true;
      const { error } = await admin.from("profiles").update({ is_active: active }).eq("id", user_id);
      if (error) return json({ error: error.message }, 400);
      const { error: banErr } = await admin.auth.admin.updateUserById(user_id, {
        ban_duration: active ? "none" : "876000h",
      });
      if (banErr) return json({ error: banErr.message }, 400);
      return json({ ok: true });
    }
    case "reset_password": {
      const pw = body.password ?? "";
      if (pw.length < 8) return json({ error: "Kata sandi minimal 8 karakter." }, 400);
      const { error } = await admin.auth.admin.updateUserById(user_id, { password: pw });
      if (error) return json({ error: error.message }, 400);
      return json({ ok: true });
    }
  }
  return json({ error: "Unknown action" }, 400);
});

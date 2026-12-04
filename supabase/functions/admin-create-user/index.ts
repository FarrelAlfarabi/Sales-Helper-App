// Creates a new employee account (Supabase Auth user + profile via the
// handle_new_user trigger). It runs server-side because it needs the
// service_role key to call auth.admin.createUser; that key must never reach
// the Flutter client.
//
// AUTHORIZATION: the caller must have an active profile with role 'admin'.
// Optionally, the ADMIN_EMAILS secret (comma-separated) narrows this to a
// fixed list of admin emails. No email is hard-coded here any more: a
// personal email in source code is shipped to every reader of the repo and
// locked out every other admin.
//
// The new account's role is written to app_metadata, which only the service
// role can set. The sign-up trigger ignores a role in user_metadata, so the
// public sign-up endpoint can never create a manager or admin.
//
// Error messages are in Indonesian because the app shows them as they are.

import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from "jsr:@supabase/supabase-js@2";
import { withCors } from "../_shared/cors.ts";
import { json } from "../_shared/claude.ts";

const ADMIN_EMAILS = (Deno.env.get("ADMIN_EMAILS") ?? "")
  .split(",").map((e) => e.trim().toLowerCase()).filter(Boolean);

const SUPABASE_URL = Deno.env.get("SUPABASE_URL")!;
const SERVICE_ROLE_KEY = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;
const ANON_KEY = Deno.env.get("SUPABASE_ANON_KEY")!;

const ALLOWED_ROLES = ["field_rep", "manager", "admin"];
const EMAIL_RE = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;

Deno.serve(withCors(async (req: Request) => {
  if (req.method !== "POST") return json({ error: "Metode tidak didukung." }, 405);

  const authHeader = req.headers.get("Authorization");
  if (!authHeader) return json({ error: "Sesi tidak ditemukan. Masuk lagi." }, 401);

  // Validate the caller's JWT with Supabase Auth itself.
  const callerClient = createClient(SUPABASE_URL, ANON_KEY, {
    global: { headers: { Authorization: authHeader } },
  });
  const { data: callerData, error: callerError } = await callerClient.auth.getUser();
  if (callerError || !callerData.user) return json({ error: "Sesi tidak valid. Masuk lagi." }, 401);

  const callerEmail = (callerData.user.email ?? "").toLowerCase();
  if (ADMIN_EMAILS.length > 0 && !ADMIN_EMAILS.includes(callerEmail)) {
    return json({ error: "Kamu tidak punya izin menambah karyawan." }, 403);
  }

  const adminClient = createClient(SUPABASE_URL, SERVICE_ROLE_KEY);
  const { data: callerProfile } = await adminClient
    .from("profiles")
    .select("role, is_active")
    .eq("id", callerData.user.id)
    .single();
  if (callerProfile?.role !== "admin" || callerProfile?.is_active !== true) {
    return json({ error: "Kamu tidak punya izin menambah karyawan." }, 403);
  }

  let body: { email?: string; password?: string; full_name?: string; role?: string };
  try {
    body = await req.json();
  } catch {
    return json({ error: "Permintaan tidak valid." }, 400);
  }

  const email = (body.email ?? "").trim().toLowerCase();
  const password = body.password ?? "";
  const fullName = (body.full_name ?? "").trim();
  if (!EMAIL_RE.test(email)) return json({ error: "Format email tidak valid." }, 400);
  if (!fullName || fullName.length > 120) return json({ error: "Nama lengkap wajib diisi (maks. 120 karakter)." }, 400);
  if (password.length < 8) return json({ error: "Kata sandi minimal 8 karakter." }, 400);
  const role = ALLOWED_ROLES.includes(body.role ?? "") ? body.role! : "field_rep";

  const { data: created, error: createError } = await adminClient.auth.admin.createUser({
    email,
    password,
    email_confirm: true,
    user_metadata: { full_name: fullName },
    app_metadata: { role },
  });
  if (createError) {
    const m = createError.message.toLowerCase();
    const msg = m.includes("already") ? "Email ini sudah terdaftar." : "Akun gagal dibuat. Coba lagi.";
    console.error("createUser failed:", createError.message);
    return json({ error: msg }, 400);
  }

  // Set the role on the profile directly too, so the result is right even if
  // this function is deployed before the stage 2 migration.
  const { error: roleError } = await adminClient
    .from("profiles").update({ role }).eq("id", created.user!.id);
  if (roleError) {
    console.error("role update failed:", roleError.message);
    return json({ error: "Akun dibuat, tetapi peran gagal disimpan. Periksa di daftar karyawan." }, 500);
  }

  return json({ id: created.user?.id, email: created.user?.email });
}));

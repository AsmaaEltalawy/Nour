import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, apikey, x-client-info, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

const allowedRoles = new Set(["admin", "staff"]);
const uuidPattern =
  /^[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i;

function respond(status: number, body: Record<string, unknown>) {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, "Content-Type": "application/json" },
  });
}

Deno.serve(async (request) => {
  if (request.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }
  if (request.method !== "POST") {
    return respond(405, { error: "Method not allowed." });
  }

  const authorization = request.headers.get("Authorization");
  if (!authorization?.startsWith("Bearer ")) {
    return respond(401, { error: "Authentication required." });
  }

  const supabaseUrl = Deno.env.get("SUPABASE_URL");
  const anonKey =
    Deno.env.get("SUPABASE_ANON_KEY") ??
    Deno.env.get("SUPABASE_PUBLISHABLE_KEY");
  const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
  if (!supabaseUrl || !anonKey || !serviceRoleKey) {
    console.error("Supabase function environment is not configured.");
    return respond(500, { error: "User management is not configured." });
  }

  const token = authorization.slice("Bearer ".length);
  const authClient = createClient(supabaseUrl, anonKey, {
    auth: { autoRefreshToken: false, persistSession: false },
  });
  const { data: authData, error: authError } = await authClient.auth.getUser(token);
  if (authError || !authData.user) {
    return respond(401, { error: "A valid user session is required." });
  }

  const adminClient = createClient(supabaseUrl, serviceRoleKey, {
    auth: { autoRefreshToken: false, persistSession: false },
  });
  const { data: callerProfile, error: callerError } = await adminClient
    .from("profiles")
    .select("role")
    .eq("id", authData.user.id)
    .maybeSingle();

  if (callerError) {
    console.error("Unable to verify caller role:", callerError.message);
    return respond(500, { error: "Unable to verify administrator access." });
  }
  if (callerProfile?.role !== "admin") {
    return respond(403, { error: "Administrator access required." });
  }

  let body: Record<string, unknown>;
  try {
    const parsed: unknown = await request.json();
    if (parsed === null || typeof parsed !== "object" || Array.isArray(parsed)) {
      return respond(400, { error: "A JSON object is required." });
    }
    body = parsed as Record<string, unknown>;
  } catch {
    return respond(400, { error: "Invalid JSON body." });
  }

  const action = body.action;
  const userId = body.user_id;
  if (
    typeof userId !== "string" ||
    !uuidPattern.test(userId)
  ) {
    return respond(400, { error: "A valid user_id is required." });
  }

  const { data: targetProfile, error: targetError } = await adminClient
    .from("profiles")
    .select("id, role")
    .eq("id", userId)
    .maybeSingle();

  if (targetError) {
    console.error("Unable to load target profile:", targetError.message);
    return respond(500, { error: "Unable to load the selected profile." });
  }

  if (action === "update") {
    if (!targetProfile) {
      return respond(404, { error: "User profile not found." });
    }

    const name = body.name;
    const email = body.email;
    const role = body.role;
    if (
      typeof name !== "string" ||
      name.trim().length === 0 ||
      name.trim().length > 120
    ) {
      return respond(400, { error: "Name must be between 1 and 120 characters." });
    }
    if (
      typeof email !== "string" ||
      !/^[^@\s]+@[^@\s]+\.[^@\s]+$/.test(email.trim())
    ) {
      return respond(400, { error: "A valid email is required." });
    }
    if (typeof role !== "string" || !allowedRoles.has(role)) {
      return respond(400, { error: "The selected role is not allowed." });
    }

    if (targetProfile.role === "admin" && role !== "admin") {
      const { count, error: countError } = await adminClient
        .from("profiles")
        .select("id", { count: "exact", head: true })
        .eq("role", "admin");
      if (countError) {
        console.error("Unable to count administrators:", countError.message);
        return respond(500, { error: "Unable to verify administrator count." });
      }
      if ((count ?? 0) <= 1) {
        return respond(409, { error: "The last administrator cannot be demoted." });
      }
    }

    const { data: targetAuth, error: targetAuthError } =
      await adminClient.auth.admin.getUserById(userId);
    if (targetAuthError || !targetAuth.user) {
      return respond(404, { error: "Authentication user not found." });
    }

    if (targetAuth.user.email?.toLowerCase() !== email.trim().toLowerCase()) {
      const { error: emailError } = await adminClient.auth.admin.updateUserById(
        userId,
        { email: email.trim(), email_confirm: true },
      );
      if (emailError) {
        console.error("Unable to update authentication email:", emailError.message);
        return respond(400, { error: "Unable to update the user's email." });
      }
    }

    const { data: updatedProfile, error: profileUpdateError } = await adminClient
      .from("profiles")
      .update({ name: name.trim(), email: email.trim(), role })
      .eq("id", userId)
      .select("id, name, email, role")
      .maybeSingle();
    if (profileUpdateError) {
      console.error("Unable to update profile:", profileUpdateError.message);
      return respond(500, { error: "Authentication changed but profile update failed." });
    }
    if (
      !updatedProfile ||
      updatedProfile.name !== name.trim() ||
      updatedProfile.email !== email.trim() ||
      updatedProfile.role !== role
    ) {
      console.error("Profile update returned no matching saved row.");
      return respond(500, { error: "The updated profile could not be verified." });
    }

    return respond(200, { success: true, profile: updatedProfile });
  }

  if (action === "delete") {
    if (userId === authData.user.id) {
      return respond(400, { error: "You cannot delete your own account here." });
    }
    if (!targetProfile) {
      return respond(404, { error: "User profile not found." });
    }

    if (targetProfile.role === "admin") {
      const { count, error: countError } = await adminClient
        .from("profiles")
        .select("id", { count: "exact", head: true })
        .eq("role", "admin");
      if (countError) {
        console.error("Unable to count administrators:", countError.message);
        return respond(500, { error: "Unable to verify administrator count." });
      }
      if ((count ?? 0) <= 1) {
        return respond(409, { error: "The last administrator cannot be deleted." });
      }
    }

    const { error: authDeleteError } =
      await adminClient.auth.admin.deleteUser(userId);
    if (authDeleteError) {
      console.error("Unable to delete authentication user:", authDeleteError.message);
      return respond(500, { error: "Unable to delete the authentication user." });
    }

    const { error: profileDeleteError } = await adminClient
      .from("profiles")
      .delete()
      .eq("id", userId);
    if (profileDeleteError) {
      console.error("Authentication user deleted, profile cleanup failed:", profileDeleteError.message);
      return respond(500, { error: "User deleted from Authentication but profile cleanup failed." });
    }

    return respond(200, { success: true });
  }

  return respond(400, { error: "Action must be 'update' or 'delete'." });
});

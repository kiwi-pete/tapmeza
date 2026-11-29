import { createServiceRoleClient } from '@/lib/supabase/service-role';

/** Sunset Lounge Zanzibar: the showcase venue that supabase/migrations/0006_demo_venue.sql builds and resets. */
const DEMO_VENUE_ID = 'a80e8634-c1fe-4e33-a09f-eb94a37a62e4';

export async function POST() {
  try {
    const serviceRoleSupabase = createServiceRoleClient();

    // 1. Generate random sandbox user credentials
    const randomId = Math.floor(100000 + Math.random() * 900000);
    const sandboxEmail = `tapmeza.staff.${randomId}@gmail.com`;
    const sandboxPassword = `SandboxPass123!_${randomId}`;

    // 2. Create the user as pre-confirmed using admin privileges
    // This completely bypasses "Confirm Email" SMTP blocks and MX verification checks on Supabase.
    const { data: userData, error: createError } = await serviceRoleSupabase.auth.admin.createUser({
      email: sandboxEmail,
      password: sandboxPassword,
      email_confirm: true,
    });

    if (createError || !userData.user) {
      console.error('Error creating pre-confirmed admin user:', createError);
      return Response.json(
        { error: createError?.message || 'Failed to create sandbox user.' },
        { status: 500 }
      );
    }

    const userId = userData.user.id;

    // 3. Bind the user to the demo venue in the venue_members table
    const { error: insertError } = await serviceRoleSupabase
      .from('venue_members')
      .insert({
        user_id: userId,
        venue_id: DEMO_VENUE_ID,
        role: 'manager', // The live database's name for the managing role, so they can test everything
      });

    if (insertError) {
      console.error('Error binding venue membership:', insertError);
      return Response.json({ error: 'Failed to bind venue membership' }, { status: 500 });
    }

    // 4. Put the showcase menu back, in case an earlier visitor edited it. A failure here
    // still lets the visitor in: they see the menu as it is, and the nightly reset repairs it.
    const { error: restoreError } = await serviceRoleSupabase.rpc('demo_restore_menu');
    if (restoreError) console.error('Error restoring demo menu:', restoreError);

    // 5. Return the generated credentials so the client can log in immediately
    return Response.json({
      success: true,
      email: sandboxEmail,
      password: sandboxPassword,
    });
  } catch (err: unknown) {
    console.error('Unhandled demo register error:', err);
    return Response.json({ error: 'Internal Server Error' }, { status: 500 });
  }
}

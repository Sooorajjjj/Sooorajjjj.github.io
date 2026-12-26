# Portfolio setup

The public page is static. Supabase is optional and supplies shared profile data and the server-side AI assistant. There is no login or admin settings in the website.

## Configure Supabase and AI

1. Create a Supabase project and run `supabase-setup.sql` in its SQL Editor. The profile row gets a random owner ID, so browser clients cannot update it. To change profile data stored in Supabase, update the `main` row in the dashboard's Table Editor or SQL Editor.
2. Copy the project's URL and anon/public key from **Project Settings → API** into `supabase-config.js`.
   Use only the anon/public key in this file. Never put a `service_role` key in browser code.
3. In Supabase **Edge Functions → Secrets**, add `GEMINI_API_KEY` from Google AI Studio. This secret is used only by the server-side function; do not put it in browser files.
4. From this folder, link the Supabase CLI to your project and deploy `portfolio-assistant`:

   ```text
   supabase login
   supabase link --project-ref YOUR_PROJECT_REF
   supabase functions deploy portfolio-assistant
   ```

5. Publish `index.html`, the `assets/` folder, and `supabase-config.js` together on an HTTPS static host. Keep `supabase-setup.sql` as setup material; run it in Supabase, not on the static host.

The SQL makes the profile readable to visitors and blocks browser-side profile changes. To edit, either change the built-in `profile` values in `index.html` or update the `main` row in Supabase's dashboard.

## Included controls

Visitors can switch between light and dark mode, follow the social/contact links, and open the assistant. The supplied WhatsApp link opens a conversation with “From your website” prefilled.

The assistant sends visitor questions and the public profile summary to Google's Gemini API through the Supabase Edge Function. Visitors should not submit sensitive information. The API key remains in Supabase Secrets, not in browser code. The function limits each network to 15 requests per hour and stores only an HMAC of the network address for that limit.

# Sooraj's portfolio

A responsive Liquid Glass personal portfolio with an optional Gemini-powered assistant. The site itself is static HTML; Supabase can provide shared profile data and the server-side AI function. The website has no login or admin settings.

## Files

| File | Purpose |
| --- | --- |
| `index.html` | The portfolio website |
| `assets/sooraj-profile.jpg` | Default profile photo |
| `supabase-config.js` | Public Supabase project URL and anon/publishable key |
| `supabase-setup.sql` | Public profile table, protected storage policies, and AI rate limit |
| `supabase/functions/portfolio-assistant/index.ts` | Gemini proxy; keeps the Gemini key server-side |
| `supabase/config.toml` | Supabase CLI function settings |
| `SETUP.md` | More detail about the Supabase and Gemini setup |

## Use the site

1. Open `index.html` in a browser to preview the page. For local testing with backend features, start a local web server from this folder:

   ```text
   python -m http.server 8000
   ```

   Then visit `http://localhost:8000`.
2. Visitors can switch between dark and light mode, use configured social/contact links, and open the assistant.
3. To change the built-in profile, edit the `profile` values in `index.html`. If Supabase is configured, its `portfolio_profile` row overrides those defaults; change that row from the Supabase dashboard.
4. The Instagram, WhatsApp, GitHub, and email links are prefilled with Sooraj's supplied details. WhatsApp opens a chat to `+91 73562 11870` with **From your website** prefilled.

## Configure Supabase and AI

1. Create a Supabase project and run `supabase-setup.sql` in the SQL Editor. The profile row gets a random owner ID; the website itself has no sign-in or editing interface.
2. In `supabase-config.js`, set:

   ```js
   window.PORTFOLIO_SUPABASE_CONFIG = {
     url: "https://YOUR_PROJECT_REF.supabase.co",
     anonKey: "YOUR_SUPABASE_ANON_OR_PUBLISHABLE_KEY"
   };
   ```

   The anon/publishable key is intended for browser use. **Never put a Supabase `service_role` key or Gemini API key in this file.**
3. In Supabase **Edge Functions → Secrets**, add `GEMINI_API_KEY` from [Google AI Studio](https://aistudio.google.com/apikey). Keep the key private.
4. Install the [Supabase CLI](https://supabase.com/docs/guides/cli), open a terminal in this folder, and deploy the function:

   ```text
   supabase login
   supabase link --project-ref YOUR_PROJECT_REF
   supabase functions deploy portfolio-assistant
   ```

The assistant sends the visitor's question and the public profile summary to Google Gemini. Do not enter sensitive information in chat. The Edge Function limits each network to 15 requests per hour. Gemini usage and rate limits depend on Google's current terms and project tier. Supabase Free projects may pause after a period of inactivity, which can temporarily disable the assistant until the project resumes.

## Host it free with GitHub Pages

GitHub Pages hosts the static website; Supabase remains the separate backend for profile data and AI.

1. Configure Supabase and Gemini first, then include `index.html`, `assets/`, `supabase-config.js`, `README.md`, `SETUP.md`, and the `supabase/` directory in the site files.
2. Create a GitHub repository and upload the files to the repository root. On GitHub Free, the repository must be public for GitHub Pages. The published site and its source files will be publicly accessible.
3. In the repository, open **Settings → Pages**.
4. Under **Build and deployment**, choose **Deploy from a branch**, select the `main` branch and `/ (root)` folder, then save.
5. Wait for the Pages deployment to finish. GitHub shows the site URL in **Settings → Pages**. Open it over HTTPS and test the social links and assistant.

For a user site, name the repository `YOUR_GITHUB_USERNAME.github.io`. A regular project repository is published at `https://YOUR_GITHUB_USERNAME.github.io/REPOSITORY_NAME/`.

GitHub Pages on a free personal account requires a public repository. Do not put passwords, a Gemini key, or a Supabase service-role key in the repository. The Supabase anon/publishable key is public by design and is constrained by the SQL access policies.

## Alternative: Netlify

Netlify also has a $0 Free plan, subject to its current usage-credit limits. Import the GitHub repository into Netlify, set the publish directory to the repository root (`.`), leave the build command empty, and deploy. Alternatively, drag the site files into Netlify's manual deploy area. Use the resulting HTTPS URL for the Supabase site URL. Check [Netlify's current pricing](https://www.netlify.com/pricing/) before publishing; free-plan quotas can change.

For current GitHub Pages and Supabase plan details, see [GitHub Pages documentation](https://docs.github.com/en/pages) and [Supabase pricing](https://supabase.com/pricing).

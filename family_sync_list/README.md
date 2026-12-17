# HomeList — Shared Real-Time Checklist (Flutter + Supabase Free Tier)

**HomeList** is a minimal, fast Android APK built for couples — powered by **Supabase Free Tier** (no credit card required, no `google-services.json`, no rebuilding the APK when configuring your server!).

- **At Home view (terracotta accent):** Add items (title, quantity, short note), tap to edit, swipe or tap to delete (with **Undo**), and clear completed items.
- **Outside view (forest teal accent):** Real-time live list with big thumb-friendly cards — tap anywhere on an item to tick/untick it with haptic feedback.
- **Works with any free Supabase project:** Just install the APK and paste your **Project URL** + **Publishable Key** right inside the app once!
- **1-Tap Partner Setup:** After configuring the first phone, tap **Settings → Copy 1-Tap Setup Code for Partner**, send it over WhatsApp, and tap **Paste Setup Code** on the second phone.

---

## Step-by-Step Free Supabase Setup (~3 minutes)

### 1. Create a free Supabase project
1. Go to [https://supabase.com](https://supabase.com) and sign in.
2. Click **New project** on the **Free ($0)** plan.
3. Choose the region closest to you (e.g. **Singapore / `ap-southeast-1`** for Bangladesh / South Asia) and click **Create new project**.

### 2. Run `supabase_schema.sql` (creates tables, RLS security & Realtime)
1. In the left sidebar, open **SQL Editor** → **New query**.
2. Paste the entire contents of **`supabase_schema.sql`** from this project.
3. Click **Run**.
   - This creates `public.room_members` and `public.home_items`, enables Row Level Security (RLS), enables `REPLICA IDENTITY FULL` (required so Realtime pushes deletes!), adds `home_items` to the `supabase_realtime` publication, and adds a server-side `updated_at` trigger.

### 3. Enable Anonymous Sign-Ins *(one toggle, no login screen)*
1. Open **Authentication → Sign In / Providers** (or **Authentication → Settings**).
2. Enable **Anonymous Sign-Ins** and click **Save**.

### 4. Copy your Project URL & Publishable Key
1. Open **Project Settings → API Keys** (or **Connect → App Frameworks / API**).
2. Copy:
   - **Project URL** — e.g. `https://xxxxxxxxxxxx.supabase.co`
   - **Publishable key** — e.g. `sb_publishable_...` *(legacy `anon` public JWT key also works)*

---

## Install & Pair Both Phones (30 seconds)

1. Install **`HomeList-Supabase.apk`** on both Android phones *(allow "Install unknown apps" when prompted)*.
2. On your **wife's phone**:
   - Choose **At Home**
   - Paste **Project URL** & **Publishable Key**
   - Tap **Generate** (or type a secret room code, min 6 characters)
   - Tap **Start Syncing**
3. On your **wife's phone**, open **Settings (top-right icon) → Copy 1-Tap Setup Code for Partner** and send that message to your phone.
4. On **your phone**:
   - Choose **Outside**
   - Tap **Paste Setup Code** (fills URL, key & room code automatically!)
   - Tap **Start Syncing**
5. Confirm the green **`Live`** dot appears on both phones! Anytime you swap roles, tap **Settings** and switch between **At Home** and **Outside**.

> **Just want to test first?** Tap **Try Local Demo Mode (No Setup)** on the first screen to explore the app immediately without creating a Supabase project.

---

## Free Tier Notes (Supabase, December 2026)
- **Free ($0/mo):** 2 active projects, 500 MB database, 5 GB egress (+ 5 GB cached), 50,000 MAU, 200 concurrent Realtime connections, 2 million Realtime messages/month.
- **Important:** Free Supabase projects automatically **pause after 7 days of zero activity** — if it pauses after a quiet week, simply click **Restore project** in your Supabase dashboard and everything comes right back.

---

## Optional: Lock RLS Strictly to Only Your Two Devices
For extra privacy beyond a secret room code, open **Authentication → Users** in Supabase after both phones connect once. Copy both anonymous User UUIDs and replace the `room_members` / `home_items` policies with:

```sql
using (auth.uid() in ('WIFE_UUID_HERE', 'YOUR_UUID_HERE'))
with check (auth.uid() in ('WIFE_UUID_HERE', 'YOUR_UUID_HERE'))
```

---

## Get the Installable APK (Free Cloud Build — No PC Setup Needed)

This project already includes **`.github/workflows/build-apk.yml`** so GitHub compiles the real Android `.apk` for you in ~3–5 minutes for free:

1. Unzip **`family_sync_list.zip`** and upload the **contents** of `family_sync_list/` (including `supabase_schema.sql` and `.github/`) to a GitHub repository.
2. Open the **Actions** tab → click **Build Android APK** → wait for the green checkmark (or click **Run workflow** manually; you can optionally paste your Supabase URL & key there to pre-bake them, or leave blank to enter inside the app).
3. Under **Artifacts**, download **`HomeList-Supabase-APK`**, unzip it, and install **`app-release.apk`** on both phones.

## Build From Source Locally (Optional)
If you have Flutter >= 3.44 and Android Studio installed:

```bash
flutter pub get
flutter analyze
flutter test
flutter build apk --release
```

Output: `build/app/outputs/flutter-apk/app-release.apk`.

You can also pre-bake your Supabase credentials at build time:

```bash
flutter build apk --release \
  --dart-define=SUPABASE_URL=https://xxxx.supabase.co \
  --dart-define=SUPABASE_PUBLISHABLE_KEY=sb_publishable_xxx
```

---

## Troubleshooting

| Message in App | Fix |
| --- | --- |
| `Enable Anonymous sign-ins...` | Supabase Dashboard → **Authentication → Sign In / Providers** → enable **Anonymous Sign-Ins** → Save. |
| `Tables missing. Run supabase_schema.sql...` | Open **SQL Editor**, paste `supabase_schema.sql`, and click **Run**. |
| `Permission denied by RLS...` | Re-run `supabase_schema.sql` and verify **Anonymous Sign-Ins** is ON. |
| `Cannot reach Supabase...` | Check mobile data/Wi-Fi, verify URL starts with `https://`, and confirm the Supabase project is not **Paused**. |

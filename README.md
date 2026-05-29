# ScoutSwipe

Sports recruiting discovery app for high school athletes and verified coaches.

## Setup

### 1. Supabase
1. Create a project at [supabase.com](https://supabase.com)
2. Run `supabase/migrations/001_initial_schema.sql` in the SQL Editor
3. Deploy edge functions:
   ```
   supabase functions deploy get-swipe-feed
   supabase functions deploy mux-upload-url
   supabase functions deploy verify-coach
   supabase functions deploy record-engagement
   ```
4. Set edge function secrets:
   ```
   supabase secrets set MUX_TOKEN_ID=...
   supabase secrets set MUX_TOKEN_SECRET=...
   supabase secrets set MUX_ENV=production
   ```

### 2. Mux
1. Create an account at [mux.com](https://mux.com)
2. Generate an API Token (Access Token ID + Secret)
3. Add to Supabase secrets (see above)

### 3. Xcode Project
1. Open `ScoutSwipe.xcodeproj`
2. Copy `Config.xcconfig.template` → `Config.xcconfig` (do NOT commit this)
3. Fill in:
   ```
   SUPABASE_URL = https://your-project.supabase.co
   SUPABASE_ANON_KEY = your-anon-key
   ```
4. In Build Settings, set "Configuration File" to `Config.xcconfig`
5. Add ParadoxDesignSystem as local package:
   - File → Add Package Dependencies → Add Local → `/Users/zacharyochoa/ParadoxDesignSystem`
6. Add Supabase Swift SDK:
   - File → Add Package Dependencies → `https://github.com/supabase/supabase-swift`
   - Version: 2.x
7. Add keys to Info.plist:
   ```xml
   <key>SUPABASE_URL</key>
   <string>$(SUPABASE_URL)</string>
   <key>SUPABASE_ANON_KEY</key>
   <string>$(SUPABASE_ANON_KEY)</string>
   ```

### 4. Permissions (Info.plist)
```xml
<key>NSPhotoLibraryUsageDescription</key>
<string>ScoutSwipe needs access to your photo library to upload highlight videos.</string>
<key>NSCameraUsageDescription</key>
<string>ScoutSwipe uses your camera to record highlight videos.</string>
<key>NSMicrophoneUsageDescription</key>
<string>ScoutSwipe uses the microphone when recording highlight videos.</string>
```

## Architecture

- **SwiftUI** (iOS 17+, Swift 6.0)
- **Supabase** — Auth, PostgreSQL + RLS, Edge Functions
- **Mux** — Video upload, HLS streaming, thumbnail generation
- **ParadoxDesignSystem** — UI component library (local Swift Package)

## Project Structure

```
ScoutSwipe/
├── ScoutSwipeApp.swift          # App entry + theme injection
├── AppState.swift               # @Observable global state
├── Services/                    # Supabase + Mux API wrappers
├── Models/                      # Codable data models
├── Features/
│   ├── Auth/                    # Login, SignUp, RoleSelection
│   ├── Athlete/                 # Profile, Video Upload, Engagement
│   ├── Coach/                   # Swipe Feed, Saved Athletes, Filters
│   └── Shared/                  # Video player, badges
├── Navigation/                  # Tab bar containers
└── Extensions/                  # Profile completeness scoring
supabase/
├── migrations/                  # SQL schema
└── functions/                   # Deno edge functions
```

## Safety & RLS

- Athletes cannot see coach identities — only aggregate weekly counts
- Athletes cannot read `swipe_actions` table (RLS blocks it)
- Coaches can only read published athlete profiles
- Coaches can only see their own swipe actions
- Engagement signals are only writeable by service role (edge functions)

## Week-by-Week Build

| Week | Focus |
|------|-------|
| 1 | Xcode setup, Supabase schema, Auth flow |
| 2 | Athlete profile, video upload |
| 3 | Coach swipe feed, gestures, filters |
| 4 | Video playback, engagement dashboard, TestFlight |

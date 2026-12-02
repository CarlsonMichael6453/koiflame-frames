# KoiFlame Frames

A shared family photo album and a picture frame, from KoiFlame. One Flutter app builds for iOS, Android, and the web.

People sign in, start an album, and hand the family a short PIN. Phones add photos. A tablet, an iPad, or a Raspberry Pi 5 running the web build plays those photos full screen, keeps a local copy for when the Wi-Fi drops, and picks up new photos within a few seconds.

There is no subscription inside the app. Supabase is the backend, and you bring your own project.

## Architecture

```text
Phone or tablet                         Frame (tablet, iPad, or Pi)
        |                                          |
        |  email sign-in, albums, uploads          |  slideshow, local cache
        v                                          v
                 Supabase (one project)
        Auth  ·  Postgres + RLS  ·  Storage  ·  Realtime
```

| Piece | Role |
| --- | --- |
| `lib/` | Flutter UI. Phone screens for albums and uploads. Frame mode for the slideshow. |
| `supabase/migrations/` | SQL for albums, members, photos, frames, the private photo bucket, and row-level security. |
| Supabase Auth | Email and password. The session stays on the device. |
| Postgres | Albums, membership, photo rows, and per-frame settings. |
| Storage bucket `album-photos` | Private image files. The path is `{album_id}/{photo_id}.jpg`. |
| Realtime | Frames listen for new and removed photos on that album. A 15-second refresh covers a dropped socket. |
| Local cache | Phones and tablets store photos in an app file. The web build, including the Pi, stores them in IndexedDB. |

Any number of frames can show the same album. Each device signs in (the same account is fine), picks the album, and keeps its own slide time and shuffle setting. Those settings are saved on the device and in the `frames` table.

Row-level security is the real lock on the data:

- Only a signed-in member can read an album or its photos.
- The PIN is checked inside `join_album`. Strangers cannot list albums.
- The owner, and the person who uploaded a photo, can remove it.
- A frame row belongs to the account that created it.
- The `anon` role has no grants on these tables. The service role is for the Supabase dashboard only. Never put it in the app.

New Supabase projects do not expose tables to the Data API until you `GRANT` them. The migration does that, then turns RLS on.

## What you need

- Flutter 3.50 or newer (stable). This repo was built with Flutter 3.50.1.
- A Supabase account. Create the project yourself. This repo does not contain a live project, URL, or key.
- For a phone build: Xcode on a Mac for iOS, or the Android SDK for Android.
- For the Pi: a Raspberry Pi 5, the official 27 W USB-C power supply, a microSD card, and the official 10.1 inch Touch Display 2.

## 1. Create the Supabase project

1. In the [Supabase dashboard](https://supabase.com/dashboard), create a new project. Pick a region near the family. Save the database password somewhere safe.
2. Wait until the project is healthy.
3. Open **Project Settings → API** (or **API Keys**).
   - Copy the project URL, shaped like `https://abcdefgh.supabase.co`.
   - Copy the **anon** public key, or the **publishable** key if that is what the page shows. They are the client key.
   - Leave the **service role** / secret key on that page. It must not go in the app, a dart-define, or a screenshot you share.

### Email, so family members can actually sign up

Supabase’s built-in email service only delivers to members of the Supabase organization. A parent or grandparent will not receive a confirmation mail until you change this.

For a first try, turn confirmation off:

1. Open **Authentication → Sign In / Providers → Email** (the label is **Providers** on some dashboards).
2. Leave Email enabled.
3. Turn **Confirm email** off.
4. Save.

People can then create an account and sign in immediately.

For real family use, turn confirmation back on and add your own mailer under **Authentication → Emails** (custom SMTP). Resend, Amazon SES, or any SMTP host works. Set the **Site URL** to the address the frame or the web app uses, and add that same address under **Authentication → URL configuration → Redirect URLs**. Password-reset mail needs this too.

Also open **Authentication → Users** after your first sign-up and confirm the person landed there.

### Run the migration

1. Open **SQL Editor → New query**.
2. Paste the whole file [`supabase/migrations/20261201235900_init_frames.sql`](supabase/migrations/20261201235900_init_frames.sql).
3. Run it once.

That file creates:

- `profiles`, `albums`, `album_members`, `photos`, `frames`
- `create_album` and `join_album`
- a private Storage bucket named `album-photos` (10 MB per file, JPEG / PNG / WebP)
- RLS policies and the grants the Data API needs
- a Realtime publication on `photos`, with full replica identity so deletes still include the album id

If you use the Supabase CLI later, link the project and run `supabase db push`. Do not point this repo at a project from a script that embeds the secret key.

### Turn on Realtime

The migration adds `photos` to the `supabase_realtime` publication. If the SQL editor reports that the publication is missing, open **Database → Publications**, edit `supabase_realtime`, and include `public.photos`.

New photos should show on a frame within a few seconds. The frame also asks for the photo list every 15 seconds, so a missed socket event still arrives.

## 2. Point the app at the project

```bash
cp config/supabase.json.example config/supabase.json
```

Edit `config/supabase.json`:

```json
{
  "SUPABASE_URL": "https://YOUR_PROJECT_REF.supabase.co",
  "SUPABASE_ANON_KEY": "your-anon-or-publishable-key",
  "PUBLIC_WEB_ORIGIN": ""
}
```

`PUBLIC_WEB_ORIGIN` is optional. Set it to the public web address (no trailing path), for example `https://frames.example.com`, if phones should share a link as well as the PIN. Leave it empty and the phone share sheet still includes the PIN.

`config/supabase.json` is gitignored. The example file is the one to commit.

You can pass the same values as flags instead of a file:

```bash
flutter run --dart-define=SUPABASE_URL=https://YOUR_PROJECT_REF.supabase.co --dart-define=SUPABASE_ANON_KEY=your-anon-or-publishable-key
```

If the URL or key is missing, the app opens a setup screen instead of crashing.

## 3. Run it

From the repo root, with Flutter on your `PATH`:

```bash
flutter pub get
flutter analyze
flutter test
```

### Web

```bash
flutter run -d chrome --dart-define-from-file=config/supabase.json --web-port 8090
```

A production build:

```bash
flutter build web --dart-define-from-file=config/supabase.json
```

The files land in `build/web`. Serve that folder. Hash URLs are the default, so a simple static server is enough. An invite link looks like `http://127.0.0.1:8090/#/join/ABC234`.

```bash
python3 -m http.server 8090 --bind 127.0.0.1 --directory build/web
```

### Android

Plug in a phone or start an emulator, then:

```bash
flutter run -d android --dart-define-from-file=config/supabase.json
```

Release APK (debug signing, which is fine for a kitchen tablet you sideload):

```bash
flutter build apk --dart-define-from-file=config/supabase.json
```

The app asks for internet access and, when you add photos, for the gallery. `image_picker` brings in the photo permission. The screen stays awake in frame mode.

### iOS

iOS builds need a Mac with Xcode. The project is already an iOS app (`ios/`), with the photo-library purpose string set.

```bash
flutter run -d ios --dart-define-from-file=config/supabase.json
```

On an iPad, open the app, sign in, choose **Use as a picture frame**, and turn on **Start the slideshow when this device opens**. The screen stays awake while the slideshow runs.

## How to use it

1. Create an account. The name is what the family sees.
2. **Create an album**. The app shows a 6-character PIN. It uses letters and numbers that are hard to mix up (no I, O, 0, or 1).
3. On another phone, **Join with a PIN**, or open an invite link.
4. In the album, **Add photos**. You can pick more than one. The phone shrinks them before upload.
5. The owner, or the person who added a photo, can remove it. Removing it takes it off every frame.
6. On the device that will sit on the shelf, **Use as a picture frame**. Pick the album, how many seconds each photo stays (5, 10, 15, 30, or 1 minute), and whether to mix the order.
7. Tap the picture to show **Exit**.

New uploads are shown next, even if shuffle is on, so a photo someone just added appears within seconds rather than waiting for a full loop. If the network drops, the frame keeps playing the photos it already saved and shows “Playing saved photos”.

## Raspberry Pi 5 and the official 10.1 inch Touch Display 2

This follows the current Raspberry Pi OS desktop, which uses Wayland and labwc, and the [Touch Display 2](https://www.raspberrypi.com/documentation/accessories/touch-display-2.html) and [kiosk](https://www.raspberrypi.com/tutorials/how-to-use-a-raspberry-pi-in-kiosk-mode/) docs. The 10.1 inch model is 1200×1920, native portrait, and it is for the Pi 5 (or a Compute Module). It is powered from the Pi’s GPIO header. Use the official 27 W USB-C supply for the Pi 5. A weak supply will misbehave once the display backlight is on.

Leave the Chromium profile writable. Do **not** enable the overlay (read-only) file system, and do **not** launch Chromium with `--incognito`. Either one throws away the sign-in and the saved photos on the next reboot.

### A. Install Raspberry Pi OS

1. On your usual computer, use Raspberry Pi Imager. Choose **Raspberry Pi OS (64-bit)** with desktop. The Lite image has no browser.
2. In Imager’s OS customisation: set a hostname (for example `koiflame-frame`), a username and password, your Wi-Fi, and enable SSH.
3. Boot the Pi once. You can use an HDMI display for this first boot, or SSH in (`ssh username@koiflame-frame.local`).

### B. Update, then connect the display

Power the Pi from the official supply. Then:

```bash
sudo apt update && sudo apt full-upgrade -y
sudo rpi-eeprom-update -a
sudo reboot
```

Shut the Pi down (`sudo poweroff`) and unplug it before the cables go in. Connecting the GPIO power cable backwards can damage the display.

1. Use the **22-way to 22-way** ribbon that came with the 10.1 inch display (mini connector on both ends).
2. On the display, slide the clip out, insert the ribbon with the **metal contacts facing up, away from the panel**, and close the clip.
3. On the Pi 5, slide the clip up on either DSI port, insert the other end with the **metal contacts facing the Ethernet and USB ports**, and close the clip.
4. Plug the small end of the GPIO power cable into **J1** on the display.
5. Hold the Pi so the USB and Ethernet ports face down. Plug the three-pin end **vertically on the top-right** of the GPIO header. Red (5 V) lands on physical pin 2. Black (ground) lands on physical pin 6.
6. Optionally screw the Pi onto the four stand-offs with the M2.5 screws in the box.
7. Plug the Pi in. The desktop can take up to a minute to appear.

If the screen stays black, power off and reseat both ends of the ribbon and the GPIO plug. The official page has a short troubleshooting list.

The panel is portrait. For a frame on a shelf, rotate it:

1. Menu → **Preferences → Control Centre → Screens**.
2. Right-click the display (often `DSI-1`) → **Orientation** → **Left** or **Right**.
3. Apply, then keep the change.

To make icons easier to hit during setup: **Preferences → Control Centre → Defaults → For Large Screens → Set Defaults**.

The on-screen keyboard (Squeekboard) appears when a text field is focused. If it does not: **Preferences → Control Centre → Display**, and set the keyboard to **Enabled always** until sign-in is done.

### C. Stop the screen from going black

```bash
sudo raspi-config
```

Open **Display Options → Screen Blanking** and answer **No**. Finish and reboot if it asks.

That is the desktop blanking control (the session uses `swayidle`). The slideshow also asks the browser to keep the screen awake, which works on `http://127.0.0.1` because that is a secure context. Turning blanking off in `raspi-config` covers the case where the browser has not been tapped yet.

### D. Build the web app and copy it to the Pi

On your computer, from this repo:

```bash
flutter build web --dart-define-from-file=config/supabase.json
```

Copy `build/web` to the Pi. From your computer, with the Pi on the same network:

```bash
rsync -a --delete build/web/ username@koiflame-frame.local:koiflame-frames/
```

On the Pi, this directory is `~/koiflame-frames` and it contains `index.html`.

### E. Sign in once, in a normal window

Do this **before** kiosk mode, while you still have the desktop and the keyboard.

```bash
python3 -m http.server 8090 --bind 127.0.0.1 --directory "$HOME/koiflame-frames"
```

Leave that running. Open Chromium yourself and go to:

```text
http://127.0.0.1:8090/
```

1. Create an account or sign in. Use an account that is a member of the album. A frame can use your own login, or its own email that you join to the album with the PIN.
2. Tap **Use as a picture frame**.
3. Pick the album, the seconds, and shuffle.
4. Leave **Start the slideshow when this device opens** on.
5. Tap **Start slideshow** and confirm the photos play.
6. Close Chromium. Stop the Python server with Ctrl+C.

The sign-in and the cached photos are now in that Chromium profile and in the browser’s storage.

### F. Start the frame on boot

```bash
mkdir -p ~/.config/labwc
nano ~/.config/labwc/autostart
```

Paste the lines from [`deploy/pi/labwc-autostart`](deploy/pi/labwc-autostart). They start the little local web server, then Chromium in kiosk on `http://127.0.0.1:8090/`. `lwrespawn`, which ships with Raspberry Pi OS, restarts Chromium if it quits. The `&` at the end matters: labwc runs the file as a script and must not wait on Chromium.

Also set the desktop to log in automatically, or the autostart file never runs:

```bash
sudo raspi-config
```

**System Options → Boot / Auto Login → Desktop Autologin.**

Reboot:

```bash
sudo reboot
```

The frame should come back to the slideshow without anyone touching it. Tap a photo to show **Exit**. With a keyboard, Alt+F4 closes Chromium and returns to the desktop.

To change the album or the timing later, SSH in, comment out the Chromium line in `~/.config/labwc/autostart` with a `#`, reboot, change the settings in a normal window, then put the line back.

### G. When you ship a new build

```bash
flutter build web --dart-define-from-file=config/supabase.json
rsync -a --delete build/web/ username@koiflame-frame.local:koiflame-frames/
ssh username@koiflame-frame.local sudo reboot
```

The `--delete` flag only affects files inside `koiflame-frames`. It does not touch the Chromium profile, so the frame stays signed in.

## Project layout

```text
lib/main.dart                         starts Supabase when the key is set
lib/screens/                          sign-in, albums, uploads, frame
lib/services/                         Supabase calls and the photo cache
lib/logic/slideshow_playlist.dart     shuffle, and "play the new photo next"
supabase/migrations/                  the schema, RLS, storage, realtime
config/supabase.json.example          the values you fill in
deploy/pi/labwc-autostart             kiosk lines for the Pi
```

## Not in this version

- Sign-in with Apple or Google. Email and password only.
- Video, captions, and comments.
- A limit on PIN guesses. A PIN is 6 characters from a 32-character alphabet (about a billion values), which is right for a family and not a vault.
- Store listings. Android release builds are signed with the debug key until you add a keystore. iOS still needs your Apple signing on a Mac.
- `supabase_flutter` 3. The stable line used here is 2.18.3. Version 3 was still a prerelease when this app was written, and a `^2.18.3` constraint will not jump to it.

## Try the whole loop

1. Sign up on the web app or a phone.
2. Create an album and read the PIN out loud.
3. Sign up as a second person (or use a private window) and join with that PIN.
4. Add two or three photos.
5. On the first account, open frame mode, start the slideshow, and add one more photo from the phone. It should fade in within a few seconds.
6. Turn the Wi-Fi off. The photos already on the frame keep playing.

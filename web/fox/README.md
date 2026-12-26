# One Wrong Pin • M4 • Fox Rescue

The initial web pilot is one playable incident from M3, `swap-09-1`. The browser loads just the static files in [dist](dist), including two WebP sheets assembled from the game's original artwork. No runtime services, tracking, local save, login screen in the game, other levels, solution files or Godot export are required. Host access settings are separate. Confirm anonymous access from a second phone before showing an in-app link.

## Link and handoff

Use the HTTPS root of the deployed game with `?v=1&id=swap-09-1`. Opening the root alone starts the same demo. Unsupported versions, unknown IDs, repeated fields, fragments and extra parameters show a recovery action. Links are rebuilt from the origin and path. They never include the selected pair, result, account, save, device, name or other tokens.

The original attempt plays on entry. Pause it or skip ahead. Tap two cards, inspect the preview, then play or undo. A long press briefly shows the matching pin on the initial board. Compare the two replays or retry for free. The share button opens a preview. Native sharing and the copy fallback include the link. The optional PNG reply deliberately excludes move order and links. Nothing sends automatically.

M3 stays unchanged. If adding an Android sender after public testing, read the original from the M3 session, never the submitted order. Show the share option only for a compatible challenge. The [rules](dist/rules.js) invitation function illustrates the check. Use the same ID for an identical personal attempt. Keep other personal attempts on the same phone. Arbitrary uploaded moves and the other 21 M3 challenges are outside this pilot. Do not put an entire save or an M2 disaster in the URL.

## Verification and maintenance

Run from the root of one_wrong_pin with Godot 4.8 and Node 24. The oracle lives outside the delivered website.

~~~sh
node web/fox/tools/test.mjs .
~~~

The test checks link validation, the six swaps, and all 24 permutations against ExpeditionRules, including accepted move count and blocked slot. If the objective changes, review the version and coordinate with M3. To regenerate the two sheets after updating Godot paintings, use ImageMagick 6 and Node.

~~~sh
node web/fox/tools/paint.mjs .
~~~

Serve `web/fox/dist/` as static assets with JavaScript module support, keeping all paths relative to the same directory. No install step. Verify the shared link on Android Chrome and iPhone Safari, before and after installing the native app. Check WhatsApp, slow first load, interruption during playback, cancellation, incorrect order, retry, result download, copy fallback and reopening a received invitation. No APK or Android changes are included.

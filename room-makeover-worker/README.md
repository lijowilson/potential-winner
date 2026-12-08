# Room Makeover Worker

A Cloudflare Worker that accepts a room JPEG and an edit instruction, sends the photo to FLUX.2 Klein 4B using the Workers AI binding, and returns the edited image. It works with the Workers Free plan. See the [current AI quota](https://developers.cloudflare.com/workers-ai/platform/pricing/).

## Deploy

Use Node.js 22 or later. Run these commands from this directory.

```sh
npm ci
npx wrangler login
npm run deploy
openssl rand -hex 32
npx wrangler secret put PREVIEW_TOKEN
```

Paste the generated token into the Wrangler secret prompt. The Worker URL is printed during deployment. The editing route starts disabled and becomes available when the token is set. The AI binding uses the Cloudflare account that owns the Worker.

## Try an edit

The input is JPEG, even when the original iPhone photo is HEIC. Keep the longest edge at **511 pixels or fewer** so both edges are strictly below Cloudflare's documented 512-pixel reference-image limit. Preserve the photo's aspect ratio and orientation. Keep the full-resolution original on the device.

```sh
magick room.heic -auto-orient -resize '511x511>' -strip -quality 85 room.jpg
```

Set `WORKER_URL` to the HTTPS URL Wrangler printed and `PREVIEW_TOKEN` to your generated token in your local shell.

```sh
curl --fail-with-body "$WORKER_URL/health"

curl --fail-with-body "$WORKER_URL/v1/makeover" \
  -H "Authorization: Bearer $PREVIEW_TOKEN" \
  -F 'image=@room.jpg;type=image/jpeg' \
  -F 'prompt=Move the existing coffee table closer to the sofa.' \
  -o result.json

python3 - <<'PY'
import base64
import json
from pathlib import Path

image = base64.b64decode(json.loads(Path("result.json").read_text())["imageBase64"])
extension = "png" if image.startswith(bytes.fromhex("89504e470d0a1a0a")) else "jpg"
Path(f"makeover.{extension}").write_bytes(image)
PY
```

## Connect the iPhone

The [Swift client](../RoomMakeover/Features/CloudflarePreview/RoomMakeoverClient.swift) is part of the Debug app target. Set `ROOM_MAKEOVER_PREVIEW_TOKEN` in the local Xcode Run scheme to the same value as the Worker's `PREVIEW_TOKEN`. The client prepares an orientation-correct JPEG with a longest edge of 511 pixels and returns the edited image bytes. In a Debug build launched from Xcode, select a living-room photo and tap **Generate edited preview** on the usable-room result. The app sends the resized photo after that tap and displays the returned image beneath the original. Choose another photo to clear the preview.

The preview token is intended for private testing. Use per-user authentication and quotas before distributing a build. Generate one result per request. The output is sized to the room photo's orientation with a longest edge of 1024 pixels.

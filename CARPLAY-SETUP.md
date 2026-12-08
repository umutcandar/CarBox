# CarBox CarPlay verification plan

1. Run `bash tools/preflight.sh` on the MacBook. Send the first build error if it fails.
2. On an iPhone, verify direct HTTPS MP4/HLS playback in the native player. A YouTube webpage URL is **not** a direct media URL.
3. Check Apple Developer account for explicit CarPlay video entitlement approval. Do not hand-add an unapproved entitlement; provisioning must contain it.
4. Confirm the installed Xcode SDK actually contains the exact CarPlay video API names. The experimental delegate in `CarPlay-Integration/` is **not** included in the app target and may need adaptation to the installed SDK.
5. Check whether the 2025 Opel Corsa head unit actually supports CarPlay video. Wireless CarPlay for maps/audio does not imply video support.
6. Only after entitlement + SDK + vehicle support are confirmed, configure the supported scene and playback path; test parked only.

**Current limits:** The iPhone player is implemented but not compiled on Xcode or tested on hardware. The CarPlay folder is an experimental integration sketch, not a verified or working CarPlay video feature. AirPlay route selection is not equivalent to CarPlay video support.

# Reddit RU · R3

Experimental iOS translation module changes for [RedditRuTranslateBark](https://github.com/klanva/RedditRuTranslateBark/tree/c63ab36e3da3ee59dae4aae9077248e2f77e6fac). No Reddit app, signing material or account data is stored here.

- Apple fast translation, Apple Intelligence preference (iOS 26.4+, system fallback possible), Google ML Kit Translate (download Russian model over Wi-Fi first).
- Independent caches. Switch in the three-finger settings panel, then reopen the same post to compare.
- Coalesced UIKit layout invalidation for translated rows. Requires verification on device, especially for manually sized cells.
- Translation only. Omit the upstream notification relay and inbox integration.

Build with the macOS workflow. Its artifact is a translation module and required model resources, not an installable application. Google ML Kit is subject to its own terms. No cloud translation endpoint or user API key is used.

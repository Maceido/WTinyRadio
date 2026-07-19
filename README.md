# WTinyRadio for iPhone

Native SwiftUI listener app for WTinyRadio. It uses the same public stream and Cloudflare API as the website.

## Generate and build

```bash
xcodegen generate
xcodebuild -project WTinyRadio.xcodeproj -scheme WTinyRadio -sdk iphonesimulator -configuration Debug build CODE_SIGNING_ALLOWED=NO
```

Open `WTinyRadio.xcodeproj` in Xcode to choose a signing team and run on an iPhone.


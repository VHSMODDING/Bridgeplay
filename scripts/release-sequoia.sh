#!/bin/sh
# Publish out/Bridgeplay.app (make app) as the latest release of Bridgeplay for Sequoia
# (VHSMODDING/Bridgeplay-for-Sequoia), which is what the app's updater reads
# (SUFeedURL in app/Info.plist).
#
#   scripts/release-sequoia.sh [--dry-run] ["release notes"]
#
# The app is signed ad hoc, as scripts/build-local.sh leaves it: this fork has no Developer ID,
# so it is not notarized. The release carries:
#   Bridgeplay.zip                 the update Sparkle downloads, signed with the EdDSA key
#   appcast.xml                    the feed, signed with the same key
#   Bridgeplay-for-Sequoia.dmg     the download for a first install
# The key is the one in this Mac's login keychain (generate_keys); app/Info.plist's
# SUPublicEDKey must be its public half. The tag is v<version>-sequoia.<build>.
# --dry-run writes everything to out/sequoia/ and publishes nothing.

set -eu

repo=$(cd "$(dirname "$0")/.." && pwd)
cd "$repo"

slug=VHSMODDING/Bridgeplay-for-Sequoia
app=${APP:-out/Bridgeplay.app}
out=out/sequoia
sparkle=app/.build/artifacts/sparkle/Sparkle/bin
ns=https://bridgeplay.dev/ns/appcast/1
gh=${GH:-gh}

die() { echo "==> $*" >&2; exit 1; }

dry_run=0
if [ "${1:-}" = --dry-run ]; then dry_run=1; shift; fi
notes=${1:-}

[ -d "$app" ] || die "no $app; run scripts/build-local.sh first"
[ -x "$sparkle/generate_appcast" ] || die "no Sparkle tools at $sparkle"
plist=$app/Contents/Info.plist
version=$(plutil -extract CFBundleShortVersionString raw "$plist")
build=$(plutil -extract CFBundleVersion raw "$plist")
min_macos=$(plutil -extract LSMinimumSystemVersion raw "$plist")
feed=$(plutil -extract SUFeedURL raw "$plist")
public=$(plutil -extract SUPublicEDKey raw "$plist")
tag=v$version-sequoia.$build

case "$feed" in "https://github.com/$slug/"*) ;; *) die "SUFeedURL is $feed, not this fork's" ;; esac
[ "$min_macos" = 15.0 ] || die "LSMinimumSystemVersion is $min_macos, not 15.0"
[ "$("$sparkle/generate_keys" -p 2>/dev/null)" = "$public" ] \
	|| die "the keychain's Sparkle key is not SUPublicEDKey ($public)"
codesign --verify --strict --deep "$app" || die "$app does not verify"
[ -n "$notes" ] || notes="Bridgeplay for Sequoia $version (build $build)."

rm -rf "$out"
mkdir -p "$out/feed"
staging=$(mktemp -d)
trap 'rm -rf "$staging"' EXIT

echo "==> Bridgeplay for Sequoia $version ($build), tag $tag"
ditto "$app" "$staging/Bridgeplay.app"
ditto -c -k --keepParent "$staging/Bridgeplay.app" "$out/feed/Bridgeplay.zip"
printf '%s\n' "$notes" >"$out/feed/Bridgeplay.txt"
"$sparkle/generate_appcast" --embed-release-notes --maximum-versions 1 \
	--download-url-prefix "https://github.com/$slug/releases/download/$tag/" "$out/feed" >/dev/null
rm -f "$out/feed/Bridgeplay.txt"
appcast=$out/feed/appcast.xml
grep -q "<sparkle:minimumSystemVersion>$min_macos<" "$appcast" || die "$appcast does not ask for macOS $min_macos"
grep -q "<sparkle:version>$build</sparkle:version>" "$appcast" || die "$appcast does not carry build $build"
grep -q 'sparkle:edSignature="' "$appcast" || die "$appcast has no edSignature"
grep -q "url=\"https://github.com/$slug/releases/download/$tag/Bridgeplay.zip\"" "$appcast" \
	|| die "$appcast does not point at $tag/Bridgeplay.zip"

# The same empty containsBetas element Bridgeplay's stable feed carries, then the feed signature.
last=$(grep -n '^[[:space:]]*</item>[[:space:]]*$' "$appcast" | tail -n 1 | cut -d: -f1)
awk -v last="$last" -v ns="$ns" '
	!done_ns && /^<rss / { sub(/^<rss /, "<rss xmlns:bridgeplay=\"" ns "\" "); done_ns = 1 }
	NR == last { indent = $0; sub(/<.*/, "", indent); print indent "    <bridgeplay:containsBetas></bridgeplay:containsBetas>" }
	{ print }' "$appcast" >"$appcast.tmp" && mv "$appcast.tmp" "$appcast"
"$sparkle/sign_update" "$appcast" >/dev/null || die "could not sign $appcast"
"$sparkle/sign_update" --verify "$appcast" >/dev/null 2>&1 || die "$appcast signature does not verify"

dmgroot=$staging/dmg
mkdir -p "$dmgroot"
ditto "$app" "$dmgroot/Bridgeplay.app"
ln -s /Applications "$dmgroot/Applications"
hdiutil create -quiet -volname "Bridgeplay for Sequoia" -srcfolder "$dmgroot" -fs HFS+ -format UDZO \
	"$out/Bridgeplay-for-Sequoia.dmg"

cp "$out/feed/Bridgeplay.zip" "$out/feed/appcast.xml" "$out/"
( cd "$out" && shasum -a 256 Bridgeplay.zip appcast.xml Bridgeplay-for-Sequoia.dmg )

if [ "$dry_run" -eq 1 ]; then
	echo "==> dry run: nothing published, files in $out"
	exit 0
fi

body=$(printf '%s\n\n%s\n\n%s\n' "$notes" \
	"Download Bridgeplay-for-Sequoia.dmg, open it and drag Bridgeplay into Applications. The app is not notarized: the first time, right-click it in Applications and choose Open, or run xattr -dr com.apple.quarantine /Applications/Bridgeplay.app" \
	"Needs an Apple Silicon Mac with macOS 15 Sequoia or later. Installed copies update themselves from this release.")
"$gh" release create "$tag" -R "$slug" --target main --title "Bridgeplay for Sequoia $version" \
	--notes "$body" --latest \
	"$out/Bridgeplay-for-Sequoia.dmg" "$out/Bridgeplay.zip" "$out/appcast.xml"
echo "==> published https://github.com/$slug/releases/tag/$tag"

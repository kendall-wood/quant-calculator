#!/bin/zsh
# ./release.sh 1.0.1  — bump version, build + notarize the Mac zip, tag, push.
# GitHub builds the Windows installer from the tag; the Mac zip is uploaded here.
set -e
cd "$(dirname "$0")"
V=${1:?usage: ./release.sh <version>}
sed -i '' "s/\"version\": \"[^\"]*\"/\"version\": \"$V\"/" windows/src-tauri/tauri.conf.json windows/package.json
perl -0pi -e "s/^version = \".*?\"/version = \"$V\"/m" windows/src-tauri/Cargo.toml
cp calc.html site/calc.html
./mac/build.sh dist
git add -A && git commit -qm "v$V" && git tag "v$V" && git push -q && git push -q --tags
gh release create "v$V" --title "v$V" --notes "Download from the website, or grab the file for your computer below." 2>/dev/null || true
gh release upload "v$V" dist/Quant-Calculator-Mac.zip --clobber
echo "Release v$V: Mac uploaded; Windows is building on GitHub Actions."
# Download page (vercel.app alias must be re-pointed on each deploy)
(cd site && URL=$(vercel deploy --prod --yes 2>/dev/null | grep -o 'https://[^ ]*vercel.app' | head -1) && vercel alias set "$URL" gre-quant-calculator.vercel.app >/dev/null && echo "Site: https://gre-quant-calculator.vercel.app")

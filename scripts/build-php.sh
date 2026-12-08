#!/usr/bin/env bash
# Builds the Hostinger (PHP + MySQL) package: dist/hostinger/ and dist/finsang-hostinger.zip
set -euo pipefail
cd "$(dirname "$0")/.."
rm -rf dist/hostinger && mkdir -p dist/hostinger
node scripts/seo-build.js
node scripts/seo-build.js
cp -R public/. dist/hostinger/
cp php/api.php php/install.php php/.htaccess dist/hostinger/
mkdir -p dist/hostinger/_app && cp -R php/_app/lib php/_app/seed php/_app/.htaccess php/_app/index.php dist/hostinger/_app/
mkdir -p dist/hostinger/_app/uploads && cp php/_app/.htaccess dist/hostinger/_app/uploads/.htaccess
cp public/img/logo.png dist/hostinger/favicon.ico
# cache-busting: every build gets new asset URLs, so browsers and the host's cache never serve an old stylesheet or script
V=$(date +%Y%m%d%H%M%S)
node -e "const fs=require('fs'),p=require('path'),v=process.argv[1];for(const f of fs.readdirSync('dist/hostinger').filter(x=>x.endsWith('.html'))){const q=p.join('dist/hostinger',f);fs.writeFileSync(q,fs.readFileSync(q,'utf8').replace(/((?:css|js)\/[\w.-]+\.(?:css|js))(\?v=\w+)?(?=[\"'])/g,'\$1?v='+v))}" "$V"
find dist/hostinger -name .DS_Store -delete
rm -f dist/finsang-hostinger.zip
(cd dist/hostinger && zip -qr ../finsang-hostinger.zip . -x '.DS_Store')
echo "Built dist/hostinger and dist/finsang-hostinger.zip ($(du -h dist/finsang-hostinger.zip | cut -f1))"

/* Exports the website's built-in content (partners, About, FAQs, legal, contact, pricing...) for the Flutter app: app/assets/defaults.json */
const fs = require('fs'), path = require('path'), vm = require('vm');
const ctx = {}; ctx.window = ctx; vm.createContext(ctx);
vm.runInContext(fs.readFileSync(path.join(__dirname, '..', 'public', 'js', 'data.js'), 'utf8'), ctx);
const src = fs.readFileSync(path.join(__dirname, '..', 'public', 'js', 'pages-public.js'), 'utf8');
const a = src.indexOf('FS.CD=()=>({'), b = src.indexOf('\n});', a) + 4;
vm.runInContext('FS.ORGS0=FS.ORGS;' + src.slice(a, b), ctx);
const d = JSON.parse(JSON.stringify(ctx.FS.CD()));
const f1 = src.indexOf('const ph=', src.indexOf("FS.route('/founder'")), f2 = src.indexOf('\n FS.mountPublic(', f1);
vm.runInContext(src.slice(f1, f2) + ';FS.__founder={phases:ph,deliverables:dl,support:sup}', ctx);
d.founder = JSON.parse(JSON.stringify(ctx.FS.__founder));
fs.writeFileSync(path.join(__dirname, '..', 'app', 'assets', 'defaults.json'), JSON.stringify(d));
console.log(Object.keys(d).join(', '), '| partners:', d.partners.length, '| faqs:', d.faqs.length);

/* Router, layouts and shared actions */
window.A=window.A||{};
FS.ui={};FS.routes=[];
FS.route=(re,fn)=>FS.routes.push({re:new RegExp('^'+re+'$'),fn});
const $app=()=>document.getElementById('app');
const PUB=[['#/','Home'],['#/programs','Programs'],['#/about','About'],['#/partners','Partners'],['#/contact','Contact'],['#/faq','FAQ']];
FS.NAV={
 student:[['dashboard','🏠','Dashboard'],['profile','👤','My Profile'],['programs','🎓','My Programs'],['materials','📚','Learning Materials'],['videos','▶️','Video Learning'],['assessments','📝','Papers & Assessments'],['assignments','📤','Assignments'],['announcements','🔔','Announcements'],['certificates','🏅','Certificates'],['placement','💼','Placement']],
 admin:[['overview','📊','Overview'],['students','👥','Students & Applications'],['programs','🎓','Programs'],['content','🗂️','Learning Content'],['assessments','📝','Assessments'],['certificates','🏅','Certificates'],['placement','💼','Placement'],['announcements','📣','Announcements'],['staff','🏫','Staff & Roles'],['inbox','✉️','Messages'],['attendance','🕘','Attendance'],['website','🌐','Website Content'],['reports','📈','Reports & Analytics'],['settings','⚙️','Settings']],
 trainer:[['overview','🏠','Overview'],['students','👥','My Students'],['content','🗂️','Study Materials & Videos'],['assignments','📤','Assignments & Reviews'],['assessments','📝','Assessments'],['attendance','🗓️','Attendance']]
};
FS.logo=()=>`<a href="#/" class="logo"><img src="img/logo.png" alt="Finsang"></a>`;

FS.offerBar=()=>{let N={};try{N=FS.C().announcement;if(!N.enabled||!N.text||sessionStorage.getItem('fs_ann'))return ''}catch(e){return ''}
 return `<div class="annc" id="annc"><span>${E(FS.fx(N.text))}</span>${N.cta?`<a href="#" onclick="A.enroll();return false">${E(N.cta)}</a>`:''}<a href="#" class="ann2" onclick="A.leadModal();return false">Free counselling</a><button onclick="A.annClose()" aria-label="Close">×</button></div>`};
FS.mountPublic=(html,active)=>{
  const u=FS.user();
  $app().innerHTML=`<div id="sprog"></div>${FS.offerBar()}<header class="nav"><div class="wrap">${FS.logo()}<button class="burger" onclick="A.menu()" aria-label="Menu">☰</button>
  <nav class="nav-links" id="navl">${PUB.map(l=>l[0]==='#/programs'?`<div class="dd"><a href="#/programs" class="${active==='#/programs'?'on':''}">Programs <small>▾</small></a><div class="ddm mega"><div class="mg-l"><div class="mg-h">Choose your track</div><div class="mg-g">${FS.programs().map(p=>`<a href="#/programs/${p.id}"><i style="background:${p.color}">${p.icon}</i><span><b>${E(p.name)}</b><small>${p.months} months · ${E(p.mode)}</small></span></a>`).join('')}</div><a href="#/programs" class="all">View all programs →</a></div><div class="mg-r"><b>Not sure where to start?</b><p>Answer four quick questions and we will suggest the track that suits you.</p><button type="button" class="btn btn-p btn-sm" onclick="A.finder()">Take the track finder →</button><button type="button" class="btn btn-o btn-sm" onclick="A.leadModal()">Free counselling</button><small>One fee, all 5+ tracks: ${FS.priceHtml()}</small></div></div></div>`:`<a href="${l[0]}" class="${active===l[0]?'on':''}">${l[1]}</a>`).join('')}
  <a href="${u?FS.homeFor(u.role):'#/login'}">${u?'My Dashboard':'Login / Register'}</a>${u?'':`<a href="#/track" class="hide-md ${active==='#/track'?'on':''}">Track Application</a>`}
  <a href="#" onclick="A.enroll();return false" class="btn btn-p btn-sm" style="margin-left:6px">Enroll ${FS.priceHtml()}</a></nav></div></header>
  <main class="view">${html}</main>${footer()}`;
  if(FS.chrome)FS.chrome();
  FS.polishPub();
  if(FS.welcome)FS.welcome();
};
function footer(){const S=FS.state.site||{},org=String(FS.ORGS.finsang.name).replace(/\.+$/,''),yr=new Date().getFullYear();
 const ic={m:'<svg viewBox="0 0 24 24" width="18" height="18" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><rect x="3" y="5" width="18" height="14" rx="2"/><path d="m3 7 9 6 9-6"/></svg>',
  p:'<svg viewBox="0 0 24 24" width="18" height="18" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><path d="M22 16.9v3a2 2 0 0 1-2.2 2 19.8 19.8 0 0 1-8.6-3.1 19.5 19.5 0 0 1-6-6A19.8 19.8 0 0 1 2.1 4.2 2 2 0 0 1 4.1 2h3a2 2 0 0 1 2 1.7c.1 1 .4 1.9.7 2.8a2 2 0 0 1-.5 2.1L8.1 9.9a16 16 0 0 0 6 6l1.3-1.3a2 2 0 0 1 2.1-.4c.9.3 1.8.6 2.8.7a2 2 0 0 1 1.7 2z"/></svg>',
  a:'<svg viewBox="0 0 24 24" width="18" height="18" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><path d="M20 10c0 6-8 12-8 12S4 16 4 10a8 8 0 1 1 16 0z"/><circle cx="12" cy="10" r="3"/></svg>'};
 const row=(i,l,v)=>`<div class="ft-r"><i>${ic[i]}</i><div><small>${l}</small>${v}</div></div>`;
 const map='https://www.google.com/maps/search/?api=1&query='+encodeURIComponent(S.address||'');
 return `<footer class="ft"><div class="wrap">
 <div class="ft-top"><a class="ft-brand" href="#/"><img src="img/logo.png" alt="Finsang"><span><b>Finsang</b><small>360° Career Program</small></span></a>
  <p class="ft-about">${E(org)}. ${E(FS.C().footer.about)}</p>
  <div class="ft-cta"><a href="#" onclick="A.enroll();return false" class="btn btn-a">Apply now <span class="ar">→</span></a><a href="#/contact" class="btn btn-w">Contact us</a></div></div>
 <div class="ft-grid">
  <div class="ft-c"><h4>Contact us</h4>${S.email?row('m','Email',`<a href="mailto:${E(S.email)}">${E(S.email)}</a>`):''}${S.phone?row('p','Phone',`<a href="tel:${E(String(S.phone).replace(/[^\d+]/g,''))}">${E(S.phone)}</a>`):''}${S.address?row('a','Address',`<span>${E(S.address)}</span><a class="ft-map" href="${map}" target="_blank" rel="noopener">View on map ↗</a>`):''}</div>
  <div class="ft-c ft-l"><h4>Career tracks</h4>${FS.programs().map(p=>`<a href="#/programs/${p.id}">${E(p.name)}</a>`).join('')}</div>
  <div class="ft-c ft-l"><h4>Quick links</h4><a href="#/about">About us</a><a href="#/partners">Our partners</a><a href="#/founder">Founder Sprint</a><a href="#/track">Track application</a><a href="#/verify">Verify certificate</a><a href="#/faq">FAQs</a><a href="#/contact">Contact us</a><a href="#/login">Student / staff login</a></div>
  <div class="ft-c"><h4>Program partners</h4>${Object.keys(FS.ORGS).filter(k=>k!=='finsang').map(k=>`<div class="pf"><a href="#/partners" aria-label="${E(FS.ORGS[k].name)}">${FS.orgMark(k)}</a><span><a href="#/partners" class="pf-n"><b>${E(FS.ORGS[k].name)}</b></a>${E(FS.ORGS[k].role)}${FS.ORGS[k].web?`<a class="pf-w" href="${E(FS.ORGS[k].web)}" target="_blank" rel="noopener">🌐 ${E(FS.ORGS[k].web.replace(/^https?:\/\//,''))} ↗</a>`:''}</span></div>`).join('')}</div></div>
 <div class="ft-bot"><span>© ${yr} ${E(org)}. All rights reserved.</span><nav><a href="#/privacy">Privacy policy</a><a href="#/terms">Terms &amp; conditions</a></nav><span class="ft-note">Placement assistance is not a guarantee of employment.</span></div></div></footer>${FS.fab?FS.fab():''}`}

/* ---------- Portal shell (student / trainer / admin) ---------- */
FS.NAVG={student:[['Learn',['dashboard','profile','programs','materials','videos']],['Practice',['assessments','assignments']],['Stay updated',['announcements','certificates','placement']]],
 admin:[['Overview',['overview']],['People',['students','attendance','staff','inbox']],['Learning',['programs','content','assessments']],['Outcomes',['certificates','placement','announcements']],['Website',['website']],['Insights',['reports','settings']]],
 trainer:[['Teach',['overview','students','content']],['Evaluate',['assignments','assessments','attendance']]]};
FS.ROLE={student:'Student Portal',trainer:'Teacher Panel',admin:'Admin Console',hr:'HR Console'};
/* staff access: the panel an account uses, and which pages its role may open */
FS.panel=r=>r==='hr'?'admin':r;
FS.PAGEPERM={admin:{students:'students',programs:'programs',content:'programs',assessments:'assessments',certificates:'certificates',placement:'placement',announcements:'announcements',inbox:'inbox',attendance:'attendance',reports:'reports',settings:'settings',website:'website'},
 trainer:{students:'students',content:'content',assignments:'assignments',assessments:'assessments',attendance:'attendance'}};
FS.canPage=(panel,pg)=>{const u=FS.user();if(!u||panel==='student'||u.role==='admin'||pg==='overview')return true;
 if(pg==='staff')return false;const k=(FS.PAGEPERM[panel]||{})[pg];const p=u.perms||[];return !!k&&(p.includes('*')||p.includes(k))};
FS.counts=role=>{const S=FS.state,u=FS.user(),o={};
 if(role==='admin'){o.students=S.applications.filter(a=>['Pending','Under Review'].includes(a.status)).length;o.inbox=S.messages.filter(m=>!m.read).length;o.assessments=S.submissions.filter(s=>s.status==='Submitted').length;o.certificates=S.certReq.length}
 else if(role==='trainer'){o.assignments=S.submissions.filter(s=>s.status==='Submitted'&&(u.programs||[]).includes(s.pid)).length}
 else{const me=FS.studentRec(u.email);if(me&&FS.assignments)o.assignments=FS.assignments(me.program).filter(a=>['Pending','Overdue'].includes(FS.aStatus(me.email,a))).length}
 return o};
FS.notes=role=>{const S=FS.state,u=FS.user(),n=[];
 if(role==='admin'){S.applications.filter(a=>['Pending','Under Review'].includes(a.status)).slice(0,4).forEach(a=>n.push(['📥','New application: '+a.name,FS.pname(a.program),'#/admin/students',a.date]));
  S.messages.filter(m=>!m.read).slice(0,3).forEach(m=>n.push(['✉️','Message from '+m.name,String(m.message).slice(0,70),'#/admin/inbox',m.date]));
  const sb=S.submissions.filter(s=>s.status==='Submitted').length;if(sb)n.push(['📝',sb+' submission'+(sb>1?'s':'')+' to evaluate','','#/admin/assessments']);
  if(S.certReq.length)n.push(['🏅',S.certReq.length+' certificate request'+(S.certReq.length>1?'s':''),'','#/admin/certificates'])}
 else if(role==='trainer'){S.submissions.filter(s=>s.status==='Submitted'&&(u.programs||[]).includes(s.pid)).slice(0,5).forEach(s=>n.push(['📝',s.name+' submitted work',s.title,'#/trainer/assignments',s.date]));
  S.students.filter(s=>FS.progressOf(s)<50||s.attendance<75).slice(0,3).forEach(s=>n.push(['⚠️',s.name+' needs attention','Progress '+FS.progressOf(s)+'% · Attendance '+s.attendance+'%','#/trainer/students']))}
 else{const me=FS.studentRec(u.email);if(me){FS.assignments(me.program).filter(a=>['Pending','Overdue'].includes(FS.aStatus(me.email,a))).slice(0,3).forEach(a=>n.push([a.due<FS.day(0)?'⏰':'📤',a.title,(a.due<FS.day(0)?'Overdue · was due ':'Due ')+FS.fmt(a.due),'#/student/assignments']));
  S.announcements.filter(a=>a.prog==='all'||a.prog===me.program).slice(0,3).forEach(a=>n.push(['🔔',a.title,a.type,'#/student/announcements',a.date]));
  if(FS.certOf&&FS.certOf(me.email))n.push(['🏅','Your certificate is ready','Download from Certificates','#/student/certificates'])}}
 return n};
const initials=n=>String(n||'?').trim().split(/\s+/).slice(0,2).map(w=>w[0]).join('').toUpperCase();
FS.mountPortal=(role,page,title,html)=>{
  const u=FS.user(),nav=FS.NAV[role].filter(n=>FS.canPage(role,n[0])),cnt=FS.counts(role),notes=FS.notes(role),byId=Object.fromEntries(nav.map(n=>[n[0],n]));
  let col='';try{col=localStorage.getItem('fs_col')==='1'?' col':''}catch(e){}
  const link=id=>{const n=byId[id];if(!n)return'';return `<a href="#/${role}/${n[0]}" class="${page===n[0]?'on':''}" onclick="A.sb(0)" title="${n[2]}"><span>${n[1]}</span><em>${n[2]}</em>${cnt[id]?`<b class="nb">${cnt[id]}</b>`:''}</a>`};
  const unreadN=notes.length;
  $app().innerHTML=`<div id="sprog"></div><div class="portal${col}" id="portal"><aside class="sb" id="sb"><a href="#/" class="logo"><img src="img/logo.png" alt="Finsang"></a>
  <span class="role-pill">${FS.ROLE[u.role]||FS.ROLE[role]}</span>
  <nav>${FS.NAVG[role].map(g=>{const l=g[1].map(link).join('');return l?`<div class="sg">${g[0]}</div>${l}`:''}).join('')}</nav>
  <div class="sbf"><a href="#/"><span>🌐</span><em>Public website</em></a><button class="colbtn" onclick="A.col()" title="Collapse sidebar"><span>‹</span><em>Collapse</em></button>
  <div class="uc"><div class="av">${E(initials(u.name))}</div><div><b>${E(u.name)}</b><small>${E(u.email)}</small></div></div></div></aside>
  <div class="pmain"><div class="ptop"><button class="msb" onclick="A.sb()" aria-label="Menu">☰</button>
   <div class="ttl"><div class="crumb2">${FS.ROLE[u.role]||FS.ROLE[role]} <i>/</i> ${E(title)}</div><h2>${E(title)}</h2></div>
   <div class="sp">${role==='student'?`<select class="sw" onchange="A.switchProg(this.value)" title="Open a track">${FS.programs().map(p=>`<option value="${p.id}" ${FS.studentRec(u.email)&&FS.studentRec(u.email).program===p.id?'selected':''}>${FS.esc(p.name)}</option>`).join('')}</select>`:''}
   <button class="tb-search" onclick="A.pal()"><span>🔍</span><em>Search</em><kbd>⌘K</kbd></button>
   <div class="tb-wrap"><button class="tb-btn" onclick="A.drop('np',event)" aria-label="Notifications">🔔${unreadN?`<b class="bdg">${unreadN}</b>`:''}</button>
    <div class="drop" id="np"><div class="dh"><b>Notifications</b><span class="hint">${unreadN} item${unreadN===1?'':'s'}</span></div>${notes.map(n=>`<a class="di" href="${n[3]}"><i>${n[0]}</i><div><b>${E(n[1])}</b>${n[2]?`<small>${E(n[2])}</small>`:''}</div>${n[4]?`<time>${FS.fmt(n[4])}</time>`:''}</a>`).join('')||'<div class="empty" style="padding:26px">You are all caught up ✨</div>'}</div></div>
   <div class="tb-wrap"><button class="avatar" onclick="A.drop('um',event)" aria-label="Account">${E(initials(u.name))}</button>
    <div class="drop sm" id="um"><div class="dh"><div><b>${E(u.name)}</b><small>${E(u.email)}</small></div></div><a class="di" href="#/"><i>🌐</i><div><b>Public website</b></div></a><a class="di" href="#" onclick="A.pwForm();return false"><i>🔑</i><div><b>Change password</b></div></a><a class="di" href="#" onclick="A.logout();return false"><i>🚪</i><div><b>Log out</b></div></a></div></div></div></div>
  ${role==='student'&&page!=='profile'?FS.profileBar():''}<div class="pbody view">${(role==='student'&&page==='dashboard')?FS.checkinCard():''}${html}</div></div></div>`;
  FS.polish();
};
FS.profileBar=()=>{const me=FS.studentRec(FS.user().email);if(!me)return'';let hid=false;try{hid=sessionStorage.getItem('fs_pbar')==='1'}catch(e){}
 const i=FS.profileInfo(me);if(hid&&!i.rejected)return'';if(i.complete&&!i.rejected)return'';
 const msg=i.rejected?`<b>${i.rejected} document${i.rejected>1?'s were':' was'} rejected.</b> Open My Profile to see why and upload a corrected copy.`:`<b>Complete your profile</b> <span class="pb-s">${i.pct}% done. Still needed: ${i.missing.join(', ')}.</span>`;
 return `<div class="pbar ${i.rejected?'bad':''}" role="status"><div class="pb-m"><span class="pb-i">${i.rejected?'⚠️':'👤'}</span><div>${msg}</div></div>${i.rejected?'':`<div class="pb-p"><i style="width:${i.pct}%"></i></div>`}<a class="btn btn-a btn-sm" href="#/student/profile">${i.rejected?'Fix documents':'Complete profile'} <span class="ar">→</span></a><button class="pb-x" onclick="A.pbarHide()" aria-label="Hide for now">×</button></div>`};
A.pbarHide=()=>{try{sessionStorage.setItem('fs_pbar','1')}catch(e){}const b=document.querySelector('.pbar');if(b)b.remove()};
A.col=()=>{const p=document.getElementById('portal');if(!p)return;p.classList.toggle('col');try{localStorage.setItem('fs_col',p.classList.contains('col')?'1':'0')}catch(e){}};
A.drop=(id,e)=>{e.stopPropagation();document.querySelectorAll('.drop.show').forEach(d=>{if(d.id!==id)d.classList.remove('show')});const d=document.getElementById(id);if(d)d.classList.toggle('show')};
document.addEventListener('click',e=>{if(!e.target.closest('.drop'))document.querySelectorAll('.drop.show').forEach(d=>d.classList.remove('show'));
 document.querySelectorAll('body>.amm.ported').forEach(m=>{if(!m.contains(e.target)||e.target.closest('button'))setTimeout(()=>m.remove(),0)})});
/* command palette */
FS.palItems=()=>{const u=FS.user(),role=u&&FS.panel(u.role);if(!role||!FS.NAV[role])return[];const S=FS.state,o=[];
 FS.NAV[role].filter(n=>FS.canPage(role,n[0])).forEach(n=>o.push([n[1],n[2],'Go to page','#/'+role+'/'+n[0]]));
 if(role==='admin'){S.students.forEach(s=>o.push(['👤',s.name,'Student · '+s.email,'#/admin/students']));S.applications.forEach(a=>o.push(['📥',a.name,'Application · '+a.id,'#/admin/students']));S.programs.forEach(p=>o.push([p.icon,p.name,'Program','#/admin/programs']))}
 if(role==='trainer')FS.myStudents().forEach(s=>o.push(['👤',s.name,'Student · '+s.email,'#/trainer/students']));
 if(role==='student'){const me=FS.studentRec(u.email);if(me)FS.videos(me.program).forEach(v=>o.push(['▶️',v.title,'Video lesson','#/student/videos?v='+v.id]));FS.programs().forEach(p=>o.push([p.icon,p.name,'Program','#/student/programs']))}
 return o};
A.pal=()=>{FS.modal(`<div class="pal"><div class="pal-i"><span>🔍</span><input id="palq" placeholder="Search pages, students, programs…" autocomplete="off" oninput="A.palQ(this.value)" onkeydown="A.palK(event)"></div><div id="palr" class="pal-r"></div><div class="pal-f"><span><kbd>↑</kbd><kbd>↓</kbd> navigate</span><span><kbd>↵</kbd> open</span><span><kbd>esc</kbd> close</span></div></div>`);
 const m=document.querySelector('#modal .md');if(m)m.classList.add('palm');A.palQ('');setTimeout(()=>{const i=document.getElementById('palq');if(i)i.focus()},30)};
A.palQ=v=>{const q=String(v||'').toLowerCase().trim(),all=FS.palItems();const r=(q?all.filter(i=>(i[1]+' '+i[2]).toLowerCase().includes(q)):all.slice(0,9)).slice(0,9);FS.ui.palI=0;
 document.getElementById('palr').innerHTML=r.map((i,k)=>`<a class="pr ${k?'':'on'}" href="${i[3]}" onclick="FS.closeModal()"><i>${E(i[0])}</i><div><b>${E(i[1])}</b><small>${E(i[2])}</small></div><em>↵</em></a>`).join('')||'<div class="empty" style="padding:24px">No results</div>';FS.fixLinks(document.getElementById('palr'))};
A.palK=e=>{const rs=[...document.querySelectorAll('#palr .pr')];if(!rs.length)return;let i=FS.ui.palI||0;
 if(e.key==='ArrowDown'){i=(i+1)%rs.length}else if(e.key==='ArrowUp'){i=(i-1+rs.length)%rs.length}else if(e.key==='Enter'){e.preventDefault();rs[i].click();return}else return;
 e.preventDefault();rs.forEach((r,k)=>r.classList.toggle('on',k===i));FS.ui.palI=i;rs[i].scrollIntoView({block:'nearest'})};
document.addEventListener('keydown',e=>{if((e.ctrlKey||e.metaKey)&&e.key.toLowerCase()==='k'&&document.getElementById('portal')){e.preventDefault();A.pal()}});

/* ---------- animations shared by every page ---------- */
const countUp=el=>{const m=/^(\D*)(\d[\d,]*)(\D*)$/.exec(el.textContent.trim());if(!m)return;const to=+m[2].replace(/,/g,'');if(!(to>0)||to>1e7)return;const t0=performance.now();
 const step=t=>{const k=Math.min(1,(t-t0)/950);el.textContent=m[1]+Math.round(to*(1-Math.pow(1-k,3))).toLocaleString('en-IN')+m[3];if(k<1)requestAnimationFrame(step)};el.textContent=m[1]+'0'+m[3];requestAnimationFrame(step)};
FS.polish=()=>{const q=FS.quiet,idx=(sel,skipGrid)=>document.querySelectorAll(sel).forEach(p=>[...p.children].forEach((c,i)=>{c.style.setProperty('--i',Math.min(i,14));if(!q&&!(skipGrid&&c.classList.contains('grid')))c.classList.add('fx')}));
 idx('.pbody',true);idx('.pbody .grid');idx('.chart');idx('.tbl tbody');idx('.feed');idx('.hbars');
 if(!q)document.querySelectorAll('.pbody .stat b,.pbody .kpi b').forEach(countUp)};
FS.polishPub=()=>{if(FS.chatAuto&&document.querySelector('.fab'))FS.chatAuto();
 document.querySelectorAll('.view .ph>.wrap').forEach(w=>{if(w.querySelector('.crumbs,.crumb'))return;const h=w.querySelector('h1');if(!h)return;const n=document.createElement('nav');n.className='crumbs';n.innerHTML='<a href="#/">Home</a><i>/</i><span>'+h.textContent.replace(/</g,'&lt;')+'</span>';w.insertBefore(n,w.firstChild);FS.fixLinks(n)});
 if(document.querySelector('.hx2'))return;
 document.querySelectorAll('.view .sec>.wrap,.view .ph>.wrap').forEach(w=>{w.classList.add('rv');if(FS.quiet)w.classList.add('in')});
 document.querySelectorAll('.view .grid').forEach(g=>{g.classList.add('stg')});if(FS.reveal)FS.reveal()};

FS.guard=role=>{const u=FS.user();if(!u){FS.ui.after=null;FS.go('#/login?next='+encodeURIComponent(location.pathname.split('/').pop()+location.search));return false}if(FS.panel(u.role)!==role){FS.go(FS.homeFor(u.role));return false}return true};

/* ---- Multi-page URL scheme ----
   Code builds links as '#/path?query'; FS.toUrl turns them into real files:
   /programs/x -> program.html?id=x ; /student/videos -> student-videos.html ; /about -> about.html */
FS.toUrl=h=>{const raw=String(h).replace(/^#/,'')||'/';const i=raw.indexOf('?');const path=i<0?raw:raw.slice(0,i),q=i<0?'':raw.slice(i+1);let m,f;
 if(m=path.match(/^\/programs\/([\w-]+)$/))return '/programs/'+m[1]+(q?'?'+q:'');
 if(m=path.match(/^\/(student|admin|trainer)\/(\w+)$/))f=m[1]+'-'+m[2]+'.html';
 else if(path==='/')return '/'+(q?'?'+q:'');
 else return path+(q?'?'+q:'');
 return f+(q?'?'+q:'')};
FS.go=h=>{location.href=FS.toUrl(h)};
FS.fixLinks=(root)=>(root||document).querySelectorAll('a[href^="#/"]').forEach(a=>a.setAttribute('href',FS.toUrl(a.getAttribute('href'))));
FS.here=()=>{const q=new URLSearchParams(location.search);let pm=location.pathname.match(/^\/programs\/([\w-]+)\/?$/);if(pm)return['/programs/'+pm[1],q];const name=(location.pathname.split('/').pop()||'index.html').replace(/\.html$/,'');
 if(name==='index')return['/',q];if(name==='program')return['/programs/'+(q.get('id')||''),q];
 const m=name.match(/^(student|admin|trainer)-(\w+)$/);return m?['/'+m[1]+'/'+m[2],q]:['/'+name,q]};
FS.labelTables=()=>document.querySelectorAll('.tbl').forEach(t=>{const h=[...t.querySelectorAll('tr:first-child th')].map(x=>x.textContent.trim());t.querySelectorAll('tr').forEach(r=>[...r.children].forEach((c,i)=>{if(c.tagName==='TD'&&!c.hasAttribute('colspan'))c.setAttribute('data-label',h[i]||'')}))});
FS.render=(keepScroll)=>{FS.quiet=!!keepScroll;
  const [path,query]=FS.here();
  FS.closeModal();
  for(const r of FS.routes){const m=path.match(r.re);if(m){r.fn(m.slice(1),query);FS.fixLinks();FS.seoClient(path);FS.labelTables();if(!keepScroll)window.scrollTo(0,0);return}}
  FS.mountPublic(`<div class="sec"><div class="wrap empty"><h2>Page not found</h2><p style="margin:10px 0 20px">The page you requested does not exist.</p><a class="btn btn-p" href="#/">Go Home</a></div></div>`);FS.fixLinks();
};


/* SEO (client side): structured data that depends on admin-editable content (FAQs) — search engines render JS and read it */
FS.seoClient=path=>{try{let o=null;
 if(path==='/faq'&&FS.faqListF){const all=FS.faqListF().filter(f=>f[0]&&f[1]);if(all.length)o={'@context':'https://schema.org','@type':'FAQPage',mainEntity:all.slice(0,30).map(f=>({'@type':'Question',name:String(f[0]),acceptedAnswer:{'@type':'Answer',text:String(f[1])}}))}}
 let s=document.getElementById('ld-dyn');if(!o){if(s)s.remove();return}
 if(!s){s=document.createElement('script');s.type='application/ld+json';s.id='ld-dyn';document.head.appendChild(s)}s.textContent=JSON.stringify(o).replace(/</g,'\\u003c')}catch(e){}};

/* shared actions */
A.menu=()=>document.getElementById('navl').classList.toggle('open');
A.sb=v=>document.getElementById('sb').classList.toggle('open',v===0?false:undefined);
A.logout=async()=>{await FS.logout();FS.go('#/')};
A.set=(k,v)=>{FS.ui[k]=v;FS.render(true)};
A.go=id=>{const e=document.getElementById(id);if(e)e.scrollIntoView({behavior:'smooth',block:'start'});return false};
A.tabs=(key,items,cur)=>`<div class="tabs">${items.map(i=>`<button class="${(cur||items[0][0])===i[0]?'on':''}" onclick="A.set('${key}','${i[0]}')">${i[1]}</button>`).join('')}</div>`;
document.addEventListener('keydown',e=>{if(e.key==='Escape')FS.closeModal()});
window.addEventListener('DOMContentLoaded',()=>FS.boot().then(()=>FS.render()).catch(e=>{document.getElementById('app').innerHTML='<div style="padding:60px 20px;text-align:center;font-family:system-ui"><h2>Service unavailable</h2><p style="margin-top:10px">'+FS.esc(e.message)+'</p></div>'}));
A.enter=()=>FS.go('#/login');
A.enroll=(pid)=>{
  if(!FS.state.site.applicationsOpen){FS.modal(`<h3>Applications closed</h3><p>New applications are not being accepted right now. Please check back soon or <a href="#/contact">contact us</a>.</p><div class="row" style="margin-top:14px"><button class="btn btn-o" onclick="FS.closeModal()">Close</button></div>`);return}
  FS.modal(`<h3>Apply for the 360° Career Program</h3><div class="price" style="grid-template-columns:1fr;padding:18px;margin-bottom:14px"><div class="amt">${FS.priceHtml(1)}</div><p>One-time fee · all 5+ career tracks within 90 days · payable after your application is approved</p></div>${FS.applyForm(pid||'')}`,true)};
A.pwForm=()=>FS.modal(`<h3>Change password</h3><form onsubmit="return A.pwSave(event)"><div class="fg"><label>Current password</label><input name="c" type="password" required autocomplete="current-password"></div><div class="fg"><label>New password (min 8 characters)</label><input name="n" type="password" minlength="8" required autocomplete="new-password"></div><div class="row"><button class="btn btn-p">Update password</button><button type="button" class="btn btn-o" onclick="FS.closeModal()">Cancel</button></div></form>`);
A.pwSave=async e=>{e.preventDefault();try{await FS.api('POST','/api/password',{current:e.target.c.value,password:e.target.n.value});FS.closeModal();FS.toast('Password updated')}catch(x){FS.err(x)}return false};
A.switchProg=pid=>{const r=FS.studentRec(FS.user().email);if(r){r.program=pid;FS.save();FS.toast('Now viewing '+FS.pname(pid));FS.render(true)}};

/* ---------- links: make every in-app link work, including ones created after the page loads ---------- */
/* 1) any "#/page" link (also added later: results, errors, pop-ups, chat) opens the real page */
document.addEventListener('click',e=>{const a=e.target.closest&&e.target.closest('a[href^="#/"]');if(!a||e.defaultPrevented)return;
 if(e.metaKey||e.ctrlKey||e.shiftKey||e.altKey||e.button>0)return; // let "open in new tab" use the converted href below
 e.preventDefault();FS.go(a.getAttribute('href'))});
/* 2) rewrite those links to real URLs as they appear (right-click / open in new tab / copy link then work) */
new MutationObserver(m=>{for(const x of m)for(const n of x.addedNodes)if(n.nodeType===1){if(n.matches&&n.matches('a[href^="#/"]'))n.setAttribute('href',FS.toUrl(n.getAttribute('href')));FS.fixLinks(n)}}).observe(document.documentElement,{childList:true,subtree:true});
/* 3) email and phone links: if no mail/phone app opens (common on desktops), copy the value and say so */
document.addEventListener('click',e=>{const a=e.target.closest&&e.target.closest('a[href^="mailto:"],a[href^="tel:"]');if(!a)return;
 const tel=a.getAttribute('href').startsWith('tel:'),v=a.getAttribute('href').replace(/^(mailto:|tel:)/,'').split('?')[0];
 setTimeout(()=>{if(document.hasFocus()&&!document.hidden){try{navigator.clipboard&&navigator.clipboard.writeText(v)}catch(x){}FS.toast((tel?'Phone number':'Email address')+' copied: '+v)}},1300)});

/* ---------- show / hide password toggle for every password field ---------- */
FS.eyes=(root)=>(root||document).querySelectorAll('input[type=password]:not([data-eye])').forEach(i=>{i.setAttribute('data-eye','1');
 const w=document.createElement('span');w.className='pw';i.parentNode.insertBefore(w,i);w.appendChild(i);
 const b=document.createElement('button');b.type='button';b.className='eye';b.setAttribute('aria-label','Show password');b.title='Show password';
 const ico=on=>on?'<svg viewBox="0 0 24 24" width="20" height="20" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><path d="M3 3l18 18M10.6 5.1A10.9 10.9 0 0 1 12 5c6 0 9.5 7 9.5 7a17 17 0 0 1-3.1 4M6.6 6.6C3.9 8.4 2.5 12 2.5 12S6 19 12 19c1.6 0 3-.4 4.200-1M9.900 9.900a3 3 0 0 0 4.200 4.200"/></svg>':'<svg viewBox="0 0 24 24" width="20" height="20" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><path d="M2.500 12S6 5 12 5s9.500 7 9.500 7-3.500 7-9.500 7S2.500 12 2.500 12z"/><circle cx="12" cy="12" r="3"/></svg>';
 b.innerHTML=ico(false);
 b.onclick=()=>{const show=i.type==='password';i.type=show?'text':'password';b.innerHTML=ico(show);b.setAttribute('aria-label',show?'Hide password':'Show password');b.title=show?'Hide password':'Show password'};
 w.appendChild(b)});
new MutationObserver(()=>FS.eyes()).observe(document.documentElement,{childList:true,subtree:true});

/* ---- attendance: check in / check out within the radius of the centre ---- */
FS.ist=iso=>iso?new Date(iso).toLocaleTimeString('en-IN',{timeZone:'Asia/Kolkata',hour:'2-digit',minute:'2-digit'}):'';
FS.istDay=()=>new Date().toLocaleDateString('en-CA',{timeZone:'Asia/Kolkata'});
FS.hoursText=r=>{if(!r||!r.inAt||!r.outAt)return '';const m=Math.max(0,Math.round((new Date(r.outAt)-new Date(r.inAt))/60000));return Math.floor(m/60)+'h '+String(m%60).padStart(2,'0')+'m'};
FS.checkinCard=()=>{const u=FS.user(),S=FS.state.site||{};if(!u)return '';
 const set=Number.isFinite(S.attLat)&&Number.isFinite(S.attLng),rad=S.attRadius||100,nm=S.attName||'the centre';
 const mine=(FS.state.checkins||[]).filter(r=>r.email===u.email).sort((a,b)=>a.date<b.date?1:-1),today=mine.find(r=>r.date===FS.istDay());
 const st=!set?'<span class="tag m">Not set up</span>':!today?'<span class="tag m">Not checked in</span>':today.outAt?'<span class="tag g">Day complete</span>':'<span class="tag a">Checked in</span>';
 const line=!set?'The attendance location has not been set yet. An admin can set it in Settings.':!today?`Be within ${rad} m of ${E(nm)}, then tap Check in.`:today.outAt?`In ${FS.ist(today.inAt)} · Out ${FS.ist(today.outAt)} · ${FS.hoursText(today)}`:`Checked in at ${FS.ist(today.inAt)}. Tap Check out when you leave.`;
 const done=set&&today&&today.outAt,mode=!set?'off':!today?'in':today.outAt?'done':'out';
 const btn=!set||done?'':!today?`<button class="ckx-btn in" id="cib" onclick="A.checkin('in')"><i>📍</i><b>Check in</b><small>Tap to start your day</small></button>`:`<button class="ckx-btn out" id="cib" onclick="A.checkin('out')"><i>🚪</i><b>Check out</b><small>Tap when you leave</small></button>`;
 const circle=done?`<div class="ckx-btn fin"><i>✓</i><b>Day complete</b><small>${FS.hoursText(today)} today</small></div>`:!set?`<div class="ckx-btn off"><i>⚙️</i><b>Not set up</b><small>Ask an admin</small></div>`:btn;
 const tl=`<div class="ckx-s"><div><small>Check in</small><b>${today?FS.ist(today.inAt):'--:--'}</b></div><div><small>Check out</small><b>${today&&today.outAt?FS.ist(today.outAt):'--:--'}</b></div><div><small>Hours</small><b>${today&&today.outAt?FS.hoursText(today):today?'running…':'--'}</b></div></div>`;
 return `<div class="ckx ${mode}"><div class="ckx-l"><small class="ckx-k">Attendance · ${new Date().toLocaleDateString('en-IN',{timeZone:'Asia/Kolkata',weekday:'long',day:'numeric',month:'short'})}</small><div class="ckx-t" id="ckclock">${new Date().toLocaleTimeString('en-IN',{timeZone:'Asia/Kolkata',hour:'2-digit',minute:'2-digit',second:'2-digit'})}</div>${st}<p>${line}</p><p class="ci-m" id="cim"></p></div><div class="ckx-c">${circle}</div>${tl}${mine.length?`<div class="ckx-h"><b>Recent days</b>${mine.slice(0,5).map(r=>`<span><em>${FS.fmt(r.date)}</em>${FS.ist(r.inAt)}${r.outAt?' → '+FS.ist(r.outAt)+' · '+FS.hoursText(r):' → …'}</span>`).join('')}</div>`:''}</div>`};
if(!window.__ckt){window.__ckt=setInterval(()=>{const e=document.getElementById('ckclock');if(e)e.textContent=new Date().toLocaleTimeString('en-IN',{timeZone:'Asia/Kolkata',hour:'2-digit',minute:'2-digit',second:'2-digit'})},1000)}
A.checkin=act=>{const b=document.getElementById('cib'),m=document.getElementById('cim');
 const say=(t,bad)=>{if(m){m.textContent=t;m.className='ci-m'+(bad?' bad':'')}};
 if(!navigator.geolocation){say('This browser cannot share your location. Try Chrome or Safari.',1);return}
 if(b){b.disabled=true;b.dataset.t=b.innerHTML;b.innerHTML='<i>⏳</i><b>Finding you…</b><small>Please wait</small>'}say('');
 navigator.geolocation.getCurrentPosition(async pos=>{
  try{const r=await FS.api('POST','/api/checkin',{action:act,lat:pos.coords.latitude,lng:pos.coords.longitude,accuracy:pos.coords.accuracy});
   const l=FS.state.checkins||(FS.state.checkins=[]),i=l.findIndex(x=>x.id===r.rec.id);if(i<0)l.push(r.rec);else l[i]=r.rec;
   FS.toast((act==='in'?'Checked in':'Checked out')+' · '+r.dist+' m from the centre');FS.render(true)}
  catch(e){say(e.message||'Could not record attendance.',1);if(b){b.disabled=false;b.innerHTML=b.dataset.t}}
 },err=>{say(err.code===1?'Location permission is blocked. Allow location for this site in your browser settings, then try again.':'Could not get your location. Move to an open area and try again.',1);if(b){b.disabled=false;b.innerHTML=b.dataset.t}},{enableHighAccuracy:true,timeout:20000,maximumAge:0})};

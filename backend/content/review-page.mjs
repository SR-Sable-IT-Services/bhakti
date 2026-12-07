// Single-page reviewer UI. All model text is inserted with textContent/value,
// never innerHTML, so draft text cannot inject markup.
export const REVIEW_PAGE = `<!doctype html>
<html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>Bhakti - forecast review</title>
<style>
body{font-family:system-ui,sans-serif;margin:0;display:flex;height:100vh;color:#222}
#side{width:260px;border-right:1px solid #ddd;overflow:auto;padding:12px;box-sizing:border-box}
#main{flex:1;overflow:auto;padding:16px;box-sizing:border-box}
.row{padding:8px;border-radius:6px;cursor:pointer;display:flex;justify-content:space-between}
.row:hover,.row.sel{background:#f2ece4}
.badge{font-size:12px;padding:2px 6px;border-radius:8px;background:#eee}
.approved{background:#cfe9cf}.rejected{background:#f3c9c9}.draft{background:#fbe9b7}
textarea,input{width:100%;box-sizing:border-box;font:inherit;padding:6px}
textarea{min-height:3.2em}label{display:block;font-size:12px;color:#666;margin-top:8px}
.cols{display:grid;grid-template-columns:1fr 1fr;gap:16px}
.err{color:#a00}.warn{color:#a60}pre{background:#f7f7f7;padding:8px;overflow:auto;font-size:12px}
button{padding:8px 14px;margin-right:8px;font:inherit}
</style></head><body>
<div id="side"><p><a id="kind" href="#"></a></p><label id="datelabel">Date</label><input id="date" type="date"><div id="list"></div></div>
<div id="main"><p>Pick a rashi.</p></div>
<script>
const FIELDS=['headline','overall','career','money','health','relations','luckyColour','luckyNumber','caution'];
let token=sessionStorage.getItem('token')||prompt('Review token');sessionStorage.setItem('token',token);
let reviewer=sessionStorage.getItem('reviewer')||prompt('Your name (recorded with each decision)');sessionStorage.setItem('reviewer',reviewer);
const $=(s)=>document.querySelector(s);
const el=(tag,props={},...kids)=>{const e=document.createElement(tag);Object.assign(e,props);kids.forEach(k=>e.append(k));return e};
async function api(method,path,body){
  const r=await fetch(path,{method,headers:{authorization:'Bearer '+token,'content-type':'application/json'},body:body?JSON.stringify(body):undefined});
  const j=await r.json();if(!r.ok)throw new Error(j.error||r.status);return j}
const WEEKLY=new URLSearchParams(location.search).get('kind')==='weekly';const API=WEEKLY?'/api/weekly':'/api';
$('#kind').textContent=WEEKLY?'Switch to daily review':'Switch to weekly review';$('#kind').href=WEEKLY?'/':'/?kind=weekly';
if(WEEKLY)$('#datelabel').textContent='Week starting (Monday)';
let current=null;
async function loadList(){
  const {entries}=await api('GET',API+'/entries?date='+$('#date').value);
  const list=$('#list');list.replaceChildren();
  if(!entries.length)list.append(el('p',{textContent:'No drafts for this date.'}));
  for(const e of entries){
    list.append(el('div',{className:'row'+(current&&current.rashi===e.rashi?' sel':''),onclick:()=>show(e)},
      el('span',{textContent:e.rashi}),el('span',{className:'badge '+e.status,textContent:e.status+(e.errors.length?' !':'')})))}}
function show(e){
  current=e;const m=$('#main');m.replaceChildren();
  m.append(el('h2',{textContent:e.rashi+' - '+e.date}),el('div',{textContent:'source: '+e.source+(e.reviewedBy?' | reviewed by '+e.reviewedBy:'')}));
  const f=e.facts;
  m.append(el('pre',{textContent:f.days?('Week '+f.weekStart+' to '+f.weekEnd+'\\nFavourable: '+f.favourableDays.join(', ')+'\\nChallenging: '+f.challengingDays.join(', ')+'\\nSpecials: '+f.specials.map(s=>s.weekday+' '+s.name).join('; ')):('Moon house '+f.moonHouseFromRashi+' ('+f.houseTheme+'), Chandra bala: '+f.chandraBala+'\\n'+f.weekday+', '+f.panchang.paksha+' '+f.panchang.tithi+', '+f.panchang.nakshatra+(f.panchang.specials.length?'\\nSpecials: '+f.panchang.specials.join(', '):''))}));
  e.errors.forEach(x=>m.append(el('div',{className:'err',textContent:'Error: '+x})));
  e.warnings.forEach(x=>m.append(el('div',{className:'warn',textContent:'Warning: '+x})));
  const cols=el('div',{className:'cols'});const inputs={};
  for(const lang of ['mr','en']){
    const col=el('div',{},el('h3',{textContent:lang==='mr'?'Marathi':'English'}));
    for(const k of FIELDS){
      const long=k!=='luckyNumber'&&k!=='luckyColour';
      const inp=el(long?'textarea':'input',{value:String((e.content[lang]||{})[k]??'')});
      inputs[lang+'.'+k]=inp;col.append(el('label',{textContent:k}),inp)}
    cols.append(col)}
  m.append(cols);
  const collect=()=>{const c={mr:{},en:{}};for(const lang of['mr','en'])for(const k of FIELDS){const v=inputs[lang+'.'+k].value;c[lang][k]=k==='luckyNumber'?Number(v):v}return c};
  const act=(label,fn)=>el('button',{textContent:label,onclick:async()=>{try{current=await fn();await loadList();show(current)}catch(x){alert(x.message)}}});
  const base=API+'/entries/'+e.date+'/'+e.rashi;
  m.append(el('p'),act('Save edits',()=>api('PUT',base,{content:collect(),reviewer})),
    act('Approve',async()=>{await api('PUT',base,{content:collect(),reviewer});return api('POST',base+'/approve',{reviewer})}),
    act('Reject',()=>api('POST',base+'/reject',{reviewer,reason:prompt('Reason?')||''})))}
$('#date').value=new Date().toISOString().slice(0,10);$('#date').onchange=()=>{current=null;loadList()};loadList();
</script></body></html>`;

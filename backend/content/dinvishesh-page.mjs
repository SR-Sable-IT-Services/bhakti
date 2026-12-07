// Reviewer UI for Dinvishesh candidates. Model/Wikipedia text is inserted with
// textContent/value only (never innerHTML).
export const DINVISHESH_PAGE = `<!doctype html>
<html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>Bhakti - Dinvishesh review</title>
<style>
body{font-family:system-ui,sans-serif;margin:0;padding:16px;color:#222;max-width:900px}
.item{border:1px solid #ddd;border-radius:8px;padding:10px;margin:10px 0}
.item.approved{border-color:#7bb77b}.item.rejected{opacity:.55}
textarea{width:100%;box-sizing:border-box;font:inherit;padding:6px;min-height:3em}
label{font-size:12px;color:#666}button{padding:6px 12px;margin-right:6px;font:inherit}
.meta{font-size:12px;color:#555;margin-bottom:6px}.badge{padding:1px 6px;border-radius:8px;background:#eee}
.approved .badge{background:#cfe9cf}.pending .badge{background:#fbe9b7}.rejected .badge{background:#f3c9c9}
</style></head><body>
<p><a href="/">Forecasts</a> | <b>Dinvishesh</b></p>
<label>Day (month-day) <input id="day" type="text" size="6" placeholder="MM-DD"></label>
<label><input id="hide" type="checkbox" checked> hide rejected</label>
<div id="list"></div>
<script>
let token=sessionStorage.getItem('token')||prompt('Review token');sessionStorage.setItem('token',token);
let reviewer=sessionStorage.getItem('reviewer')||prompt('Your name (recorded with each decision)');sessionStorage.setItem('reviewer',reviewer);
const $=(s)=>document.querySelector(s);
const el=(t,p={},...k)=>{const e=document.createElement(t);Object.assign(e,p);k.forEach(x=>e.append(x));return e};
async function api(method,path,body){
  const r=await fetch(path,{method,headers:{authorization:'Bearer '+token,'content-type':'application/json'},body:body?JSON.stringify(body):undefined});
  const j=await r.json();if(!r.ok)throw new Error(j.error||r.status);return j}
async function load(){
  const day=$('#day').value;if(!/^\\d\\d-\\d\\d$/.test(day))return;
  const d=await api('GET','/api/dinvishesh?day='+day);const list=$('#list');list.replaceChildren();
  const items=d.items.filter(i=>!($('#hide').checked&&i.status==='rejected'))
    .sort((a,b)=>(b.relevance||0)-(a.relevance||0));
  if(!items.length)list.append(el('p',{textContent:'No items for this day. Run ingest.mjs first.'}));
  for(const i of items){
    const mr=el('textarea',{value:(i.text&&i.text.mr)||''}),en=el('textarea',{value:(i.text&&i.text.en)||''});
    const year=el('input',{value:i.year??'',size:6});
    const box=el('div',{className:'item '+i.status},
      el('div',{className:'meta'},el('span',{className:'badge',textContent:i.status}),
        ' '+i.kind+' | '+i.origin+' | relevance '+(i.relevance||0)+(i.reviewedBy?' | by '+i.reviewedBy:'')+' | source: '+(i.source&&i.source.name||'?')+' '),
      el('label',{textContent:'Year '}),year,
      el('label',{textContent:'Marathi'}),mr,el('label',{textContent:'English (optional)'}),en);
    const base='/api/dinvishesh/'+day+'/'+i.id;
    const edit=()=>({text:Object.fromEntries([['mr',mr.value.trim()],['en',en.value.trim()]].filter(([,v])=>v)),year:year.value?Number(year.value):null,reviewer});
    const act=(label,fn)=>el('button',{textContent:label,onclick:async()=>{try{await fn();await load()}catch(x){alert(x.message)}}});
    box.append(el('p'),act('Save edits',()=>api('PUT',base,edit())),
      act('Approve',async()=>{await api('PUT',base,edit());await api('POST',base+'/approve',{reviewer})}),
      act('Reject',()=>api('POST',base+'/reject',{reviewer})));
    list.append(box)}}
$('#day').value=new Date().toISOString().slice(5,10);$('#day').onchange=load;$('#hide').onchange=load;load();
</script></body></html>`;

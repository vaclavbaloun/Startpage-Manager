'use strict';
const $=id=>document.getElementById(id), KEY='StartPageManager.v1';
const copy=x=>JSON.parse(JSON.stringify(x));
const uid=()=>Date.now().toString(36)+'-'+Math.random().toString(36).slice(2);
const colors=['#5865f2','#167d87','#7340a1','#b78230','#328a63','#b43965','#2463ba'];
function url(value){const u=new URL(value);if(!['http:','https:'].includes(u.protocol))throw Error('Zadej platnou adresu HTTP nebo HTTPS.');return u.href;}
function validate(d){if(!d||d.version!==1||!Array.isArray(d.pages)||!d.pages.length)throw Error('Neplatný formát zálohy.');const ids=new Set();for(const p of d.pages){if(typeof p.id!=='string'||ids.has(p.id)||typeof p.name!=='string'||!p.name.trim()||!Array.isArray(p.links))throw Error('Neplatná stránka.');ids.add(p.id);const ls=new Set();for(const l of p.links){if(typeof l.id!=='string'||ls.has(l.id)||typeof l.name!=='string'||!l.name.trim()||!['large','small'].includes(l.size)||typeof l.blank!=='boolean'||typeof l.url!=='string')throw Error('Neplatný odkaz.');url(l.url);ls.add(l.id);if(!/^#[0-9a-f]{6}$/i.test(l.accent))l.accent=colors[0];if(typeof l.symbol!=='string')l.symbol=l.name[0];}}return d;}
let data=copy(initialData), active=data.pages[0].id, editing=false, drag=null;
try{const raw=localStorage.getItem(KEY);if(raw)data=validate(JSON.parse(raw));active=data.pages[0].id;}catch(e){$('notice').textContent='Uložená konfigurace není dostupná. Zobrazuji výchozí stránku.';}
const page=()=>data.pages.find(p=>p.id===active)||data.pages[0];
function commit(next){try{localStorage.setItem(KEY,JSON.stringify(next));data=next;$('notice').textContent='';render();return true;}catch(e){$('notice').textContent='Změnu se nepodařilo uložit. Zkontroluj povolení místního úložiště prohlížeče.';return false;}}
function button(text,fn,title){const b=document.createElement('button');b.type='button';b.textContent=text;b.title=title||text;b.onclick=fn;return b;}
function el(tag,cls,text){const e=document.createElement(tag);if(cls)e.className=cls;if(text!==undefined)e.textContent=text;return e;}
function clearDrag(){drag=null;document.querySelectorAll('.dragging,.drop-target').forEach(e=>e.classList.remove('dragging','drop-target'));}
function moveLink(destId,targetId=null,after=false){
 if(!drag)return false;
 const sourceId=drag.pageId, linkId=drag.linkId, next=copy(data);
 const source=next.pages.find(x=>x.id===sourceId), dest=next.pages.find(x=>x.id===destId);
 if(!source||!dest)return false;
 const i=source.links.findIndex(x=>x.id===linkId);if(i<0)return false;
 const link=source.links[i];
 if(targetId===linkId&&source===dest)return false;
 if(targetId!==null){const target=dest.links.find(x=>x.id===targetId);if(!target||target.size!==link.size)return false;}
 if(source===dest&&targetId===null)return false;
 source.links.splice(i,1);
 const j=targetId===null?dest.links.length:dest.links.findIndex(x=>x.id===targetId)+(after?1:0);
 dest.links.splice(j,0,link);clearDrag();return commit(next);
}
function dropZone(node,allowed,drop){
 node.addEventListener('dragover',e=>{if(!drag||!allowed())return;e.preventDefault();e.dataTransfer.dropEffect='move';node.classList.add('drop-target');});
 node.addEventListener('dragleave',e=>{if(!e.relatedTarget||!node.contains(e.relatedTarget))node.classList.remove('drop-target');});
 node.addEventListener('drop',e=>{if(!drag||!allowed())return;e.preventDefault();e.stopPropagation();node.classList.remove('drop-target');drop(e);clearDrag();});
}
function render(){
 const p=page();active=p.id;$('pages').replaceChildren();
 for(const x of data.pages){const b=button(x.name,()=>{active=x.id;clearDrag();render();});b.classList.toggle('active',x.id===active);if(x.id===active)b.setAttribute('aria-current','page');
 dropZone(b,()=>drag.pageId!==x.id,()=>moveLink(x.id));$('pages').append(b);}
 $('pages').append(button('+ Nová stránka',()=>pageEditor(true)));$('pageTitle').textContent=p.name;$('editMode').textContent=editing?'Ukončit úpravy':'Upravit odkazy';$('links').classList.toggle('editing',editing);$('large').replaceChildren();$('small').replaceChildren();$('empty').hidden=!!p.links.length;
 for(const l of p.links){
 const entry=el('div','entry');const a=el('a','tile');a.href=l.url;a.title=l.url;a.target=l.blank?'_blank':'_self';a.rel='noopener noreferrer';a.style.setProperty('--accent',l.accent);const symbol=el('span','symbol',l.symbol);symbol.setAttribute('aria-hidden','true');a.append(symbol,el('span','name',l.name));entry.append(a);
 // The actual anchor is the drag source, not a non-draggable child inside a draggable parent.
 a.draggable=editing;
 if(editing){
 a.title='Přetáhni na odkaz stejné velikosti nebo na jinou stránku. Kliknutím upravíš odkaz.';
 a.onclick=e=>{e.preventDefault();if(!drag)linkEditor(l);};
 a.addEventListener('dragstart',e=>{clearDrag();drag={pageId:p.id,linkId:l.id,size:l.size};e.dataTransfer.effectAllowed='move';e.dataTransfer.setData('text/plain',l.id);entry.classList.add('dragging');});
 a.addEventListener('dragend',clearDrag);
 dropZone(entry,()=>drag.pageId===p.id&&drag.linkId!==l.id&&drag.size===l.size,e=>{const r=entry.getBoundingClientRect();moveLink(p.id,l.id,e.clientX>=r.left+r.width/2);});
 const t=el('div','tools');t.append(button('✎',()=>linkEditor(l),'Upravit odkaz'),button('×',()=>{if(confirm('Odstranit odkaz „'+l.name+'“?')){const n=copy(data),q=n.pages.find(x=>x.id===active);q.links=q.links.filter(x=>x.id!==l.id);commit(n);}},'Odstranit odkaz'));entry.append(t);
 }
 $(l.size).append(entry);
 }
}
let saveHandler=null;
function dialog(title,handler){$('dialogTitle').textContent=title;$('fields').replaceChildren();$('error').textContent='';saveHandler=handler;$('modal').showModal();}
function field(label,id,value,type='text'){const wrap=el('label',null,label),input=el('input');input.id=id;input.type=type;if(type==='checkbox')input.checked=value;else{input.value=value;input.required=true;}wrap.append(input);$('fields').append(wrap);return input;}
function select(label,id,options,value){const wrap=el('label',null,label),s=el('select');s.id=id;for(const [v,t] of options){const o=el('option',null,t);o.value=v;s.append(o);}s.value=value;wrap.append(s);$('fields').append(wrap);return s;}
function linkEditor(l){dialog(l?'Upravit odkaz':'Přidat nový odkaz',()=>{const name=$('linkName').value.trim();if(!name)throw Error('Vyplň název.');let address=$('linkUrl').value.trim();if(!/^[a-z][a-z0-9+.-]*:/i.test(address))address='https://'+address;url(address);const n=copy(data),p=n.pages.find(x=>x.id===active),dest=n.pages.find(x=>x.id===$('destination').value);const obj={id:l?l.id:uid(),name,url:address,size:$('linkSize').value,blank:$('linkBlank').checked,symbol:l?l.symbol:name[0].toUpperCase(),accent:l?l.accent:colors[p.links.length%colors.length]};if(l&&dest.id===p.id)p.links[p.links.findIndex(x=>x.id===l.id)]=obj;else{if(l)p.links=p.links.filter(x=>x.id!==l.id);dest.links.push(obj);}return commit(n);});field('Zobrazovaný název','linkName',l?.name||'');field('Adresa URL','linkUrl',l?.url||'');select('Velikost tlačítka','linkSize',[['small','Malé'],['large','Velké']],l?.size||'small');field('Otevřít v novém okně / kartě','linkBlank',l?.blank??true,'checkbox');select('Stránka','destination',data.pages.map(p=>[p.id,p.name]),active);}
function pageEditor(isNew){const p=page();dialog(isNew?'Nová stránka':'Správa stránky',()=>{const name=$('newName').value.trim();if(!name)throw Error('Vyplň název stránky.');const n=copy(data);if(n.pages.some(x=>x.name.toLowerCase()===name.toLowerCase()&&(isNew||x.id!==p.id)))throw Error('Stránka s tímto názvem již existuje.');if(isNew){const id=uid();n.pages.push({id,name,links:[]});if(commit(n)){active=id;render();return true;}return false;}n.pages.find(x=>x.id===p.id).name=name;return commit(n);});field('Název stránky','newName',isNew?'':p.name);if(!isNew){const actions=el('div','manageActions');for(const [text,delta] of [['Posunout doleva',-1],['Posunout doprava',1]])actions.append(button(text,()=>{const n=copy(data),i=n.pages.findIndex(x=>x.id===p.id),j=i+delta;if(j<0||j>=n.pages.length)return;[n.pages[i],n.pages[j]]=[n.pages[j],n.pages[i]];if(commit(n))$('modal').close();}));actions.append(button('Odstranit stránku',()=>{if(data.pages.length===1){$('error').textContent='Poslední stránku nelze odstranit.';return;}if(confirm('Odstranit stránku „'+p.name+'“ včetně všech '+p.links.length+' odkazů?')){const n=copy(data);n.pages=n.pages.filter(x=>x.id!==p.id);if(commit(n))$('modal').close();}}));$('fields').append(actions);}}
$('editor').onsubmit=e=>{e.preventDefault();try{if(saveHandler())$('modal').close();else $('error').textContent='Uložení selhalo.';}catch(err){$('error').textContent=err.message;}};$('cancel').onclick=()=>$('modal').close();$('add').onclick=()=>linkEditor();$('manage').onclick=()=>pageEditor(false);$('editMode').onclick=()=>{editing=!editing;render();};$('export').onclick=()=>{const u=URL.createObjectURL(new Blob([JSON.stringify(data,null,2)],{type:'application/json'}));const a=el('a');a.href=u;a.download='StartPageManager-zaloha.json';a.click();setTimeout(()=>URL.revokeObjectURL(u),1000);};$('import').onclick=()=>$('file').click();$('file').onchange=async()=>{try{const f=$('file').files[0];if(!f)return;const n=validate(JSON.parse(await f.text()));if(confirm('Nahradit všechny aktuální stránky a odkazy obsahem zálohy?')){if(commit(n)){active=n.pages[0].id;render();}}}catch(e){$('notice').textContent='Import se nezdařil: '+e.message;}finally{$('file').value='';}};
function clock(){const d=new Date();$('time').textContent=d.toLocaleTimeString('cs-CZ');$('date').textContent=d.toLocaleDateString('cs-CZ',{weekday:'long',day:'numeric',month:'numeric',year:'numeric'});}clock();setInterval(clock,1000);render();

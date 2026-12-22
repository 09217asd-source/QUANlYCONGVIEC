const fs=require('fs'),path=require('path');
const root='/Users/hidayapplestore/rose/quan-ly-du-an/PROJECTBASE/FE/wwwroot';
let src=fs.readFileSync(root+'/js/sb-sl-capnhatfile.js','utf8');
src=src.replace('w.SBSlCapNhatFile = {','w._t={moSo:moSo,docSheet:docSheet,docNangSuat:docNangSuat};w.SBSlCapNhatFile = {');
global.fetch=async()=>({text:async()=>fs.readFileSync(root+'/theme/plugins/jszip/jszip.min.js','utf8')});
const $={trim:s=>String(s).trim()}; const w={jQuery:$};
new Function('window','jQuery',src)(w,$);
const dir='/Users/hidayapplestore/Documents/mau/mau cham cong';
(async()=>{
 const out={};
 for (const fn of fs.readdirSync(dir).filter(f=>/\.xls[xm]$/i.test(f)&&!f.startsWith('._')).sort()) {
  try{
   const p=await w._t.moSo(fs.readFileSync(path.join(dir,fn)));
   const ns=await w._t.docSheet(p,'Nang suat'); const st=await w._t.docSheet(p,'Start');
   const f=w._t.docNangSuat(ns);
   const nd=[...new Set(f.dong.map(d=>d.ngay))].sort();
   // thông tin dự án trong sheet Start (vài ô đầu)
   const info={}; for(const k of Object.keys(st||{})) { const m=/^([A-Z]+)(\d+)$/.exec(k); if(+m[2]<=3 && typeof st[k]==='string') info[k]=st[k]; }
   const startNs={}; for(let k=1;k<=200;k++){const g=st['G'+(3+k)]; if(g==null&&st['G'+(4+k)]==null&&st['G'+(5+k)]==null) break; startNs[k]={ten:g,H:st['H'+(3+k)],J:st['J'+(3+k)],K:st['K'+(3+k)],L:st['L'+(3+k)]};}
   const startCv=[]; for(let r=4;r<=300;r++){const b=st['B'+r]; if(typeof b==='string'&&b.trim()) startCv.push({ten:b.trim(),C:st['C'+r],D:st['D'+r]});}
   out[fn.normalize('NFC')]={startNs,startCv,ngayFile:[f.ngayFile[0],f.ngayFile.at(-1)],ngayCoSo:[nd[0],nd.at(-1),nd.length],soNguoi:f.soNguoi,dong:f.dong.length,viec:[...new Set(f.dong.map(d=>d.viec))],info,data:f.dong};
   console.log(fn,'|',f.ngayFile[0],'→',f.ngayFile.at(-1),'| có số',nd[0],nd.at(-1),nd.length,'ngày | người',f.soNguoi,'| dòng',f.dong.length,'|',JSON.stringify(info).slice(0,200));
  }catch(e){console.log(fn,'LOI',e.message);}
 }
 fs.writeFileSync('slf_all.json',JSON.stringify(out));
})();

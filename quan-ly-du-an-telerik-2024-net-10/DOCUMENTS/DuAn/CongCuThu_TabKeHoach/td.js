const fs=require('fs');const lay=(f,moi)=>{const s=fs.readFileSync(f,'utf8');const cat=(n)=>{const i=s.indexOf('function '+n+'(');if(i<0)return'';let d=0,j=s.indexOf('{',i);for(let k=j;;k++){if(s[k]=='{')d++;if(s[k]=='}'&&--d==0)return s.slice(i,k+1)}};
 const hoa=(s.match(/(?:var |function )HOA\b[^\n]*/)||[''])[0];
 return new Function('st','tdTay',[cat('so'),'function HOA(v){return String(v||"").toUpperCase()}',cat('la'),cat('cuaCha'),cat('dlNhom'),cat('daLam'),cat('tienDo'),'return {tienDo,daLam:typeof daLam=="function"?daLam:x=>x.DaLam,la}'].join('\n'))};
const cu=lay('truoc.js'),moi=lay('/Users/hidayapplestore/rose/quan-ly-du-an/PROJECTBASE/FE/wwwroot/js/sb-duan-3tab.js');
for(const o of JSON.parse(fs.readFileSync('td.json'))){const chay=(f,d)=>{const st={dong:d};return f(st,()=>null)};
 const a=chay(cu,o.don),b=chay(moi,o.don);const lech=o.don.filter(x=>a.tienDo(x)!==b.tienDo(x)||x.DaLam!==b.daLam(x)).length;
 const ktra=(d)=>{const m=chay(moi,d),t={};d.forEach(x=>{if(x.ChaId){const k=x.CongViecId.toUpperCase();t[k]=(t[k]||0)+(m.daLam(x)||0)}});return Math.max(...Object.keys(o.tong).map(k=>Math.abs((t[k]||0)-o.tong[k])))};
 const c=chay(cu,o.lap),m=chay(moi,o.lap),td=(f,d)=>d.filter(x=>!x.ChaId).map(x=>x.TenGoi+' '+(f.tienDo(x)??0).toFixed(1));
 const tongCu=o.lap.filter(x=>x.ChaId).reduce((s,x)=>s+(x.DaLam||0),0),tongMoi=o.lap.filter(x=>x.ChaId).reduce((s,x)=>s+(m.daLam(x)||0),0),that=Object.values(o.tong).reduce((s,x)=>s+x,0);
 console.log(o.da.slice(0,8),'khong lap: dong doi =',lech,'/',o.don.length,'| lap: lech tong toi da',ktra(o.lap).toExponential(1),'| KL trong:',ktra(o.kho).toExponential(1),'\n  that',that,'cu',tongCu,'moi',tongMoi.toFixed(3),'\n  cu',td(c,o.lap).join(', '),'\n  moi',td(m,o.lap).join(', '));}
// 3000 dong
const d=[];for(let i=0;i<30;i++){d.push({Id:'h'+i});for(let j=0;j<10;j++)d.push({Id:i+'-'+j,ChaId:'h'+i,CongViecId:'c'+j,KhoiLuong:100,DaLam:500})}
const st={dong:d},f=moi(st,()=>null);let t=performance.now();d.forEach(x=>f.tienDo(x));console.log('330 dong ngoai ve:',(performance.now()-t).toFixed(0),'ms')

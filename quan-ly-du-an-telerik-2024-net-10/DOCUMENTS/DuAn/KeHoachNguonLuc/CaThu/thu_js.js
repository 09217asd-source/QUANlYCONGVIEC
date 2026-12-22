const t=require('../../../../PROJECTBASE/FE/wwwroot/js/sb-kh-nguonluc.js'),ca=require('./ca_congthuc.json');let s=0;
for(const [tab,dvt,kl,tg,dg,dv,m] of ca){const r=t.thanhTien(kl,tg,dg,t.donViTG(tab,dvt,dv));if(r!==m){s++;console.log('SAI',tab,dvt,kl,tg,dg,dv,m,r)}}
console.log('dat',ca.length-s,'sai',s);

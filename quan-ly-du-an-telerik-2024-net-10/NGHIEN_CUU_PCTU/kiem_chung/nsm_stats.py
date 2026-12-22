"""NC5. World means precede independent-world paired bootstrap. Seed 42."""
from pathlib import Path
import sys
import numpy as np
import pandas as pd
from scipy.stats import rankdata
OUT=Path('kiem_tra_v4/nhan_su_moi/data')
keys=['scenario','world','strategy','kl','variant']
main=['M1','M2','M3','M4']
detail=['M1','M1b','M2','M3','M4','jobs','hours','load','late','hard','unassigned','overloaded','lost_candidates']
old=['cv','max_over']
def read(f):return pd.read_csv(f,float_precision='round_trip',encoding='utf-8-sig')
def dump(frame,index):
 name='BANG-'+str(index) if isinstance(index,int) else index
 frame.to_csv(OUT/(name+'.csv'),index=False)
 frame.to_csv(OUT/(name+'_hien_thi.csv'),index=False,sep=';',decimal=',',float_format='%.4f' if index==27 else '%.3f',encoding='utf-8-sig')
def idx(r):return np.random.default_rng(42).integers(0,r,size=(100000,r))
def describe(data,cols,features):
 assert not data.duplicated(cols+['world']).any()
 result=[]
 for combo,d in data.sort_values('world').groupby(cols):
  assert len(d)==20,combo
  for metric in features:
   a=d[metric].dropna().to_numpy()
   result.append(dict(zip(cols,combo),metric=metric,R=len(a),mean=np.mean(a) if len(a) else np.nan,label='Mô tả',_x=a))
 for r in set(z['R'] for z in result)-{0}:
  m=[z for z in result if z['R']==r]
  # Multinomial counts are exactly the frequencies of the locked draws.
  weights=np.zeros((100000,r)); np.add.at(weights,(np.arange(100000)[:,None],idx(r)),1)
  for offset in range(0,len(m),40):
   sub=m[offset:offset+40]
   lower,upper=np.quantile(weights@np.array([z['_x'] for z in sub]).T/r,[.025,.975],axis=0)
   for i,z in enumerate(sub):z.update(lo=lower[i],hi=upper[i])
 return pd.DataFrame(result).drop(columns='_x')
def compare(w,t2):
 rows=[];deltas=[];bss=[]
 for tag in (['C-NM'] if t2 else 'ABC'):
  a=w[(w.scenario==tag)&(w.strategy=='CL8+')&(w.variant=='base')].set_index(['kl','world']).sort_index()
  for kl in (['KL1','KL3','KL4'] if t2 else ['KL1','KL2','KL4']):
   base=a.loc['KL0',main]
   value=a.loc[kl,main]
   dif=value-base
   assert len(dif)==20 and not dif.isna().any().any()
   deltas.append(dif.reset_index().assign(kl=kl,scenario=tag,strategy='CL8+',before='KL0',variant='base'))
   for metric in main:
    change=dif[metric].to_numpy()
    bs=change[idx(20)].mean(axis=1)
    bss.append(np.sort(bs))
    p=min(1.,2*(1+min(sum(bs<=0),sum(bs>=0)))/100001)
    rows.append(dict(scenario=tag,strategy='CL8+',kl=kl,metric=metric,base=base[metric].mean(),value=value[metric].mean(),
      delta=change.mean(),same=int(np.sum(change*np.sign(change.mean())>0)),p=p,R=20,
      zero=bool((base[metric]==0).all() and (value[metric]==0).all())))
 out=pd.DataFrame(rows)
 order=out.sort_values('p',kind='stable')
 adj=len(rows)+1-rankdata(order.p,method='min')
 out.loc[order.index,'p_holm']=np.minimum(1,np.maximum.accumulate(order.p.to_numpy()*adj))
 out.loc[order.index,'alpha']=.05/adj
 for i,row in out.iterrows():
  lo,hi,hl,hu=np.quantile(bss[i],[.025,.975,row.alpha/2,1-row.alpha/2])
  out.loc[i,['lo','hi','lo_holm','hi_holm']]=lo,hi,hl,hu
  strength=int(row.p_holm<=.05 and (hl>0 or hu<0))+int(row.same>=18)
  out.loc[i,'label']='Không khác biệt' if row.zero else ['Không có cơ sở','Gợi ý','Có cơ sở'][strength]
 return out,pd.concat(deltas)
def trajectory(m,folder):
 cur=read(folder/'curve.csv').rename(columns={'order':'ordinal'})
 week=read(folder/'weekly.csv')
 meta=m[m.variant=='base'][keys+['id','batch']]
 hist=cur.merge(meta,on='id')
 weekly=week.merge(meta,on='id')
 new=hist[hist.moi==1].copy()
 new['group']=pd.cut(new.ordinal,[0,5,10,20,np.inf],labels=['1-5','6-10','11-20','21+'])
 old_mae=hist[hist.moi==0].groupby(keys).error.mean().rename('old_mae')
 bins=new.groupby(keys+['group'],observed=True).error.mean().unstack().reindex(columns=['1-5','6-10','11-20','21+'])
 new=new.sort_values(keys+['person','ordinal'])
 new['moving']=new.groupby(keys+['person']).error.transform(lambda x:x.rolling(5).mean())
 new=new.join(old_mae,on=keys)
 crossed=new[new.moving<=new.old_mae*1.1].groupby(keys+['person']).ordinal.min().rename('first')
 first=weekly[keys+['person']].drop_duplicates().set_index(keys+['person']).join(crossed).reset_index()
 assert len(first)==24
 return pd.concat([old_mae,bins,first.assign(miss=first['first'].isna()).groupby(keys).miss.mean()],axis=1).reset_index(),first,weekly
def main_run(t2):
 war=[];fc=[];curves=[];threshold=[];weekly=[]
 for op in ([25,26] if t2 else [25]):
  for tag in 'ABC':
   for w in range(20):
    folder=Path(f'thuc_nghiem/EXP-{op}/{tag}{w:02}')
    m=read(folder/'metrics.csv')
    assert (m.world==w).all()
    war.append(m.groupby(keys)[detail+old].mean().reset_index())
    if op==25:
     f=read(folder/'forecast.csv')
     f=f[(f.batch>=27)&(f.batch<=52)]
     f[['mae','bias']]=f[['mae','bias']].mul(f['count'],axis='index')
     byweek=f.groupby(['model','n','batch'])[['mae','bias','count']].sum()
     assert (byweek.groupby(level=[0,1]).size()==26).all()
     fc.append(byweek[['mae','bias']].div(byweek['count'],axis=0).groupby(level=[0,1]).mean().reset_index().assign(scenario=tag,world=w))
    else:
     c,t,ww=trajectory(m,folder);curves.append(c);threshold.append(t);weekly.append(ww)
 fore=pd.concat(fc)
 fore=fore.merge(fore[fore.model.eq('v4')][['scenario','world','mae']].rename(columns={'mae':'v4'}),on=['scenario','world'],validate='many_to_one')
 fore['ratio']=fore.mae/fore.v4
 assert len(fore)==540
 dump(describe(fore,['scenario','model','n'],['mae','bias','ratio']),25)
 dump(fore,'du_bao_the_gioi')
 world=pd.concat(war,ignore_index=True)
 dump(world,'muc_the_gioi')
 cols=['scenario','strategy','kl','variant']
 base=world[world.variant=='base']
 dump(describe(base,cols,detail),26)
 dump(describe(base,cols,old),30)
 sens=world[(world.variant!='base')|((world.kl=='KL4')&(world.strategy=='CL8+')&world.scenario.isin(['C','C-NM']))]
 dump(describe(sens,cols,detail+old),29)
 stats=[compare(world,False)]
 if t2:stats.append(compare(world,True))
 dump(pd.concat([f[0] for f in stats]),27)
 dump(pd.concat([f[1] for f in stats]),'nsm_the_gioi')
 if t2:
  learning=describe(pd.concat(curves),cols,['1-5','6-10','11-20','21+','old_mae','miss'])
  hits=pd.concat(threshold)
  med=hits.groupby(cols)['first'].agg(['median','count']).reset_index()
  med=med.rename(columns={'median':'mean','count':'hits'}).assign(metric='median',R=20,label='Mô tả')
  dump(pd.concat([learning,med]),28)
  dump(hits,'nguong')
  dump(pd.concat(weekly).groupby(cols+['batch'])[['jobs','hours','load','late']].mean().reset_index().assign(label='Mô tả'),'tuan')
if __name__=='__main__':main_run('26' in sys.argv)


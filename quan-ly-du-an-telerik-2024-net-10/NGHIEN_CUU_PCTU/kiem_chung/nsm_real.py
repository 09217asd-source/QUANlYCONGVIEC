"""Independent reconstruction against EXP-22 for T1."""
from pathlib import Path
import pandas as pd
import numpy as np
def reconstruct(tag):
 root=Path('thuc_nghiem')
 dst=root/'EXP-25'/tag
 def read(p):return pd.read_csv(p,float_precision="round_trip")
 p=read(root/'EXP-22'/tag/'pairs.csv.gz')
 p=p[p.batch>=27]
 old=p[p.eligible==1]
 m=read(dst/'metrics.csv')
 s=read(dst/'schedules.csv.gz')
 a=read(dst/'pairs.csv.gz')
 u=m[['id','batch','kl']]
 assert len(a)==len(old)*len(m)//26
 x=a.merge(u,on='id').merge(old[['job','person','raw','p50','prob','load','days','capacity','estimate']],on=['job','person'],suffixes=('','_old'),validate='many_to_one')
 assert len(x)==len(a)
 np.testing.assert_array_equal(x[x.moi==0].h,x[x.moi==0].p50)
 np.testing.assert_array_equal(x[x.moi==0].prob,x[x.moi==0].prob_old)
 masked=x[x.moi==1].copy()
 rule=masked[masked.kl!='KL0']
 np.testing.assert_array_equal(rule.prob,np.ceil((rule.h+rule.load)/8)>rule.days)
 np.testing.assert_array_equal(rule[rule.kl=='KL1'].estimate,rule[rule.kl=='KL1'].h)
 masked['error']=masked.h-masked.raw
 e=masked.groupby('id').error.mean().reindex(m.id)
 mae=masked.error.abs().groupby(masked.id).mean().reindex(m.id)
 who=p.drop_duplicates(['batch','person'])[['batch','person','true_cap']]
 roster=u.merge(who,on='batch')
 roster['new']=roster.person.str[1:].astype(int)==(roster.batch+int(tag[1:]))%12
 d=s[s.person!='NONE'].merge(old,on=['job','person'],validate='many_to_one')
 assert len(d)==(s.person!='NONE').sum()
 raw=d.raw.mul(1000).round().groupby([d.id,d.person]).transform('sum')
 d['hours']=np.where(raw>900*d.true_cap,d.slow,d.raw)
 d['late']=(np.ceil((d.hours.round(3)+d.load+d.lost)/8)>d.days+d.change).astype(int)
 d['hard']=d.complexity.eq(4)
 sums=d.groupby(['id','person']).agg(hours=('hours','sum'),late=('late','sum'),jobs=('job','size'),hard=('hard','sum')).reset_index()
 z=roster.merge(sums,how='left',on=['id','person']).fillna(0)
 z['load']=z.hours/z.true_cap.clip(lower=.001)
 z['excess']=(z.hours-z.true_cap).clip(lower=0)
 z['overloaded']=z.excess>1e-8
 new=z[z.new].set_index('id').sort_index()
 std=z[~z.new].groupby('id').load.std(ddof=0)
 mean=z[~z.new].groupby('id').load.mean()
 total=z.groupby('id')
 result=pd.DataFrame(dict(M1=mae,M1b=e,M2=new.excess,M4=total.hours.sum()+8*total.late.sum(),jobs=new.jobs,hours=new.hours,
  load=new.load,late=new.late,hard=new.hard/new.jobs,overloaded=total.overloaded.sum(),cv=(std/mean).fillna(0),max_over=z[~z.new].groupby('id').excess.max()))
 diff=(result-m[result.columns]).abs()
 np.testing.assert_allclose(result,m[result.columns],rtol=0,atol=1e-8,equal_nan=True)
 return {'tag':tag,'rows':len(m),**diff.max().to_dict()}
if __name__=='__main__':
 result=pd.DataFrame([reconstruct(f'{s}{i:02}') for s in 'ABC' for i in range(20)])
 result.to_csv('kiem_tra_v4/nhan_su_moi/KC-NSM-02-chi_so.csv',index=False)
 print(result.drop(columns='tag').max())


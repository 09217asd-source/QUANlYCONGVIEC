from .video_v2 import *
def verify():
    for folder in ['VD-MINH-HOA','VD-THUAT-TOAN']:
        for f in (base/folder).glob('*'):
            assert f.read_bytes()==(tmp/folder/f.name).read_bytes(),f
    results=[]
    for v in [1,2]:
        exp=f'EXP-{14+v}'
        for f in ['theo_dot.csv','du_doan.csv']:
            a,b=[pd.read_csv(root/exp/f).drop(columns='seconds') for root in (base,tmp)]
            pd.testing.assert_frame_equal(a,b,rtol=1e-9,atol=1e-9)
        plan=a
        keys=['batch','seed','strategy']
        measured=pd.read_csv(base/exp/'theo_dot.csv').set_index(keys).sort_index()
        assert plan.groupby(keys).job.nunique().eq(24).all()
        assert len(plan)==26*5*3*24
        assigned=plan[plan.person!='NONE']
        pair=pd.read_csv(f'du_lieu/tap_S/S{v}_pairs.csv')
        joined=assigned.merge(pair,on=['person','job','batch'],validate='many_to_one')
        assert len(joined)==len(assigned) and joined.eligible.eq(1).all()
        assert np.allclose(joined.hours_x,joined.hours_y) and np.allclose(joined.late_x,joined.late_y)
        byperson=assigned.groupby(keys+['person'])
        assert (byperson.pred_hours.sum()<=byperson.capacity.first()+1e-6).all()
        load=byperson.hours.sum()/byperson.capacity.first()
        assert np.allclose(measured.max_load,load.groupby(level=keys).max())
        assert np.allclose(measured.overloaded,(load>1).groupby(level=keys).sum())
        assert np.allclose(measured.unassigned,24-assigned.groupby(keys).size())
        for k in ['hours','late']:
            assert np.allclose(measured[k],assigned.groupby(keys)[k].sum())
        assert np.allclose(measured.objective,measured.hours+8*measured.late+10*measured.max_load+10000*measured.unassigned)
        assert measured.gap.min()>-1e-6
        nc3=pd.read_csv(base/f'EXP-0{4+v}'/'per_batch.csv')
        old=nc3.groupby(['strategy','batch']).mean(numeric_only=True)
        current=measured.reset_index().groupby(['strategy','batch']).mean(numeric_only=True)
        ix=np.random.default_rng(42).integers(0,26,(1000,26))
        for label,table,strategy in [('Rừng PCTU',old,'S4'),('P50 lần lượt',current,'S3')]:
            for k,unit in [('hours','giờ'),('late','việc'),('unassigned','việc'),('overloaded','người'),('max_load','hệ số'),('gap','%')]:
                b=table.loc[strategy,k].to_numpy()
                x=current.loc['S4',k].to_numpy()
                results.append(row(f'S{v}',k,label,'P50 PCTU',26,b.mean(),x.mean(),b[ix].mean(1),x[ix].mean(1),unit))
    for r in results:
        both=[s for s in results if s['chi_so']==r['chi_so'] and s['moc']==r['moc']]
        if r['nhan']=='Có cơ sở' and (any(s['nhan']!='Có cơ sở' for s in both) or both[0]['chenh']*both[1]['chenh']<0):
            r['nhan']='Gợi ý'
    emit(14,results)
if __name__=='__main__':verify()

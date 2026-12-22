import unittest
import tempfile
import pandas as pd
from pathlib import Path
from .lam_sach import clean
from .tap_T import run,prepare

class TestLocal(unittest.TestCase):
    def test_cutoff(self):
        t=pd.date_range('2020-01-01',periods=400)
        df=pd.DataFrame(dict(start=t,due=t+pd.Timedelta(days=2),end=t+pd.to_timedelta([1,3]*200,unit='D'),
            hours=[4,7]*200,estimate=5,person='p',job=range(400),project='z',phase='a'))
        df.loc[0,'hours']=301
        df.loc[1,'person']=None
        d,s=clean(df,{})
        self.assertEqual((s['high_hours'],s['missing_id'],len(d)),(1,1,398))
        a=prepare(d)
        for k,j in [('train','val'),('val','test')]:
            self.assertLess(a[a.split==k].end.max(),a[a.split==j].start.min())
        with tempfile.TemporaryDirectory() as dest:
            def trial(n):return run(d.head(n),dict(quick=True,seeds=[42]),Path(dest),'local-test',[])
            self.assertFalse(trial(60)['nc1'])
            self.assertFalse(trial(60)['nc2'])
            self.assertTrue(trial(398)['nc2'])
            self.assertEqual(len(list(Path(dest).glob('*/du_doan.csv'))),2)

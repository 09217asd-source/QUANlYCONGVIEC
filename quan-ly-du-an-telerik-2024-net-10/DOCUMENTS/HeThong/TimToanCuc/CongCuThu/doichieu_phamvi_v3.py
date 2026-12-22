exec(open('t2.py').read().split("allt=[]")[0])
import sys
# doi chieu tap viec voi V3 tracuu ∪ toigiao
for u,i,co in us:
    k=kn('QUANLYDUAN_2024');k.autocommit(True);c=k.cursor();c.execute(sql.replace("IF @So NOT BETWEEN 1 AND 20 SET @So = 5;","SET @So=5000;"));c.execute("EXEC sp_set_session_context N'UserId', %s, 1",(i,))
    c.execute("EXEC #ttc @iLenh='tim',@iJson=%s,@iNguoi=%s",(json.dumps(dict(Tu=['nghiem thu'],Co=co,Nhom='cv')),u));d=json.loads(''.join(x[0] for x in c.fetchall()))
    A={x['Id'].upper() for x in d['CongViec']};V=set();N={}
    for tab in('tracuu','toigiao'):
        c.execute("DECLARE @t BIGINT; EXEC dbo.sp_DUAN_QUANLYCONGVIEC_GetList_PhanViec_Paging_V3 @iUserNameId=%s,@iTextSearch=N'nghiem thu',@iTab=%s,@iPageIndex=0,@iRowsPerPage=5000,@oTotalRow=@t OUTPUT",(i,tab))
        while True:
            if c.description and 'Id' in [x[0] for x in c.description]:
                q=[x[0] for x in c.description];r=c.fetchall();V|={str(__import__('uuid').UUID(bytes=x[q.index('Id')].bytes)).upper() if not isinstance(x[q.index('Id')],str) else x[q.index('Id')].upper() for x in r};
            if not c.nextset():break
    print(u,'tim',len(A),'V3',len(V),'thieu',len(V-A),'thua',len(A-V),list(A-V)[:2],list(V-A)[:2]);k.close()

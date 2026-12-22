import sys,re,os; from va2 import *; from va import song,alter,go,chot,NHOM; from q import *
ten,nh,out=sys.argv[1:4]; DB={'PROD':PROD,'DEV':DEV}[ten]; c=ket(DB).cursor(); os.makedirs(out,exist_ok=True)
moi=[];cu=[];bad=0;bam=[]
for n,ds in NHOM[nh].items():
    r=song(c,n)
    if not r: print('THIEU',n);bad+=1;continue
    s=r[0].replace('\r\n','\n'); t=s
    for a,b,so in ds:
        t,k=re.subn(a,b,t,flags=re.I|re.S)
        if k!=so: print('LECH',n,a[:70],k,'/',so);bad+=1
    c.execute("select convert(varchar(64),hashbytes('SHA2_256',definition),2) from sys.sql_modules where object_id=object_id(%s)",('dbo.'+n,)); bam.append((n,c.fetchone()[0]))
    moi.append(go(r[1],r[2],alter(t)));cu.append(go(r[1],r[2],alter(r[0])))
print(ten,nh,len(moi),'loi',bad)
if not bad:
    T={'C':'lọc dữ liệu đã xoá ở chi phí / điểm / thuế','D':'lỗi «Có lỗi», thống kê giờ theo dự án, dự án theo bước, cảnh báo lãnh đạo'}[nh]
    open(f'{out}/{nh}_{ten}.sql','w').write(f"/* Rà soát IsDeleted 16/12/2026 — nhóm {nh}: {T}. Sinh từ định nghĩa đang sống trên {ten}, chỉ chạy trên {ten}. Phục hồi: {nh}_{ten}_phuchoi.sql */\nGO\n"+chot(ten,bam)+''.join(moi)+'SET NOEXEC OFF\nGO\n')
    open(f'{out}/{nh}_{ten}_phuchoi.sql','w').write(f"/* PHỤC HỒI nhóm {nh} trên {ten} (định nghĩa trước khi vá, 16/12/2026) */\nGO\n"+''.join(cu))

using ENTITIES.DBContent;
using Microsoft.EntityFrameworkCore;
using MODELS.DUAN.QUYTRINHDONG;
using REPONSITORY.DUAN.QUYTRINHDONG;
using Microsoft.Data.SqlClient;
using var db = new QUANLYDUAN_2024Context(new DbContextOptionsBuilder<QUANLYDUAN_2024Context>()
    .UseSqlServer("Server=.;Initial Catalog=QTD_Test_68124;Integrated Security=True;TrustServerCertificate=True").Options);
if (db.Database.GetDbConnection().Database!="QTD_Test_68124") throw new Exception("Wrong database");
var s=new QUYTRINHDONGVIECService(db);
var project=db.Database.SqlQueryRaw<Guid>("SELECT TOP 1 DuAnId [Value] FROM QTD_PhamViDuAn WHERE DuAnId NOT IN (SELECT DuAnId FROM QTD_PhienBan)").Single();
var dv=db.Database.SqlQuery<Guid>($"SELECT DonViId [Value] FROM QTD_PhamViDuAn WHERE DuAnId={project}").Single();
var u=db.TAIKHOANs.FromSqlInterpolated($"SELECT * FROM TAIKHOAN WHERE DonViId={dv} AND IsActived=1 AND IsDeleted=0 AND dbo.fn_QTD_Quyen(UserName)=21").Take(5).ToList();
u.Add(db.TAIKHOANs.FromSqlInterpolated($"SELECT * FROM TAIKHOAN WHERE DonViId={dv} AND IsActived=1 AND IsDeleted=0 AND dbo.fn_QTD_Quyen(UserName)=5").First());
Console.WriteLine($"SQL {db.Database.GetDbConnection().Database} | {DateTimeOffset.Now:O} | project {project}");
void Check(bool ok,string msg) { if(!ok) throw new Exception(msg);Console.WriteLine("OK "+msg); }
Guid Ban(int i,Guid? goc,bool khoa=false)
{
 var pb=Guid.NewGuid();
 var cap=i==1 ? System.Text.Json.JsonSerializer.Serialize(u.Skip(1).Take(2).Select(a=>new {Ten="Test",NguoiId=a.Id})) : "[]";
 db.Database.ExecuteSql($"INSERT QTD_PhienBan(Id,DonViId,DuAnId,Ma,Ten,PhienBan,TrangThai,HieuLuc,Khoa,TuChot,CapJson,GocId,NguoiTao,NguoiDuyet,NgayDuyet) VALUES({pb},{dv},{project},'QTD','test',{i},'DUYET',DATEADD(minute,{i}-10,GETDATE()),{khoa},{i!=1},{cap},{goc},{u[3].Id},{u[4].Id},GETDATE())");
 return pb;
}
Guid Tao(int nguoi=0)
{
 var cv=new DUAN_QUANLYCONGVIEC{Id=Guid.NewGuid(),TenCongViec="QTD test",DuAnId=project,NguoiThucHienId=u[nguoi].Id,AssignTo=u[nguoi].Id,TrangThaiId=3,NgayTao=DateTime.Now,NguoiTao=u[3].UserName,IsActived=true,IsXacNhan=true};
 db.Add(cv); db.SaveChanges(); db.ChangeTracker.Clear(); return cv.Id;
}
void ChiTiet(Guid id)=>db.Database.ExecuteSql($"INSERT DUAN_QUANLYCONGVIEC_CHITIET(Id,TenCongViecCon,NgayHoanThanh,CongViecId,TrangThaiId,IsOT,SoGioCong) VALUES(NEWID(),'test',GETDATE(),{id},6,0,1)");
int So(FormattableString q)=>db.Database.SqlQuery<int>(q).Single();
void Lenh(Guid id,int r,int who,string lenh,bool ok=true,Guid? key=null,Guid? nhan=null,decimal gio=0.25m)
{
 var result=s.XuLy(u[who].UserName,who==4,new PostQuyTrinhDongViecRequest{Id=id,Revision=r,Lenh=lenh,NoiDung="QTD demo",YeuCauId=key??Guid.NewGuid(),SoGio=gio,NguoiId=nhan});
 Check(ok!=result.Error,$"{lenh} r{r} user{who} {result.Data} {result.Message}");
}
void Chan(Action a,int err)
{
 try {a();throw new Exception("Missing guard "+err);}
 catch(Exception e) when(e.GetBaseException() is SqlException se && se.Number==err){Console.WriteLine("OK guard "+err);db.ChangeTracker.Clear();}
}
var old=Tao();
var v1=Ban(1,null);
Check(s.DuKien(u[0].UserName,project,null,u[0].Id).Data?.ToString()?.Contains("2 cấp")==true,"preview two steps");
var id=Tao();
var thieu=Tao(1);
var partial=Tao();
var race=Tao();
var v2=Ban(2,v1);
var limited=Tao(5);
var tu=Tao();
Ban(3,v2,true);
Check(s.DuKien(u[0].UserName,project,null,null).Data?.ToString()?.Contains("khóa")==true,"preview locked");
Chan(()=>Tao(),51002);
Check(So($"SELECT COUNT(*) [Value] FROM QTD_Viec WHERE CongViecId={old}")==0,"legacy");
Check(So($"SELECT COUNT(*) [Value] FROM QTD_Viec WHERE CongViecId={id} AND PhienBanId={v1}")==1,"pinned V1");
Check(s.GetList(u[0].UserName,false).Data is List<QUYTRINHDONGVIECService.DongViec> ds && ds.Any(x=>x.Id==id && x.ThaoTac=="GUI"),"inbox");
Lenh(id,0,0,"GUI",false);
ChiTiet(id);ChiTiet(tu);ChiTiet(thieu);
Lenh(thieu,0,1,"GUI");
Lenh(thieu,1,4,"PHANCONG",false,null,u[5].Id);
Lenh(thieu,1,4,"PHANCONG",true,null,u[3].Id);
ChiTiet(limited);
Lenh(limited,0,5,"TUCHOT",false);
Lenh(tu,0,0,"TUCHOT");
Chan(()=>db.Database.ExecuteSql($"UPDATE DUAN_QUANLYCONGVIEC SET TenCongViec='x' WHERE Id={tu}"),51001);
Lenh(id,0,0,"TUCHOT",false);
Lenh(id,0,0,"GUI");
Chan(()=>db.Database.ExecuteSql($"UPDATE DUAN_QUANLYCONGVIEC SET TrangThaiId=6 WHERE Id={id}"),51001);
Lenh(id,1,2,"DUYET",false);
Lenh(id,1,1,"TRA");
Lenh(id,2,0,"GUI");
Lenh(id,3,1,"DUYET");
Lenh(id,3,1,"DUYET",false);
var key=Guid.NewGuid();
var before=So($"SELECT ISNULL(CONVERT(int,SUM(SoGio)*100),0) [Value] FROM QTD_TongGioDuyet WHERE DuAnId={project}");
Lenh(id,4,2,"DUYET",true,key);
Lenh(id,4,2,"DUYET",true,key);
Check(So($"SELECT COUNT(*) [Value] FROM QTD_GioDuyet WHERE CongViecId={id} AND Luot=2 AND NgayGhi IS NOT NULL")==2,"two hours records");
Check(So($"SELECT COUNT(*) [Value] FROM QTD_Viec WHERE CongViecId IN ({id},{tu}) AND TrangThai='XONG'")==2,"closed");
Check(So($"SELECT ISNULL(CONVERT(int,SUM(SoGio)*100),0) [Value] FROM QTD_TongGioDuyet WHERE DuAnId={project}")==before+50,"total added once");
Check(So($"SELECT COUNT(*) [Value] FROM DUAN_QUANLYCONGVIEC_LICHSU WHERE CongViecId={id} AND TrangThaiMoi=6 AND NguoiKiemTraId={u[2].Id}")==1,"final reviewer");
ChiTiet(partial);
Lenh(partial,0,0,"GUI");
Lenh(partial,1,1,"DUYET");
// Chỉ giả lập lỗi ghi cấp 2 trên việc thử của lần chạy này.
string trigger="QTD_Test_"+partial.ToString("N");
db.Database.ExecuteSqlRaw($"CREATE TRIGGER dbo.{trigger} ON dbo.QTD_GioDuyet AFTER UPDATE AS BEGIN IF EXISTS(SELECT 1 FROM inserted WHERE CongViecId='{partial}' AND Cap=2) THROW 51999,N'test',1; END");
try
{
 Lenh(partial,2,2,"DUYET");
 Check(So($"SELECT COUNT(*) [Value] FROM QTD_GioDuyet WHERE CongViecId={partial} AND NgayGhi IS NOT NULL")==1,"one pending");
 Lenh(partial,3,0,"DOISOAT",false);
 Lenh(partial,3,4,"DOISOAT");
 Check(So($"SELECT COUNT(*) [Value] FROM DUAN_QUANLYCONGVIEC WHERE Id={partial} AND TrangThaiId=6")==1,"durable close");
}
finally { db.Database.ExecuteSqlRaw("DROP TRIGGER dbo."+trigger); }
var retry=Guid.NewGuid();
Lenh(partial,4,4,"DOISOAT",true,retry);
Lenh(partial,4,4,"DOISOAT",true,retry);
Check(So($"SELECT COUNT(*) [Value] FROM QTD_GioDuyet WHERE CongViecId={partial} AND NgayGhi IS NOT NULL")==2,"retry only missing");
ChiTiet(race);
Lenh(race,0,0,"GUI");
var outcomes=new bool[2];
Parallel.For(0,2,i=>{
 using var ctx=new QUANLYDUAN_2024Context(new DbContextOptionsBuilder<QUANLYDUAN_2024Context>()
  .UseSqlServer("Server=.;Initial Catalog=QTD_Test_68124;Integrated Security=True;TrustServerCertificate=True").Options);
 outcomes[i]=new QUYTRINHDONGVIECService(ctx).XuLy(u[1].UserName,false,new PostQuyTrinhDongViecRequest{
 Id=race,Revision=1,Lenh="DUYET",NoiDung="race",SoGio=0,YeuCauId=Guid.NewGuid()}).Error;
});
Check(outcomes.Count(x=>x)==1 && So($"SELECT COUNT(*) [Value] FROM QTD_LichSu WHERE CongViecId={race} AND Lenh='DUYET'")==1,"concurrent review, one decision");
Lenh(race,2,2,"DUYET",true,null,null,24);
Check(So($"SELECT COUNT(*) [Value] FROM QTD_Viec WHERE CongViecId={race} AND TrangThai='GIO'")==1,"day limit");
Console.WriteLine("PASS");

using ENTITIES.DBContent;
using Microsoft.EntityFrameworkCore;
using MODELS;
using MODELS.DUAN.QUYTRINHDONG.Requests;
using REPONSITORY.DUAN.QUYTRINHDONG;
using System.Text.Json;
using var db = new QUANLYDUAN_2024Context(new DbContextOptionsBuilder<QUANLYDUAN_2024Context>().UseSqlServer("Server=.;Initial Catalog=QTD_Test_68124;Integrated Security=True;TrustServerCertificate=True").Options);
var sv = new QUYTRINHDONGService(db);
var project = db.Database.SqlQueryRaw<Guid>("SELECT TOP 1 p.DuAnId [Value] FROM dbo.QTD_PhamViDuAn p LEFT JOIN dbo.QTD_PhienBan b ON b.DuAnId=p.DuAnId WHERE b.Id IS NULL ORDER BY p.DuAnId DESC").Single();
var dv = db.Database.SqlQuery<Guid>($"SELECT DonViId [Value] FROM dbo.QTD_PhamViDuAn WHERE DuAnId={project}").Single();
var users = db.TAIKHOANs.Where(x=>x.DonViId==dv && x.IsActived && !x.IsDeleted).Take(4).Select(x=>new { x.Id,x.UserName }).ToList();
var creator=users[0].UserName;
var approver=users[1].UserName;
void Check(BaseResponse<object> r, bool ok, string note) {
    if (r.Error == ok) throw new Exception(note+" "+r.Message);
    Console.WriteLine("OK "+note);
}
Check(sv.GetList(creator,true),true,"GetList"); Check(sv.GetNguoi(creator),true,"GetNguoi");
var req = new PostQuyTrinhDongRequest { Ma="TEST_W01",Ten="Kiểm thử",DuAnId=project,HieuLuc=DateTime.SpecifyKind(DateTime.Now,DateTimeKind.Unspecified),LyDo="Test",Cap=[new(){Ten="Duyệt",NguoiId=db.Database.SqlQuery<Guid>($"SELECT TOP 1 Id [Value] FROM dbo.TAIKHOAN WHERE DonViId={dv} AND IsActived=1 AND IsDeleted=0 AND (dbo.fn_QTD_Quyen(UserName) & 16)=16").Single()}] };
Guid Draft() {
    var r=sv.Insert(creator,req); Check(r,true,"Insert");
    return JsonSerializer.SerializeToElement(r.Data).GetProperty("Id").GetGuid();
}
var id=Draft();
var msg=new LenhQuyTrinhDongRequest { Id=id,LyDo="Test" };
void Action(string cmd,bool ok,bool other=false) => Check(sv.XuLy(other ? approver:creator,msg,cmd),ok,cmd+" "+ok);
Action("GUI",false); Action("THU",true); Action("GUI",true); Action("DUYET",false); Action("DUYET",true,true);
Action("DUYET",false,true);
msg.Id=Draft(); Action("THU",false);
req.GocId=id; req.HieuLuc=req.HieuLuc.AddMinutes(40); req.Cap.Clear(); req.TuChot=true;msg.Id=Draft();Action("THU",true);Action("GUI",true);Action("TRA",true,true);
req.TuChot=false;req.Khoa=true;msg.Id=Draft();Action("THU",true);Action("GUI",true);Action("DUYET",true,true);
Check(sv.GetList(creator),true,"List after");
Console.WriteLine("W01 OK");


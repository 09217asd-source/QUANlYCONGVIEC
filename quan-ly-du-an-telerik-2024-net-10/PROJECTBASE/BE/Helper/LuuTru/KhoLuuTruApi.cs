using MODELS.COMMON;

namespace BE.Helper.LuuTru
{
    /// <summary>
    /// 15/12/2026 — API «Quản lý Kho Lưu Trữ &amp; Hiệu Năng Máy Chủ» — ĐỢT 1 CHỈ ĐỌC (thiết kế DOCUMENTS/HeThong/ThietKe_LuuTru_DiDong_GiamSatMayChu_15-12.md)
    ///   GET /api/system/kholuutru/tong-quan              CPU / RAM / uptime / ổ đĩa / tệp .mdf .ldf / Top 10 bảng
    ///   GET /api/system/kholuutru/theo-nam?tinhLai=true  dòng + dung lượng ước theo năm, tệp đính kèm theo năm (nhớ 15 phút)
    ///   GET /api/system/kholuutru/quet-tep?tinhLai=true  quét wwwroot/Files theo thư mục × năm (nhớ 30 phút, tối đa 2 phút)
    /// Quyền: SYS_MENU «cauhinhhethong_kholuutrucontroller» (nhóm Hệ thống, Xem) — admin / «Toàn quyền như admin» / CapNhat:TaiKhoanQuanTri mặc định;
    /// không nhận «làm thay». Trả { IsSuccess, Message, Data } như CapNhatApi.
    /// 15/12/2026 — CẤT KHO · DỌN · PHỤC HỒI (CatKhoDonDep.cs), quyền theo thao tác của cùng chức năng:
    ///   Xem      GET  cat-xem · goi · tien-do · lich-su
    ///   Xoá      POST cat (cất kho + xoá trên máy chủ, gõ XOA) · xoa-goi
    ///   Thống kê GET  tai-goi?ten=  (tải gói về — gói chứa dữ liệu thật)
    ///   Cập nhật POST tai-len (gói đã tải về) · phuc-hoi (gõ PHUCHOI)
    /// </summary>
    public static class KhoLuuTruApi
    {
        public const string MA_CHUC_NANG = "cauhinhhethong_kholuutrucontroller";

        public static void Map(WebApplication app, string? chuoiKetNoi)
        {
            var gs = new GiamSatMayChu(chuoiKetNoi, app.Environment.WebRootPath ?? Path.Combine(app.Environment.ContentRootPath, "wwwroot"));
            var quanTri = app.Configuration.GetSection("CapNhat:TaiKhoanQuanTri").GetChildren().Select(c => c.Value).Where(x => !string.IsNullOrWhiteSpace(x)).ToList();
            if (quanTri.Count == 0) quanTri.Add("admin");
            var g = app.MapGroup("/api/system/kholuutru").RequireAuthorization();
            g.MapGet("/tong-quan", async Task<IResult> (HttpContext ctx) => await Lam(ctx, quanTri, () => gs.TongQuanAsync(ctx.RequestAborted)));
            g.MapGet("/theo-nam", async Task<IResult> (HttpContext ctx, bool? tinhLai) => await Lam(ctx, quanTri, () => gs.TheoNamAsync(tinhLai == true, ctx.RequestAborted)));
            g.MapGet("/quet-tep", async Task<IResult> (HttpContext ctx, bool? tinhLai) => await Lam(ctx, quanTri, () => gs.QuetTepAsync(tinhLai == true, ctx.RequestAborted)));

            var ck = new CatKhoDonDep(chuoiKetNoi, app.Environment.WebRootPath ?? Path.Combine(app.Environment.ContentRootPath, "wwwroot"), app.Environment.ContentRootPath, app.Configuration);
            g.MapGet("/cat-xem", async Task<IResult> (HttpContext ctx, int? giuNgay, int? bkNgay, bool? tinhLai) => await Lam(ctx, quanTri, () => ck.XemAsync(giuNgay, bkNgay, tinhLai == true, ctx.RequestAborted)));
            g.MapGet("/goi", async Task<IResult> (HttpContext ctx) => await Lam(ctx, quanTri, () => Task.FromResult(ck.DsGoi())));
            g.MapGet("/tien-do", async Task<IResult> (HttpContext ctx, int? tu) => await Lam(ctx, quanTri, () => Task.FromResult<object>(ck.TienDo(tu ?? 0) ?? new { })));
            g.MapGet("/lich-su", async Task<IResult> (HttpContext ctx) => await Lam(ctx, quanTri, () => ck.LichSuAsync(ctx.RequestAborted)));
            g.MapPost("/cat", async Task<IResult> (HttpContext ctx, CatKhoDonDep.YeuCau yc) => await Lam(ctx, quanTri, async () => { var t = await ck.CatAsync(yc, Nguoi(ctx), Ip(ctx), ctx.RequestAborted); return new { t.Ma, t.BatDau }; }, ActionType.XOA));
            g.MapPost("/xoa-goi", async Task<IResult> (HttpContext ctx, CatKhoDonDep.YeuCau yc) => await Lam(ctx, quanTri, () => ck.XoaGoiAsync(yc.Goi, Nguoi(ctx), Ip(ctx)), ActionType.XOA));
            g.MapPost("/phuc-hoi", async Task<IResult> (HttpContext ctx, CatKhoDonDep.YeuCau yc) => await Lam(ctx, quanTri, () => { var t = ck.PhucHoi(yc, Nguoi(ctx), Ip(ctx)); return Task.FromResult<object>(new { t.Ma, t.BatDau }); }, ActionType.CAPNHAT));
            g.MapPost("/tai-len", async Task<IResult> (HttpContext ctx) => await Lam(ctx, quanTri, () => ck.TaiLenAsync(ctx, Nguoi(ctx), Ip(ctx)), ActionType.CAPNHAT));
            KhoTep.KhoTepToiUu.Map(g, app, chuoiKetNoi, quanTri);   // 16/12/2026: kho tệp thông minh — kiểm thử / tối ưu kho tệp cũ (BE/Helper/KhoTep)
            g.MapGet("/tai-goi", async Task<IResult> (HttpContext ctx, string? ten) =>
            {
                var cam = KiemQuyen(ctx, quanTri, ActionType.THONGKE); if (cam != null) return cam;
                var f = ck.DuongDanGoi(ten);
                if (f == null) return Results.Text("Không thấy gói.", "text/plain; charset=utf-8", statusCode: 404);
                await ck.GhiLichSuAsync(Nguoi(ctx), Ip(ctx), "GOI", null, ten, "TAI_VE", 0, new FileInfo(f).Length, null, null);
                return Results.File(f, "application/zip", Path.GetFileName(f), enableRangeProcessing: true);
            });
        }

        internal static string Nguoi(HttpContext ctx) => ctx.User.Identity?.Name?.Trim() ?? "?";
        internal static string? Ip(HttpContext ctx) => ctx.Connection.RemoteIpAddress?.ToString();

        internal static IResult? KiemQuyen(HttpContext ctx, List<string?> quanTri, ActionType tt)
        {
            var lamThay = ctx.Items[UyQuyenLamThayMiddleware.KHOA] != null || !string.IsNullOrEmpty(ctx.Request.Headers[UyQuyenLamThayMiddleware.HEADER].FirstOrDefault());
            var u = ctx.User.Identity?.Name?.Trim();
            bool duoc = !lamThay && (quanTri.Any(a => a!.Equals(u, StringComparison.OrdinalIgnoreCase)) || AttributePermission.CoQuyen(ctx, MA_CHUC_NANG, tt));
            if (duoc) return null;
            var ten = tt switch { ActionType.XOA => "Xoá", ActionType.CAPNHAT => "Cập nhật", ActionType.THONGKE => "Thống kê (tải gói)", _ => "Xem" };
            return Results.Text(lamThay ? "Không dùng kho lưu trữ khi đang «làm thay»." : $"Bạn chưa được phân quyền {ten} chức năng «Kho lưu trữ & Hiệu năng máy chủ» (nhóm Hệ thống).", "text/plain; charset=utf-8", statusCode: 403);
        }

        internal static async Task<IResult> Lam(HttpContext ctx, List<string?> quanTri, Func<Task<object>> viec, ActionType tt = ActionType.XEM)
        {
            var cam = KiemQuyen(ctx, quanTri, tt); if (cam != null) return cam;
            try { return Results.Text(System.Text.Json.JsonSerializer.Serialize(new { IsSuccess = true, Message = "", Data = await viec() }, CapNhat.CapNhatApi.JSON), "application/json; charset=utf-8"); }
            catch (Exception ex) { return Results.Json(new { IsSuccess = false, Message = ex.Message }, CapNhat.CapNhatApi.JSON); }
        }
    }
}

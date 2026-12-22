using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Mvc.Filters;
using MODELS.COMMON;
using MODELS.HETHONG.TAIKHOAN.Dtos;
using Newtonsoft.Json;
using REPONSITORY.HETHONG;
using REPONSITORY.HETHONG.TAIKHOAN;
using System.IdentityModel.Tokens.Jwt;

namespace BE.Helper
{
    public class AttributePermission : ActionFilterAttribute
    {
        public ActionType Action { get; set; }

        /// <summary>07/12/2026 — thao tác THAY THẾ: được nếu có quyền Action HOẶC HoacAction (vd lưu đề xuất = Thêm hoặc Cập nhật). NONE = không dùng.</summary>
        public ActionType HoacAction { get; set; }

        /// <summary>07/12/2026 — controller dùng để XÉT QUYỀN (tên không có hậu tố "controller"); trống = controller thật.
        /// Dùng cho cổng API dùng chung không có dòng PHANQUYEN riêng (vd api/dexuat-muahang xét theo quyền Kế toán) — không tạo quyền mới.</summary>
        public string? Controller { get; set; }

        /// <summary>07/12/2026 — thao tác cần xét cho lệnh này; lớp con đọc thân lệnh để chọn (vd trang-thai «duyet» cần DUYỆT). Không ghi vào thuộc tính (bộ lọc dùng chung giữa các lệnh).</summary>
        protected virtual (ActionType Chinh, ActionType Hoac) ThaoTac(ActionExecutingContext context) => (Action, HoacAction);

        private static bool DuocVoi(MODELPhanQuyen? q, ActionType a) => q != null && (a == ActionType.XEM ? q.IsXem : a == ActionType.THEMMOI ? q.IsThem : a == ActionType.CAPNHAT ? q.IsCapNhat
            : a == ActionType.XOA ? q.IsXoa : a == ActionType.DUYET ? q.IsDuyet : a == ActionType.THONGKE ? q.IsThongKe : true);

        /// <summary>Danh sách quyền hiệu lực của người gọi (đang «làm thay» → quyền làm thay). Dịch vụ tài khoản tự nhớ một phút.</summary>
        public static List<MODELPhanQuyen> LayQuyen(HttpContext http)
        {
            // nhớ trong MỘT lệnh (DinhKemQuyen xét nhiều controller một lượt) — không nhớ qua lệnh khác
            if (http.Items["sb_quyen_lenh"] is List<MODELPhanQuyen> daCo) return daCo;
            var ds = LayQuyenMoi(http);
            http.Items["sb_quyen_lenh"] = ds;
            return ds;
        }
        private static List<MODELPhanQuyen> LayQuyenMoi(HttpContext http)
        {
            if (http.Items[UyQuyenLamThayMiddleware.KHOA] is REPONSITORY.HETHONG.UYQUYEN.UyQuyenLamThay lamThay)
            {
                var uq = http.RequestServices.GetService<REPONSITORY.HETHONG.UYQUYEN.IUyQuyenService>() ?? throw new Exception();
                return uq.QuyenLamThay(lamThay.ThucHienId, lamThay.LamThayChoId);
            }
            var tk = http.RequestServices.GetService<ITAIKHOANService>() ?? throw new Exception();
            var userId = http.User.Claims.FirstOrDefault(c => c.Type == JwtRegisteredClaimNames.Name);
            var r = tk.GetPhanQuyen(new MODELS.HETHONG.TAIKHOAN.Requests.GetPhanQuyenRequest { UserId = Guid.Parse(userId?.Value) });
            if (r.Error) throw new Exception();
            return r.Data;
        }

        /// <summary>
        /// 07/12/2026 — xét một thao tác trên một controller (tên không hậu tố) theo đúng luật của bộ lọc này: admin thật toàn quyền;
        /// quyền phân hệ (X-SB-PH) HOẶC quyền chính controller; hạn chế riêng từng người (qr:) thắng. Dùng khi thao tác chỉ biết sau khi đọc dữ liệu
        /// (vd tệp đính kèm xét theo RefType — BE/Helper/DinhKemQuyen.cs). Không gồm ngoại lệ «Dự án của tôi».
        /// </summary>
        /// <summary>10/12/2026 — người gọi THẬT là admin hoặc ceo (không tính khi đang «làm thay»: danh tính lúc đó là người uỷ quyền,
        /// quyền phải theo phạm vi uỷ quyền chứ không mở toàn quyền). Dùng cho lệnh chỉ quản trị (danh mục dùng chung, cấu hình).</summary>
        public static bool LaAdminCeoThat(HttpContext http)
        {
            if (http.Items[UyQuyenLamThayMiddleware.KHOA] != null) return false;
            var u = http.User.Identity?.Name ?? "";
            return u.Equals("ceo", StringComparison.OrdinalIgnoreCase) || global::REPONSITORY.HETHONG.TAIKHOAN.QuyenPhanCong.LaToanQuyenAdmin(http);   // 12/12/2026: admin → + «Toàn quyền như admin»
        }

        public static bool CoQuyen(HttpContext http, string controller, params ActionType[] hoac)
        {
            try
            {
                if (global::REPONSITORY.HETHONG.TAIKHOAN.QuyenPhanCong.LaToanQuyenAdmin(http)) return true;   // 12/12/2026: admin hoặc «Toàn quyền như admin» (không khi làm thay)
                var c = controller.Trim().ToLowerInvariant(); if (!c.EndsWith("controller")) c += "controller";
                var ds = LayQuyen(http);
                var xet = MODELS.COMMON.PhanHeQuyen.ControllerXetQuyen(c, http.Request.Headers["X-SB-PH"].FirstOrDefault());
                var goc = ds.FirstOrDefault(x => x.ControllerName != null && x.ControllerName.Equals(c));
                var ph = xet == c ? null : ds.FirstOrDefault(x => x.ControllerName != null && x.ControllerName.Equals(xet));
                if (ph != null && MODELS.COMMON.PhanHeQuyen.LaDanhMucChiXem(c)) ph = new MODELPhanQuyen { ControllerName = ph.ControllerName, IsXem = ph.IsXem, IsThongKe = ph.IsThongKe };   // 07/12: danh mục trong phân hệ chỉ xem
                var hanChe = ds.FirstOrDefault(x => x.ControllerName != null && x.ControllerName.Equals("qr:" + c, StringComparison.OrdinalIgnoreCase));
                return hoac.Any(a => (DuocVoi(ph, a) || DuocVoi(goc, a)) && !(hanChe != null && DuocVoi(hanChe, a)));
            }
            catch { return false; }
        }

        public override void OnActionExecuting(ActionExecutingContext context)
        {
            try
            {
                var (act, actHoac) = ThaoTac(context);
                if (act == ActionType.NONE) return;

                var _tAIKHOANService = context.HttpContext.RequestServices.GetService<ITAIKHOANService>();

                var actionName = ((Microsoft.AspNetCore.Mvc.Controllers.ControllerActionDescriptor)context.ActionDescriptor).ActionName.ToLower();
                var controllerName = ((Microsoft.AspNetCore.Mvc.Controllers.ControllerActionDescriptor)context.ActionDescriptor).ControllerName.ToLower();
                // 07/12/2026: controller XÉT QUYỀN (thuộc tính Controller) — ngoại lệ «Dự án của tôi» vẫn khoá theo controller thật
                var controllerQuyen = string.IsNullOrWhiteSpace(Controller) ? controllerName : Controller.Trim().ToLower();

                // 07/12/2026 chủ dự án: «admin thì được điều chỉnh lại toàn quyền hệ thống» — tài khoản admin (thật, không «làm thay») bỏ qua mọi kiểm tra quyền
                // 12/12/2026: + người admin phân công chức năng SYS_MENU «Hệ thống · Toàn quyền như admin» (hethong_toanquyencontroller)
                if (global::REPONSITORY.HETHONG.TAIKHOAN.QuyenPhanCong.LaToanQuyenAdmin(context.HttpContext)) return;

                // 12/12/2026 — chủ dự án duyệt «menu ngoài SYS_MENU vào SYS_MENU» (DOCUMENTS/HeThong/RaSoat_MenuNgoaiSYSMENU_12-12.md A3/A4): bỏ luật viết cứng
                // «menu / nhomquyen chỉ admin + hieutc». Hai màn là chức năng SYS_MENU (menucontroller / nhomquyencontroller) — xét quyền như mọi màn bên dưới;
                // admin đã bỏ qua kiểm tra ở trên, hieutc giữ Xem/Thêm/Sửa/Xoá bằng quyền riêng (menu_ngoai_sysmenu_vao_sysmenu_12-12.sql).

                //LAY DANH SACH PHAN QUYEN
                // Dịch vụ tài khoản tự nhớ một phút, không giữ bản riêng dạng chữ ở đây
                // 06/12/2026 — đang «làm thay» (BE/Helper/UyQuyenLamThay.cs): quyền = quyền vai trò người uỷ quyền ∩ phạm vi uỷ quyền,
                // KHÔNG cộng quyền người thật và KHÔNG lấy quyền người uỷ quyền được người khác uỷ (không bắc cầu) — xem LayQuyen
                List<MODELPhanQuyen> fullRole = LayQuyen(context.HttpContext);

                //KIEM TRA PERMISSION
                // Phân hệ (30/11/2026): gọi từ cửa sổ phân hệ (header X-SB-PH do FE gửi kèm) và controller THUỘC phân hệ → xét quyền theo controller gốc của phân hệ
                // (vd màn Quản lý thu trong phân hệ Kế toán xét quyền Kế toán). Controller ngoài phân hệ vẫn xét như cũ. Danh sách: MODELS.COMMON.PhanHeQuyen.
                var controllerXet = MODELS.COMMON.PhanHeQuyen.ControllerXetQuyen(controllerQuyen + "controller", context.HttpContext.Request.Headers["X-SB-PH"].FirstOrDefault());
                // hạn chế riêng (qr:) đọc trước để Duoc trừ thao tác bị bỏ khi có HoacAction (thao tác còn lại vẫn được)
                var hanChe = fullRole.FirstOrDefault(x => x.ControllerName != null && x.ControllerName.Equals("qr:" + controllerQuyen + "controller", StringComparison.OrdinalIgnoreCase));
                bool BiChan(ActionType a) => hanChe != null && DuocVoi(hanChe, a);
                bool Duoc(MODELPhanQuyen? q) => (DuocVoi(q, act) && !BiChan(act)) || (actHoac != ActionType.NONE && DuocVoi(q, actHoac) && !BiChan(actHoac));
                var quyenGoc = fullRole.FirstOrDefault(x => x.ControllerName.Equals(controllerQuyen + "controller"));
                var quyenPhanHe = controllerXet == controllerQuyen + "controller" ? null : fullRole.FirstOrDefault(x => x.ControllerName.Equals(controllerXet));
                // 07/12/2026 — danh mục trong cửa sổ phân hệ: quyền phân hệ chỉ cho XEM / thống kê; ghi xét quyền riêng của danh mục (chỉ admin)
                if (quyenPhanHe != null && MODELS.COMMON.PhanHeQuyen.LaDanhMucChiXem(controllerQuyen))
                    quyenPhanHe = new MODELPhanQuyen { ControllerName = quyenPhanHe.ControllerName, IsXem = quyenPhanHe.IsXem, IsThongKe = quyenPhanHe.IsThongKe };
                // Được nếu quyền phân hệ HOẶC quyền chính controller cho phép (người có quyền màn gốc mở trong cửa sổ phân hệ vẫn dùng được)
                var phanQuyen = Duoc(quyenPhanHe) ? quyenPhanHe : quyenGoc;
                // 07/12/2026 — HẠN CHẾ RIÊNG từng người (HT_QUYEN_RIENG) THẮNG mọi nguồn quyền: vai trò, uỷ quyền, làm thay, quyền phân hệ (X-SB-PH)
                // và ngoại lệ «Dự án của tôi». sp_HT_UYQUYEN_QuyenHieuLuc trả dòng 'qr:<controller>' (Is* = thao tác BỊ BỎ); ceo/admin không có dòng này.
                if (BiChan(act) && (actHoac == ActionType.NONE || BiChan(actHoac))) throw new Exception();
                // 12/12/2026 — PHÂN CẤP THEO DỰ ÁN 3 màn chi phí (BE/Helper/ChiPhiPhanCap.cs): người không có «Chi phí dự án · Xem mọi dự án»
                // chỉ dự án mình chủ trì / quản lý chấm công; quyết định ở đây thay ngoại lệ «Dự án của tôi» / chủ trì bên dưới cho 3 màn này.
                var phanCap = ChiPhiPhanCap.Xet(context, act, controllerName, actionName, Duoc(phanQuyen));
                if (phanCap == true) { base.OnActionExecuting(context); return; }
                if (phanCap == false) throw new Exception();
                // 07/12/2026 — «Dự án của tôi»: quyền thường không đủ → ngoại lệ hẹp theo dự án được phân công chấm công (BE/Helper/DaCuaToiQuyen.cs)
                if (!Duoc(phanQuyen) && DaCuaToiQuyen.ChoPhep(context, act, controllerName, actionName)) { base.OnActionExecuting(context); return; }
                // 07/12/2026 — người CHỦ TRÌ dự án: toàn quyền đúng dự án mình chủ trì (BE/Helper/ChuTriQuyen.cs), qr: đã thắng ở trên
                if (!Duoc(phanQuyen) && ChuTriQuyen.ChoPhep(context, act, controllerQuyen)) { base.OnActionExecuting(context); return; }
                // 08/12/2026 (A2) — người chủ trì (không XEM hệ thống) MỞ danh sách Quản lý dự án / Theo dõi dự án; service tự thu hẹp về dự án mình chủ trì
                if (!Duoc(phanQuyen) && ChuTriQuyen.ChoPhepDanhSachCuaToi(context, act, controllerName, actionName)) { base.OnActionExecuting(context); return; }
                // 14/12/2026 «Làm B» — người đang giữ phiếu tạm ứng / thanh toán / đề nghị thanh toán (hoặc được uỷ quyền) duyệt không cần quyền Duyệt màn (BE/Helper/NguoiGiuPhieuQuyen.cs)
                if (!Duoc(phanQuyen) && NguoiGiuPhieuQuyen.ChoPhep(context, act, controllerName, actionName)) { base.OnActionExecuting(context); return; }
                // (07/12: gộp chuỗi kiểm Is* cũ vào Duoc — cùng kết quả khi không dùng HoacAction; null = không quyền)
                if (!Duoc(phanQuyen)) throw new Exception();

                ////CHECK ATTACK XSS
                //if (Action == ActionType.THEMMOI || Action == ActionType.CAPNHAT || Action == ActionType.DUYET)
                //{
                //    var body = JsonConvert.SerializeObject(context.ActionArguments).ToLower();

                //    //var sanitiser = new HtmlSanitizer();
                //    //var sanitised = sanitiser.Sanitize(body);
                //    //if (body != sanitised)
                //    if (body.Contains("onlick") || body.Contains("console") || body.Contains("script") || body.Contains("function") || body.Contains("alert"))
                //    {
                //        var _res = new { status = 401, Message = "Phát hiện vi phạm bảo mật hệ thống", Data = "Phát hiện vi phạm bảo mật hệ thống" };
                //        context.Result = new JsonResult(_res);
                //        return;
                //    }
                //}
                //CHECK ATTACK XSS

                base.OnActionExecuting(context);
            }
            catch (Exception ex)
            {
                var _res = new { status = StatusCode.BadRequest, Message = "Không có quyền truy cập", Data = "" };
                context.Result = new JsonResult(_res);
            }
        }
    }

    /// <summary>
    /// Gắn lên controller thu chi: thao tác ghi thành công thì phát tín hiệu "TAICHINH" để header tải lại cảnh báo.
    /// Tín hiệu KHÔNG kèm nội dung hay số tiền vì kênh SignalR phát cho mọi người; ai có quyền mới đọc được chi tiết qua API.
    /// </summary>
    [AttributeUsage(AttributeTargets.Class | AttributeTargets.Method)]
    public class BaoBienDongTaiChinhAttribute : ActionFilterAttribute
    {
        private static readonly string[] _thaoTac = { "insert", "update", "delete", "duyet", "xetduyet", "guithongtin", "guichonguoitieptheo" };

        public override void OnActionExecuted(ActionExecutedContext context)
        {
            if (context.Exception != null || context.Result is not OkObjectResult { Value: ApiOkResponse }) return;
            var action = ((Microsoft.AspNetCore.Mvc.Controllers.ControllerActionDescriptor)context.ActionDescriptor).ActionName.ToLower();
            if (!_thaoTac.Any(x => action.StartsWith(x))) return;
            try
            {
                var hub = context.HttpContext.RequestServices.GetService<INotificationHub>();
                _ = hub?.SendMessage(new MODELS.BASE.MODELNotification { NguoiGui = "", NguoiNhan = "", Message = "", Action = "TAICHINH" });
            }
            catch
            {
                // Không để lỗi thông báo ảnh hưởng thao tác thu chi đã lưu
            }
        }
    }
}

using AutoMapper;
using DATABASECONNECT.Infrastructure;
using ENTITIES.DBContent;
using Microsoft.AspNetCore.Http;
using Microsoft.Data.SqlClient;
using Microsoft.Extensions.Configuration;
using MODELS;
using MODELS.BASE;
using MODELS.DUAN.QUANLYCONGVIEC.Dtos;
using MODELS.HETHONG.TAIKHOAN.Dtos;
using MODELS.QUANLYNHANSU.LAMVIECTAINHA.Dtos;
using MODELS.QUANLYNHANSU.NGHIPHEP.Dtos;
using MODELS.THONGKE.THONGKESOGIOCONG.Dtos;
using MODELS.THONGKE.THONGKESOGIOCONG.Requests;
using System.Data;
namespace REPONSITORY.THONGKE.THONGKEGIOCONG
{
    public class THONGKESOGIOCONGService : ITHONGKESOGIOCONGService
    {
        private IUnitOfWork _unitOfWork;
        private IMapper _mapper;
        IHttpContextAccessor _contextAccessor;
        private readonly IConfiguration _config;

        public THONGKESOGIOCONGService(
            IHttpContextAccessor contextAccessor,
            IUnitOfWork unitOfWork,
            IMapper mapper,
            IConfiguration config
        )
        {
            _config = config;
            _unitOfWork = unitOfWork;
            _mapper = mapper;
            _contextAccessor = contextAccessor;
        }
        public BaseResponse<GetListPagingResponse> ThongKeSoGioCongNhanVien(GetListThongKeSoGioCongRequest request)
        {
            BaseResponse<GetListPagingResponse> response = new BaseResponse<GetListPagingResponse>();

            try
            {
                var parameters = new[]
            {
                    new SqlParameter("@iTuNgay", (object?)request.TuNgay ?? DBNull.Value),
                    new SqlParameter("@iDenNgay", (object?)request.DenNgay ?? DBNull.Value),
                    new SqlParameter("@iDonViId", (object?)request.DonViId ?? DBNull.Value),
                    new SqlParameter("@iPhongBanId", (object?)request.PhongBanId ?? DBNull.Value)
            };

                var result = _unitOfWork.GetRepository<MODELThongKeSoGioCong>().ExcuteStoredProcedure("sp_ThongKe_SoGioCongNhanVien", parameters).ToList();
                GetListPagingResponse resposeData = new GetListPagingResponse();
                resposeData.PageIndex = request.PageIndex;
                resposeData.Data = result;
                response.Data = resposeData;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }
            return response;
        }

        /// <summary>Phạm vi dữ liệu của người gọi để làm khoá bộ nhớ tạm: «xem tất cả» / đơn vị đang chọn; có dự án phân công chéo ngoài đơn vị thì riêng từng người.</summary>
        private string PhamViDonVi(Guid taiKhoanId)
        {
            var dv = _unitOfWork.GetRepository<TAIKHOAN_DONVI>().GetAll(x => x.TaiKhoanId == taiKhoanId && x.IsDangChon && x.IsActived)
                .Select(x => new { x.DonViId, x.IsXemTatCa }).ToList();
            if (dv.Any(x => x.IsXemTatCa)) return "tatca";
            if (dv.Count != 1) return "nguoi-" + taiKhoanId;
            var donVi = dv[0].DonViId;
            return _unitOfWork.GetRepository<DUAN_QUANLYDUAN>().GetAll(x => x.DonViId != null && x.DonViId != donVi).Any() ? "nguoi-" + taiKhoanId : "dv-" + donVi;
        }

        public BaseResponse<List<ThongKeGioCongThang>> GetThongKeGioCongPhongBan(
     GetThongKeGioCongPhongBanRequest request)
        {
            var response = new BaseResponse<List<ThongKeGioCongThang>>();
            try
            {
                var userName = _contextAccessor.HttpContext?.User?.Identity?.Name;
                if (string.IsNullOrWhiteSpace(userName))
                    throw new Exception("Không xác định được tài khoản đăng nhập.");
                var me = _unitOfWork.GetRepository<TAIKHOAN>()
                    .Find(x => x.UserName == userName && !x.IsDeleted);
                if (me == null)
                    throw new Exception("Không tìm thấy tài khoản đăng nhập.");
                // Giờ Việt Nam không đổi theo mùa; không phụ thuộc bộ múi giờ của máy chủ
                var today = DateTime.UtcNow.AddHours(7).Date;
                if (request == null ||
                    request.NamTu < 2000 ||
                    request.NamDen > today.Year ||
                    request.NamTu > request.NamDen ||
                    request.NamDen - request.NamTu > 9)
                    throw new Exception("Khoảng năm không hợp lệ; chọn tối đa 10 năm.");
                var data = new List<ThongKeGioCongThang>();
                for (var nam = request.NamTu; nam <= request.NamDen; nam++)
                    for (var thang = 1; thang <= (nam == today.Year ? today.Month : 12); thang++) data.Add(new ThongKeGioCongThang { Nam = nam, Thang = thang });
                // Tháng cũ ít đổi nên nhớ lâu, hai tháng gần nhất nhớ ngắn; tháng chưa có thì chạy bốn tháng một lúc, mỗi tháng một kết nối
                // 16/12/2026 (dự án / dữ liệu đơn vị nào đơn vị đó thấy): số đọc theo quyền đơn vị của người mở nên chỉ dùng chung cho người cùng phạm vi
                var phamVi = PhamViDonVi(me.Id);
                string Khoa(ThongKeGioCongThang x) => "giocong6:" + phamVi + ":" + x.Nam + "-" + x.Thang;
                var thieu = new List<ThongKeGioCongThang>();
                foreach (var x in data) if (System.Runtime.Caching.MemoryCache.Default.Get(Khoa(x)) is List<MODELThongKeSoGioCong> nho) x.NhanVien = nho; else thieu.Add(x);
                void Doc(IUnitOfWork uow, ThongKeGioCongThang x)
                {
                    var tuNgay = new DateTime(x.Nam, x.Thang, 1); var gan = tuNgay > today.AddMonths(-2); var denNgay = x.Nam == today.Year && x.Thang == today.Month ? today : tuNgay.AddMonths(1).AddDays(-1);
                    x.NhanVien = uow.GetRepository<MODELThongKeSoGioCong>().ExcuteStoredProcedure("sp_ThongKe_SoGioCongNhanVien", new[]
                    {
                        new SqlParameter("@iTuNgay", tuNgay),
                        new SqlParameter("@iDenNgay", denNgay),
                        new SqlParameter("@iDonViId", DBNull.Value),
                        new SqlParameter("@iPhongBanId", DBNull.Value)
                    }).ToList();
                    // 11/12/2026 tối — đặc tả giờ công mục 4: gắn giờ duyệt chia đều theo người (không đổi SP giờ công dùng cho lương); lỗi thì bỏ qua, giữ số cũ
                    try
                    {
                        var dc = uow.GetRepository<MODELThongKeSoGioCong>().ExcuteStoredProcedure("sp_QCV_GioDuyetChia_TheoNguoi", new[]
                        {
                            new SqlParameter("@iTuNgay", tuNgay),
                            new SqlParameter("@iDenNgay", denNgay)
                        }).Where(d => !string.IsNullOrEmpty(d.UserName)).GroupBy(d => d.UserName!.ToLowerInvariant()).ToDictionary(g => g.Key, g => g.First());
                        foreach (var nv in x.NhanVien)
                            if (!string.IsNullOrEmpty(nv.UserName) && dc.TryGetValue(nv.UserName.ToLowerInvariant(), out var gd))
                            {
                                nv.GioDuyetChia = gd.GioDuyetChia;
                                nv.GioQuyDoiKPI = gd.GioQuyDoiKPI;   // 11/12/2026 tối: cột «Quy đổi KPI»
                                nv.DiemTichLuy = gd.DiemTichLuy;     // 11/12/2026 tối: cột «Điểm tích luỹ» (xếp hạng)
                                // 11/12/2026 tối (chủ dự án «Lấy giờ từ công việc»): tháng KHÔNG có chấm công thì giờ thống kê (chỉ tính ngày có chấm công) = 0
                                //   (kể cả có ngày chấm công nhưng thống kê ra 0 giờ, vd hieutc / thaoltt T10/2026) → lấy giờ gốc đã ghi trong công việc cấp lá (cùng nguồn điểm tháng, gồm OT) làm giờ làm việc, gắn cờ để FE ghi chú «theo công việc».
                                //   Chỉ ở màn thống kê; SP giờ công cho lương không đổi.
                                nv.GioCongViec = gd.GioCongViec;
                                if ((nv.SoGioCong ?? 0) + (nv.SoGioOT ?? 0) + (nv.SoGioCongOTWeekend ?? 0) == 0 && (gd.GioCongViec ?? 0) > 0)
                                {
                                    nv.SoGioCong = gd.GioCongViec;
                                    nv.GioTuCongViec = true;
                                }
                            }
                        // 11/12/2026 tối (chủ dự án): bỏ người đã nghỉ việc trong kỳ / loại không lương / thuộc Ban Giám Đốc (cột BoQua của SP)
                        x.NhanVien = x.NhanVien.Where(nv => string.IsNullOrEmpty(nv.UserName) || !(dc.TryGetValue(nv.UserName.ToLowerInvariant(), out var g2) && g2.BoQua == true)).ToList();
                        // 11/12/2026 tối (chủ dự án «những người không có tài khoản thì cũng không thể hiện»): SP bản 4 trả mọi tài khoản còn dùng (cờ CoTaiKhoan)
                        //   → bỏ dòng không có tên đăng nhập hoặc tài khoản không còn trong danh sách. SP cũ (bản 3) không có cờ thì giữ nguyên như trước.
                        if (dc.Values.Any(d => d.CoTaiKhoan == true))
                            x.NhanVien = x.NhanVien.Where(nv => !string.IsNullOrEmpty(nv.UserName) && dc.ContainsKey(nv.UserName.ToLowerInvariant())).ToList();
                    }
                    catch { }
                    System.Runtime.Caching.MemoryCache.Default.Set(Khoa(x), x.NhanVien, DateTimeOffset.Now.AddMinutes(gan ? 2 : 30));
                }
                var nha = _contextAccessor?.HttpContext?.RequestServices?.GetService(typeof(Microsoft.Extensions.DependencyInjection.IServiceScopeFactory)) as Microsoft.Extensions.DependencyInjection.IServiceScopeFactory;
                if (nha == null || thieu.Count < 2) thieu.ForEach(x => Doc(_unitOfWork, x));
                else
                    try
                    {
                        Parallel.ForEach(thieu, new ParallelOptions { MaxDegreeOfParallelism = 4 }, x =>
                        {
                            using var pham = nha.CreateScope();
                            Doc((IUnitOfWork)pham.ServiceProvider.GetService(typeof(IUnitOfWork))!, x);
                        });
                    }
                    catch (AggregateException ex) { throw ex.InnerException ?? ex; }
                LocNguoiTraLuong(data);
                response.Data = data;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }
            return response;
        }



        // Nhắc việc dự kiến › thống kê giờ công (30/11/2026): chỉ giữ người CÓ TRẢ LƯƠNG trong tháng —
        // tài khoản có NhanSuId nằm trong bảng lương tháng (HR_BANGLUONG_THANG) hoặc lương khoán CTV (HR_LUONGKHOAN_THANG).
        // Tháng chưa lập bảng lương (tháng đang chạy) thì dùng bảng lương gần nhất trước đó của từng loại.
        // Loại tài khoản hệ thống/thử nghiệm (Quản trị hệ thống, Liên thông chấm công, Nhân viên marketing…) và tài khoản trùng người.
        // HR_TRALUONG_THANG (30/11/2026): danh sách người được trả lương đối chiếu từ chứng từ chi lương thật (Drive).
        // Tháng nào có dữ liệu ở bảng này thì bảng này là danh sách CHUẨN của tháng đó; tháng chưa có thì giữ cách cũ.
        private void LocNguoiTraLuong(List<ThongKeGioCongThang> data)
        {
            if (data.Count == 0) return;
            var luong = _unitOfWork.GetRepository<HR_BANGLUONG_THANG>().GetAll(x => !x.IsDeleted).Select(x => new { x.NhanSuId, x.Nam, x.Thang }).ToList();
            var khoan = _unitOfWork.GetRepository<HR_LUONGKHOAN_THANG>().GetAll(x => !x.IsDeleted).Select(x => new { x.NhanSuId, x.Nam, x.Thang }).ToList();
            var traLuong = new List<MODELTraLuongThang>();
            try { traLuong = _unitOfWork.GetRepository<MODELTraLuongThang>().ExcuteStoredProcedure("sp_HR_TraLuong_DanhSach", new[] { new SqlParameter("@iNam", DBNull.Value), new SqlParameter("@iThang", DBNull.Value) }).ToList(); }
            catch { traLuong = new List<MODELTraLuongThang>(); }   // CSDL chưa có bảng/SP thì giữ cách cũ
            var traTheoKy = traLuong.GroupBy(x => x.Nam * 12 + x.Thang).ToDictionary(g => g.Key, g => g.Select(x => x.NhanSuId).ToHashSet());
            if (luong.Count == 0 && khoan.Count == 0 && traLuong.Count == 0) return;   // chưa có dữ liệu lương thì không lọc (tránh trống trơn)
            var user = _unitOfWork.GetRepository<TAIKHOAN>().GetAll(x => !x.IsDeleted && x.NhanSuId != null).Select(x => new { x.UserName, x.NhanSuId }).ToList()
                .Where(x => !string.IsNullOrWhiteSpace(x.UserName)).GroupBy(x => x.NhanSuId!.Value).ToDictionary(g => g.Key, g => g.Select(x => x.UserName!.Trim().ToLowerInvariant()).ToList());
            HashSet<Guid> Ky<T>(IEnumerable<T> ds, Func<T, int> ky, Func<T, Guid> ns, int k)
            {
                var co = ds.Select(ky).Where(x => x <= k).DefaultIfEmpty(-1).Max();   // kỳ lương gần nhất ≤ tháng đang xem
                return co < 0 ? new HashSet<Guid>() : ds.Where(x => ky(x) == co).Select(ns).ToHashSet();
            }
            foreach (var x in data)
            {
                if (x.NhanVien == null) continue;
                int k = x.Nam * 12 + x.Thang;
                HashSet<Guid> ns;
                if (traTheoKy.TryGetValue(k, out var daTra)) ns = new HashSet<Guid>(daTra);   // tháng đã đối chiếu chứng từ chi lương
                else { ns = Ky(luong, a => a.Nam * 12 + a.Thang, a => a.NhanSuId, k); ns.UnionWith(Ky(khoan, a => a.Nam * 12 + a.Thang, a => a.NhanSuId, k)); }
                var tk = ns.Where(user.ContainsKey).SelectMany(n => user[n]).ToHashSet();
                // Một nhân sự nhiều tài khoản: giữ tài khoản có nhiều giờ nhất để không lặp tên
                // 01/12/2026 (người dùng): chỉ thống kê nhân viên VỪA được trả lương VỪA có chấm công trong kỳ (SoNgayChamCong > 0)
                // 11/12/2026 tối (chủ dự án «đảm bảo công thức tính tự động»): tháng đã có điểm tích luỹ KPI (HR_DIEMTHANG, tính tự động) vẫn giữ
                //   dù thiếu dữ liệu chấm công / bảng lương → cột «Điểm tích luỹ» luôn bằng điểm đã tính ở Điểm đánh giá.
                x.NhanVien = x.NhanVien.Where(n => n.UserName != null && ((n.SoNgayChamCong > 0 && tk.Contains(n.UserName.Trim().ToLowerInvariant())) || (n.DiemTichLuy ?? 0) > 0))
                    .GroupBy(n => { var ns = user.FirstOrDefault(u => u.Value.Contains(n.UserName!.Trim().ToLowerInvariant())).Key; return ns != Guid.Empty ? ns.ToString() : "u:" + n.UserName!.Trim().ToLowerInvariant(); })   // tài khoản chưa gắn nhân sự không bị gộp chung
                    .Select(g => g.OrderByDescending(n => n.SoGioCong ?? 0).First()).ToList();
            }
        }

        // 11/12/2026 tối — CEO quản lý loại trừ / chỉ định ẩn ở Kết quả tích luỹ. Quyền CEO kiểm trong SP (fn_HT_LaCeo theo tài khoản đăng nhập).
        // Ghi xong xoá bộ nhớ tạm giờ công ("giocong6:") để bảng thống kê tính lại ngay theo danh sách mới.
        public BaseResponse<List<MODELThongKeLoaiTru>> LoaiTru(ThongKeLoaiTruRequest request)
        {
            var response = new BaseResponse<List<MODELThongKeLoaiTru>>();
            try
            {
                var u = _contextAccessor?.HttpContext?.User?.Identity?.Name ?? "";
                var lenh = (request.Lenh ?? "ds").Trim().ToLowerInvariant();
                response.Data = _unitOfWork.GetRepository<MODELThongKeLoaiTru>().ExcuteStoredProcedure("sp_QCV_ThongKe_LoaiTru", new[]
                {
                    new SqlParameter("@iUserName", u),
                    new SqlParameter("@iLenh", lenh),
                    new SqlParameter("@iId", (object?)request.Id ?? DBNull.Value),
                    new SqlParameter("@iTaiKhoanId", (object?)request.TaiKhoanId ?? DBNull.Value),
                    new SqlParameter("@iNhanSuId", (object?)request.NhanSuId ?? DBNull.Value),
                    new SqlParameter("@iLoai", (object?)request.Loai ?? DBNull.Value),
                    new SqlParameter("@iLyDo", (object?)request.LyDo ?? DBNull.Value)
                }).ToList();
                if (lenh != "ds")
                    foreach (var k in System.Runtime.Caching.MemoryCache.Default.Select(x => x.Key).Where(k => k.StartsWith("giocong")).ToList())
                        System.Runtime.Caching.MemoryCache.Default.Remove(k);
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex is SqlException se ? se.Errors.Cast<SqlError>().FirstOrDefault()?.Message ?? se.Message : ex.Message;
            }
            return response;
        }

        public BaseResponse<MODELHeaderCaNhan> GetHeaderCaNhan()
        {
            var response = new BaseResponse<MODELHeaderCaNhan>();
            try
            {
                var identity = _contextAccessor.HttpContext?.User?.Identity;
                if (identity?.IsAuthenticated != true || string.IsNullOrWhiteSpace(identity.Name))
                    throw new InvalidOperationException("Không xác định được tài khoản đăng nhập.");
                var userName = identity.Name;
                var me = _unitOfWork.GetRepository<TAIKHOAN>().Find(x => x.UserName == userName && !x.IsDeleted && x.IsActived);
                if (me == null) throw new InvalidOperationException("Tài khoản không hợp lệ.");
                var parameters = new[]
                {
                    new SqlParameter("@iUserId", SqlDbType.UniqueIdentifier) { Value = me.Id },
                    // Ngày Việt Nam tính bên SQL; không nhận ngày hoặc ID từ client.
                    new SqlParameter("@iTrangThaiChiTietHoanThanh", SqlDbType.Int) { Value = 6 }
                };
                response.Data = _unitOfWork.GetRepository<MODELHeaderCaNhan>()
                    .ExcuteStoredProcedure("sp_HEADER_CaNhan", parameters).FirstOrDefault();
                if (response.Data == null) throw new InvalidOperationException("Không có kết quả thống kê.");
            }
            catch (Exception)
            {
                response.Error = true;
                response.Message = "Không thể tải thống kê cá nhân.";
            }
            return response;
        }

        #region CẢNH BÁO CHỜ TÔI DUYỆT / XÁC NHẬN
        private const int CANHBAO_SO_DONG = 10;

        /// <summary>
        /// Gom các việc đã chuyển đến tài khoản đăng nhập và đang chờ duyệt / xác nhận.
        /// Dữ liệu đọc trực tiếp từ trạng thái của từng chức năng nên duyệt xong sẽ tự hết.
        /// </summary>
        public BaseResponse<MODELCanhBaoDuyet> GetCanhBaoDuyet()
        {
            var response = new BaseResponse<MODELCanhBaoDuyet>();
            try
            {
                var identity = _contextAccessor.HttpContext?.User?.Identity;
                if (identity?.IsAuthenticated != true || string.IsNullOrWhiteSpace(identity.Name))
                    throw new InvalidOperationException("Không xác định được tài khoản đăng nhập.");
                var userName = identity.Name;
                var me = _unitOfWork.GetRepository<TAIKHOAN>().Find(x => x.UserName == userName && !x.IsDeleted && x.IsActived);
                if (me == null) throw new InvalidOperationException("Tài khoản không hợp lệ.");

                var phanQuyen = _unitOfWork.GetRepository<MODELPhanQuyen>()
                    .ExcuteStoredProcedure("sp_TaiKhoan_LayDanhSachPhanQuyenTheoUser", new[] { new SqlParameter("@UserId", me.Id) })
                    .Where(x => x.ControllerName != null).ToList();
                var quyenDuyet = phanQuyen.Where(x => x.IsDuyet).Select(x => x.ControllerName.Trim().ToLower()).ToHashSet();
                // Chỉ báo việc thuộc chức năng người dùng xem được
                var quyenXem = phanQuyen.Where(x => x.IsXem).Select(x => x.ControllerName.Trim().ToLower()).ToHashSet();

                var data = new MODELCanhBaoDuyet();

                if (quyenDuyet.Contains("nghiphepcontroller"))
                    ThemCanhBao(data, "NGHIPHEP", "Duyệt nghỉ phép", nhom => CanhBaoNghiPhep(nhom, me));
                if (quyenDuyet.Contains("lamviectainhacontroller"))
                    ThemCanhBao(data, "LAMVIECTAINHA", "Duyệt làm việc tại nhà", nhom => CanhBaoLamViecTaiNha(nhom, me));

                if (quyenXem.Contains("quanlytamungcontroller")) ThemCanhBao(data, "TAMUNG", "Duyệt tạm ứng", nhom => CanhBaoTamUng(nhom, me));
                if (quyenXem.Contains("quanlythanhtoantamungcontroller")) ThemCanhBao(data, "THANHTOANTAMUNG", "Duyệt thanh toán tạm ứng", nhom => CanhBaoThanhToanTamUng(nhom, me));
                if (quyenXem.Contains("quanlydenghithanhtoancontroller")) ThemCanhBao(data, "DENGHITHANHTOAN", "Duyệt đề nghị thanh toán", nhom => CanhBaoDeNghiThanhToan(nhom, me));

                if (quyenDuyet.Contains("kehoachchiphicontroller"))
                    ThemCanhBao(data, "KEHOACHCHIPHI", "Duyệt kế hoạch chi phí", CanhBaoKeHoachChiPhi);

                if (quyenXem.Contains("quanlycongvieccontroller")) ThemCanhBao(data, "CONGVIECMOI", "Xác nhận công việc mới", nhom => CanhBaoCongViec(nhom, me, 0, false));
                if (quyenXem.Contains("quanlycongvieccontroller")) ThemCanhBao(data, "CONGVIECHOANTHANH", "Duyệt hoàn thành công việc", nhom => CanhBaoCongViec(nhom, me, 5, true));
                if (quyenXem.Contains("quanlycongvieccontroller")) ThemCanhBao(data, "KETQUAFIX", "Xác nhận kết quả fix lỗi", nhom => CanhBaoKetQuaFix(nhom, me));
                if (quyenXem.Contains("taisandangquanlycontroller")) ThemCanhBao(data, "TAISAN", "Xác nhận tài sản được giao", nhom => CanhBaoTaiSan(nhom, me));

                data.Tong = data.Nhom.Sum(x => x.SoLuong);
                response.Data = data;
            }
            catch (Exception)
            {
                response.Error = true;
                response.Message = "Không thể tải danh sách chờ duyệt.";
            }
            return response;
        }

        // Một chức năng lỗi không làm mất cảnh báo của các chức năng còn lại.
        private static void ThemCanhBao(MODELCanhBaoDuyet data, string ma, string tenGoi, Action<MODELCanhBaoDuyetNhom> nap)
        {
            try
            {
                var nhom = new MODELCanhBaoDuyetNhom { Ma = ma, TenGoi = tenGoi };
                nap(nhom);
                if (nhom.SoLuong > 0) data.Nhom.Add(nhom);
            }
            catch (Exception ex)
            {
                data.KhongTaiDuoc.Add(tenGoi);
                data.LoiNoiBo.Add(ma + ": " + ex.Message);
            }
        }

        private static SqlParameter TongDong()
        {
            return new SqlParameter("@oTotalRow", SqlDbType.BigInt) { Direction = ParameterDirection.Output };
        }

        // Dùng lại store danh sách để điều kiện "đơn của nhân sự do tôi quản lý" luôn khớp màn hình duyệt.
        private void CanhBaoNghiPhep(MODELCanhBaoDuyetNhom nhom, TAIKHOAN me)
        {
            var parameters = new[]
            {
                new SqlParameter("@iTextSearch", DBNull.Value),
                new SqlParameter("@iTuNgay", DBNull.Value),
                new SqlParameter("@iDenNgay", DBNull.Value),
                new SqlParameter("@iLoaiPhepId", SqlDbType.UniqueIdentifier) { Value = DBNull.Value },
                new SqlParameter("@iTrangThaiDuyetId", (int)MODELS.COMMON.TrangThaiDuyetNghiPhep.ChoDuyet),
                new SqlParameter("@iUserId", me.Id),
                new SqlParameter("@iXuLyCongViec", true),
                new SqlParameter("@iPageIndex", SqlDbType.Int) { Value = 0 },
                new SqlParameter("@iRowsPerPage", int.MaxValue),
                TongDong()
            };
            var don = _unitOfWork.GetRepository<MODELNghiPhepGetListPaging>()
                .ExcuteStoredProcedure("sp_NS_NGHIPHEP_GetListPaging", parameters)
                .Where(x => x.UserId != me.Id)
                .ToList();
            nhom.SoLuong = don.Count;
            nhom.ChiTiet = don.Take(CANHBAO_SO_DONG).Select(x => new MODELCanhBaoDuyetChiTiet
            {
                Id = x.Id,
                TieuDe = string.Format("{0:dd/MM/yyyy} - {1:dd/MM/yyyy}: {2}", x.TuNgay, x.DenNgay, x.LyDo),
                NguoiGui = x.NguoiLamDon,
                Ngay = x.NgaySua
            }).ToList();
        }

        private void CanhBaoLamViecTaiNha(MODELCanhBaoDuyetNhom nhom, TAIKHOAN me)
        {
            var parameters = new[]
            {
                new SqlParameter("@iTextSearch", DBNull.Value),
                new SqlParameter("@iTuNgay", DBNull.Value),
                new SqlParameter("@iDenNgay", DBNull.Value),
                new SqlParameter("@iTrangThaiDuyetId", (int)MODELS.COMMON.TrangThaiDuyetLamViecTaiNha.ChoDuyet),
                new SqlParameter("@iUserId", me.Id),
                new SqlParameter("@iXuLyCongViec", true),
                new SqlParameter("@iPageIndex", SqlDbType.Int) { Value = 0 },
                new SqlParameter("@iRowsPerPage", int.MaxValue),
                TongDong()
            };
            var don = _unitOfWork.GetRepository<MODELLamViecTaiNhaGetListPaging>()
                .ExcuteStoredProcedure("sp_NS_LAMVIECTAINHAN_GetListPaging", parameters)
                .Where(x => x.UserId != me.Id)
                .ToList();
            nhom.SoLuong = don.Count;
            nhom.ChiTiet = don.Take(CANHBAO_SO_DONG).Select(x => new MODELCanhBaoDuyetChiTiet
            {
                Id = x.Id,
                TieuDe = string.Format("{0:dd/MM/yyyy}: {1}", x.ThoiGian, x.LyDo),
                NguoiGui = x.NguoiLamDon,
                Ngay = x.NgaySua
            }).ToList();
        }

        // Quy trình tự động: duyệt xong phiếu được chuyển cho người kế tiếp (đổi NguoiXacNhanId).
        // Quy trình thủ công: người duyệt có thể vẫn đang giữ phiếu nên loại phiếu chính tôi đã duyệt.
        private bool LaQuyTrinhTuDong()
        {
            return bool.TryParse(_config["Config:PhieuTaiChinhTuDong"], out var tuDong) && tuDong;
        }

        private void CanhBaoTamUng(MODELCanhBaoDuyetNhom nhom, TAIKHOAN me)
        {
            var query = _unitOfWork.GetRepository<DM_QUANLYTAMUNG>()
                .GetAll(x => !x.isDeleted && !x.IsDuyet && x.NguoiXacNhanId == me.Id && x.NguoiYeuCau != me.UserName);
            if (!LaQuyTrinhTuDong())
                query = query.Where(x => x.TruongPhongId != me.Id && x.TongGiamDocId != me.Id && x.KeToanId != me.Id);
            NapPhieu(nhom, query.Select(x => new PhieuCho { Id = x.Id, LyDo = x.LyDo, SoTien = x.SoTienTamUng, NguoiGui = x.NguoiYeuCau, Ngay = x.NgaySua ?? x.NgayTao }));
        }

        private void CanhBaoThanhToanTamUng(MODELCanhBaoDuyetNhom nhom, TAIKHOAN me)
        {
            var query = _unitOfWork.GetRepository<DM_QUANLYTHANHTOANTAMUNG>()
                .GetAll(x => !x.isDeleted && !x.IsDuyet && x.NguoiXacNhanId == me.Id && x.NguoiDeNghi != me.UserName);
            if (!LaQuyTrinhTuDong())
                query = query.Where(x => x.TruongPhongId != me.Id && x.TongGiamDocId != me.Id && x.KeToanId != me.Id);
            NapPhieu(nhom, query.Select(x => new PhieuCho { Id = x.Id, LyDo = x.LyDo ?? x.NoiDung, SoTien = x.SoTienThanhToanTamUng, NguoiGui = x.NguoiDeNghi, Ngay = x.NgaySua ?? x.NgayTao }));
        }

        private void CanhBaoDeNghiThanhToan(MODELCanhBaoDuyetNhom nhom, TAIKHOAN me)
        {
            var query = _unitOfWork.GetRepository<DM_QUANLYDENGHITHANHTOAN>()
                .GetAll(x => !x.isDeleted && !x.IsDuyet && x.NguoiXacNhanId == me.Id && x.NguoiDeNghi != me.UserName);
            if (!LaQuyTrinhTuDong())
                query = query.Where(x => x.TruongPhongId != me.Id && x.TongGiamDocId != me.Id && x.KeToanId != me.Id);
            NapPhieu(nhom, query.Select(x => new PhieuCho { Id = x.Id, LyDo = x.LyDo, SoTien = x.SoTienThanhToan, NguoiGui = x.NguoiDeNghi, Ngay = x.NgaySua ?? x.NgayTao }));
        }

        private class PhieuCho
        {
            public Guid Id { get; set; }
            public string? LyDo { get; set; }
            public double? SoTien { get; set; }
            public string? NguoiGui { get; set; }
            public DateTime Ngay { get; set; }
        }

        private void NapPhieu(MODELCanhBaoDuyetNhom nhom, IQueryable<PhieuCho> query)
        {
            nhom.SoLuong = query.Count();
            if (nhom.SoLuong == 0) return;
            var phieu = query.OrderByDescending(x => x.Ngay).Take(CANHBAO_SO_DONG).ToList();
            var hoTen = LayHoTen(phieu.Select(x => x.NguoiGui));
            nhom.ChiTiet = phieu.Select(x => new MODELCanhBaoDuyetChiTiet
            {
                Id = x.Id,
                TieuDe = string.Format(System.Globalization.CultureInfo.GetCultureInfo("vi-VN"), "{0:N0} đ - {1}", x.SoTien ?? 0, x.LyDo),
                NguoiGui = TimHoTen(hoTen, x.NguoiGui),
                Ngay = x.Ngay
            }).ToList();
        }

        private Dictionary<string, string> LayHoTen(IEnumerable<string?> userNames)
        {
            var names = userNames.Where(x => !string.IsNullOrWhiteSpace(x)).Select(x => x!).Distinct().ToList();
            return _unitOfWork.GetRepository<TAIKHOAN>().GetAll(x => names.Contains(x.UserName) && !x.IsDeleted)
                .Select(x => new { x.UserName, x.HoLot, x.Ten })
                .ToList()
                .GroupBy(x => x.UserName, StringComparer.OrdinalIgnoreCase)
                .ToDictionary(x => x.Key, x => (x.First().HoLot + " " + x.First().Ten).Trim(), StringComparer.OrdinalIgnoreCase);
        }

        private static string? TimHoTen(Dictionary<string, string> hoTen, string? userName)
        {
            return userName != null && hoTen.TryGetValue(userName, out var ten) ? ten : userName;
        }

        // Giống màn hình danh sách: mỗi dự án chỉ xét phiên bản kế hoạch mới nhất.
        private void CanhBaoKeHoachChiPhi(MODELCanhBaoDuyetNhom nhom)
        {
            var repo = _unitOfWork.GetRepository<DUAN_KEHOACH_CHIPHI>();
            var keHoach = repo.GetAll(x => x.TrangThai == 1 && !x.IsDeleted)
                .Select(x => new { x.Id, x.DuAnId, x.PhienBan, x.TongChiPhiKeHoach, x.NguoiSua, x.NgaySua })
                .ToList();
            if (keHoach.Count == 0) return;
            var duAnIds = keHoach.Select(x => x.DuAnId).Distinct().ToList();
            var moiNhat = repo.GetAll(x => duAnIds.Contains(x.DuAnId) && !x.IsDeleted)
                .GroupBy(x => x.DuAnId)
                .Select(x => new { DuAnId = x.Key, PhienBan = x.Max(y => y.PhienBan) })
                .ToDictionary(x => x.DuAnId, x => x.PhienBan);
            keHoach = keHoach.Where(x => x.PhienBan == moiNhat[x.DuAnId]).OrderByDescending(x => x.NgaySua).ToList();
            nhom.SoLuong = keHoach.Count;
            keHoach = keHoach.Take(CANHBAO_SO_DONG).ToList();
            var hoTen = LayHoTen(keHoach.Select(x => (string?)x.NguoiSua));
            var tenDuAn = _unitOfWork.GetRepository<DUAN_QUANLYDUAN>().GetAll(x => duAnIds.Contains(x.Id))
                .Select(x => new { x.Id, x.TenDuAn })
                .ToDictionary(x => x.Id, x => x.TenDuAn);
            nhom.ChiTiet = keHoach.Select(x => new MODELCanhBaoDuyetChiTiet
            {
                Id = x.Id,
                TieuDe = string.Format(System.Globalization.CultureInfo.GetCultureInfo("vi-VN"), "{0:N0} đ - {1}", x.TongChiPhiKeHoach, tenDuAn.GetValueOrDefault(x.DuAnId)),
                NguoiGui = TimHoTen(hoTen, x.NguoiSua),
                Ngay = x.NgaySua
            }).ToList();
        }

        // Cùng store với lưới Phân việc; bỏ việc do chính tôi thực hiện vì đó không phải việc chờ tôi duyệt.
        private void CanhBaoCongViec(MODELCanhBaoDuyetNhom nhom, TAIKHOAN me, int trangThaiId, bool isXacNhan)
        {
            var congViec = LayCongViecLanhDao(me, trangThaiId, isXacNhan, null, 100, out var tong);
            var cuaToi = tong <= congViec.Count ? congViec.Count(x => x.NguoiThucHienId == me.Id) : 0;
            if (tong > congViec.Count)
                LayCongViecLanhDao(me, trangThaiId, isXacNhan, me.Id, 1, out cuaToi);
            nhom.SoLuong = Math.Max(0, tong - cuaToi);
            nhom.ChiTiet = congViec.Where(x => x.NguoiThucHienId != me.Id).Take(CANHBAO_SO_DONG).Select(x => new MODELCanhBaoDuyetChiTiet
            {
                Id = x.Id,
                TieuDe = string.IsNullOrWhiteSpace(x.DuAn) ? x.TenCongViec ?? string.Empty : x.TenCongViec + " - " + x.DuAn,
                NguoiGui = x.NguoiThucHien,
                Ngay = x.NgaySua ?? x.NgayTao
            }).ToList();
        }

        private List<MODELQuanLyCongViecPhanViec> LayCongViecLanhDao(TAIKHOAN me, int trangThaiId, bool isXacNhan, Guid? nguoiThucHienId, int soDong, out int tong)
        {
            var tongDong = TongDong();
            var parameters = new[]
            {
                new SqlParameter("@iUserNameId", me.Id),
                new SqlParameter("@iTrangThaiId", SqlDbType.Int) { Value = trangThaiId },
                new SqlParameter("@iNguoiThucHienId", SqlDbType.UniqueIdentifier) { Value = (object?)nguoiThucHienId ?? DBNull.Value },
                new SqlParameter("@iPageIndex", SqlDbType.Int) { Value = 0 },
                new SqlParameter("@iRowsPerPage", soDong),
                new SqlParameter("@iIsLanhDao", true),
                new SqlParameter("@iIsXacNhan", isXacNhan),
                tongDong
            };
            var result = _unitOfWork.GetRepository<MODELQuanLyCongViecPhanViec>()
                .ExcuteStoredProcedure("sp_DUAN_QUANLYCONGVIEC_GetList_PhanViec_Paging", parameters)
                .ToList();
            tong = tongDong.Value == null || tongDong.Value == DBNull.Value ? 0 : Convert.ToInt32(tongDong.Value);
            return result;
        }

        // Cùng điều kiện CanReview của màn hình test/fix: lỗi tôi tạo, việc đang giao lại cho tôi, đã có kết quả fix.
        private void CanhBaoKetQuaFix(MODELCanhBaoDuyetNhom nhom, TAIKHOAN me)
        {
            var congViec = _unitOfWork.GetRepository<DUAN_QUANLYCONGVIEC>()
                .GetAll(x => !x.IsDeleted && x.AssignTo == me.Id && x.NguoiThucHienId != me.Id && x.TrangThaiId != 6)
                .Select(x => new { x.Id, x.TenCongViec })
                .ToDictionary(x => x.Id, x => x.TenCongViec);
            if (congViec.Count == 0) return;
            var congViecIds = congViec.Keys.ToList();
            var meId = me.Id.ToString();
            var tatCa = _unitOfWork.GetRepository<DUAN_QUANLYCONGVIEC_LOI>()
                .GetAll(x => !x.IsDeleted && congViecIds.Contains(x.CongViecId))
                .Select(x => new { x.Id, x.CongViecId, x.TenGoi, x.NguoiTao, x.NguoiSua, x.NgayTao, x.NgayFix, x.TrangThaiId, x.TrangThaiXuLyId, x.IsCoLoi, x.ParentLoiId, x.LanXuLy })
                .ToList();
            var ketQua = tatCa.GroupBy(x => x.ParentLoiId ?? x.Id)
                .Select(x => x.OrderBy(y => y.LanXuLy).ThenBy(y => y.NgayTao).ThenBy(y => y.Id).Last())
                .Where(x => x.NgayFix.HasValue && x.IsCoLoi && x.TrangThaiId != true && x.TrangThaiXuLyId != 6
                    && (string.Equals(x.NguoiTao?.Trim(), me.UserName, StringComparison.OrdinalIgnoreCase)
                        || string.Equals(x.NguoiTao?.Trim(), meId, StringComparison.OrdinalIgnoreCase)))
                .OrderByDescending(x => x.NgayFix)
                .ToList();
            nhom.SoLuong = ketQua.Count;
            ketQua = ketQua.Take(CANHBAO_SO_DONG).ToList();
            var hoTen = LayHoTen(ketQua.Select(x => x.NguoiSua));
            nhom.ChiTiet = ketQua.Select(x => new MODELCanhBaoDuyetChiTiet
            {
                Id = x.Id,
                TieuDe = x.TenGoi + " - " + congViec[x.CongViecId],
                NguoiGui = TimHoTen(hoTen, x.NguoiSua),
                Ngay = x.NgayFix
            }).ToList();
        }

        private void CanhBaoTaiSan(MODELCanhBaoDuyetNhom nhom, TAIKHOAN me)
        {
            // [11/12/2026] ưu tiên TAIKHOAN.NhanSuId (mã nhân sự đã đổi theo quy cách, không còn = tên đăng nhập)
            var nhanSu = (me.NhanSuId.HasValue ? _unitOfWork.GetRepository<THONGTINNHANSU>().Find(x => x.Id == me.NhanSuId.Value && !x.IsDeleted) : null)
                         ?? _unitOfWork.GetRepository<THONGTINNHANSU>().Find(x => !x.IsDeleted && ((me.MaNV != null && x.MaNhanSu == me.MaNV) || x.MaNhanSu == me.UserName));
            if (nhanSu == null) return;
            var query = _unitOfWork.GetRepository<THONGTINTAISAN>()
                .GetAll(x => !x.IsDeleted && x.IsActived && x.IsXacNhan != true && x.NguoiQuanLyId == nhanSu.Id);
            nhom.SoLuong = query.Count();
            if (nhom.SoLuong == 0) return;
            nhom.ChiTiet = query.OrderByDescending(x => x.NgayDuocGiao).Take(CANHBAO_SO_DONG)
                .Select(x => new MODELCanhBaoDuyetChiTiet { Id = x.Id, TieuDe = (x.MaTaiSan ?? "") + " - " + (x.TenTaiSan ?? ""), Ngay = x.NgayDuocGiao })
                .ToList();
        }
        #endregion
    }
}

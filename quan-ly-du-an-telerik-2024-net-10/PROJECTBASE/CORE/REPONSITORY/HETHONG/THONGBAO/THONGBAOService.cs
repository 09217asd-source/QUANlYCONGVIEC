using AutoDependencyRegistration.Attributes;
using AutoMapper;
using DATABASECONNECT.Infrastructure;
using ENTITIES.DBContent;
using Microsoft.AspNetCore.Hosting;
using Microsoft.AspNetCore.Http;
using Microsoft.Data.SqlClient;
using MODELS;
using MODELS.BASE;
using MODELS.HETHONG.HETHONGTHONGBAO.Dtos;
using MODELS.HETHONG.HETHONGTHONGBAO.Requests;
using Newtonsoft.Json;

namespace REPONSITORY.HETHONG.THONGBAO
{
    [RegisterClassAsTransient]
    public class THONGBAOService : ITHONGBAOService
    {
        private IUnitOfWork _unitOfWork;
        private IMapper _mapper;
        private IHttpContextAccessor _contextAccessor;
        private IWebHostEnvironment _webHostEnvironment;

        public THONGBAOService(
            IHttpContextAccessor contextAccessor,
            IUnitOfWork unitOfWork,
            IMapper mapper,
            IWebHostEnvironment webHostEnvironment)
        {
            _unitOfWork = unitOfWork;
            _mapper = mapper;
            _contextAccessor = contextAccessor;
            _webHostEnvironment = webHostEnvironment;
        }

        //GET LIST PAGING
        public BaseResponse<GetListPagingResponse> GetList(GetListPagingRequest request)
        {
            BaseResponse<GetListPagingResponse> response = new BaseResponse<GetListPagingResponse>();

            try
            {
                SqlParameter iTotalRow = new SqlParameter()
                {
                    ParameterName = "@oTotalRow",
                    SqlDbType = System.Data.SqlDbType.BigInt,
                    Direction = System.Data.ParameterDirection.Output
                };


                var parameters = new[]
                {
                     new SqlParameter("@iTextSearch", request.TextSearch),
                    new SqlParameter("@iPageIndex", request.PageIndex),
                    new SqlParameter("@iRowsPerPage", request.RowPerPage),
                    iTotalRow
                };

                var result = _unitOfWork.GetRepository<MODELThongBao>().ExcuteStoredProcedure("sp_ThongBao_GetListPaging", parameters).ToList();
                GetListPagingResponse resposeData = new GetListPagingResponse();
                resposeData.PageIndex = request.PageIndex;
                resposeData.Data = result;
                resposeData.TotalRow = Convert.ToInt32(iTotalRow.Value);
                response.Data = resposeData;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        //GET BY ID
        public BaseResponse<MODELThongBao> GetById(GetByIdRequest request)
        {
            var response = new BaseResponse<MODELThongBao>();
            try
            {
                var result = new MODELThongBao();
                var data = _unitOfWork.GetRepository<ENTITIES.DBContent.HETHONG_THONGBAO>().Find(x => x.Id == request.Id);
                if (data == null)
                    throw new Exception("Không tìm thấy thông báo");
                else
                {
                    result = _mapper.Map<MODELThongBao>(data);
                    result.ListTepDinhKem = GetListTepDinhKem(result.Id);
                }
                response.Data = result;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        //GET BY POST (INSERT/UPDATE)
        public BaseResponse<PostThongBaoRequest> GetByPost(GetByIdRequest request)
        {
            var response = new BaseResponse<PostThongBaoRequest>();
            try
            {
                var result = new PostThongBaoRequest();
                var data = _unitOfWork.GetRepository<ENTITIES.DBContent.HETHONG_THONGBAO>().Find(x => x.Id == request.Id);
                if (data == null)
                {
                    result.Id = Guid.NewGuid();
                    result.IsEdit = false;
                }
                else
                {
                    result = _mapper.Map<PostThongBaoRequest>(data);
                    var userId = _unitOfWork.GetRepository<THONGBAO_NGUOIDUNG>().GetAll(x => x.ThongBaoId == data.Id).Select(x => x.TaiKhoanId).ToList();
                    result.UserIds = userId;
                    result.IsEdit = true;
                    result.ListTepDinhKem = GetListTepDinhKem(result.Id);
                }
                response.Data = result;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        //INSERT
        public BaseResponse<MODELThongBao> Insert(PostThongBaoRequest request)
        {
            var response = new BaseResponse<MODELThongBao>();
            try
            {
                var add = _mapper.Map<ENTITIES.DBContent.HETHONG_THONGBAO>(request);
                add.NguoiTao = _contextAccessor.HttpContext.User.Identity.Name;
                add.NgayTao = DateTime.Now;
                add.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;
                add.NgaySua = DateTime.Now;

                _unitOfWork.GetRepository<ENTITIES.DBContent.HETHONG_THONGBAO>().Add(add);
                if (request.UserIds.Count > 0)
                {
                    List<THONGBAO_NGUOIDUNG> utb = new List<THONGBAO_NGUOIDUNG>();
                    foreach (var id in request.UserIds)
                    {
                        var item = new THONGBAO_NGUOIDUNG
                        {
                            Id = Guid.NewGuid(),
                            Delivered_At = DateTime.Now,
                            TaiKhoanId = id,
                            ThongBaoId = add.Id,
                            Is_Read = false
                        };
                        utb.Add(item);
                    }
                    _unitOfWork.GetRepository<THONGBAO_NGUOIDUNG>().AddRange(utb);

                    #region Thêm tài liệu đính kèm
                    var dinhKemIds = JsonConvert.DeserializeObject<List<Guid>>(request.TepDinhKemIDs);

                    List<MODELTepDinhKem> lstAttachment = [];
                    lstAttachment = MODELS.COMMON.CommonFunc.UploadData(add.Id, _webHostEnvironment.WebRootPath, "THONGBAO", request.FolderUpload);
                    foreach (var attachment in lstAttachment)
                    {
                        var tepDinhKem = new ENTITIES.DBContent.HETHONG_THONGBAO_TEPDINHKEM
                        {
                            Id = attachment.Id,
                            LienKetId = add.Id,
                            TenFile = attachment.TenFile,
                            TenMoRong = attachment.TenMoRong,
                            DoLon = attachment.DoLon.Value,
                            Url = attachment.Url
                        };
                        _unitOfWork.GetRepository<ENTITIES.DBContent.HETHONG_THONGBAO_TEPDINHKEM>().Add(tepDinhKem);
                    }
                    #endregion

                    _unitOfWork.Commit();
                    response.Data = _mapper.Map<MODELThongBao>(add);
                    var idNhan = utb.Select(x => x.TaiKhoanId).Distinct().ToList();
                    response.Data.UserId = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().GetAll(x => idNhan.Contains(x.Id)).Select(x => x.UserName).ToList();

                }
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        //UPDATE
        public BaseResponse<MODELThongBao> Update(PostThongBaoRequest request)
        {
            var response = new BaseResponse<MODELThongBao>();
            try
            {
                var update = _unitOfWork.GetRepository<ENTITIES.DBContent.HETHONG_THONGBAO>().Find(x => x.Id == request.Id && !x.IsDeleted);
                if (update != null)
                {
                    _mapper.Map(request, update);
                    update.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;
                    update.NgaySua = DateTime.Now;

                    _unitOfWork.GetRepository<ENTITIES.DBContent.HETHONG_THONGBAO>().Update(update);

                    #region Thêm tài liệu đính kèm
                    var dinhKemIds = JsonConvert.DeserializeObject<List<Guid>>(request.TepDinhKemIDs);
                    var ListDinhKemCanXoa = _unitOfWork.GetRepository<ENTITIES.DBContent.HETHONG_THONGBAO_TEPDINHKEM>().GetAll(x => x.LienKetId == update.Id
                        && !dinhKemIds.Any(y => y == x.Id)).ToList();
                    foreach (var attachment in ListDinhKemCanXoa)
                    {
                        string fileDelete = Path.Combine(_webHostEnvironment.WebRootPath, attachment.Url);
                        if (System.IO.File.Exists(fileDelete))
                            MODELS.COMMON.TepThungRac.Giu(fileDelete);   // 06/12/2026: vào thùng rác (phục hồi được) thay vì xoá hẳn
                    }
                    _unitOfWork.GetRepository<ENTITIES.DBContent.HETHONG_THONGBAO_TEPDINHKEM>().DeleteRange(ListDinhKemCanXoa);

                    List<MODELTepDinhKem> lstAttachment = new();
                    lstAttachment = MODELS.COMMON.CommonFunc.UploadData(update.Id, _webHostEnvironment.WebRootPath, "QUANLYCONGVIEC", request.FolderUpload);
                    foreach (var attachment in lstAttachment)
                    {
                        ENTITIES.DBContent.HETHONG_THONGBAO_TEPDINHKEM tepDinhKem = new()
                        {
                            Id = attachment.Id,
                            LienKetId = update.Id,
                            TenFile = attachment.TenFile,
                            TenMoRong = attachment.TenMoRong,
                            DoLon = attachment.DoLon.Value,
                            Url = attachment.Url
                        };
                        _unitOfWork.GetRepository<ENTITIES.DBContent.HETHONG_THONGBAO_TEPDINHKEM>().Add(tepDinhKem);
                    }
                    #endregion


                    _unitOfWork.Commit();

                    response.Data = _mapper.Map<MODELThongBao>(update);
                }
                else
                {
                    throw new Exception("Không tìm thấy dữ liệu");
                }
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        //DELETE LIST
        public BaseResponse<string> DeleteList(DeleteListRequest request)
        {
            var response = new BaseResponse<string>();
            try
            {
                foreach (var id in request.Ids)
                {
                    var delete = _unitOfWork.GetRepository<ENTITIES.DBContent.HETHONG_THONGBAO>().Find(x => x.Id == id);
                    if (delete != null)
                    {
                        delete.IsDeleted = true;
                        delete.NguoiXoa = _contextAccessor.HttpContext.User.Identity.Name;
                        delete.NgayXoa = DateTime.Now;

                        _unitOfWork.GetRepository<ENTITIES.DBContent.HETHONG_THONGBAO>().Update(delete);
                    }
                    else
                    {
                        throw new Exception("Không tìm thấy dữ liệu");
                    }
                }
                _unitOfWork.Commit();
                response.Data = String.Join(",", request);
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        //GET ALL FOR COMBOBOX
        public BaseResponse<List<MODELCombobox>> GetAllForCombobox(GetAllRequest request)
        {
            BaseResponse<List<MODELCombobox>> response = new BaseResponse<List<MODELCombobox>>();
            var data = _unitOfWork.GetRepository<ENTITIES.DBContent.HETHONG_THONGBAO>().GetAll(x => x.IsDeleted == false).ToList();
            response.Data = data.Select(x => new MODELCombobox
            {
                Text = x.TieuDe,
                Value = x.Id.ToString(),
            }).OrderBy(x => x.Text).ToList();

            return response;
        }

        public BaseResponse<int> SoLuongThongBaoNguoiDung()
        {
            var response = new BaseResponse<int>();
            var userName = _contextAccessor.HttpContext.User.Identity.Name;
            SqlParameter iTotalRow = new SqlParameter()
            {
                ParameterName = "@oCountRow",
                SqlDbType = System.Data.SqlDbType.Int,
                Direction = System.Data.ParameterDirection.Output
            };
            var parameters = new[]
            {
                new SqlParameter("@iUserName", userName),
                iTotalRow
            };
            _unitOfWork.GetRepository<object>().ExcuteStoredProcedure("sp_SoLuongThongBaoChuaXem", parameters);
            response.Data = Convert.ToInt32(iTotalRow.Value);
            return response;

        }

        private List<MODELTepDinhKem> GetListTepDinhKem(Guid Id)
        {
            var result = _unitOfWork.GetRepository<ENTITIES.DBContent.HETHONG_THONGBAO_TEPDINHKEM>().GetAll(x => x.LienKetId == Id).ToList();
            var mappedResult = _mapper.Map<List<MODELTepDinhKem>>(result);
            mappedResult.ForEach(x =>
            {
                x.TenTapTinFull = x.TenFile + x.TenMoRong;
            });
            return mappedResult;
        }

        #region Cảnh báo công việc và nhắc việc
        /* Nhắc việc lưu ở DUAN_THONGBAO_NHACVIEC: UserId người nhận, NguoiTao người gửi, DaDoc đã hiện, DaAn đã xử lý xong,
           NgayNhac lần hiện kế tiếp, NoiDung là JSON NoiDungNhac. LoaiNhac: NHAC (người gửi), TAICHINH (nguy cơ tự sinh), PHANHOI (trả lời người gửi),
           TINNHAN (hỏi về một đối tượng, Dt là "loại|id"). */
        private const int NGUONG_NGAY = 2, VIEC_XONG = 6, VIEC_CHOKIEMTRA = 4, VIEC_LOI = 7, VIEC_SUALOI = 8;
        private const string VIEC_URL = "/QuanLyCongViec/Index?module=phanViec";
        private const string HE_THONG = "he-thong";

        private sealed class NoiDungNhac
        {
            public string? Nd { get; set; }
            public string Kieu { get; set; } = "LAP";
            public int Phut { get; set; } = 30;
            public string Tt { get; set; } = "MOI";
            public string? LyDo { get; set; }
            public string? Khoa { get; set; }
            public int Lan { get; set; } = 1;
            public Guid? Goc { get; set; }
            [JsonProperty(NullValueHandling = NullValueHandling.Ignore)] public string? Dt { get; set; }
            [JsonProperty(NullValueHandling = NullValueHandling.Ignore)] public string? Lap { get; set; }
        }

        private static NoiDungNhac Doc(string? t)
        {
            if (t != null && t.TrimStart().StartsWith('{')) try { return JsonConvert.DeserializeObject<NoiDungNhac>(t) ?? new NoiDungNhac(); } catch (JsonException) { }
            return new NoiDungNhac { Nd = t, Kieu = "MOTLAN" };
        }

        // Quyền xem theo từng chức năng của người đăng nhập (tên controller viết thường), BE luôn truyền vào
        private static bool XemViec(Func<string, bool>? xem) => xem == null || xem("quanlycongvieccontroller") || xem("trangthaicongvieccontroller");
        private static string? ChucNang(string? url) { var t = (url ?? "").Split('?', '#')[0].Split('/', StringSplitOptions.RemoveEmptyEntries); return t.Length == 0 ? null : t[0].ToLowerInvariant() + "controller"; }
        private static bool DuocXem(DUAN_THONGBAO_NHACVIEC x, Func<string, bool>? xem)
        {
            if (xem == null || x.LoaiNhac == HENGHICHU) return true;
            if (x.LoaiNhac == "TAICHINH" && !xem("dashboardtaichinhcontroller")) return false;
            return ChucNang(x.Url) is not string c || (c is "quanlycongvieccontroller" or "trangthaicongvieccontroller" ? XemViec(xem) : xem(c));
        }

        private ENTITIES.DBContent.TAIKHOAN Toi()
        {
            var ten = _contextAccessor.HttpContext?.User?.Identity?.Name;
            if (string.IsNullOrWhiteSpace(ten)) throw new Exception("Chưa đăng nhập.");
            return _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().Find(x => x.UserName == ten && !x.IsDeleted) ?? throw new Exception("Không tìm thấy tài khoản.");
        }

        private static bool LaCeo(ENTITIES.DBContent.TAIKHOAN x) => string.Equals(x.UserName, MODELS.COMMON.CommonConst.UserCEO, StringComparison.OrdinalIgnoreCase);
        private static string HoTen(ENTITIES.DBContent.TAIKHOAN x) => (x.HoLot + " " + x.Ten).Trim();

        // Mọi người dưới quyền, kể cả nhiều cấp: quản lý trực tiếp và quản lý ngoài phòng
        private List<ENTITIES.DBContent.TAIKHOAN> DuoiQuyen(ENTITIES.DBContent.TAIKHOAN toi)
        {
            var tatCa = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().GetAll(x => !x.IsDeleted && x.IsActived).ToList();
            if (LaCeo(toi)) return tatCa.Where(x => x.Id != toi.Id && !string.Equals(x.UserName, "admin", StringComparison.OrdinalIgnoreCase)).ToList();
            var them = _unitOfWork.GetRepository<TAIKHOAN_NGUOIQUANLY>().GetAll(x => !x.IsDeleted).Select(x => new { x.TaiKhoanId, x.NguoiQuanLyId }).ToList();
            var cap = tatCa.Where(x => x.NguoiQuanLyId.HasValue).Select(x => (Ql: x.NguoiQuanLyId!.Value, x.Id)).Concat(them.Select(x => (Ql: x.NguoiQuanLyId, Id: x.TaiKhoanId))).ToLookup(x => x.Ql, x => x.Id);
            var kq = new HashSet<Guid>(); var cho = new Queue<Guid>(); cho.Enqueue(toi.Id);
            while (cho.Count > 0) foreach (var c in cap[cho.Dequeue()]) if (c != toi.Id && kq.Add(c)) cho.Enqueue(c);
            return tatCa.Where(x => kq.Contains(x.Id)).ToList();
        }

        // Chỉ cần biết có người dưới quyền hay không
        private bool CoDuoiQuyen(ENTITIES.DBContent.TAIKHOAN toi) => LaCeo(toi)
            || _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().GetAll(x => !x.IsDeleted && x.IsActived && x.NguoiQuanLyId == toi.Id && x.Id != toi.Id).Any()
            || _unitOfWork.GetRepository<TAIKHOAN_NGUOIQUANLY>().GetAll(x => !x.IsDeleted && x.NguoiQuanLyId == toi.Id && x.TaiKhoanId != toi.Id).Any();

        private List<MODELCanhBaoNguoi> TinhCanhBao(List<ENTITIES.DBContent.TAIKHOAN> nguoi)
        {
            var nay = DateTime.Today; var ids = nguoi.Select(x => x.Id).ToList(); var ten = nguoi.Select(x => x.UserName).ToList();
            var viec = _unitOfWork.GetRepository<DUAN_QUANLYCONGVIEC>(); var ct = _unitOfWork.GetRepository<DUAN_QUANLYCONGVIEC_CHITIET>();
            // Lần phát sinh chi tiết gần nhất: trên việc của người đó, hoặc chính người đó nhập
            var lanCuoi = new Dictionary<Guid, DateTime>();
            void Ghi(Guid id, DateTime? d) { if (d is DateTime v) { if (v > nay.AddDays(1)) v = nay; if (!lanCuoi.TryGetValue(id, out var c) || v > c) lanCuoi[id] = v; } }
            foreach (var x in (from c in ct.GetAll(x => x.IsDeleted != true) join v in viec.GetAll(x => !x.IsDeleted) on c.CongViecId equals v.Id where v.NguoiThucHienId != null && ids.Contains(v.NguoiThucHienId.Value) group c by v.NguoiThucHienId!.Value into g select new { Id = g.Key, Ngay = g.Max(c => c.NgayTao ?? c.NgayHoanThanh) }).ToList()) Ghi(x.Id, x.Ngay);
            var theoTen = nguoi.GroupBy(x => x.UserName, StringComparer.OrdinalIgnoreCase).ToDictionary(g => g.Key, g => g.First().Id, StringComparer.OrdinalIgnoreCase);
            foreach (var x in ct.GetAll(x => x.IsDeleted != true && x.NguoiTao != null && ten.Contains(x.NguoiTao)).GroupBy(x => x.NguoiTao).Select(g => new { g.Key, Ngay = g.Max(c => c.NgayTao ?? c.NgayHoanThanh) }).ToList()) if (theoTen.TryGetValue(x.Key!, out var id)) Ghi(id, x.Ngay);

            // Việc đã đăng ký, đã tới lúc làm mà chưa có chi tiết nào; việc có việc con thì chi tiết nằm ở việc con
            var tuNgay = nay.AddDays(-365);
            var coCt = ct.GetAll(x => x.IsDeleted != true).Select(x => x.CongViecId); var laCha = viec.GetAll(x => !x.IsDeleted && x.ParentId != null).Select(x => x.ParentId!.Value);
            var trong = viec.GetAll(x => !x.IsDeleted && x.NguoiThucHienId != null && ids.Contains(x.NguoiThucHienId.Value) && x.NgayTao >= tuNgay && (x.DuKienTuNgay == null || x.DuKienTuNgay <= nay) && !coCt.Contains(x.Id) && !laCha.Contains(x.Id))
                .Select(x => new { x.Id, x.TenCongViec, x.DuAnId, x.NguoiThucHienId, x.NgayTao, x.DuKienDenNgay, x.TrangThaiId }).ToList().ToLookup(x => x.NguoiThucHienId!.Value);
            var daIds = trong.SelectMany(x => x).Select(x => x.DuAnId).Distinct().ToList();
            var duAn = _unitOfWork.GetRepository<DUAN_QUANLYDUAN>().GetAll(x => daIds.Contains(x.Id)).Select(x => new { x.Id, x.TenDuAn }).ToList().ToDictionary(x => x.Id, x => x.TenDuAn);
            var coViec = viec.GetAll(x => !x.IsDeleted && x.NguoiThucHienId != null && ids.Contains(x.NguoiThucHienId.Value) && x.NgayTao >= tuNgay).Select(x => x.NguoiThucHienId!.Value).Distinct().ToList().ToHashSet();
            var phong = _unitOfWork.GetRepository<DM_PHONGBAN>().GetAll(x => !x.IsDeleted).Select(x => new { x.Id, x.TenGoi }).ToList().ToDictionary(x => x.Id, x => x.TenGoi);
            var dauLe = DateOnly.FromDateTime(nay.AddDays(-120));
            var le = _unitOfWork.GetRepository<HR_DM_NGAYNGHI_LE>().GetAll(x => !x.IsDeleted && x.IsActived && x.Ngay >= dauLe).Select(x => x.Ngay).ToList().ToHashSet();
            var dauPhep = nay.AddDays(-120);
            var phep = _unitOfWork.GetRepository<NS_NGHIPHEP>().GetAll(x => !x.IsDeleted && ids.Contains(x.UserId) && x.TrangThaiDuyetId <= 2 && x.DenNgay >= dauPhep).Select(x => new { x.UserId, x.TuNgay, x.DenNgay }).ToList().ToLookup(x => x.UserId);

            return nguoi.Select(x =>
            {
                var n = new MODELCanhBaoNguoi { Id = x.Id, UserName = x.UserName, Ten = HoTen(x), PhongBan = x.PhongBanId is Guid p ? phong.GetValueOrDefault(p) : null, LanCuoi = lanCuoi.TryGetValue(x.Id, out var l) ? l : null };
                // Số ngày làm việc trôi qua từ lần cuối, không tính thứ bảy, chủ nhật, ngày lễ, ngày phép
                var dau = (n.LanCuoi ?? nay.AddDays(-120)).Date; if (dau < nay.AddDays(-120)) dau = nay.AddDays(-120);
                for (var d = dau.AddDays(1); d <= nay; d = d.AddDays(1))
                    if (d.DayOfWeek is not (DayOfWeek.Saturday or DayOfWeek.Sunday) && !le.Contains(DateOnly.FromDateTime(d)) && !phep[x.Id].Any(v => v.TuNgay.Date <= d && v.DenNgay.Date >= d)) n.SoNgay++;
                n.CoViec = coViec.Contains(x.Id) || n.LanCuoi.HasValue;
                n.CanhBaoNgay = n.CoViec && n.SoNgay > NGUONG_NGAY;
                var t = trong[x.Id].OrderBy(v => v.TrangThaiId == VIEC_XONG).ThenBy(v => v.DuKienDenNgay ?? DateTime.MaxValue).ThenBy(v => v.NgayTao).ToList();
                n.ViecTrong = t.Count; n.ViecTrongDangMo = t.Count(v => v.TrangThaiId != VIEC_XONG);
                n.Viec = t.Take(50).Select(v => new MODELViecTrong { Id = v.Id, Ten = v.TenCongViec, DuAn = duAn.GetValueOrDefault(v.DuAnId), NgayTao = v.NgayTao, Han = v.DuKienDenNgay, TrangThaiId = v.TrangThaiId }).ToList();
                return n;
            }).ToList();
        }

        public BaseResponse<MODELCanhBaoViec> CanhBaoViec(Func<string, bool>? xem = null)
        {
            var response = new BaseResponse<MODELCanhBaoViec>();
            try
            {
                var toi = Toi();
                if (!XemViec(xem)) { response.Data = new MODELCanhBaoViec { NguongNgay = NGUONG_NGAY, CaNhan = new MODELCanhBaoNguoi { Id = toi.Id, UserName = toi.UserName, Ten = HoTen(toi) } }; return response; }
                var duoi = DuoiQuyen(toi);
                var ds = TinhCanhBao(duoi.Append(toi).GroupBy(x => x.Id).Select(g => g.First()).ToList());
                var ids = ds.Select(x => x.Id).ToList(); var ten = toi.UserName;
                foreach (var g in _unitOfWork.GetRepository<DUAN_THONGBAO_NHACVIEC>().GetAll(x => x.NguoiTao == ten && x.LoaiNhac == "NHAC" && ids.Contains(x.UserId)).ToList().GroupBy(x => x.UserId))
                {
                    var n = ds.First(x => x.Id == g.Key); n.NhacDangCho = g.Count(x => !x.DaAn);
                    var cuoi = g.OrderByDescending(x => x.NgayTao).First(); n.NhacGanNhat = cuoi.NgayTao; n.NhacTrangThai = Doc(cuoi.NoiDung).Tt;
                }
                response.Data = new MODELCanhBaoViec { CoQuyen = true, NguongNgay = NGUONG_NGAY, CaNhan = ds.First(x => x.Id == toi.Id), LaLanhDao = duoi.Count > 0, NhanVien = ds.Where(x => x.Id != toi.Id).OrderByDescending(x => x.CanhBaoNgay).ThenByDescending(x => x.SoNgay).ThenByDescending(x => x.ViecTrong).ThenBy(x => x.Ten).ToList() };
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }
            return response;
        }

        /// <summary>Ngày nghỉ lễ, nghỉ bù công ty khai báo, một năm tới (loại 3 là làm bù, không tính)</summary>
        public BaseResponse<List<MODELNgayLe>> NgayLe()
        {
            var response = new BaseResponse<List<MODELNgayLe>>();
            try
            {
                var tu = DateOnly.FromDateTime(DateTime.Today); var den = tu.AddDays(366);
                response.Data = _unitOfWork.GetRepository<HR_DM_NGAYNGHI_LE>().GetAll(x => !x.IsDeleted && x.IsActived && x.LoaiNgay != 3 && x.Ngay >= tu && x.Ngay <= den).OrderBy(x => x.Ngay).ToList().Select(x => new MODELNgayLe { Ngay = x.Ngay.ToDateTime(TimeOnly.MinValue), TenNgay = x.TenNgay }).ToList();
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }
            return response;
        }

        /// <summary>Kỳ chứa một ngày: tuần tính từ thứ hai</summary>
        private static (DateTime Tu, DateTime Den) KyCua(string ky, DateTime ngay) => ky switch
        {
            "TUAN" => (ngay.AddDays(-(((int)ngay.DayOfWeek + 6) % 7)), ngay.AddDays(6 - ((int)ngay.DayOfWeek + 6) % 7)),
            "THANG" => (new DateTime(ngay.Year, ngay.Month, 1), new DateTime(ngay.Year, ngay.Month, 1).AddMonths(1).AddDays(-1)),
            _ => (ngay, ngay)
        };

        /// <summary>Tổng kết công việc theo ngày, tuần, tháng: của mình hoặc cả nhân viên dưới quyền</summary>
        public BaseResponse<MODELTongKetViec> TongKetViec(TongKetViecRequest request, Func<string, bool>? xem = null)
        {
            var response = new BaseResponse<MODELTongKetViec>();
            try
            {
                var toi = Toi(); var nay = DateTime.Today; var ngay = (request?.Ngay ?? nay).Date; var ky = (request?.Ky ?? "NGAY").ToUpperInvariant(); if (ky is not ("TUAN" or "THANG")) ky = "NGAY";
                var (tu, den) = KyCua(ky, ngay); var (truocTu, truocDen) = KyCua(ky, tu.AddDays(-1)); var (_, sauDen) = KyCua(ky, den.AddDays(1)); var het = den.AddDays(1);
                // Theo ngày thì kỳ trước, kỳ sau là ngày làm việc gần nhất, bỏ qua thứ bảy, chủ nhật
                if (ky == "NGAY")
                {
                    while (truocTu.DayOfWeek is DayOfWeek.Saturday or DayOfWeek.Sunday) truocTu = truocTu.AddDays(-1);
                    while (sauDen.DayOfWeek is DayOfWeek.Saturday or DayOfWeek.Sunday) sauDen = sauDen.AddDays(1);
                }
                var kq = new MODELTongKetViec { Ky = ky, Tu = tu, Den = den };
                response.Data = kq;
                if (!XemViec(xem)) return response;
                kq.CoQuyen = true;
                var duoi = request?.Nhom == true ? DuoiQuyen(toi) : new(); kq.LaLanhDao = request?.Nhom == true ? duoi.Count > 0 : CoDuoiQuyen(toi);
                var nguoi = (request?.Nhom == true ? duoi.Append(toi) : new[] { toi }).GroupBy(x => x.Id).Select(g => g.First()).ToList();
                var ids = nguoi.Select(x => x.Id).ToList(); var ten = nguoi.ToDictionary(x => x.Id, HoTen);

                var viec = _unitOfWork.GetRepository<DUAN_QUANLYCONGVIEC>().GetAll(x => !x.IsDeleted && x.NguoiThucHienId != null && ids.Contains(x.NguoiThucHienId.Value) && x.NgayTao < het
                        && (x.TrangThaiId != VIEC_XONG || (x.NgayHoanThanh ?? x.ThucTeDenNgay ?? x.NgaySua ?? x.NgayTao) >= truocTu))
                    .Select(x => new { x.Id, x.TenCongViec, x.DuAnId, NguoiId = x.NguoiThucHienId!.Value, x.TrangThaiId, x.DuKienTuNgay, x.DuKienDenNgay, x.NgayTao, x.TienDo, Xong = x.TrangThaiId == VIEC_XONG ? x.NgayHoanThanh ?? x.ThucTeDenNgay ?? x.NgaySua ?? x.NgayTao : (DateTime?)null }).ToList();
                // Giờ ghi nhận tính cho người thực hiện công việc
                var gio = (from c in _unitOfWork.GetRepository<DUAN_QUANLYCONGVIEC_CHITIET>().GetAll(x => x.IsDeleted != true && x.NgayHoanThanh >= truocTu && x.NgayHoanThanh < het)
                           join v in _unitOfWork.GetRepository<DUAN_QUANLYCONGVIEC>().GetAll(x => !x.IsDeleted) on c.CongViecId equals v.Id
                           where v.NguoiThucHienId != null && ids.Contains(v.NguoiThucHienId.Value)
                           select new { c.CongViecId, NguoiId = v.NguoiThucHienId!.Value, c.NgayHoanThanh, Gio = c.SoGioCong ?? 0 }).ToList();
                var gioKy = gio.Where(x => x.NgayHoanThanh >= tu).ToList(); var gioViec = gioKy.GroupBy(x => x.CongViecId).ToDictionary(g => g.Key, g => g.Sum(x => x.Gio));
                var daIds = viec.Select(x => x.DuAnId).Distinct().ToList();
                var duAn = _unitOfWork.GetRepository<DUAN_QUANLYDUAN>().GetAll(x => daIds.Contains(x.Id)).Select(x => new { x.Id, x.TenDuAn }).ToList().ToDictionary(x => x.Id, x => x.TenDuAn);

                var muc = new List<MODELTongKetViecMuc>();
                foreach (var x in viec)
                {
                    var xongNgay = x.Xong?.Date; var han = x.DuKienDenNgay?.Date; var cho = x.Xong == null && x.TrangThaiId is VIEC_CHOKIEMTRA or 5; var g = gioViec.GetValueOrDefault(x.Id);
                    var m = new MODELTongKetViecMuc { Id = x.Id, Ten = x.TenCongViec, DuAn = duAn.GetValueOrDefault(x.DuAnId), NguoiId = x.NguoiId, Nguoi = ten.GetValueOrDefault(x.NguoiId), Han = han, Xong = x.Xong, TrangThaiId = x.TrangThaiId, TienDo = x.TienDo ?? 0, Gio = Math.Round(g, 2) };
                    // Đầu kỳ: chưa xong trước khi kỳ bắt đầu
                    if (xongNgay == null || xongNgay >= tu)
                        m.Dau = cho ? "CHO" : han < tu ? "QUAHAN" : han <= den ? "DENHAN" : x.DuKienTuNgay?.Date >= tu && x.DuKienTuNgay?.Date <= den ? "BATDAU" : x.TrangThaiId is 3 or VIEC_LOI or VIEC_SUALOI ? "DANGLAM" : han <= sauDen ? "KYSAU" : null;
                    // Cuối kỳ: xong sau kỳ thì lúc đó vẫn chưa xong
                    m.Cuoi = xongNgay >= tu && xongNgay <= den ? "XONG" : xongNgay < tu ? null : cho ? "CHO" : han <= den ? "CHUYEN" : g > 0 ? "CODONG" : x.NgayTao >= tu ? "MOI" : han <= sauDen ? "KYSAU" : null;
                    if (m.Dau != null || m.Cuoi != null) muc.Add(m);
                    if (x.NgayTao >= tu) kq.Moi++;
                    if (xongNgay == null && han == null) kq.ChuaCoHan++;
                    if (xongNgay >= truocTu && xongNgay < tu) { kq.XongTruoc++; if (han < xongNgay) kq.TreTruoc++; }
                    if (m.Cuoi == "XONG") { kq.Xong++; if (han < xongNgay) kq.XongTre++; }
                }
                kq.Gio = Math.Round(gioKy.Sum(x => x.Gio), 2); kq.GioTruoc = Math.Round(gio.Where(x => x.NgayHoanThanh < tu).Sum(x => x.Gio), 2);
                for (var d = tu; d <= den; d = d.AddDays(1))
                    kq.TheoNgay.Add(new MODELTongKetNgay { Ngay = d, Gio = Math.Round(gioKy.Where(x => x.NgayHoanThanh.Date == d).Sum(x => x.Gio), 2), Xong = muc.Count(x => x.Cuoi == "XONG" && x.Xong!.Value.Date == d), DenHan = muc.Count(x => x.Han == d && x.Dau != null) });

                if (request?.Nhom == true)
                {
                    var phong = _unitOfWork.GetRepository<DM_PHONGBAN>().GetAll(x => !x.IsDeleted).Select(x => new { x.Id, x.TenGoi }).ToList().ToDictionary(x => x.Id, x => x.TenGoi);
                    var dTu = DateOnly.FromDateTime(tu); var dDen = DateOnly.FromDateTime(den);
                    var le = _unitOfWork.GetRepository<HR_DM_NGAYNGHI_LE>().GetAll(x => !x.IsDeleted && x.IsActived && x.Ngay >= dTu && x.Ngay <= dDen).Select(x => x.Ngay).ToList().ToHashSet();
                    var phep = _unitOfWork.GetRepository<NS_NGHIPHEP>().GetAll(x => !x.IsDeleted && ids.Contains(x.UserId) && x.TrangThaiDuyetId <= 2 && x.TuNgay < het && x.DenNgay >= tu).Select(x => new { x.UserId, x.TuNgay, x.DenNgay }).ToList().ToLookup(x => x.UserId);
                    var ngayLam = Enumerable.Range(0, (den - tu).Days + 1).Select(i => tu.AddDays(i)).Where(d => d <= nay && d.DayOfWeek is not (DayOfWeek.Saturday or DayOfWeek.Sunday) && !le.Contains(DateOnly.FromDateTime(d))).ToList();
                    foreach (var x in nguoi)
                    {
                        var v = muc.Where(m => m.NguoiId == x.Id).ToList(); var g = gioKy.Where(c => c.NguoiId == x.Id).Sum(c => c.Gio); var lam = ngayLam.Where(d => !phep[x.Id].Any(p => p.TuNgay.Date <= d && p.DenNgay.Date >= d)).ToList();
                        if (v.Count == 0 && g == 0) continue;
                        kq.Nguoi.Add(new MODELTongKetNguoi { Id = x.Id, UserName = x.UserName, Ten = HoTen(x), PhongBan = x.PhongBanId is Guid p ? phong.GetValueOrDefault(p) : null, QuaHan = v.Count(m => m.Dau == "QUAHAN"), DenHan = v.Count(m => m.Dau == "DENHAN"), Xong = v.Count(m => m.Cuoi == "XONG"), Chuyen = v.Count(m => m.Cuoi == "CHUYEN"), Cho = v.Count(m => m.Cuoi == "CHO"), KySau = v.Count(m => m.Han > den && m.Han <= sauDen && m.Cuoi != "XONG"), Gio = Math.Round(g, 2), NghiPhep = ngayLam.Count > 0 && lam.Count == 0, ChuaGhi = g == 0 && lam.Count > 0 && v.Any(m => m.Dau != null) });
                    }
                    kq.Nguoi = kq.Nguoi.OrderByDescending(x => x.Chuyen).ThenByDescending(x => x.Xong).ThenBy(x => x.Ten).ToList();

                    // Lý do nghỉ là chuyện riêng nên không đưa ra; công tác chỉ nêu nơi đến
                    foreach (var x in phep.SelectMany(g => g).Where(x => ids.Contains(x.UserId))) kq.Vang.Add(new MODELTongKetVang { Ten = ten[x.UserId], Loai = "NGHIPHEP", Tu = x.TuNgay.Date, Den = x.DenNgay.Date });
                    foreach (var x in _unitOfWork.GetRepository<NS_LAMVIECTAINHA>().GetAll(x => !x.IsDeleted && x.TrangThaiDuyetId == 2 && ids.Contains(x.UserId) && x.ThoiGian >= tu && x.ThoiGian < het).Select(x => new { x.UserId, x.ThoiGian }).ToList())
                        kq.Vang.Add(new MODELTongKetVang { Ten = ten[x.UserId], Loai = "TAINHA", Tu = x.ThoiGian.Date, Den = x.ThoiGian.Date });
                    foreach (var x in (from t in _unitOfWork.GetRepository<DANGKYLICHCONGTAC_THANHPHAN>().GetAll(x => ids.Contains(x.ThanhPhanId))
                                       join d in _unitOfWork.GetRepository<DANGKYLICHCONGTAC>().GetAll(x => !x.IsDeleted && x.ThoiGianDi != null && x.ThoiGianDi < het && (x.ThoiGianVe ?? x.ThoiGianDi) >= tu) on t.LienKetID equals d.Id
                                       select new { d.Id, t.ThanhPhanId, d.ThoiGianDi, d.ThoiGianVe, d.DiaDiem }).ToList().GroupBy(x => new { x.Id, x.ThanhPhanId }).Select(g => g.First()))
                        kq.Vang.Add(new MODELTongKetVang { Ten = ten[x.ThanhPhanId], Loai = "CONGTAC", MoTa = x.DiaDiem, Tu = x.ThoiGianDi!.Value.Date, Den = (x.ThoiGianVe ?? x.ThoiGianDi).Value.Date });
                    kq.Vang = kq.Vang.OrderBy(x => x.Tu).ThenBy(x => x.Ten).Take(80).ToList();
                }
                string[] thuTu = { "QUAHAN", "DENHAN", "CHO", "BATDAU", "DANGLAM", "KYSAU" };
                kq.Muc = muc.OrderBy(x => x.Dau == null ? 9 : Array.IndexOf(thuTu, x.Dau)).ThenBy(x => x.Han ?? DateTime.MaxValue).ThenBy(x => x.Ten).Take(600).ToList();
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }
            return response;
        }

        private List<MODELNhac> Dung(List<DUAN_THONGBAO_NHACVIEC> ds)
        {
            if (ds.Count == 0) return new();
            var ids = ds.Select(x => x.UserId).Distinct().ToList(); var gui = ds.Select(x => x.NguoiTao).Where(x => x != null).Distinct().ToList();
            var nguoi = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().GetAll(x => ids.Contains(x.Id) || gui.Contains(x.UserName)).ToList();
            return ds.Select(x =>
            {
                var n = Doc(x.NoiDung); var g = nguoi.FirstOrDefault(t => string.Equals(t.UserName, x.NguoiTao, StringComparison.OrdinalIgnoreCase)); var r = nguoi.FirstOrDefault(t => t.Id == x.UserId);
                return new MODELNhac { Id = x.Id, Loai = x.LoaiNhac, TieuDe = x.TieuDe, NoiDung = n.Nd, Url = x.Url, MucDo = x.MucDo ?? "warn", NguoiGui = x.NguoiTao, TenNguoiGui = x.NguoiTao == HE_THONG ? "SmartBee" : g == null ? x.NguoiTao : HoTen(g), TenNguoiNhan = r == null ? "" : HoTen(r), NgayTao = x.NgayTao, NgayNhac = x.NgayNhac, NgayXuLy = x.NgayDoc, Kieu = n.Kieu, Phut = n.Phut, TrangThai = n.Tt, LyDo = n.LyDo, Lan = n.Lan, DaXuLy = x.DaAn, Goc = n.Goc, DoiTuong = n.Dt, NguoiGuiId = g?.Id };
            }).ToList();
        }

        /// <summary>11/12/2026: cùng quy tắc site.js quanTrong(x): nhắc chấm công / NHACNGAY (mức khẩn, cần làm) + khẩn do người gửi / việc chuyển đến khẩn; không tính mức info, cảnh báo hệ thống tự sinh</summary>
        private static bool LaNhacQuanTrong(MODELNhac x)
        {
            if (x.MucDo == "info") return false;
            var url = x.Url ?? ""; var td = x.TieuDe ?? "";
            if (url.Contains("chamcong", StringComparison.OrdinalIgnoreCase) || url.Contains("tab=congtoi", StringComparison.OrdinalIgnoreCase)
                || System.Text.RegularExpressions.Regex.IsMatch(td, "chấm công|chấm (vào|ra)|giờ (vào|ra)", System.Text.RegularExpressions.RegexOptions.IgnoreCase)) return true;
            if (x.MucDo == "bad") return x.Loai == "GIAOVIEC" || x.Loai != "TAICHINH" && !string.IsNullOrEmpty(x.NguoiGui) && x.NguoiGui is not ("he-thong" or "tu-dong" or "chamcong");
            return x.Loai == "NHACNGAY";
        }

        /// <summary>Nhắc đang chờ hiện cho người đăng nhập</summary>
        public BaseResponse<List<MODELNhac>> NhacCuaToi(Func<string, bool>? xem = null)
        {
            var response = new BaseResponse<List<MODELNhac>>();
            try
            {
                var toi = Toi(); var now = DateTime.Now;
                var ds = _unitOfWork.GetRepository<DUAN_THONGBAO_NHACVIEC>().GetAll(x => x.UserId == toi.Id && !x.DaAn && x.NgayNhac <= now).OrderBy(x => x.NgayNhac).ToList().Where(x => DuocXem(x, xem) && (!x.DaDoc || Doc(x.NoiDung).Kieu == "LAP")).ToList();
                // 11/12/2026: 20 lời nhắc đầu theo mức độ + thêm tối đa 20 thông báo chấm công / quan trọng bị đẩy ra sau (vd ceo nhiều cảnh báo tài chính khẩn
                // làm khuất nhắc chấm công) — khung nhắc FE (site.js quanTrong) không cho đóng hẳn nhóm này, có thông báo mới là hiện lại
                var xep = Dung(ds).OrderBy(x => x.MucDo == "bad" ? 0 : x.MucDo == "warn" ? 1 : 2).ThenBy(x => x.NgayNhac).ToList();
                response.Data = xep.Take(20).Concat(xep.Skip(20).Where(LaNhacQuanTrong).Take(20)).ToList();
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }
            return response;
        }

        // Bảng tin gộp: gọi lại các hàm sẵn có (đếm thông báo qua SP + NhacCuaToi gồm cả tin nhắn),
        // trả về trong MỘT lời gọi để client bớt số vòng gọi. Không thêm logic nghiệp vụ mới.
        public BaseResponse<MODELBangTin> BangTin(Func<string, bool>? xem = null)
        {
            var response = new BaseResponse<MODELBangTin>();
            try
            {
                var sl = SoLuongThongBaoNguoiDung();
                if (sl.Error) throw new Exception(sl.Message);
                var nhac = NhacCuaToi(xem);
                if (nhac.Error) throw new Exception(nhac.Message);
                response.Data = new MODELBangTin { SoLuong = sl.Data, Nhac = nhac.Data ?? new() };
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }
            return response;
        }

        // ----- Ghi chú cá nhân: dòng riêng của người dùng, không bao giờ hiện như lời nhắc
        private const string GHICHU = "GHICHU"; private const int GC_TOI_DA = 300_000, GC_SO_TOI_DA = 2000;

        private sealed class NoiDungGhiChu
        {
            public string Html { get; set; } = "";
            public bool Ghim { get; set; }
            public string? ThuMuc { get; set; }
            public DateTime? Xoa { get; set; }
            [JsonProperty(NullValueHandling = NullValueHandling.Ignore)] public DateTime? Nhac { get; set; }
            [JsonProperty(NullValueHandling = NullValueHandling.Ignore)] public string? Lap { get; set; }
            public bool Gmail { get; set; }
            /// <summary>Số lần đổi lịch, Google Lịch dựa vào đó để cập nhật</summary>
            public int Lan { get; set; }
            /// <summary>Người khác cùng được nhắc</summary>
            [JsonProperty(NullValueHandling = NullValueHandling.Ignore)] public List<Guid>? Nguoi { get; set; }
        }
        private static string UrlNhacChung(Guid id) => "/QuanLyCongViec/Index#lich=" + id;

        private static NoiDungGhiChu DocGhiChu(DUAN_THONGBAO_NHACVIEC e) { try { return JsonConvert.DeserializeObject<NoiDungGhiChu>(e.NoiDung ?? "") ?? new(); } catch (JsonException) { return new(); } }
        private const string HENGHICHU = "HENGHICHU";

        // Lịch nhắc lặp lại: xong lần này thì hẹn lần sau
        private void XongHen(DUAN_THONGBAO_NHACVIEC e, NoiDungNhac n, Guid toi, DateTime now)
        {
            var repo = _unitOfWork.GetRepository<DUAN_THONGBAO_NHACVIEC>(); if (e.NguoiTao != HE_THONG) { if (n.Lap != null) { e.NgayNhac = KeTiep(e.NgayNhac, n.Lap, now); e.DaAn = false; e.DaDoc = false; e.NgayDoc = null; n.Tt = "MOI"; n.Lan++; } return; }
            var gc = repo.Find(x => x.Id == n.Goc && x.UserId == toi && x.LoaiNhac == GHICHU); if (gc == null) return;
            var g = DocGhiChu(gc); if (g.Nhac == null) return;
            if (g.Lap == null) g.Nhac = null;
            else { g.Nhac = KeTiep(g.Nhac.Value, g.Lap, now); e.NgayNhac = g.Nhac.Value; e.DaAn = false; e.DaDoc = false; e.NgayDoc = null; n.Tt = "MOI"; n.Lan++; }
            gc.NoiDung = JsonConvert.SerializeObject(g); repo.Update(gc);
        }
        private static string UrlGhiChu(Guid id) => "/QuanLyCongViec/Index#ghi-chu=" + id;
        private static DateTime KeTiep(DateTime t, string? lap, DateTime sau) { for (var i = 1; i < 5000; i++) { var x = lap == "NGAY" ? t.AddDays(i) : lap == "TUAN" ? t.AddDays(7 * i) : t.AddMonths(i); if (x > sau) return x; } return sau.AddDays(1); }
        private static string ChuCua(string html) => System.Net.WebUtility.HtmlDecode(System.Text.RegularExpressions.Regex.Replace(System.Text.RegularExpressions.Regex.Replace(html, @"</(p|div|li|h[1-3]|tr)>|<br\s*/?>", "\n", System.Text.RegularExpressions.RegexOptions.IgnoreCase), "<[^>]+>", " ")).Trim();

        private static MODELGhiChu GhiChuCua(DUAN_THONGBAO_NHACVIEC e)
        {
            var n = DocGhiChu(e);
            return new MODELGhiChu { NguoiNhac = n.Nguoi ?? new(), Nhac = n.Nhac, Lap = n.Lap, Gmail = n.Gmail, Id = e.Id, TieuDe = e.TieuDe, Html = n.Html, Ghim = n.Ghim, ThuMuc = n.ThuMuc, NgayXoa = n.Xoa, NgayTao = e.NgayTao, NgaySua = e.NgayNhac, PhienBan = e.NgayNhac.ToString("yyyyMMddHHmmss") };
        }

        // Chỉ giữ chữ và định dạng: bỏ mã lệnh, khung nhúng, sự kiện, liên kết lạ
        private static string SachHtml(string? h)
        {
            var o = System.Text.RegularExpressions.RegexOptions.IgnoreCase | System.Text.RegularExpressions.RegexOptions.Singleline;
            h = System.Text.RegularExpressions.Regex.Replace(h ?? "", @"<(script|style|iframe|object|embed|svg|math|form|link|meta|base)\b.*?(</\1\s*>|$)", "", o);
            h = System.Text.RegularExpressions.Regex.Replace(h, @"</?(script|style|iframe|object|embed|svg|math|form|link|meta|base|img|input|button|video|audio)\b[^>]*>", "", o);
            h = System.Text.RegularExpressions.Regex.Replace(h, @"\son\w+\s*=\s*(""[^""]*""|'[^']*'|[^\s>]+)", "", o);
            return System.Text.RegularExpressions.Regex.Replace(h, @"(href|src)\s*=\s*(""|')?\s*(?!https?:|mailto:|tel:|/)[^""'>\s]*(""|')?", "", o);
        }

        public BaseResponse<List<MODELGhiChu>> GhiChu()
        {
            var response = new BaseResponse<List<MODELGhiChu>>();
            try
            {
                var toi = Toi(); var repo = _unitOfWork.GetRepository<DUAN_THONGBAO_NHACVIEC>(); var han = DateTime.Now.AddDays(-30);
                var ds = repo.GetAll(x => x.UserId == toi.Id && x.LoaiNhac == GHICHU).ToList().Select(x => (E: x, M: GhiChuCua(x))).ToList();
                var het = ds.Where(x => x.M.NgayXoa < han).ToList();
                foreach (var x in het) repo.Delete(x.E);
                if (het.Count > 0) _unitOfWork.Commit();
                response.Data = ds.Except(het).Select(x => x.M).OrderByDescending(x => x.NgaySua).ToList();
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }
            return response;
        }

        public BaseResponse<MODELGhiChu> LuuGhiChu(MODELGhiChu request)
        {
            var response = new BaseResponse<MODELGhiChu>();
            try
            {
                var toi = Toi(); var repo = _unitOfWork.GetRepository<DUAN_THONGBAO_NHACVIEC>(); var now = DateTime.Now; now = now.AddTicks(-(now.Ticks % TimeSpan.TicksPerSecond));
                if (request.Id == Guid.Empty) throw new Exception("Ghi chú không hợp lệ.");
                var html = SachHtml(request.Html); if (html.Length > GC_TOI_DA) throw new Exception("Ghi chú quá dài, hãy tách thành nhiều ghi chú.");
                var ten = (request.TieuDe ?? "").Trim(); if (ten.Length == 0) ten = "Ghi chú mới"; if (ten.Length > 300) ten = ten[..300];
                var thuMuc = string.IsNullOrWhiteSpace(request.ThuMuc) ? null : request.ThuMuc.Trim(); if (thuMuc?.Length > 60) thuMuc = thuMuc[..60];
                var e = repo.Find(x => x.Id == request.Id);
                if (e != null && (e.UserId != toi.Id || e.LoaiNhac != GHICHU)) throw new Exception("Không tìm thấy ghi chú.");
                if (e != null && !string.IsNullOrEmpty(request.PhienBan) && request.PhienBan != GhiChuCua(e).PhienBan) throw new Exception("KHACMAY");
                var truoc = e == null ? new NoiDungGhiChu() : DocGhiChu(e);
                // Lịch nhắc đặt riêng, lưu nội dung không làm mất; bỏ ghi chú thì bỏ luôn lịch nhắc
                var noiDung = JsonConvert.SerializeObject(new NoiDungGhiChu { Html = html, Ghim = request.Ghim, ThuMuc = thuMuc, Xoa = request.NgayXoa.HasValue ? truoc.Xoa ?? now : null, Nhac = request.NgayXoa.HasValue ? null : truoc.Nhac, Lap = truoc.Lap, Gmail = truoc.Gmail && !request.NgayXoa.HasValue, Lan = truoc.Lan, Nguoi = request.NgayXoa.HasValue ? null : truoc.Nguoi });
                var url = UrlGhiChu(request.Id); var hen = repo.Find(x => x.UserId == toi.Id && x.LoaiNhac == HENGHICHU && x.Url == url);
                if (hen != null && request.NgayXoa.HasValue) repo.Delete(hen); else if (hen != null && hen.TieuDe != ten) { hen.TieuDe = ten; repo.Update(hen); }
                if (truoc.Nguoi is { Count: > 0 })
                {
                    var chung = UrlNhacChung(request.Id);
                    foreach (var x in repo.GetAll(x => x.LoaiNhac == HENGHICHU && x.Url == chung && x.NguoiTao == toi.UserName).ToList()) if (request.NgayXoa.HasValue) repo.Delete(x); else if (x.TieuDe != ten) { x.TieuDe = ten; repo.Update(x); }
                }
                if (e == null)
                {
                    if (repo.GetAll(x => x.UserId == toi.Id && x.LoaiNhac == GHICHU).Count() >= GC_SO_TOI_DA) throw new Exception("Đã đủ 2.000 ghi chú, hãy xóa bớt.");
                    e = new DUAN_THONGBAO_NHACVIEC { Id = request.Id, CongViecId = Guid.Empty, UserId = toi.Id, LoaiNhac = GHICHU, TieuDe = ten, NoiDung = noiDung, MucDo = "info", DaDoc = true, DaAn = true, NgayNhac = now, NguoiTao = toi.UserName, NgayTao = now };
                    repo.Add(e);
                }
                else
                {
                    // Ghim, đổi thư mục, xóa, khôi phục không làm đổi ngày sửa
                    var cu = GhiChuCua(e); if (cu.Html != html) e.NgayNhac = now <= e.NgayNhac ? e.NgayNhac.AddSeconds(1) : now;
                    e.TieuDe = ten; e.NoiDung = noiDung; repo.Update(e);
                }
                _unitOfWork.Commit();
                response.Data = GhiChuCua(e);
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }
            return response;
        }

        // Gmail của mình trong hồ sơ nhân sự, không có thì lấy ở tài khoản
        private string? ThuCua(ENTITIES.DBContent.TAIKHOAN toi)
        {
            var nsId = _unitOfWork.GetRepository<V_TAIKHOAN_NHANSU>().GetAll(x => x.TaiKhoanId == toi.Id).Select(x => (Guid?)x.NhanSuId).FirstOrDefault();
            var m = nsId is Guid i ? _unitOfWork.GetRepository<THONGTINNHANSU>().Find(x => x.Id == i && !x.IsDeleted)?.Email : null;
            m = string.IsNullOrWhiteSpace(m) ? toi.Email : m; m = m?.Trim();
            return m != null && System.Text.RegularExpressions.Regex.IsMatch(m, @"^[^@\s,;<>]+@[^@\s,;<>]+\.[^@\s,;<>]+$") ? m : null;
        }

        public BaseResponse<string> GmailCuaToi()
        {
            var response = new BaseResponse<string>();
            try { response.Data = ThuCua(Toi()) ?? ""; }
            catch (Exception ex) { response.Error = true; response.Message = ex.Message; }
            return response;
        }

        // Lịch chuẩn iCalendar: cùng UID thì Google Lịch cập nhật hoặc hủy đúng sự kiện cũ
        private static string TaoLich(Guid id, string ten, string moTa, DateTime luc, string? lap, int lan, string den, bool huy)
        {
            static string C(string s) => s.Replace("\\", "\\\\").Replace(";", "\\;").Replace(",", "\\,").Replace("\r", "").Replace("\n", "\\n");
            static string U(DateTime t) => t.ToUniversalTime().ToString("yyyyMMdd'T'HHmmss'Z'");
            var d = new List<string> { "BEGIN:VCALENDAR", "PRODID:-//SmartBee//Ghi chu//VI", "VERSION:2.0", "CALSCALE:GREGORIAN", "METHOD:" + (huy ? "CANCEL" : "REQUEST"), "BEGIN:VEVENT", "UID:" + id + "@smartbee", "SEQUENCE:" + lan, "DTSTAMP:" + U(DateTime.Now), "DTSTART:" + U(luc), "DTEND:" + U(luc.AddMinutes(30)), "SUMMARY:" + C(ten), "DESCRIPTION:" + C(moTa), "ORGANIZER;CN=SmartBee:mailto:[[TU]]", "ATTENDEE;CUTYPE=INDIVIDUAL;ROLE=REQ-PARTICIPANT;PARTSTAT=ACCEPTED;RSVP=FALSE:mailto:" + den, "STATUS:" + (huy ? "CANCELLED" : "CONFIRMED"), "TRANSP:TRANSPARENT" };
            if (!huy && lap != null) d.Add("RRULE:FREQ=" + (lap == "NGAY" ? "DAILY" : lap == "TUAN" ? "WEEKLY" : "MONTHLY"));
            if (!huy) d.AddRange(new[] { "BEGIN:VALARM", "ACTION:DISPLAY", "DESCRIPTION:" + C(ten), "TRIGGER:-PT10M", "END:VALARM" });
            d.AddRange(new[] { "END:VEVENT", "END:VCALENDAR" });
            // Dòng dài phải gấp lại theo chuẩn
            var sb = new System.Text.StringBuilder();
            foreach (var x in d) { var s = x; while (System.Text.Encoding.UTF8.GetByteCount(s) > 70) { var n = Math.Min(s.Length, 70); while (System.Text.Encoding.UTF8.GetByteCount(s[..n]) > 70 || char.IsHighSurrogate(s[n - 1])) n--; sb.Append(s[..n]).Append("\r\n "); s = s[n..]; } sb.Append(s).Append("\r\n"); }
            return sb.ToString();
        }

        /// <summary>Đặt, đổi, bỏ lịch nhắc của ghi chú; chọn Gmail thì trả thư kèm lịch để gửi cho chính mình</summary>
        public BaseResponse<MODELThuGhiChu> HenGhiChu(HenGhiChuRequest request)
        {
            var response = new BaseResponse<MODELThuGhiChu>();
            try
            {
                var toi = Toi(); var repo = _unitOfWork.GetRepository<DUAN_THONGBAO_NHACVIEC>(); var now = DateTime.Now;
                var e = repo.Find(x => x.Id == request.Id && x.UserId == toi.Id && x.LoaiNhac == GHICHU) ?? throw new Exception("Không tìm thấy ghi chú.");
                var n = DocGhiChu(e); if (n.Xoa != null) throw new Exception("Ghi chú đã xóa.");
                var lap = request.Lap is "NGAY" or "TUAN" or "THANG" ? request.Lap : null;
                if (request.Nhac is DateTime t && (t < now.AddMinutes(-1) || t > now.AddYears(5))) throw new Exception("Giờ nhắc phải ở phía trước, trong 5 năm.");
                var den = ThuCua(toi); if (request.Gmail && den == null) throw new Exception("Hồ sơ nhân sự của bạn chưa có email.");
                var url = UrlGhiChu(e.Id); var hen = repo.Find(x => x.UserId == toi.Id && x.LoaiNhac == HENGHICHU && x.Url == url); var chu = ChuCua(n.Html); if (chu.Length > 500) chu = chu[..500];
                var khac = request.Nhac == null ? new List<Guid>() : (request.NguoiKhac ?? new()).Where(x => x != toi.Id).Distinct().ToList(); if (khac.Count > 50) throw new Exception("Mỗi lịch nhắc tối đa 50 người.");
                var nguoi = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().GetAll(x => khac.Contains(x.Id) && !x.IsDeleted && x.IsActived).ToList(); if (nguoi.Count < khac.Count) throw new Exception("Có người không còn hoạt động.");
                var chung = UrlNhacChung(e.Id); var dong = repo.GetAll(x => x.LoaiNhac == HENGHICHU && x.Url == chung && x.NguoiTao == toi.UserName).ToList(); var boRa = dong.Where(x => !khac.Contains(x.UserId)).ToList();
                foreach (var x in boRa) repo.Delete(x);
                foreach (var t2 in nguoi)
                {
                    var ndk = JsonConvert.SerializeObject(new NoiDungNhac { Nd = chu, Kieu = "LAP", Phut = 10, Goc = e.Id, Lap = lap });
                    var x = dong.FirstOrDefault(x => x.UserId == t2.Id);
                    if (x == null) repo.Add(new DUAN_THONGBAO_NHACVIEC { Id = Guid.NewGuid(), CongViecId = Guid.Empty, UserId = t2.Id, LoaiNhac = HENGHICHU, TieuDe = e.TieuDe, NoiDung = ndk, Url = chung, MucDo = "warn", NgayNhac = request.Nhac!.Value, NguoiTao = toi.UserName, NgayTao = now });
                    else { x.TieuDe = e.TieuDe; x.NoiDung = ndk; x.NgayNhac = request.Nhac!.Value; x.DaAn = false; x.DaDoc = false; x.NgayDoc = null; repo.Update(x); }
                }
                n.Nguoi = khac.Count > 0 ? khac : null;
                var gmailCu = n.Gmail; var nhacCu = n.Nhac;
                n.Nhac = request.Nhac; n.Lap = request.Nhac == null ? null : lap; n.Gmail = request.Gmail && request.Nhac != null; n.Lan++;
                if (request.Nhac == null) { if (hen != null) repo.Delete(hen); }
                else
                {
                    var nd = JsonConvert.SerializeObject(new NoiDungNhac { Nd = chu, Kieu = "LAP", Phut = 10, Goc = e.Id });
                    if (hen == null) repo.Add(new DUAN_THONGBAO_NHACVIEC { Id = Guid.NewGuid(), CongViecId = Guid.Empty, UserId = toi.Id, LoaiNhac = HENGHICHU, TieuDe = e.TieuDe, NoiDung = nd, Url = url, MucDo = "warn", NgayNhac = request.Nhac.Value, NguoiTao = HE_THONG, NgayTao = now });
                    else { hen.TieuDe = e.TieuDe; hen.NoiDung = nd; hen.NgayNhac = request.Nhac.Value; hen.DaAn = false; hen.DaDoc = false; hen.NgayDoc = null; repo.Update(hen); }
                }
                e.NoiDung = JsonConvert.SerializeObject(n); repo.Update(e); _unitOfWork.Commit();
                var kq = new MODELThuGhiChu { GhiChu = GhiChuCua(e) };
                var huy = gmailCu && !n.Gmail && nhacCu != null;
                if (den != null && (n.Gmail || huy))
                {
                    var luc = huy ? nhacCu!.Value : n.Nhac!.Value;
                    kq.Den = den; kq.CachThuc = huy ? "CANCEL" : "REQUEST"; kq.TieuDe = (huy ? "Bỏ nhắc: " : "Nhắc: ") + e.TieuDe; kq.Lich = TaoLich(e.Id, e.TieuDe, chu, luc, n.Lap, n.Lan, den, huy);
                    kq.Html = $"<p><b>{System.Net.WebUtility.HtmlEncode(e.TieuDe)}</b><br>{luc:HH:mm dd/MM/yyyy}</p>" + (huy ? "<p>Đã bỏ lịch nhắc này.</p>" : SachHtml(n.Html));
                }
                // Gửi lịch cho cả người được nhắc; người vừa bỏ ra thì hủy
                void Thu(ENTITIES.DBContent.TAIKHOAN t2, DateTime luc, bool boLich) { if (ThuCua(t2) is string m) kq.Them.Add(new MODELThuGhiChu { Den = m, CachThuc = boLich ? "CANCEL" : "REQUEST", TieuDe = (boLich ? "Bỏ nhắc: " : "Nhắc: ") + e.TieuDe, Lich = TaoLich(e.Id, e.TieuDe, chu, luc, n.Lap, n.Lan, m, boLich), Html = $"<p><b>{System.Net.WebUtility.HtmlEncode(e.TieuDe)}</b><br>{luc:HH:mm dd/MM/yyyy}<br>{System.Net.WebUtility.HtmlEncode(HoTen(toi))} {(boLich ? "đã bỏ lịch nhắc này" : "đặt lịch nhắc")}</p>" + (boLich ? "" : SachHtml(n.Html)) }); }
                if (n.Gmail) foreach (var t2 in nguoi) Thu(t2, n.Nhac!.Value, false);
                if (gmailCu && nhacCu != null) { var ra = boRa.Select(x => x.UserId).ToList(); foreach (var t2 in _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().GetAll(x => ra.Contains(x.Id)).ToList()) Thu(t2, nhacCu.Value, true); }
                response.Data = kq;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }
            return response;
        }

        // ----- Lịch làm việc: ghi chú hẹn giờ, việc đến hạn, công tác, nghỉ phép, ngày lễ, Google Lịch
        private const string LICHGOOGLE = "LICHGOOGLE", LICHCHIASE = "LICHCHIASE", DRIVE = "DRIVE", PHONGCHAT = "PHONGCHAT", CHAT = "CHAT";
        // Dòng lưu riêng của người dùng, không phải lời nhắc
        private static readonly string[] NOIBO = { GHICHU, LICHGOOGLE, LICHCHIASE, DRIVE, PHONGCHAT, CHAT, "TOADOCDT", "TOADOTS", "XEMTEP" };   // 06/12: XEMTEP = lượt xem tệp được chia sẻ (Hồ sơ chung)

        public BaseResponse<MODELLichLamViec> LichLamViec(DateTime tu, DateTime den, Func<string, bool> xem)
        {
            var response = new BaseResponse<MODELLichLamViec>();
            try
            {
                tu = tu.Date; den = den.Date; if (den < tu || (den - tu).TotalDays > 740) throw new Exception("Khoảng ngày không hợp lệ.");
                response.Data = new MODELLichLamViec { Muc = LichCua(Toi(), tu, den, xem) };
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }
            return response;
        }

        private string? TenTheoUser(string? u) => string.IsNullOrEmpty(u) ? null : _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().Find(x => x.UserName == u && !x.IsDeleted) is { } t ? HoTen(t) : u;

        private List<MODELLich> LichCua(ENTITIES.DBContent.TAIKHOAN toi, DateTime tu, DateTime den, Func<string, bool> xem)
        {
                var het = den.AddDays(1); var kq = new MODELLichLamViec(); var now = DateTime.Now;
                foreach (var e in _unitOfWork.GetRepository<DUAN_THONGBAO_NHACVIEC>().GetAll(x => x.UserId == toi.Id && x.LoaiNhac == GHICHU).ToList())
                {
                    var g = DocGhiChu(e); if (g.Xoa != null || g.Nhac is not DateTime t) continue;
                    for (var i = 0; i < 4000 && t < het; i++) { if (t >= tu) kq.Muc.Add(new MODELLich { Loai = "GHICHU", Ten = e.TieuDe, Tu = t, Id = e.Id, Url = UrlGhiChu(e.Id), Lap = g.Lap, GuiThu = g.Gmail || g.Nguoi is { Count: > 0 } }); if (g.Lap == null) break; t = KeTiep(t, g.Lap, t); }
                }
                // Lịch người khác đặt nhắc cho mình
                foreach (var e in _unitOfWork.GetRepository<DUAN_THONGBAO_NHACVIEC>().GetAll(x => x.UserId == toi.Id && x.LoaiNhac == HENGHICHU && !x.DaAn && x.NguoiTao != HE_THONG).ToList())
                {
                    var n = Doc(e.NoiDung); var t = e.NgayNhac; var ai = TenTheoUser(e.NguoiTao);
                    for (var i = 0; i < 4000 && t < het; i++) { if (t >= tu) kq.Muc.Add(new MODELLich { Loai = "NHAC", Ten = e.TieuDe, Tu = t, MoTa = ((ai == null ? "" : ai + " đặt nhắc. ") + n.Nd).Trim() }); if (n.Lap == null) break; t = KeTiep(t, n.Lap, t); }
                }
                if (XemViec(xem))
                {
                    var viec = _unitOfWork.GetRepository<DUAN_QUANLYCONGVIEC>().GetAll(x => !x.IsDeleted && x.NguoiThucHienId == toi.Id && x.DuKienDenNgay >= tu && x.DuKienDenNgay < het && x.TrangThaiId != 6).Select(x => new { x.Id, x.TenCongViec, x.DuKienDenNgay, x.DuAnId }).ToList();
                    // 04/12/2026: kèm tên dự án để lịch gom nhóm / tô màu theo dự án
                    var daIds = viec.Select(x => x.DuAnId).Distinct().ToList();
                    var tenDa = daIds.Count == 0 ? new Dictionary<Guid, string>() : _unitOfWork.GetRepository<DUAN_QUANLYDUAN>().GetAll(x => daIds.Contains(x.Id)).Select(x => new { x.Id, x.TenDuAn }).ToList().ToDictionary(x => x.Id, x => x.TenDuAn);
                    foreach (var v in viec)
                        kq.Muc.Add(new MODELLich { Loai = "VIEC", Ten = v.TenCongViec, Tu = v.DuKienDenNgay!.Value.Date, CaNgay = true, Id = v.Id, Tre = v.DuKienDenNgay.Value.Date < now.Date, DuAn = tenDa.TryGetValue(v.DuAnId, out var td) ? td : null });
                }
                var ct = _unitOfWork.GetRepository<DANGKYLICHCONGTAC_THANHPHAN>().GetAll(x => x.ThanhPhanId == toi.Id).Select(x => x.LienKetID).ToList();
                foreach (var v in _unitOfWork.GetRepository<DANGKYLICHCONGTAC>().GetAll(x => !x.IsDeleted && ct.Contains(x.Id) && x.ThoiGianDi != null && x.ThoiGianDi < het && (x.ThoiGianVe ?? x.ThoiGianDi) >= tu).ToList())
                    kq.Muc.Add(new MODELLich { Loai = "CONGTAC", Ten = string.IsNullOrWhiteSpace(v.NoiDung) ? "Công tác" : ChuCua(v.NoiDung), Tu = v.ThoiGianDi!.Value, Den = v.ThoiGianVe, CaNgay = v.ThoiGianVe?.Date > v.ThoiGianDi.Value.Date, DiaDiem = v.DiaDiem, Url = "/DangKyLichCongTac/Index" });
                foreach (var v in _unitOfWork.GetRepository<NS_NGHIPHEP>().GetAll(x => !x.IsDeleted && x.UserId == toi.Id && x.TuNgay < het && x.DenNgay >= tu && x.TrangThaiDuyetId != 3).ToList())
                    kq.Muc.Add(new MODELLich { Loai = "NGHIPHEP", Ten = "Nghỉ phép" + (v.TrangThaiDuyetId == 2 ? "" : ", chờ duyệt"), Tu = v.TuNgay.Date, Den = v.DenNgay.Date, CaNgay = true, MoTa = v.LyDo, Url = "/NghiPhep/Index" });
                var t1 = DateOnly.FromDateTime(tu); var t2 = DateOnly.FromDateTime(den);
                foreach (var v in _unitOfWork.GetRepository<HR_DM_NGAYNGHI_LE>().GetAll(x => !x.IsDeleted && x.IsActived && x.Ngay >= t1 && x.Ngay <= t2).ToList())
                    kq.Muc.Add(new MODELLich { Loai = "LE", Ten = v.TenNgay, Tu = v.Ngay.ToDateTime(TimeOnly.MinValue), CaNgay = true });
                return kq.Muc.OrderBy(x => x.Tu).ToList();
        }

        /// <summary>Lưu địa chỉ iCal riêng của Google Lịch (mã hóa); trống là ngắt kết nối</summary>
        public BaseResponse<string> KetNoiLich(string? url)
        {
            var response = new BaseResponse<string>();
            try
            {
                var toi = Toi(); var repo = _unitOfWork.GetRepository<DUAN_THONGBAO_NHACVIEC>(); var e = repo.Find(x => x.UserId == toi.Id && x.LoaiNhac == LICHGOOGLE); url = url?.Trim();
                if (string.IsNullOrEmpty(url)) { if (e != null) { repo.Delete(e); _unitOfWork.Commit(); } response.Data = "Đã ngắt kết nối Google Lịch"; return response; }
                if (url.Length > 600 || !System.Text.RegularExpressions.Regex.IsMatch(url, @"^https://calendar\.google\.com/calendar/ical/[^\s?#]+\.ics$")) throw new Exception("Địa chỉ phải là liên kết iCal của Google Lịch, bắt đầu bằng https://calendar.google.com/calendar/ical/ và kết thúc bằng .ics");
                var luu = MODELS.COMMON.Encrypt_Decrypt.Encrypt_Token(url);
                if (e == null) repo.Add(new DUAN_THONGBAO_NHACVIEC { Id = Guid.NewGuid(), CongViecId = Guid.Empty, UserId = toi.Id, LoaiNhac = LICHGOOGLE, TieuDe = "Google Lịch", NoiDung = luu, MucDo = "info", DaDoc = true, DaAn = true, NgayNhac = DateTime.Now, NguoiTao = toi.UserName, NgayTao = DateTime.Now });
                else { e.NoiDung = luu; e.NgayNhac = DateTime.Now; repo.Update(e); }
                _unitOfWork.Commit(); response.Data = "Đã kết nối Google Lịch";
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }
            return response;
        }

        // ----- Chia sẻ lịch: mỗi người được chia sẻ là một dòng, người chia sẻ là NguoiTao
        private sealed class NoiDungChiaSe { public string MucDo { get; set; } = "BAN"; public bool Google { get; set; } }
        private static NoiDungChiaSe DocChiaSe(DUAN_THONGBAO_NHACVIEC e) { try { return JsonConvert.DeserializeObject<NoiDungChiaSe>(e.NoiDung ?? "") ?? new(); } catch (JsonException) { return new(); } }

        public BaseResponse<MODELChiaSeLich> ChiaSeLich()
        {
            var response = new BaseResponse<MODELChiaSeLich>();
            try
            {
                var toi = Toi(); var ten = toi.UserName; var ds = _unitOfWork.GetRepository<DUAN_THONGBAO_NHACVIEC>().GetAll(x => x.LoaiNhac == LICHCHIASE && (x.UserId == toi.Id || x.NguoiTao == ten)).ToList();
                var ids = ds.Select(x => x.UserId).ToList(); var chu = ds.Select(x => x.NguoiTao).ToList(); var tk = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().GetAll(x => !x.IsDeleted && x.IsActived && (ids.Contains(x.Id) || chu.Contains(x.UserName))).ToList();
                MODELNguoiLich M(ENTITIES.DBContent.TAIKHOAN t, DUAN_THONGBAO_NHACVIEC e) { var n = DocChiaSe(e); return new MODELNguoiLich { Id = t.Id, Ten = HoTen(t), MucDo = n.MucDo, Google = n.Google }; }
                response.Data = new MODELChiaSeLich
                {
                    ToiChiaSe = ds.Where(x => string.Equals(x.NguoiTao, ten, StringComparison.OrdinalIgnoreCase)).Select(x => tk.FirstOrDefault(t => t.Id == x.UserId) is { } t ? M(t, x) : null).Where(x => x != null).Select(x => x!).OrderBy(x => x.Ten).ToList(),
                    ChiaSeToi = ds.Where(x => x.UserId == toi.Id).Select(x => tk.FirstOrDefault(t => string.Equals(t.UserName, x.NguoiTao, StringComparison.OrdinalIgnoreCase)) is { } t && t.Id != toi.Id ? M(t, x) : null).Where(x => x != null).Select(x => x!).OrderBy(x => x.Ten).ToList()
                };
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }
            return response;
        }

        public BaseResponse<string> LuuChiaSeLich(ChiaSeLichRequest request)
        {
            var response = new BaseResponse<string>();
            try
            {
                var toi = Toi(); var ten = toi.UserName; var repo = _unitOfWork.GetRepository<DUAN_THONGBAO_NHACVIEC>(); var ids = request.UserIds.Distinct().Where(x => x != toi.Id).ToList();
                if (ids.Count == 0) throw new Exception("Chưa chọn người."); if (ids.Count > 100) throw new Exception("Mỗi lần chia sẻ tối đa 100 người.");
                var cu = repo.GetAll(x => x.LoaiNhac == LICHCHIASE && x.NguoiTao == ten && ids.Contains(x.UserId)).ToList();
                if (request.Bo) { foreach (var x in cu) repo.Delete(x); _unitOfWork.Commit(); response.Data = "Đã bỏ chia sẻ lịch"; return response; }
                var co = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().GetAll(x => !x.IsDeleted && x.IsActived && ids.Contains(x.Id)).Select(x => x.Id).ToList(); if (co.Count < ids.Count) throw new Exception("Có người không còn hoạt động.");
                var nd = JsonConvert.SerializeObject(new NoiDungChiaSe { MucDo = request.MucDo == "CHITIET" ? "CHITIET" : "BAN", Google = request.Google });
                foreach (var i in ids)
                    if (cu.FirstOrDefault(x => x.UserId == i) is { } e) { e.NoiDung = nd; repo.Update(e); }
                    else repo.Add(new DUAN_THONGBAO_NHACVIEC { Id = Guid.NewGuid(), CongViecId = Guid.Empty, UserId = i, LoaiNhac = LICHCHIASE, TieuDe = "Chia sẻ lịch", NoiDung = nd, MucDo = "info", DaDoc = true, DaAn = true, NgayNhac = DateTime.Now, NguoiTao = ten, NgayTao = DateTime.Now });
                _unitOfWork.Commit(); response.Data = $"Đã chia sẻ lịch với {ids.Count} người";
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }
            return response;
        }

        /// <summary>Lịch người khác chia sẻ cho mình; mức giờ bận thì bỏ tên, nơi, nội dung</summary>
        public BaseResponse<List<(MODELNguoiLich Nguoi, List<MODELLich> Muc)>> LichDuocChiaSe(DateTime tu, DateTime den, List<Guid> nguoi, Func<string, bool> xem)
        {
            var response = new BaseResponse<List<(MODELNguoiLich Nguoi, List<MODELLich> Muc)>> { Data = new() };
            try
            {
                var cs = ChiaSeLich(); if (cs.Error) throw new Exception(cs.Message);
                foreach (var p in cs.Data.ChiaSeToi.Where(x => nguoi.Contains(x.Id)).Take(20))
                {
                    var tk = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().Find(x => x.Id == p.Id && !x.IsDeleted); if (tk == null) continue;
                    response.Data.Add((p, CheLich(LichCua(tk, tu.Date, den.Date, xem).Where(x => x.Loai != "LE").ToList(), p)));
                }
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }
            return response;
        }

        public static List<MODELLich> CheLich(List<MODELLich> l, MODELNguoiLich p)
        {
            foreach (var x in l) { x.Nguoi = p.Ten; x.NguoiId = p.Id; x.Id = null; x.Url = null; x.MoTa = null; x.Tre = false; x.Lap = null; x.GuiThu = false; if (p.MucDo != "CHITIET") { x.Ten = x.Loai == "NGHIPHEP" ? "Nghỉ" : x.Loai == "CONGTAC" ? "Đi công tác" : "Bận"; x.DiaDiem = null; } }
            return l;
        }

        // ----- Nhắn tin nội bộ. Phòng: mỗi thành viên một dòng (CongViecId là phòng, NgayDoc là lần đọc cuối, NgayNhac là tin cuối). Tin: mỗi tin một dòng
        private sealed class NoiDungPhong { public bool Nhom { get; set; } public Guid Chu { get; set; } public bool Luu { get; set; } public Guid? Ghim { get; set; } }
        private static readonly string[] CAMXUC = { "👍", "❤️", "😂", "🎉", "😮", "😢", "🙏", "✅" };
        private sealed class NoiDungTin { public string Chu { get; set; } = ""; public bool ThuHoi { get; set; } public bool HeThong { get; set; } public Guid? TraLoi { get; set; } public bool Sua { get; set; } [JsonProperty(NullValueHandling = NullValueHandling.Ignore)] public string? Tu { get; set; } [JsonProperty(NullValueHandling = NullValueHandling.Ignore)] public Dictionary<string, List<Guid>>? Cx { get; set; } }
        private static TT DocJson<TT>(string? t) where TT : new() { try { return JsonConvert.DeserializeObject<TT>(t ?? "") ?? new(); } catch (JsonException) { return new(); } }

        public BaseResponse<MODELChat> Chat(ChatRequest request)
        {
            var response = new BaseResponse<MODELChat>();
            try
            {
                var toi = Toi(); var repo = _unitOfWork.GetRepository<DUAN_THONGBAO_NHACVIEC>(); var now = DateTime.Now; var kq = new MODELChat();
                var cua = repo.GetAll(x => x.UserId == toi.Id && x.LoaiNhac == PHONGCHAT).ToList();
                DUAN_THONGBAO_NHACVIEC Phong() => cua.FirstOrDefault(x => x.CongViecId == request.PhongId) ?? throw new Exception("Bạn không ở trong cuộc trò chuyện này.");
                List<DUAN_THONGBAO_NHACVIEC> ThanhVien(Guid phong) => repo.GetAll(x => x.LoaiNhac == PHONGCHAT && x.CongViecId == phong).ToList();
                void ThemDong(Guid phong, Guid ai, string ten, bool nhom, Guid chu) => repo.Add(new DUAN_THONGBAO_NHACVIEC { Id = Guid.NewGuid(), CongViecId = phong, UserId = ai, LoaiNhac = PHONGCHAT, TieuDe = ten, NoiDung = JsonConvert.SerializeObject(new NoiDungPhong { Nhom = nhom, Chu = chu }), MucDo = "info", DaDoc = true, DaAn = true, NgayNhac = now, NgayDoc = now, NguoiTao = toi.UserName, NgayTao = now });
                void Tin(Guid phong, string chu, bool heThong, Guid? traLoi, List<DUAN_THONGBAO_NHACVIEC> tv, string? tu = null)
                {
                    repo.Add(new DUAN_THONGBAO_NHACVIEC { Id = Guid.NewGuid(), CongViecId = phong, UserId = toi.Id, LoaiNhac = CHAT, TieuDe = chu.Length > 200 ? chu[..200] : chu, NoiDung = JsonConvert.SerializeObject(new NoiDungTin { Chu = chu, HeThong = heThong, TraLoi = traLoi, Tu = tu }), MucDo = "info", DaDoc = true, DaAn = true, NgayNhac = now, NguoiTao = toi.UserName, NgayTao = now });
                    foreach (var x in tv) { x.NgayNhac = now; if (x.UserId == toi.Id) x.NgayDoc = now; repo.Update(x); }
                }
                List<ENTITIES.DBContent.TAIKHOAN> Nguoi(IEnumerable<Guid> ids) { var l = ids.Distinct().ToList(); return _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().GetAll(x => l.Contains(x.Id)).ToList(); }
                List<Guid> Moi() { var l = (request.Them ?? new()).Where(x => x != toi.Id).Distinct().ToList(); if (l.Count > 200) throw new Exception("Mỗi nhóm tối đa 200 người."); var co = Nguoi(l).Where(x => !x.IsDeleted && x.IsActived).Select(x => x.Id).ToList(); if (co.Count < l.Count) throw new Exception("Có người không còn hoạt động."); return l; }
                int ChuaDoc(DUAN_THONGBAO_NHACVIEC p) { var d = p.NgayDoc ?? p.NgayTao; return p.NgayNhac <= d ? 0 : repo.GetAll(x => x.LoaiNhac == CHAT && x.CongViecId == p.CongViecId && x.UserId != toi.Id && x.NgayTao > d).Count(); }
                switch (request.ThaoTac)
                {
                    case "SO":
                        kq.So = cua.Sum(ChuaDoc); kq.Luc = now.ToString("yyyy-MM-ddTHH:mm:ss.fff");
                        // Tin chưa đọc đến sau lần hỏi trước, mỗi cuộc trò chuyện báo tin mới nhất
                        if (request.Truoc is DateTime lanTruoc)
                            foreach (var pMoi in cua.Where(x => x.NgayNhac > lanTruoc).OrderByDescending(x => x.NgayNhac).Take(3))
                            {
                                var daDoc = pMoi.NgayDoc ?? pMoi.NgayTao; var tinMoi = repo.GetAll(x => x.LoaiNhac == CHAT && x.CongViecId == pMoi.CongViecId && x.UserId != toi.Id && x.NgayTao > daDoc && x.NgayTao > lanTruoc).OrderByDescending(x => x.NgayTao).FirstOrDefault(); if (tinMoi == null) continue;
                                var ndMoi = DocJson<NoiDungTin>(tinMoi.NoiDung); if (ndMoi.ThuHoi || ndMoi.HeThong) continue; var aiGui = Nguoi(new[] { tinMoi.UserId }).FirstOrDefault();
                                kq.Tin.Add(new MODELTinChat { Id = tinMoi.Id, NguoiId = tinMoi.UserId, Nguoi = aiGui == null ? "Người dùng" : HoTen(aiGui), Chu = ndMoi.Chu.Length > 200 ? ndMoi.Chu[..200] : ndMoi.Chu, Luc = tinMoi.NgayTao, PhongId = pMoi.CongViecId, Nhom = DocJson<NoiDungPhong>(pMoi.NoiDung).Nhom ? pMoi.TieuDe : null });
                            }
                        break;
                    case "PHONG":
                        var pIds = cua.Select(x => x.CongViecId).ToList(); var tvTat = repo.GetAll(x => x.LoaiNhac == PHONGCHAT && pIds.Contains(x.CongViecId)).ToList(); var nguoi = Nguoi(tvTat.Select(x => x.UserId)).GroupBy(x => x.Id).ToDictionary(g => g.Key, g => g.First());
                        var phongBan = _unitOfWork.GetRepository<DM_PHONGBAN>().GetAll(x => !x.IsDeleted).Select(x => new { x.Id, x.TenGoi }).ToList().GroupBy(x => x.Id).ToDictionary(g => g.Key, g => g.First().TenGoi);
                        foreach (var p in cua.OrderByDescending(x => x.NgayNhac).Take(200))
                        {
                            var n = DocJson<NoiDungPhong>(p.NoiDung); var tv = tvTat.Where(x => x.CongViecId == p.CongViecId && nguoi.ContainsKey(x.UserId)).Select(x => nguoi[x.UserId]).ToList(); var kia = tv.FirstOrDefault(x => x.Id != toi.Id);
                            var cuoi = repo.GetAll(x => x.LoaiNhac == CHAT && x.CongViecId == p.CongViecId).OrderByDescending(x => x.NgayTao).FirstOrDefault(); var tin = cuoi == null ? null : DocJson<NoiDungTin>(cuoi.NoiDung);
                            if (!n.Nhom && cuoi == null && p.NguoiTao != toi.UserName) continue;
                            kq.Phong.Add(new MODELPhongChat { Id = p.CongViecId, Nhom = n.Nhom, Ten = n.Nhom ? p.TieuDe : n.Luu ? "Tin đã lưu" : kia == null ? "Người dùng" : HoTen(kia), PhongBan = !n.Nhom && kia?.PhongBanId is Guid b ? phongBan.GetValueOrDefault(b) : null, ChuId = n.Nhom ? n.Chu : null, LaChu = n.Nhom && n.Chu == toi.Id, ThanhVien = tv.Select(x => new MODELNguoiLich { Id = x.Id, Ten = HoTen(x) }).OrderBy(x => x.Ten).ToList(), LucCuoi = cuoi?.NgayTao ?? p.NgayTao, TinCuoi = tin == null ? null : tin.ThuHoi ? "Tin nhắn đã thu hồi" : (tin.HeThong ? "" : cuoi!.UserId == toi.Id ? "Bạn: " : n.Nhom && nguoi.TryGetValue(cuoi.UserId, out var ai) ? ai.Ten + ": " : "") + cuoi!.TieuDe, ChuaDoc = ChuaDoc(p) });
                        }
                        break;
                    case "TIN":
                        var ph = Phong(); var truoc = request.Truoc ?? DateTime.MaxValue; var vao = ph.NgayTao.AddSeconds(-2); var pn = DocJson<NoiDungPhong>(ph.NoiDung);
                        var ds = repo.GetAll(x => x.LoaiNhac == CHAT && x.CongViecId == ph.CongViecId && x.NgayTao < truoc && (!pn.Nhom || x.NgayTao >= vao)).OrderByDescending(x => x.NgayTao).Take(50).ToList(); ds.Reverse();
                        var tl = ds.Select(x => DocJson<NoiDungTin>(x.NoiDung).TraLoi).Where(x => x != null).Select(x => x!.Value).ToList(); var tlDs = repo.GetAll(x => x.LoaiNhac == CHAT && x.CongViecId == ph.CongViecId && tl.Contains(x.Id)).ToList().ToDictionary(x => x.Id);
                        var ten = Nguoi(ds.Select(x => x.UserId).Concat(tlDs.Values.Select(x => x.UserId))).GroupBy(x => x.Id).ToDictionary(g => g.Key, g => HoTen(g.First()));
                        var xem = ThanhVien(ph.CongViecId).Where(x => x.UserId != toi.Id).Select(x => x.NgayDoc ?? DateTime.MinValue).DefaultIfEmpty(DateTime.MinValue).Max();
                        MODELTinChat M(DUAN_THONGBAO_NHACVIEC x) { var n = DocJson<NoiDungTin>(x.NoiDung); var g = n.TraLoi is Guid t && tlDs.TryGetValue(t, out var e) ? e : null; var gn = g == null ? null : DocJson<NoiDungTin>(g.NoiDung); return new MODELTinChat { DaSua = n.Sua, DaXem = x.UserId == toi.Id && xem >= x.NgayTao, ChuyenTu = n.Tu, CamXuc = (n.Cx ?? new()).Where(v => v.Value.Count > 0).Select(v => new MODELCamXuc { Ky = v.Key, So = v.Value.Count, CuaToi = v.Value.Contains(toi.Id) }).ToList(), Id = x.Id, NguoiId = x.UserId, Nguoi = ten.GetValueOrDefault(x.UserId, "Người dùng"), Chu = n.ThuHoi ? "" : n.Chu, Luc = x.NgayTao, CuaToi = x.UserId == toi.Id, ThuHoi = n.ThuHoi, HeThong = n.HeThong, TraLoiNguoi = g == null ? null : ten.GetValueOrDefault(g.UserId), TraLoiChu = gn == null ? null : gn.ThuHoi ? "Tin nhắn đã thu hồi" : gn.Chu.Length > 120 ? gn.Chu[..120] : gn.Chu }; }
                        kq.Tin = ds.Select(M).ToList(); if (pn.Ghim is Guid gh && repo.Find(x => x.Id == gh && x.LoaiNhac == CHAT && x.CongViecId == ph.CongViecId) is { } gt) { foreach (var v in Nguoi(new[] { gt.UserId })) ten[v.Id] = HoTen(v); kq.Ghim = M(gt); }
                        if (request.Truoc == null && (ph.NgayDoc ?? DateTime.MinValue) < ph.NgayNhac) { ph.NgayDoc = now; repo.Update(ph); _unitOfWork.Commit(); }
                        break;
                    case "GUI":
                        var pg = Phong(); var chuGui = (request.Chu ?? "").Trim(); if (chuGui == "") throw new Exception("Nhập nội dung tin nhắn."); if (chuGui.Length > 4000) throw new Exception("Tin nhắn quá dài.");
                        if (request.TraLoi is Guid tr && !repo.GetAll(x => x.Id == tr && x.LoaiNhac == CHAT && x.CongViecId == pg.CongViecId).Any()) throw new Exception("Không tìm thấy tin cần trả lời.");
                        var tvg = ThanhVien(pg.CongViecId); Tin(pg.CongViecId, chuGui, false, request.TraLoi, tvg); _unitOfWork.Commit();
                        kq.PhongId = pg.CongViecId; kq.Bao = Nguoi(tvg.Select(x => x.UserId).Where(x => x != toi.Id)).Select(x => x.UserName).ToList();
                        break;
                    case "TAO":
                        var ids = Moi(); if (ids.Count == 0) throw new Exception("Chưa chọn người.");
                        if (!request.Nhom)
                        {
                            if (ids.Count != 1) throw new Exception("Nhắn riêng chỉ chọn một người.");
                            // Hai người chỉ có một cuộc trò chuyện riêng
                            var kiaId = ids[0]; var cuaKia = repo.GetAll(x => x.UserId == kiaId && x.LoaiNhac == PHONGCHAT).ToList().Where(x => !DocJson<NoiDungPhong>(x.NoiDung).Nhom).Select(x => x.CongViecId).ToHashSet();
                            var co = cua.FirstOrDefault(x => cuaKia.Contains(x.CongViecId) && !DocJson<NoiDungPhong>(x.NoiDung).Nhom); if (co != null) { if (co.NguoiTao != toi.UserName) { co.NguoiTao = toi.UserName; repo.Update(co); _unitOfWork.Commit(); } kq.PhongId = co.CongViecId; break; }
                        }
                        var tenNhom = (request.Ten ?? "").Trim(); if (request.Nhom && tenNhom == "") throw new Exception("Nhập tên nhóm."); if (tenNhom.Length > 100) tenNhom = tenNhom[..100];
                        var moi = Guid.NewGuid(); foreach (var i in ids.Append(toi.Id)) ThemDong(moi, i, request.Nhom ? tenNhom : "Riêng", request.Nhom, toi.Id);
                        if (request.Nhom) { Tin(moi, HoTen(toi) + " tạo nhóm", true, null, new()); kq.Bao = Nguoi(ids).Select(x => x.UserName).ToList(); }
                        _unitOfWork.Commit(); kq.PhongId = moi;
                        break;
                    case "SUA":
                        var ps = Phong(); var ns = DocJson<NoiDungPhong>(ps.NoiDung); if (!ns.Nhom) throw new Exception("Cuộc trò chuyện riêng không đổi được."); var tvs = ThanhVien(ps.CongViecId); var laChu = ns.Chu == toi.Id;
                        if (request.Roi)
                        {
                            var con = tvs.Where(x => x.UserId != toi.Id).ToList(); Tin(ps.CongViecId, HoTen(toi) + " rời nhóm", true, null, con);
                            if (laChu && con.Count > 0) foreach (var x in con) { x.NoiDung = JsonConvert.SerializeObject(new NoiDungPhong { Nhom = true, Chu = con[0].UserId, Ghim = ns.Ghim }); repo.Update(x); }
                            repo.Delete(ps); _unitOfWork.Commit(); break;
                        }
                        var them = Moi().Where(i => tvs.All(x => x.UserId != i)).ToList(); if (tvs.Count + them.Count > 200) throw new Exception("Mỗi nhóm tối đa 200 người.");
                        var boIds = request.Bo ?? new(); if (boIds.Count > 0 && !laChu) throw new Exception("Chỉ trưởng nhóm bỏ được thành viên."); var boRa = tvs.Where(x => boIds.Contains(x.UserId) && x.UserId != toi.Id).ToList();
                        var tenMoi = (request.Ten ?? "").Trim(); if (tenMoi.Length > 100) tenMoi = tenMoi[..100]; var doiTen = tenMoi != "" && tenMoi != ps.TieuDe; if (doiTen && !laChu) throw new Exception("Chỉ trưởng nhóm đổi được tên nhóm.");
                        foreach (var x in boRa) repo.Delete(x); var conLai = tvs.Except(boRa).ToList(); if (doiTen) foreach (var x in conLai) { x.TieuDe = tenMoi; repo.Update(x); }
                        foreach (var i in them) ThemDong(ps.CongViecId, i, doiTen ? tenMoi : ps.TieuDe, true, ns.Chu);
                        string Ds(IEnumerable<Guid> l) => string.Join(", ", Nguoi(l).Select(HoTen));
                        var viec = new List<string>(); if (doiTen) viec.Add("đổi tên nhóm thành " + tenMoi); if (them.Count > 0) viec.Add("thêm " + Ds(them)); if (boRa.Count > 0) viec.Add("bỏ " + Ds(boRa.Select(x => x.UserId)));
                        if (viec.Count > 0) Tin(ps.CongViecId, HoTen(toi) + " " + string.Join(", ", viec), true, null, conLai);
                        _unitOfWork.Commit(); kq.PhongId = ps.CongViecId; kq.Bao = Nguoi(them.Concat(conLai.Select(x => x.UserId)).Where(x => x != toi.Id)).Select(x => x.UserName).ToList();
                        break;
                    case "THUHOI":
                        var tin1 = repo.Find(x => x.Id == request.Id && x.LoaiNhac == CHAT && x.UserId == toi.Id) ?? throw new Exception("Chỉ thu hồi được tin của mình."); var nt = DocJson<NoiDungTin>(tin1.NoiDung); if (nt.HeThong) throw new Exception("Tin này không thu hồi được.");
                        nt.ThuHoi = true; nt.Chu = ""; tin1.NoiDung = JsonConvert.SerializeObject(nt); tin1.TieuDe = "Tin nhắn đã thu hồi"; repo.Update(tin1); _unitOfWork.Commit();
                        break;
                    case "SUATIN":
                        var ts = repo.Find(x => x.Id == request.Id && x.LoaiNhac == CHAT && x.UserId == toi.Id) ?? throw new Exception("Chỉ sửa được tin của mình."); var ntS = DocJson<NoiDungTin>(ts.NoiDung); var chuMoi = (request.Chu ?? "").Trim();
                        if (ntS.HeThong || ntS.ThuHoi || ntS.Tu != null) throw new Exception("Tin này không sửa được."); if (chuMoi == "") throw new Exception("Nhập nội dung tin nhắn."); if (chuMoi.Length > 4000) throw new Exception("Tin nhắn quá dài.");
                        ntS.Chu = chuMoi; ntS.Sua = true; ts.NoiDung = JsonConvert.SerializeObject(ntS); ts.TieuDe = chuMoi.Length > 200 ? chuMoi[..200] : chuMoi; repo.Update(ts); _unitOfWork.Commit();
                        break;
                    case "GHIM":
                        var pGhim = Phong(); if (request.Id is Guid gId && !repo.GetAll(x => x.Id == gId && x.LoaiNhac == CHAT && x.CongViecId == pGhim.CongViecId).Any()) throw new Exception("Không tìm thấy tin nhắn.");
                        foreach (var x in ThanhVien(pGhim.CongViecId)) { var nd = DocJson<NoiDungPhong>(x.NoiDung); nd.Ghim = request.Id; x.NoiDung = JsonConvert.SerializeObject(nd); repo.Update(x); }
                        _unitOfWork.Commit();
                        break;
                    case "CAMXUC":
                        if (!CAMXUC.Contains(request.Chu)) throw new Exception("Biểu cảm không hợp lệ."); var tc = repo.Find(x => x.Id == request.Id && x.LoaiNhac == CHAT); if (tc == null || cua.All(x => x.CongViecId != tc.CongViecId)) throw new Exception("Không tìm thấy tin nhắn.");
                        var nc = DocJson<NoiDungTin>(tc.NoiDung); nc.Cx ??= new(); var daCo = nc.Cx.TryGetValue(request.Chu!, out var lc) && lc.Contains(toi.Id);
                        // Mỗi người một biểu cảm trên một tin
                        foreach (var v in nc.Cx.Values) v.Remove(toi.Id); if (!daCo) { if (!nc.Cx.ContainsKey(request.Chu!)) nc.Cx[request.Chu!] = new(); nc.Cx[request.Chu!].Add(toi.Id); }
                        tc.NoiDung = JsonConvert.SerializeObject(nc); repo.Update(tc); _unitOfWork.Commit();
                        break;
                    case "CHUYEN":
                        var pc = Phong(); var tg = repo.Find(x => x.Id == request.Id && x.LoaiNhac == CHAT); if (tg == null || cua.All(x => x.CongViecId != tg.CongViecId)) throw new Exception("Không tìm thấy tin nhắn."); var ng = DocJson<NoiDungTin>(tg.NoiDung); if (ng.ThuHoi || ng.HeThong) throw new Exception("Tin này không chuyển được.");
                        var tvc = ThanhVien(pc.CongViecId); Tin(pc.CongViecId, ng.Chu, false, null, tvc, ng.Tu ?? Nguoi(new[] { tg.UserId }).Select(HoTen).FirstOrDefault() ?? "Người dùng"); _unitOfWork.Commit();
                        kq.PhongId = pc.CongViecId; kq.Bao = Nguoi(tvc.Select(x => x.UserId).Where(x => x != toi.Id)).Select(x => x.UserName).ToList();
                        break;
                    case "TIM":
                        var pt = Phong(); var tu2 = (request.Chu ?? "").Trim(); if (tu2.Length < 2) throw new Exception("Nhập ít nhất 2 ký tự."); var nhomT = DocJson<NoiDungPhong>(pt.NoiDung).Nhom; var vaoT = pt.NgayTao.AddSeconds(-2);
                        var tim = repo.GetAll(x => x.LoaiNhac == CHAT && x.CongViecId == pt.CongViecId && x.NoiDung != null && (!nhomT || x.NgayTao >= vaoT)).OrderByDescending(x => x.NgayTao).Take(5000).ToList().Select(x => (E: x, N: DocJson<NoiDungTin>(x.NoiDung))).Where(x => !x.N.ThuHoi && !x.N.HeThong && x.N.Chu.Contains(tu2, StringComparison.OrdinalIgnoreCase)).Take(50).ToList();
                        var tenT = Nguoi(tim.Select(x => x.E.UserId)).GroupBy(x => x.Id).ToDictionary(g => g.Key, g => HoTen(g.First()));
                        kq.Tin = tim.Select(x => new MODELTinChat { Id = x.E.Id, NguoiId = x.E.UserId, Nguoi = tenT.GetValueOrDefault(x.E.UserId, "Người dùng"), Chu = x.N.Chu, Luc = x.E.NgayTao, CuaToi = x.E.UserId == toi.Id }).ToList();
                        break;
                    case "LUU":
                        // Tin đã lưu: cuộc trò chuyện chỉ có mình
                        var luu = cua.FirstOrDefault(x => DocJson<NoiDungPhong>(x.NoiDung).Luu);
                        if (luu == null) { kq.PhongId = Guid.NewGuid(); repo.Add(new DUAN_THONGBAO_NHACVIEC { Id = Guid.NewGuid(), CongViecId = kq.PhongId.Value, UserId = toi.Id, LoaiNhac = PHONGCHAT, TieuDe = "Tin đã lưu", NoiDung = JsonConvert.SerializeObject(new NoiDungPhong { Luu = true, Chu = toi.Id }), MucDo = "info", DaDoc = true, DaAn = true, NgayNhac = now, NgayDoc = now, NguoiTao = toi.UserName, NgayTao = now }); _unitOfWork.Commit(); }
                        else kq.PhongId = luu.CongViecId;
                        break;
                    default: throw new Exception("Thao tác không hợp lệ.");
                }
                response.Data = kq;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }
            return response;
        }

        // ----- Google Drive: mỗi liên kết một dòng
        public BaseResponse<List<MODELDrive>> DriveCuaToi()
        {
            var response = new BaseResponse<List<MODELDrive>>();
            try { var toi = Toi(); response.Data = _unitOfWork.GetRepository<DUAN_THONGBAO_NHACVIEC>().GetAll(x => x.UserId == toi.Id && x.LoaiNhac == DRIVE).OrderBy(x => x.TieuDe).ToList().Select(x => new MODELDrive { Id = x.Id, Ten = x.TieuDe, Url = x.Url }).ToList(); }
            catch (Exception ex) { response.Error = true; response.Message = ex.Message; }
            return response;
        }

        public BaseResponse<string> LuuDrive(MODELDrive request)
        {
            var response = new BaseResponse<string>();
            try
            {
                var toi = Toi(); var repo = _unitOfWork.GetRepository<DUAN_THONGBAO_NHACVIEC>(); var e = repo.Find(x => x.Id == request.Id); var url = request.Url?.Trim() ?? "";
                if (e != null && (e.UserId != toi.Id || e.LoaiNhac != DRIVE)) throw new Exception("Không tìm thấy liên kết.");
                if (url == "") { if (e != null) { repo.Delete(e); _unitOfWork.Commit(); } response.Data = "Đã bỏ liên kết"; return response; }
                if (url.Length > 900 || !System.Text.RegularExpressions.Regex.IsMatch(url, @"^https://(drive\.google\.com/(drive/(u/\d+/)?folders/|folders/|file/d/|open\?id=|uc\?id=)|docs\.google\.com/(document|spreadsheets|presentation)/d/)[\w-]{10,}([/?#&][\w\-./?#&=%:]*)?$")) throw new Exception("Đường liên kết phải là thư mục hoặc tệp trên Google Drive.");
                var ten = (request.Ten ?? "").Trim(); if (ten == "") ten = "Google Drive"; if (ten.Length > 200) ten = ten[..200];
                if (e == null)
                {
                    if (request.Id == Guid.Empty) throw new Exception("Liên kết không hợp lệ."); if (repo.GetAll(x => x.UserId == toi.Id && x.LoaiNhac == DRIVE).Count() >= 200) throw new Exception("Đã đủ 200 liên kết, hãy bỏ bớt.");
                    repo.Add(new DUAN_THONGBAO_NHACVIEC { Id = request.Id, CongViecId = Guid.Empty, UserId = toi.Id, LoaiNhac = DRIVE, TieuDe = ten, Url = url, MucDo = "info", DaDoc = true, DaAn = true, NgayNhac = DateTime.Now, NguoiTao = toi.UserName, NgayTao = DateTime.Now });
                }
                else { e.TieuDe = ten; e.Url = url; repo.Update(e); }
                _unitOfWork.Commit(); response.Data = "Đã lưu liên kết";
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }
            return response;
        }

        public string? LinkLich(Guid? cuaNguoi = null)
        {
            var id = cuaNguoi ?? Toi().Id; var e = _unitOfWork.GetRepository<DUAN_THONGBAO_NHACVIEC>().Find(x => x.UserId == id && x.LoaiNhac == LICHGOOGLE);
            return e?.NoiDung == null ? null : MODELS.COMMON.Encrypt_Decrypt.Decrypt_Token(e.NoiDung);
        }

        /// <summary>Đọc iCalendar, bung sự kiện lặp trong khoảng ngày; bỏ lịch do chính SmartBee gửi</summary>
        public List<MODELLich> DocLichGoogle(string ics, DateTime tu, DateTime den)
        {
            var kq = new List<MODELLich>(); var het = den.Date.AddDays(1); tu = tu.Date;
            var dong = System.Text.RegularExpressions.Regex.Replace(ics ?? "", @"\r?\n[ \t]", "").Split('\n').Select(x => x.TrimEnd('\r'));
            static string C(string s) => s.Replace("\\n", "\n").Replace("\\N", "\n").Replace("\\,", ",").Replace("\\;", ";").Replace("\\\\", "\\");
            static (DateTime T, bool Ngay)? D(string ten, string v)
            {
                v = v.Trim(); var iv = System.Globalization.CultureInfo.InvariantCulture;
                if (v.Length == 8 && DateTime.TryParseExact(v, "yyyyMMdd", iv, System.Globalization.DateTimeStyles.None, out var d)) return (d, true);
                if (!DateTime.TryParseExact(v.TrimEnd('Z'), "yyyyMMdd'T'HHmmss", iv, System.Globalization.DateTimeStyles.None, out var t)) return null;
                if (v.EndsWith('Z')) return (DateTime.SpecifyKind(t, DateTimeKind.Utc).ToLocalTime(), false);
                var m = System.Text.RegularExpressions.Regex.Match(ten, "TZID=\"?([^;:\"]+)");
                if (m.Success) try { return (TimeZoneInfo.ConvertTime(DateTime.SpecifyKind(t, DateTimeKind.Unspecified), TimeZoneInfo.FindSystemTimeZoneById(m.Groups[1].Value), TimeZoneInfo.Local), false); } catch (Exception) { }
                return (t, false);
            }
            var tatCa = new List<Dictionary<string, List<(string Ten, string V)>>>(); Dictionary<string, List<(string, string)>>? cur = null; var sau = 0;
            foreach (var x in dong)
            {
                if (x == "BEGIN:VEVENT") { cur = new(); sau = 0; continue; }
                if (cur == null) continue;
                if (x == "END:VEVENT") { tatCa.Add(cur); cur = null; if (tatCa.Count > 20000) break; continue; }
                if (x.StartsWith("BEGIN:")) { sau++; continue; } if (x.StartsWith("END:")) { sau--; continue; }
                var i = x.IndexOf(':'); if (sau > 0 || i < 1) continue;
                var ten = x[..i]; var khoa = ten.Split(';')[0].ToUpperInvariant(); if (!cur.TryGetValue(khoa, out var l)) cur[khoa] = l = new(); l.Add((ten, x[(i + 1)..]));
            }
            string? G(Dictionary<string, List<(string Ten, string V)>> e, string k) => e.TryGetValue(k, out var l) ? l[0].V : null;
            // Một buổi trong chuỗi lặp đã đổi giờ hoặc hủy riêng
            var doi = tatCa.Where(e => e.ContainsKey("RECURRENCE-ID")).Select(e => (G(e, "UID"), D(e["RECURRENCE-ID"][0].Ten, e["RECURRENCE-ID"][0].V)?.T)).ToHashSet();
            foreach (var e in tatCa)
            {
                var uid = G(e, "UID") ?? ""; if (uid.EndsWith("@smartbee") || G(e, "STATUS") == "CANCELLED" || !e.TryGetValue("DTSTART", out var ds) || D(ds[0].Ten, ds[0].V) is not (DateTime s, bool caNgay)) continue;
                var k = e.TryGetValue("DTEND", out var de) ? D(de[0].Ten, de[0].V)?.T : null; var dai = k is DateTime kk && kk > s ? kk - s : caNgay ? TimeSpan.FromDays(1) : TimeSpan.Zero;
                var bo = e.TryGetValue("EXDATE", out var ex) ? ex.SelectMany(x => x.V.Split(',').Select(v => D(x.Ten, v)?.T)).ToHashSet() : new HashSet<DateTime?>();
                void Them(DateTime t)
                {
                    if (t >= het || t + dai < tu || (t + dai == tu && dai > TimeSpan.Zero) || bo.Contains(t)) return;
                    if (!e.ContainsKey("RECURRENCE-ID") && doi.Contains((uid, t))) return;
                    kq.Add(new MODELLich { Loai = "GOOGLE", Ten = C(G(e, "SUMMARY") ?? "(Không tiêu đề)"), Tu = t, Den = dai == TimeSpan.Zero ? null : caNgay ? (t + dai).AddDays(-1) : t + dai, CaNgay = caNgay, DiaDiem = G(e, "LOCATION") is string p ? C(p) : null, MoTa = G(e, "DESCRIPTION") is string m ? (C(m) is var c && c.Length > 600 ? c[..600] : c) : null });
                }
                var r = G(e, "RRULE"); if (r == null) { Them(s); continue; }
                var q = r.Split(';').Select(x => x.Split('=')).Where(x => x.Length == 2).GroupBy(x => x[0].ToUpperInvariant()).ToDictionary(g => g.Key, g => g.First()[1]);
                var buoc = q.TryGetValue("INTERVAL", out var iv2) && int.TryParse(iv2, out var n) && n > 0 ? n : 1; var dem = q.TryGetValue("COUNT", out var cv) && int.TryParse(cv, out var cn) ? cn : int.MaxValue; var toiDa = q.TryGetValue("UNTIL", out var uv) ? D("", uv) is (DateTime ut, bool un) ? un ? ut.AddDays(1) : ut : het : het;
                var thu = q.TryGetValue("BYDAY", out var bd) ? bd.Split(',').Select(x => Array.IndexOf(new[] { "SU", "MO", "TU", "WE", "TH", "FR", "SA" }, x.Length >= 2 ? x[^2..] : "")).Where(x => x >= 0).ToHashSet() : null; var da = 0;
                for (var i = 0; i < 4000 && da < dem; i++)
                {
                    DateTime t;
                    if (q.GetValueOrDefault("FREQ") == "DAILY") t = s.AddDays(i * buoc);
                    else if (q.GetValueOrDefault("FREQ") == "WEEKLY")
                    {
                        if (thu == null || thu.Count == 0) t = s.AddDays(7 * i * buoc);
                        else { t = s.AddDays(i); var dauTuan = s.Date.AddDays(-(((int)s.DayOfWeek + 6) % 7)); if (!thu.Contains((int)t.DayOfWeek) || (t.Date - dauTuan).Days / 7 % buoc != 0) { if (t > toiDa || t >= het) break; continue; } }
                    }
                    else if (q.GetValueOrDefault("FREQ") == "MONTHLY") { t = s.AddMonths(i * buoc); if (t.Day != s.Day) continue; }
                    else if (q.GetValueOrDefault("FREQ") == "YEARLY") t = s.AddYears(i * buoc);
                    else { Them(s); break; }
                    if (t > toiDa || t >= het) break;
                    da++; Them(t);
                }
            }
            return kq.OrderBy(x => x.Tu).Take(3000).ToList();
        }

        /// <summary>Gửi nội dung ghi chú vào Gmail của chính mình</summary>
        public BaseResponse<MODELThuGhiChu> ThuGhiChu(Guid id)
        {
            var response = new BaseResponse<MODELThuGhiChu>();
            try
            {
                var toi = Toi(); var e = _unitOfWork.GetRepository<DUAN_THONGBAO_NHACVIEC>().Find(x => x.Id == id && x.UserId == toi.Id && x.LoaiNhac == GHICHU) ?? throw new Exception("Không tìm thấy ghi chú.");
                response.Data = new MODELThuGhiChu { GhiChu = GhiChuCua(e), Den = ThuCua(toi) ?? throw new Exception("Hồ sơ nhân sự của bạn chưa có email."), TieuDe = "Ghi chú: " + e.TieuDe, Html = SachHtml(DocGhiChu(e).Html) };
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }
            return response;
        }

        /// <summary>Xóa hẳn ghi chú đã nằm trong Đã xóa gần đây</summary>
        public BaseResponse<string> XoaGhiChu(Guid id)
        {
            var response = new BaseResponse<string>();
            try
            {
                var toi = Toi(); var repo = _unitOfWork.GetRepository<DUAN_THONGBAO_NHACVIEC>();
                var e = repo.Find(x => x.Id == id && x.UserId == toi.Id && x.LoaiNhac == GHICHU) ?? throw new Exception("Không tìm thấy ghi chú.");
                if (GhiChuCua(e).NgayXoa == null) throw new Exception("Hãy xóa ghi chú trước.");
                repo.Delete(e); _unitOfWork.Commit();
                response.Data = "Đã xóa ghi chú";
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }
            return response;
        }

        public BaseResponse<MODELNhacLichSu> NhacLichSu(Func<string, bool>? xem = null)
        {
            var response = new BaseResponse<MODELNhacLichSu>();
            try
            {
                var toi = Toi(); var tu = DateTime.Today.AddDays(-90); var ten = toi.UserName; var repo = _unitOfWork.GetRepository<DUAN_THONGBAO_NHACVIEC>();
                response.Data = new MODELNhacLichSu
                {
                    Nhan = Dung(repo.GetAll(x => x.UserId == toi.Id && !NOIBO.Contains(x.LoaiNhac) && (!x.DaAn || x.NgayTao >= tu)).OrderByDescending(x => x.NgayTao).Take(200).ToList().Where(x => DuocXem(x, xem)).ToList()),
                    Gui = Dung(repo.GetAll(x => x.NguoiTao == ten && (x.LoaiNhac == "NHAC" || x.LoaiNhac == "TINNHAN") && (!x.DaAn || x.NgayTao >= tu)).OrderByDescending(x => x.NgayTao).Take(300).ToList().Where(x => DuocXem(x, xem)).ToList())
                };
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }
            return response;
        }

        /// <summary>Gửi nhắc; trả về tên đăng nhập người nhận để báo qua SignalR</summary>
        public BaseResponse<List<string>> GuiNhac(GuiNhacRequest request, bool choPhepTatCa, Func<string, bool>? xem = null)
        {
            var response = new BaseResponse<List<string>>();
            try
            {
                var toi = Toi(); var ids = request.UserIds.Distinct().Where(x => x != toi.Id).ToList();
                if (!choPhepTatCa && !XemViec(xem)) throw new Exception("Bạn không có quyền ở chức năng công việc.");
                if (ids.Count == 0) throw new Exception("Chưa chọn người nhận.");
                if (string.IsNullOrWhiteSpace(request.TieuDe)) throw new Exception("Nhập nội dung nhắc.");
                if (request.TieuDe.Length > 500) throw new Exception("Tiêu đề quá dài.");
                if ((request.NoiDung ?? "").Length > 4000) throw new Exception("Nội dung quá dài.");
                if ((request.Url ?? "").Length > 1000 || (!string.IsNullOrEmpty(request.Url) && (!request.Url.StartsWith('/') || request.Url.StartsWith("//")))) throw new Exception("Liên kết không hợp lệ.");
                var nhan = choPhepTatCa ? _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().GetAll(x => !x.IsDeleted && x.IsActived && ids.Contains(x.Id)).ToList() : DuoiQuyen(toi).Where(x => ids.Contains(x.Id)).ToList();
                if (nhan.Count < ids.Count) throw new Exception("Chỉ nhắc được nhân viên mình quản lý.");
                var now = DateTime.Now; var repo = _unitOfWork.GetRepository<DUAN_THONGBAO_NHACVIEC>(); var ten = toi.UserName; var tieuDe = request.TieuDe.Trim();
                var cu = repo.GetAll(x => x.NguoiTao == ten && x.LoaiNhac == "NHAC" && !x.DaAn && ids.Contains(x.UserId) && x.TieuDe == tieuDe).ToList();
                foreach (var x in nhan)
                {
                    // Cùng một lời nhắc còn mở thì nhắc lại lời đó, không tạo thêm
                    var e = cu.FirstOrDefault(y => y.UserId == x.Id); var n = e == null ? new NoiDungNhac { Lan = 0 } : Doc(e.NoiDung);
                    n.Nd = request.NoiDung?.Trim(); n.Kieu = request.Kieu == "MOTLAN" ? "MOTLAN" : "LAP"; n.Phut = Math.Clamp(request.Phut, 5, 1440); n.Tt = "MOI"; n.LyDo = null; n.Lan++;
                    var moi = e == null;
                    e ??= new DUAN_THONGBAO_NHACVIEC { Id = Guid.NewGuid(), CongViecId = request.CongViecId ?? Guid.Empty, UserId = x.Id, LoaiNhac = "NHAC", TieuDe = tieuDe, NguoiTao = ten, NgayTao = now };
                    e.NoiDung = JsonConvert.SerializeObject(n); e.Url = request.Url; e.MucDo = request.MucDo is "bad" or "info" ? request.MucDo : "warn"; e.DaDoc = false; e.DaAn = false; e.NgayNhac = now; e.NgayDoc = null;
                    if (moi) repo.Add(e); else repo.Update(e);
                }
                _unitOfWork.Commit();
                response.Data = nhan.Select(x => x.UserName).ToList();
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }
            return response;
        }

        /// <summary>Người nhận: XEM, LAISAU, XONG, LYDO, TATHET (mọi lời nhắc đang hiện). Người gửi: NHACLAI, DONG. Trả về người cần được báo lại</summary>
        public BaseResponse<List<string>> XuLyNhac(XuLyNhacRequest request, Func<string, bool>? xem = null)
        {
            var response = new BaseResponse<List<string>> { Data = new List<string>() };
            try
            {
                var toi = Toi(); var repo = _unitOfWork.GetRepository<DUAN_THONGBAO_NHACVIEC>(); var now = DateTime.Now;
                // Thông báo chung: đánh dấu đã đọc
                if (request.ThaoTac == "DADOC")
                {
                    var tb = _unitOfWork.GetRepository<THONGBAO_NGUOIDUNG>(); var l = tb.GetAll(x => x.ThongBaoId == request.Id && x.TaiKhoanId == toi.Id && x.Is_Read != true).ToList();
                    foreach (var x in l) { x.Is_Read = true; x.Read_At = now; tb.Update(x); }
                    if (l.Count > 0) _unitOfWork.Commit();
                    return response;
                }
                // Tắt tất cả: loại hiện một lần coi như đã xem, việc chưa xong hẹn nhắc lại theo chu kỳ của nó
                if (request.ThaoTac == "TATHET")
                {
                    foreach (var x in repo.GetAll(x => x.UserId == toi.Id && !x.DaAn && x.NgayNhac <= now).ToList())
                    {
                        var nd = Doc(x.NoiDung); if (x.DaDoc && nd.Kieu != "LAP") continue;
                        x.DaDoc = true; if (nd.Tt == "MOI") nd.Tt = "DAXEM";
                        if (nd.Kieu == "LAP") x.NgayNhac = now.AddMinutes(Math.Clamp(nd.Phut, 5, 1440));
                        x.NoiDung = JsonConvert.SerializeObject(nd); repo.Update(x);
                    }
                    _unitOfWork.Commit();
                    return response;
                }
                var e = repo.Find(x => x.Id == request.Id && !NOIBO.Contains(x.LoaiNhac)) ?? throw new Exception("Không tìm thấy lời nhắc.");
                if (!DuocXem(e, xem)) throw new Exception("Bạn không có quyền ở chức năng của lời nhắc này.");
                var n = Doc(e.NoiDung);
                void TraLoi(string tieuDe, string mucDo, string? noiDung)
                {
                    if (string.IsNullOrEmpty(e.NguoiTao) || e.NguoiTao == HE_THONG || e.LoaiNhac == "PHANHOI") return;
                    var gui = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().Find(x => x.UserName == e.NguoiTao && !x.IsDeleted);
                    if (gui == null) return;
                    repo.Add(new DUAN_THONGBAO_NHACVIEC { Id = Guid.NewGuid(), CongViecId = e.CongViecId, UserId = gui.Id, LoaiNhac = "PHANHOI", TieuDe = tieuDe.Length > 500 ? tieuDe[..500] : tieuDe, NoiDung = JsonConvert.SerializeObject(new NoiDungNhac { Nd = noiDung, Kieu = "LAP", Phut = 60, Goc = e.Id, Dt = n.Dt }), Url = e.Url, MucDo = mucDo, NgayNhac = now, NguoiTao = toi.UserName, NgayTao = now });
                    response.Data.Add(gui.UserName);
                }
                if (request.ThaoTac is "NHACLAI" or "DONG")
                {
                    if (!string.Equals(e.NguoiTao, toi.UserName, StringComparison.OrdinalIgnoreCase)) throw new Exception("Chỉ người gửi mới làm được việc này.");
                    if (request.ThaoTac == "NHACLAI") { n.Tt = "MOI"; n.Lan++; if (!string.IsNullOrWhiteSpace(request.LyDo)) n.Nd = request.LyDo.Trim(); e.DaAn = false; e.DaDoc = false; e.NgayNhac = now; e.NgayDoc = null; var nhan = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().Find(x => x.Id == e.UserId); if (nhan != null) response.Data.Add(nhan.UserName); }
                    else { n.Tt = "DONG"; e.DaAn = true; e.NgayDoc = now; }
                }
                else
                {
                    if (e.UserId != toi.Id) throw new Exception("Lời nhắc này không phải của bạn.");
                    if (e.DaAn && request.ThaoTac != "XEM") throw new Exception("Lời nhắc đã được xử lý.");
                    switch (request.ThaoTac)
                    {
                        case "XEM": if (!e.DaDoc) { e.DaDoc = true; if (n.Tt == "MOI") n.Tt = "DAXEM"; } break;
                        case "LAISAU": e.DaDoc = true; if (n.Tt == "MOI") n.Tt = "DAXEM"; e.NgayNhac = now.AddMinutes(Math.Clamp(request.Phut ?? n.Phut, 5, 1440)); break;
                        case "XONG": n.Tt = "XONG"; n.LyDo = string.IsNullOrWhiteSpace(request.LyDo) ? null : request.LyDo.Trim(); e.DaDoc = true; e.DaAn = true; e.NgayDoc = now; if (e.LoaiNhac != "TINNHAN") TraLoi(HoTen(toi) + " đã xác nhận hoàn thành: " + e.TieuDe, "info", n.LyDo); if (e.LoaiNhac == HENGHICHU) XongHen(e, n, toi.Id, now); break;
                        case "LYDO":
                            if (e.LoaiNhac == HENGHICHU) throw new Exception("Thao tác không hợp lệ.");
                            if (string.IsNullOrWhiteSpace(request.LyDo)) throw new Exception(e.LoaiNhac == "TINNHAN" ? "Nhập nội dung trả lời." : "Nhập lý do.");
                            if (request.LyDo.Length > 2000) throw new Exception("Lý do quá dài.");
                            n.Tt = "LYDO"; n.LyDo = request.LyDo.Trim(); e.DaDoc = true; e.DaAn = true; e.NgayDoc = now; TraLoi(HoTen(toi) + (e.LoaiNhac == "TINNHAN" ? " trả lời: " : " gửi lý do: ") + e.TieuDe, "warn", n.LyDo); break;
                        default: throw new Exception("Thao tác không hợp lệ.");
                    }
                }
                if ((n.LyDo ?? "").Length > 2000) throw new Exception("Nội dung quá dài.");
                e.NoiDung = JsonConvert.SerializeObject(n); repo.Update(e);
                _unitOfWork.Commit();
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }
            return response;
        }

        /// <summary>Nguy cơ tài chính thành lời nhắc của người xem được báo cáo; hết nguy cơ thì tự đóng, đã xử lý thì 7 ngày sau mới nhắc lại</summary>
        public BaseResponse<int> NhacTaiChinh(List<MODELS.TAICHINH.QUANLYCHI.Dtos.MODELNhanDinh> nguyCo)
        {
            var response = new BaseResponse<int>();
            try
            {
                var toi = Toi(); var now = DateTime.Now; var repo = _unitOfWork.GetRepository<DUAN_THONGBAO_NHACVIEC>();
                // Khoá bỏ chữ số để cùng một nguy cơ đổi số liệu vẫn là một lời nhắc
                static string Khoa(MODELS.TAICHINH.QUANLYCHI.Dtos.MODELNhanDinh x) => x.Nhom + "|" + System.Text.RegularExpressions.Regex.Replace(x.TieuDe, @"[\d.,%/]+", "#") + "|" + x.LienKet;
                var cu = repo.GetAll(x => x.UserId == toi.Id && x.LoaiNhac == "TAICHINH").ToList().Select(x => new { E = x, N = Doc(x.NoiDung) }).ToList();
                var giu = new HashSet<string>(); int moi = 0;
                foreach (var x in nguyCo.Where(x => x.MucDo == "bad").GroupBy(Khoa).Select(g => g.First()).Take(10))
                {
                    var k = Khoa(x); giu.Add(k); var tieuDe = x.TieuDe.Length > 500 ? x.TieuDe[..500] : x.TieuDe;
                    var mo = cu.FirstOrDefault(y => y.N.Khoa == k && !y.E.DaAn);
                    if (mo != null)
                    {
                        if (mo.E.TieuDe != tieuDe || mo.N.Nd != x.MoTa) { mo.E.TieuDe = tieuDe; mo.N.Nd = x.MoTa; mo.E.NoiDung = JsonConvert.SerializeObject(mo.N); repo.Update(mo.E); }
                        continue;
                    }
                    if (cu.Any(y => y.N.Khoa == k && y.E.DaAn && y.N.Tt != "HET" && y.E.NgayDoc > now.AddDays(-7))) continue;
                    repo.Add(new DUAN_THONGBAO_NHACVIEC { Id = Guid.NewGuid(), CongViecId = Guid.Empty, UserId = toi.Id, LoaiNhac = "TAICHINH", TieuDe = tieuDe, NoiDung = JsonConvert.SerializeObject(new NoiDungNhac { Nd = x.MoTa, Phut = 240, Khoa = k }), Url = x.LienKet, MucDo = "bad", NgayNhac = now, NguoiTao = HE_THONG, NgayTao = now });
                    moi++;
                }
                foreach (var y in cu.Where(y => !y.E.DaAn && !giu.Contains(y.N.Khoa ?? ""))) { y.N.Tt = "HET"; y.E.NoiDung = JsonConvert.SerializeObject(y.N); y.E.DaAn = true; y.E.NgayDoc = now; repo.Update(y.E); }
                _unitOfWork.Commit();
                response.Data = moi;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }
            return response;
        }

        /// <summary>Mọi thứ cần xem của người đăng nhập, xếp theo mức gấp và nói rõ vì sao</summary>
        public BaseResponse<List<MODELCanXem>> CanXem(Func<string, bool>? xem = null, MODELCanhBaoViec? canhBao = null)
        {
            var response = new BaseResponse<List<MODELCanXem>>();
            try
            {
                var toi = Toi(); var duoi = DuoiQuyen(toi); var nay = DateTime.Today; var kq = new List<MODELCanXem>(); var coViec = XemViec(xem); var coPhanViec = xem == null || xem("quanlycongvieccontroller"); var mauViec = xem == null || xem("trangthaicongvieccontroller") ? "/TrangThaiCongViec/Index?congViecId=" : VIEC_URL + "&congViecId=";
                void Them(string nhom, int diem, string loai, string id, string tieuDe, string lyDo, string mucDo, string? url, string? noiDung = null, string? duAn = null, DateTime? han = null, string? thaoTac = null) =>
                    kq.Add(new MODELCanXem { Nhom = nhom, Diem = diem, Loai = loai, Ma = loai + "|" + id, Id = id, TieuDe = tieuDe, LyDo = lyDo, MucDo = mucDo, Url = url, NoiDung = noiDung, DuAn = duAn, Han = han, ThaoTac = thaoTac });

                // Việc của tôi và việc chờ tôi kiểm tra; việc có việc con thì hạn nằm ở việc con
                var viec = _unitOfWork.GetRepository<DUAN_QUANLYCONGVIEC>(); var tu = nay.AddDays(-365); var laCha = viec.GetAll(x => !x.IsDeleted && x.ParentId != null).Select(x => x.ParentId!.Value);
                var cua = viec.GetAll(x => coViec && !x.IsDeleted && x.TrangThaiId != VIEC_XONG && x.NgayTao >= tu && !laCha.Contains(x.Id) && (x.NguoiThucHienId == toi.Id || x.NguoiKiemTraId == toi.Id && x.TrangThaiId == VIEC_CHOKIEMTRA))
                    .Select(x => new { x.Id, x.TenCongViec, x.DuAnId, x.NguoiThucHienId, x.TrangThaiId, x.DuKienTuNgay, x.DuKienDenNgay, x.NgayTao }).ToList();
                var daIds = cua.Select(x => x.DuAnId).Distinct().ToList();
                var duAn = _unitOfWork.GetRepository<DUAN_QUANLYDUAN>().GetAll(x => daIds.Contains(x.Id)).Select(x => new { x.Id, x.TenDuAn }).ToList().ToDictionary(x => x.Id, x => x.TenDuAn);
                foreach (var x in cua)
                {
                    var url = mauViec + x.Id; var da = duAn.GetValueOrDefault(x.DuAnId); int? con = x.DuKienDenNgay is DateTime h ? (h.Date - nay).Days : null;
                    if (x.NguoiThucHienId != toi.Id) { var tre = con < 0; Them(tre ? "NGAY" : "HOMNAY", tre ? 820 : 650, "KIEMTRA", x.Id.ToString(), x.TenCongViec, tre ? $"Chờ bạn kiểm tra, đã quá hạn {-con} ngày" : "Chờ bạn kiểm tra", tre ? "bad" : "warn", url, null, da, x.DuKienDenNgay); continue; }
                    var loi = x.TrangThaiId is VIEC_LOI or VIEC_SUALOI;
                    if (con < 0) Them("NGAY", 800 + Math.Min(90, -con.Value), "VIEC", x.Id.ToString(), x.TenCongViec, $"Quá hạn {-con} ngày" + (loi ? ", đang có lỗi" : ""), "bad", url, null, da, x.DuKienDenNgay);
                    else if (con == 0) Them("HOMNAY", 690, "VIEC", x.Id.ToString(), x.TenCongViec, "Hết hạn hôm nay" + (loi ? ", đang có lỗi" : ""), "warn", url, null, da, x.DuKienDenNgay);
                    else if (loi) Them("HOMNAY", 670, "VIEC", x.Id.ToString(), x.TenCongViec, "Có lỗi cần sửa", "warn", url, null, da, x.DuKienDenNgay);
                    else if (con <= 7) Them("SAPTOI", 420 - con.Value, "VIEC", x.Id.ToString(), x.TenCongViec, con == 1 ? "Hết hạn ngày mai" : $"Còn {con} ngày", "info", url, null, da, x.DuKienDenNgay);
                    else if (x.TrangThaiId <= 2 && (x.DuKienTuNgay == null || x.DuKienTuNgay.Value.Date <= nay)) Them("SAPTOI", 350, "VIEC", x.Id.ToString(), x.TenCongViec, x.DuKienTuNgay == null ? "Được giao, chưa bắt đầu" : $"Đã tới ngày bắt đầu {x.DuKienTuNgay:dd/MM}", "info", url, null, da, x.DuKienDenNgay);
                }

                // Lời nhắc chưa xử lý
                foreach (var x in Dung(_unitOfWork.GetRepository<DUAN_THONGBAO_NHACVIEC>().GetAll(x => x.UserId == toi.Id && !x.DaAn).ToList().Where(x => DuocXem(x, xem)).ToList()))
                {
                    var cho = (nay - x.NgayTao.Date).Days; var nguoi = x.TenNguoiGui; var lan = x.Lan > 1 ? $", nhắc lần {x.Lan}" : "";
                    if (x.Loai == "TINNHAN") { var gap = x.MucDo == "bad" || cho >= 2; Them(gap ? "NGAY" : x.MucDo == "info" ? "BIET" : "HOMNAY", gap ? 905 + Math.Min(40, cho) : x.MucDo == "info" ? 160 : 705, "TINNHAN", x.Id.ToString(), x.TieuDe, nguoi + " hỏi bạn" + (cho > 0 ? $", chờ {cho} ngày" : ""), gap ? "bad" : x.MucDo, x.Url, x.NoiDung, null, null, "TRALOI,XONG"); }
                    else if (x.Loai == "PHANHOI") Them(x.MucDo == "warn" ? "HOMNAY" : "BIET", x.MucDo == "warn" ? 640 : 120, "PHANHOI", x.Id.ToString(), x.TieuDe, x.MucDo == "warn" ? x.DoiTuong != null ? "Có trả lời, cần xem" : "Nhân viên gửi lý do, cần xem" : "Nhân viên đã xác nhận", x.MucDo, x.Url, x.NoiDung, null, null, "XONG");
                    else if (x.MucDo == "bad" || x.Loai == "NHAC" && x.MucDo == "warn" && (cho >= 2 || x.Lan >= 3)) Them("NGAY", (x.MucDo == "bad" ? 950 : 900) + Math.Min(40, cho), x.Loai, x.Id.ToString(), x.TieuDe, (x.Loai == "TAICHINH" ? "Nguy cơ tài chính" : x.MucDo == "bad" ? nguoi + " nhắc khẩn" : nguoi + " nhắc") + (cho > 0 ? $", chờ {cho} ngày" : "") + lan, "bad", x.Url, x.NoiDung, null, null, x.Loai == "TAICHINH" ? "XONG" : "XONG,LYDO");
                    else if (x.MucDo == "info") Them("BIET", 150, x.Loai, x.Id.ToString(), x.TieuDe, nguoi + " gửi thông tin", "info", x.Url, x.NoiDung, null, null, "XONG");
                    else Them("HOMNAY", 700, x.Loai, x.Id.ToString(), x.TieuDe, x.Loai == "TAICHINH" ? "Cần theo dõi tài chính" : nguoi + " nhắc" + lan, "warn", x.Url, x.NoiDung, null, null, x.Loai == "TAICHINH" ? "XONG" : "XONG,LYDO");
                }

                // Chi tiết công việc của tôi, nhân viên cần nhắc
                // Cảnh báo vừa tính ở lệnh khác thì dùng lại
                var cb = canhBao != null ? new BaseResponse<MODELCanhBaoViec> { Data = canhBao } : CanhBaoViec(xem); if (cb.Error) throw new Exception(cb.Message);
                var t = cb.Data.CaNhan!;
                if (t.CanhBaoNgay) Them(t.SoNgay > 5 ? "NGAY" : "HOMNAY", t.SoNgay > 5 ? 880 : 680, "CHITIET", "ngay", "Nhập chi tiết công việc", $"{t.SoNgay} ngày làm việc chưa phát sinh chi tiết", t.SoNgay > 5 ? "bad" : "warn", coPhanViec ? VIEC_URL : "/TrangThaiCongViec/Index");
                if (t.ViecTrongDangMo > 0) Them("SAPTOI", 380, "CHITIET", "viec", $"{t.ViecTrongDangMo} việc đã đăng ký chưa có chi tiết", "Bổ sung chi tiết khi bắt đầu làm", "info", coPhanViec ? VIEC_URL : "/TrangThaiCongViec/Index", string.Join("; ", t.Viec.Where(x => x.TrangThaiId != VIEC_XONG).Take(5).Select(x => x.Ten)));
                if (cb.Data.LaLanhDao)
                {
                    var can = cb.Data.NhanVien.Where(x => x.CanhBaoNgay).ToList(); var chua = can.Where(x => x.NhacDangCho == 0).ToList(); var ids = duoi.Select(x => x.Id).ToList();
                    if (chua.Count > 0) Them("HOMNAY", 620, "NHANVIEN", "ngay", $"{chua.Count} nhân viên chưa phát sinh chi tiết, chưa được nhắc", "Lâu nhất " + chua.Max(x => x.SoNgay) + " ngày làm việc", "warn", null, string.Join(", ", chua.Take(6).Select(x => x.Ten)));
                    if (can.Count > chua.Count) Them("THEODOI", 260, "NHANVIEN", "cho", $"{can.Count - chua.Count} nhân viên đã nhắc, chờ cập nhật", "Đang chờ phản hồi", "info", null, string.Join(", ", can.Except(chua).Take(6).Select(x => x.Ten)));
                    var quaHan = viec.GetAll(x => !x.IsDeleted && x.TrangThaiId != VIEC_XONG && x.NgayTao >= tu && x.DuKienDenNgay < nay && x.NguoiThucHienId != null && ids.Contains(x.NguoiThucHienId.Value) && !laCha.Contains(x.Id)).GroupBy(x => x.NguoiThucHienId!.Value).Select(g => new { g.Key, So = g.Count() }).ToList();
                    if (quaHan.Count > 0) Them("HOMNAY", 610, "NHANVIEN", "quahan", $"{quaHan.Sum(x => x.So)} việc quá hạn của {quaHan.Count} nhân viên", "Nhân viên bạn quản lý", "warn", mauViec.StartsWith("/Trang") ? "/TrangThaiCongViec/Index" : VIEC_URL, string.Join(", ", quaHan.OrderByDescending(x => x.So).Take(6).Select(x => HoTen(duoi.First(d => d.Id == x.Key)) + " (" + x.So + ")")));
                }

                // Thông báo chung chưa đọc trong 30 ngày
                var dauTb = nay.AddDays(-30);
                foreach (var x in (from n in _unitOfWork.GetRepository<THONGBAO_NGUOIDUNG>().GetAll(x => x.TaiKhoanId == toi.Id && x.Is_Read != true) join b in _unitOfWork.GetRepository<HETHONG_THONGBAO>().GetAll(x => !x.IsDeleted && x.NgayTao >= dauTb) on n.ThongBaoId equals b.Id orderby b.NgayTao descending select new { b.Id, b.TieuDe, b.NoiDung, b.NgayTao, b.Type }).Take(30).ToList().Where(x => x.Type != 1 || coViec))
                    Them("BIET", 100 - Math.Min(40, (nay - x.NgayTao.Date).Days), "THONGBAO", x.Id.ToString(), x.TieuDe, $"Thông báo {x.NgayTao:HH:mm dd/MM}", "info", x.Type == 1 && coPhanViec ? VIEC_URL : x.Type == 3 ? "/XuLyCongViec/Index" : null, x.NoiDung, null, null, "DADOC");

                response.Data = kq.OrderByDescending(x => x.Diem).ThenBy(x => x.Han ?? DateTime.MaxValue).ThenBy(x => x.TieuDe).ToList();
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }
            return response;
        }

        /// <summary>Lịch sử truy cập của mình và của nhân viên dưới quyền: HOMNAY, HOMQUA, TUAN, THANG, NAM</summary>
        public BaseResponse<MODELTruyCap> ThongKeTruyCap(string? ky, Func<string, bool>? xem = null)
        {
            var response = new BaseResponse<MODELTruyCap>();
            try
            {
                var nay = DateTime.Today; var thu = ((int)nay.DayOfWeek + 6) % 7;
                var (tu, den) = ky switch { "HOMQUA" => (nay.AddDays(-1), nay), "TUAN" => (nay.AddDays(-thu), nay.AddDays(1)), "THANG" => (new DateTime(nay.Year, nay.Month, 1), nay.AddDays(1)), "NAM" => (new DateTime(nay.Year, 1, 1), nay.AddDays(1)), _ => (nay, nay.AddDays(1)) };
                // Của mình luôn xem được; của nhân viên cần quyền xem nhật ký hệ thống
                var toi = Toi(); var duoi = xem == null || xem("nhatkycontroller") ? DuoiQuyen(toi) : new List<ENTITIES.DBContent.TAIKHOAN>(); var nguoi = duoi.Append(toi).GroupBy(x => x.Id).Select(g => g.First()).ToList();
                // Cột UserName của nhật ký dùng chung cả máy chủ nên không tin được; tên người nằm ở đầu nội dung "tên / thao tác"
                var dong = _unitOfWork.GetRepository<Log>().GetAll(x => !x.IsDeleted && x.Level == "INFO" && x.Date >= tu && x.Date < den && x.Message.Contains(" / "))
                    .Select(x => new { Ten = x.Message.Substring(0, x.Message.IndexOf(" / ") > 0 ? x.Message.IndexOf(" / ") : 0), Ngay = x.Date.Date, VaoHeThong = x.Message.EndsWith(" / Login"), x.Date })
                    .GroupBy(x => new { x.Ten, x.Ngay, x.VaoHeThong }).Select(g => new { g.Key.Ten, g.Key.Ngay, g.Key.VaoHeThong, So = g.Count(), Dau = g.Min(v => v.Date), Cuoi = g.Max(v => v.Date) }).ToList()
                    .ToLookup(x => x.Ten.Trim().ToLower());
                var phong = _unitOfWork.GetRepository<DM_PHONGBAN>().GetAll(x => !x.IsDeleted).Select(x => new { x.Id, x.TenGoi }).ToList().ToDictionary(x => x.Id, x => x.TenGoi);
                MODELTruyCapNguoi Dung(ENTITIES.DBContent.TAIKHOAN x)
                {
                    var l = dong[x.UserName.Trim().ToLower()].ToList();
                    return new MODELTruyCapNguoi
                    {
                        Id = x.Id, UserName = x.UserName, Ten = HoTen(x), PhongBan = x.PhongBanId is Guid p ? phong.GetValueOrDefault(p) : null, DangNhap = l.Where(v => v.VaoHeThong).Sum(v => v.So), ThaoTac = l.Where(v => !v.VaoHeThong).Sum(v => v.So), SoNgay = l.Select(v => v.Ngay).Distinct().Count(),
                        Dau = l.Count > 0 ? l.Min(v => v.Dau) : null, Cuoi = l.Count > 0 ? l.Max(v => v.Cuoi) : null,
                        Ngay = l.GroupBy(v => v.Ngay).OrderByDescending(g => g.Key).Take(60).Select(g => new MODELTruyCapNgay { Ngay = g.Key, DangNhap = g.Where(v => v.VaoHeThong).Sum(v => v.So), ThaoTac = g.Where(v => !v.VaoHeThong).Sum(v => v.So), Dau = g.Min(v => v.Dau), Cuoi = g.Max(v => v.Cuoi) }).ToList()
                    };
                }
                var kq = new MODELTruyCap { Ky = ky ?? "HOMNAY", TuNgay = tu, DenNgay = den.AddDays(-1), LaLanhDao = duoi.Count > 0, CaNhan = Dung(toi) };
                kq.NhanVien = nguoi.Where(x => x.Id != toi.Id).Select(Dung).OrderBy(x => x.Cuoi.HasValue).ThenBy(x => x.ThaoTac).ThenBy(x => x.Ten).ToList();
                response.Data = kq;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }
            return response;
        }

        // Tin nhắn hỏi về một việc, dự án, khoản chi, hồ sơ duyệt: chức năng tương ứng và nơi mở xem
        private static readonly Dictionary<string, (string Ten, string[] Quyen, string Url)> DOI_TUONG = new()
        {
            ["VIEC"] = ("Công việc", new[] { "trangthaicongvieccontroller", "quanlycongvieccontroller" }, "/TrangThaiCongViec/Index?congViecId="),
            ["DUAN"] = ("Dự án", new[] { "quanlyduancontroller", "theodoiduancontroller", "phancongduancontroller" }, "/QuanLyDuAn/Index?id="),
            ["CHI"] = ("Phiếu chi", new[] { "quanlychicontroller" }, "/QuanLyChi/Index"),
            ["THU"] = ("Phiếu thu", new[] { "quanlythucontroller" }, "/QuanLyThu/Index"),
            ["TAMUNG"] = ("Tạm ứng", new[] { "quanlytamungcontroller" }, "/QuanLyTamUng/Index"),
            ["THANHTOANTAMUNG"] = ("Thanh toán tạm ứng", new[] { "quanlythanhtoantamungcontroller" }, "/QuanLyThanhToanTamUng/Index"),
            ["DENGHITHANHTOAN"] = ("Đề nghị thanh toán", new[] { "quanlydenghithanhtoancontroller" }, "/QuanLyDeNghiThanhToan/Index"),
            ["KEHOACHCHIPHI"] = ("Kế hoạch chi phí", new[] { "kehoachchiphicontroller" }, "/KeHoachChiPhi/Index"),
            ["NGHIPHEP"] = ("Nghỉ phép", new[] { "nghiphepcontroller" }, "/NghiPhep/Index"),
            ["LAMVIECTAINHA"] = ("Làm việc tại nhà", new[] { "lamviectainhacontroller" }, "/LamViecTaiNha/Index")
        };

        // Đọc đối tượng: tiêu đề, người liên quan kèm vai trò, câu hỏi gợi ý theo đúng tình trạng
        private MODELDoiTuongNhan DocDoiTuong(string loai, Guid id, ENTITIES.DBContent.TAIKHOAN toi)
        {
            var m = new MODELDoiTuongNhan { Loai = loai, Id = id, TenLoai = DOI_TUONG[loai].Ten }; var nay = DateTime.Today; var theoId = new List<(Guid? Id, string VaiTro)>(); var theoTen = new List<(string? Ten, string VaiTro)>(); Guid? duAnId = null;
            static string Tien(double? v) => Math.Round(v ?? 0).ToString("N0", System.Globalization.CultureInfo.GetCultureInfo("vi-VN")) + " đ";
            void Hoi(params string[] c) => m.CauHoi.AddRange(c);
            void Chi(string tieuDe, double? tien, bool duyet, DateTime? ngay) { m.TieuDe = tieuDe; m.MoTa = Tien(tien) + (ngay is DateTime d ? $", ngày {d:dd/MM/yyyy}" : "") + (duyet ? ", đã duyệt" : ", chưa duyệt"); if (!duyet) Hoi("Khoản này đang chờ duyệt, còn thiếu hồ sơ gì không?", "Đề nghị xem xét duyệt giúp, lý do cần gấp: "); Hoi($"Cho biết mục đích sử dụng số tiền {Tien(tien)}.", "Đề nghị bổ sung chứng từ, hóa đơn kèm theo.", "Khoản này tính vào hạng mục chi phí nào của dự án?"); }
            switch (loai)
            {
                case "VIEC":
                    var v = _unitOfWork.GetRepository<DUAN_QUANLYCONGVIEC>().Find(x => x.Id == id && !x.IsDeleted) ?? throw new Exception("Không tìm thấy công việc.");
                    duAnId = v.DuAnId; m.TieuDe = v.TenCongViec; int? con = v.DuKienDenNgay is DateTime h ? (h.Date - nay).Days : null;
                    var ct = _unitOfWork.GetRepository<DUAN_QUANLYCONGVIEC_CHITIET>().GetAll(x => x.CongViecId == id && x.IsDeleted != true).Count();
                    m.MoTa = string.Join(", ", new[] { con is int k ? k < 0 && v.TrangThaiId != VIEC_XONG ? $"quá hạn {-k} ngày" : $"hạn {v.DuKienDenNgay:dd/MM/yyyy}" : null, v.TienDo > 0 ? $"tiến độ {v.TienDo:0}%" : null, ct == 0 ? "chưa có chi tiết" : $"{ct} chi tiết" }.Where(x => x != null));
                    theoId.AddRange(new (Guid?, string)[] { (v.NguoiThucHienId, "Người thực hiện"), (v.NguoiKiemTraId, "Người kiểm tra"), (v.AssignTo, "Phụ trách"), (v.SenderId, "Người giao") }); theoTen.Add((v.NguoiTao, "Người tạo việc"));
                    if (v.TrangThaiId == VIEC_XONG) Hoi("Việc đã xong, gửi giúp kết quả và tài liệu bàn giao.");
                    else { if (con < 0) Hoi($"Việc quá hạn {-con} ngày, dự kiến khi nào xong?", "Đang vướng ở đâu, cần hỗ trợ gì?"); else if (con <= 3) Hoi(con == 0 ? "Hôm nay hết hạn, có kịp xong không?" : $"Còn {con} ngày tới hạn, có kịp xong không?"); if (v.TrangThaiId is VIEC_LOI or VIEC_SUALOI) Hoi("Lỗi đã sửa tới đâu?"); if (v.TrangThaiId == VIEC_CHOKIEMTRA) Hoi("Nhờ kiểm tra giúp, kết quả thế nào?"); if (ct == 0) Hoi("Việc chưa có chi tiết, cập nhật giúp nội dung đã làm."); Hoi("Tiến độ tới đâu rồi?", "Có cần dời hạn không, lý do?"); }
                    break;
                case "DUAN":
                    var d = _unitOfWork.GetRepository<DUAN_QUANLYDUAN>().Find(x => x.Id == id && !x.IsDeleted) ?? throw new Exception("Không tìm thấy dự án.");
                    duAnId = id; m.TieuDe = d.TenDuAn; var den = d.ThoiGianKetThuc; m.MoTa = string.Join(", ", new[] { d.MaDuAn, d.ChuDauTu, den is DateTime dn ? dn.Date < nay && !(d.TienDo >= 100) ? $"quá hạn {(nay - dn.Date).Days} ngày" : $"hạn {dn:dd/MM/yyyy}" : null, d.TienDo > 0 ? $"tiến độ {d.TienDo:0}%" : null }.Where(x => !string.IsNullOrWhiteSpace(x)));
                    if (den?.Date < nay && !(d.TienDo >= 100)) Hoi($"Dự án quá hạn {(nay - den.Value.Date).Days} ngày, kế hoạch hoàn thành thế nào?"); if (!string.IsNullOrWhiteSpace(d.KhoKhanVuongMac)) Hoi("Vướng mắc đã ghi nhận xử lý tới đâu?");
                    Hoi("Báo cáo giúp tiến độ đến hôm nay.", "Hồ sơ, biên bản nào còn thiếu?", "Kế hoạch thu tiền đợt tới khi nào?", "Chi phí phát sinh thêm là những khoản nào?"); theoTen.Add((d.NguoiTao, "Người tạo dự án"));
                    break;
                case "CHI":
                    var c = _unitOfWork.GetRepository<TAICHINH_QUANLYCHI>().Find(x => x.Id == id && !x.IsDeleted) ?? throw new Exception("Không tìm thấy phiếu chi.");
                    duAnId = c.DuAnId; Chi(string.IsNullOrWhiteSpace(c.SoPhieu) ? c.NoiDungChi ?? c.LyDo ?? "Phiếu chi" : c.SoPhieu + ": " + (c.NoiDungChi ?? c.LyDo), (double?)c.TongTien, c.IsDuyet == true, c.NgayChungTu); theoId.AddRange(new (Guid?, string)[] { (c.NguoiDuyetId, "Người duyệt"), (c.NguoiXacNhanId, "Người xác nhận"), (c.NguoiNhanTienId, "Người nhận tiền") }); theoTen.Add((c.NguoiTao, "Người lập phiếu")); break;
                case "THU":
                    var t = _unitOfWork.GetRepository<TAICHINH_QUANLYTHU>().Find(x => x.Id == id && !x.IsDeleted) ?? throw new Exception("Không tìm thấy phiếu thu.");
                    duAnId = t.DuAnId; m.TieuDe = string.IsNullOrWhiteSpace(t.SoPhieu) ? t.NoiDungThu ?? t.LyDo ?? "Phiếu thu" : t.SoPhieu + ": " + (t.NoiDungThu ?? t.LyDo); m.MoTa = Tien((double?)t.TongThu) + (t.NgayChungTu is DateTime nt ? $", ngày {nt:dd/MM/yyyy}" : "") + (t.IsDuyet == true ? ", đã duyệt" : ", chưa duyệt"); theoId.AddRange(new (Guid?, string)[] { (t.NguoiDuyetId, "Người duyệt"), (t.NguoiXacNhanId, "Người xác nhận"), (t.NguoiNopTienId, "Người nộp tiền") }); theoTen.Add((t.NguoiTao, "Người lập phiếu")); Hoi("Tiền đã về tài khoản chưa?", "Đề nghị bổ sung hóa đơn, chứng từ thu.", "Đợt thu tiếp theo dự kiến ngày nào?"); if (t.IsDuyet != true) Hoi("Phiếu thu chưa duyệt, còn thiếu gì?"); break;
                case "TAMUNG":
                    var u = _unitOfWork.GetRepository<DM_QUANLYTAMUNG>().Find(x => x.Id == id && !x.isDeleted) ?? throw new Exception("Không tìm thấy đề nghị tạm ứng.");
                    duAnId = u.DuAnId; Chi("Tạm ứng" + (string.IsNullOrWhiteSpace(u.SoTamUng) ? "" : " " + u.SoTamUng) + ": " + u.LyDo, u.SoTienTamUng, u.IsDuyet, u.NgayTamUng); Hoi("Khoản tạm ứng này khi nào hoàn ứng?"); theoTen.Add((u.NguoiYeuCau, "Người đề nghị")); theoId.AddRange(new (Guid?, string)[] { (u.TruongPhongId, "Trưởng phòng"), (u.NguoiDuyetId, "Người duyệt"), (u.KeToanId, "Kế toán"), (u.TongGiamDocId, "Tổng giám đốc"), (u.NguoiXacNhanId, "Người xác nhận") }); break;
                case "THANHTOANTAMUNG":
                    var o = _unitOfWork.GetRepository<DM_QUANLYTHANHTOANTAMUNG>().Find(x => x.Id == id && !x.isDeleted) ?? throw new Exception("Không tìm thấy thanh toán tạm ứng.");
                    duAnId = o.DuAnId; Chi("Thanh toán tạm ứng: " + (o.NoiDung ?? o.LyDo), o.SoTienThanhToanTamUng, o.IsDuyet, o.NgayThanhToanTamUng); theoTen.Add((o.NguoiDeNghi, "Người đề nghị")); theoId.AddRange(new (Guid?, string)[] { (o.TruongPhongId, "Trưởng phòng"), (o.NguoiDuyetId, "Người duyệt"), (o.KeToanId, "Kế toán"), (o.TongGiamDocId, "Tổng giám đốc"), (o.NguoiXacNhanId, "Người xác nhận") }); break;
                case "DENGHITHANHTOAN":
                    var g = _unitOfWork.GetRepository<DM_QUANLYDENGHITHANHTOAN>().Find(x => x.Id == id && !x.isDeleted) ?? throw new Exception("Không tìm thấy đề nghị thanh toán.");
                    duAnId = g.DuAnId; Chi("Đề nghị thanh toán: " + g.LyDo, g.SoTienThanhToan, g.IsDuyet, g.NgayDeNghi); theoTen.Add((g.NguoiDeNghi, "Người đề nghị")); theoId.AddRange(new (Guid?, string)[] { (g.TruongPhongId, "Trưởng phòng"), (g.NguoiDuyetId, "Người duyệt"), (g.KeToanId, "Kế toán"), (g.TongGiamDocId, "Tổng giám đốc"), (g.NguoiXacNhanId, "Người xác nhận") }); break;
                case "KEHOACHCHIPHI":
                    var b = _unitOfWork.GetRepository<DUAN_KEHOACH_CHIPHI>().Find(x => x.Id == id && !x.IsDeleted) ?? throw new Exception("Không tìm thấy kế hoạch chi phí.");
                    duAnId = b.DuAnId; m.TieuDe = "Kế hoạch chi phí " + _unitOfWork.GetRepository<DUAN_QUANLYDUAN>().Find(x => x.Id == b.DuAnId)?.TenDuAn; m.MoTa = Tien(b.TongChiPhiKeHoach) + $", lập {b.NgayKeHoach:dd/MM/yyyy}"; theoTen.AddRange(new[] { (b.NguoiTao, "Người lập"), (b.NguoiDuyet, "Người duyệt") }); Hoi("Căn cứ tính các khoản chi là gì?", "Khoản nào còn giảm được?", "Kế hoạch đang chờ duyệt, còn thiếu gì?", "Vì sao cần điều chỉnh kế hoạch?"); break;
                case "NGHIPHEP":
                    var n = _unitOfWork.GetRepository<NS_NGHIPHEP>().Find(x => x.Id == id && !x.IsDeleted) ?? throw new Exception("Không tìm thấy đơn nghỉ phép.");
                    theoId.Add((n.UserId, "Người xin nghỉ")); theoTen.Add((n.NguoiDuyet, "Người duyệt")); m.TieuDe = "Nghỉ phép " + (n.TuNgay.Date == n.DenNgay.Date ? $"{n.TuNgay:dd/MM/yyyy}" : $"{n.TuNgay:dd/MM} đến {n.DenNgay:dd/MM/yyyy}"); m.MoTa = n.LyDo; Hoi("Ai nhận bàn giao việc trong thời gian nghỉ?", "Việc nào cần xong trước khi nghỉ?", "Có đổi được ngày nghỉ không?"); break;
                default:
                    var l = _unitOfWork.GetRepository<NS_LAMVIECTAINHA>().Find(x => x.Id == id && !x.IsDeleted) ?? throw new Exception("Không tìm thấy đơn làm việc tại nhà.");
                    theoId.Add((l.UserId, "Người đăng ký")); theoTen.Add((l.NguoiDuyet, "Người duyệt")); m.TieuDe = $"Làm việc tại nhà {l.ThoiGian:dd/MM/yyyy}"; m.MoTa = l.LyDo; Hoi("Dự kiến hoàn thành việc gì trong ngày?", "Có họp trực tuyến được không?"); break;
            }
            if (duAnId is Guid da && da != Guid.Empty)
            {
                var pr = _unitOfWork.GetRepository<DUAN_QUANLYDUAN>().Find(x => x.Id == da);
                if (pr != null) { theoId.Add((pr.NguoiChuTriId, "Chủ trì dự án")); if (loai != "DUAN") m.MoTa = string.Join(", ", new[] { m.MoTa, pr.TenDuAn }.Where(x => !string.IsNullOrWhiteSpace(x))); }
                if (loai is "DUAN" or "VIEC") theoId.AddRange(_unitOfWork.GetRepository<DUAN_QUANLYDUAN_PHANCONGNHANSU>().GetAll(x => x.DuAnId == da && !x.IsDeleted).Select(x => x.NhanSuId).Distinct().ToList().Select(x => ((Guid?)x, "Thành viên dự án")));
            }
            var tatCa = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().GetAll(x => !x.IsDeleted && x.IsActived).ToList(); var ns = _unitOfWork.GetRepository<V_TAIKHOAN_NHANSU>().GetAll(x => true).Select(x => new { x.NhanSuId, x.TaiKhoanId }).ToList();
            var kq = new Dictionary<Guid, MODELNguoiNhan>();
            void Them(ENTITIES.DBContent.TAIKHOAN? x, string vaiTro) { if (x == null || x.Id == toi.Id) return; if (!kq.TryGetValue(x.Id, out var e)) kq[x.Id] = e = new MODELNguoiNhan { Id = x.Id, Ten = HoTen(x), UserName = x.UserName }; if (!e.VaiTro.Contains(vaiTro) && !(vaiTro == "Thành viên dự án" && e.VaiTro.Count > 0)) e.VaiTro.Add(vaiTro); }
            foreach (var x in theoId) if (x.Id is Guid i && i != Guid.Empty) Them(tatCa.FirstOrDefault(y => y.Id == i) ?? tatCa.FirstOrDefault(y => ns.Any(z => z.NhanSuId == i && z.TaiKhoanId == y.Id)), x.VaiTro);
            foreach (var x in theoTen) if (!string.IsNullOrWhiteSpace(x.Ten)) { var ten = x.Ten.Trim(); Them(tatCa.FirstOrDefault(y => string.Equals(y.UserName, ten, StringComparison.OrdinalIgnoreCase) || y.Id.ToString().Equals(ten, StringComparison.OrdinalIgnoreCase)) ?? tatCa.FirstOrDefault(y => string.Equals(HoTen(y), ten, StringComparison.OrdinalIgnoreCase)), x.VaiTro); }
            if (toi.NguoiQuanLyId is Guid ql) Them(tatCa.FirstOrDefault(y => y.Id == ql), "Quản lý của tôi");
            m.Nguoi = kq.Values.ToList(); m.TieuDe = (m.TieuDe ?? "").Trim().TrimEnd(':'); if (m.TieuDe.Length > 400) m.TieuDe = m.TieuDe[..400]; m.CauHoi = m.CauHoi.Distinct().ToList();
            return m;
        }

        private static string NoiMo(string loai, Guid id, Func<string, bool>? xem) { var t = DOI_TUONG[loai]; return loai == "VIEC" && xem != null && !xem(t.Quyen[0]) ? VIEC_URL + "&congViecId=" + id : loai == "DUAN" && xem != null && !xem("quanlyduancontroller") ? (xem("theodoiduancontroller") ? "/TheoDoiDuAn/Index?id=" : "/PhanCongDuAn/Index?id=") + id : t.Url.EndsWith('=') ? t.Url + id : t.Url; }

        /// <summary>Gợi ý người nhận, câu hỏi và các tin đã trao đổi của một đối tượng</summary>
        public BaseResponse<MODELDoiTuongNhan> DoiTuongNhan(string? loai, Guid id, Func<string, bool>? xem = null)
        {
            var response = new BaseResponse<MODELDoiTuongNhan>();
            try
            {
                var toi = Toi(); if (loai == null || !DOI_TUONG.TryGetValue(loai, out var t)) throw new Exception("Nội dung không hợp lệ.");
                if (xem != null && !t.Quyen.Any(xem)) throw new Exception("Bạn không có quyền ở chức năng này.");
                var m = DocDoiTuong(loai, id, toi); var ma = "\"Dt\":\"" + loai + "|" + id + "\"";
                m.TraoDoi = Dung(_unitOfWork.GetRepository<DUAN_THONGBAO_NHACVIEC>().GetAll(x => x.LoaiNhac == "TINNHAN" && x.NoiDung != null && x.NoiDung.Contains(ma) && (x.UserId == toi.Id || x.NguoiTao == toi.UserName)).OrderByDescending(x => x.NgayTao).Take(30).ToList());
                response.Data = m;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }
            return response;
        }

        /// <summary>Gửi tin nhắn hỏi; người nhận phải xem được chức năng của đối tượng. Trả về tên đăng nhập người nhận để báo qua SignalR</summary>
        public BaseResponse<List<string>> GuiTinNhan(GuiTinNhanRequest request, Func<string, bool>? xem = null, Func<Guid, Func<string, bool>>? quyenNguoi = null)
        {
            var response = new BaseResponse<List<string>>();
            try
            {
                var toi = Toi(); if (request.Loai == null || !DOI_TUONG.TryGetValue(request.Loai, out var t)) throw new Exception("Nội dung không hợp lệ.");
                if (xem != null && !t.Quyen.Any(xem)) throw new Exception("Bạn không có quyền ở chức năng này.");
                var ids = (request.UserIds ?? new()).Distinct().Where(x => x != toi.Id).ToList(); var nd = request.NoiDung?.Trim();
                if (ids.Count == 0) throw new Exception("Chưa chọn người nhận."); if (ids.Count > 30) throw new Exception("Chọn tối đa 30 người.");
                if (string.IsNullOrEmpty(nd)) throw new Exception("Nhập nội dung cần hỏi."); if (nd.Length > 3000) throw new Exception("Nội dung quá dài.");
                var m = DocDoiTuong(request.Loai, request.Id, toi);
                var nhan = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().GetAll(x => !x.IsDeleted && x.IsActived && ids.Contains(x.Id)).ToList(); if (nhan.Count < ids.Count) throw new Exception("Có người nhận không còn hoạt động.");
                var quyen = nhan.ToDictionary(x => x.Id, x => quyenNguoi?.Invoke(x.Id)); var khong = nhan.Where(x => quyen[x.Id] is Func<string, bool> q && !t.Quyen.Any(q)).Select(HoTen).ToList();
                if (khong.Count > 0) throw new Exception(string.Join(", ", khong) + " không có quyền xem " + t.Ten.ToLower() + " nên không nhận được tin này.");
                var now = DateTime.Now; var repo = _unitOfWork.GetRepository<DUAN_THONGBAO_NHACVIEC>();
                foreach (var x in nhan)
                    repo.Add(new DUAN_THONGBAO_NHACVIEC { Id = Guid.NewGuid(), CongViecId = request.Loai == "VIEC" ? request.Id : Guid.Empty, UserId = x.Id, LoaiNhac = "TINNHAN", TieuDe = m.TenLoai + ": " + m.TieuDe, NoiDung = JsonConvert.SerializeObject(new NoiDungNhac { Nd = nd, Kieu = "LAP", Phut = 60, Dt = request.Loai + "|" + request.Id }), Url = NoiMo(request.Loai, request.Id, quyen[x.Id]), MucDo = request.MucDo is "bad" or "info" ? request.MucDo : "warn", NgayNhac = now, NguoiTao = toi.UserName, NgayTao = now });
                _unitOfWork.Commit();
                response.Data = nhan.Select(x => x.UserName).ToList();
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }
            return response;
        }
        #endregion
    }
}

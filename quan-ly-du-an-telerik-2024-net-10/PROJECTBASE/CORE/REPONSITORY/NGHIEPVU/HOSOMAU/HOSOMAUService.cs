using AutoDependencyRegistration.Attributes;
using AutoMapper;
using DATABASECONNECT.Infrastructure;
using ENTITIES.DBContent;
using Microsoft.AspNetCore.Hosting;
using Microsoft.AspNetCore.Http;
using Microsoft.Data.SqlClient;
using MODELS;
using MODELS.BASE;
using MODELS.NGHIEPVU.HOSOMAU.Dtos;
using MODELS.NGHIEPVU.HOSOMAU.Requests;

namespace REPONSITORY.NGHIEPVU.HOSOMAU;

[RegisterClassAsTransient]
public class HOSOMAUService : IHOSOMAUService
{
    private readonly IUnitOfWork _unitOfWork;
    private readonly IMapper _mapper;
    private readonly IHttpContextAccessor _contextAccessor;
    private readonly IWebHostEnvironment _webHostEnvironment;

    public HOSOMAUService(IUnitOfWork unitOfWork, IMapper mapper, IHttpContextAccessor contextAccessor, IWebHostEnvironment webHostEnvironment)
    {
        _unitOfWork = unitOfWork;
        _mapper = mapper;
        _contextAccessor = contextAccessor;
        _webHostEnvironment = webHostEnvironment;
    }

    //GET LIST
    public BaseResponse<GetListPagingResponse> GetList(GetListPagingRequest request)
    {
        var response = new BaseResponse<GetListPagingResponse>();
        try
        {
            SqlParameter iTotalRow = new()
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

            var result = _unitOfWork.GetRepository<MODELHoSoMau>().ExcuteStoredProcedure("sp_NGHIEPVU_HOSOMAU_GetListPaging", parameters).ToList();
            var responseData = new GetListPagingResponse
            {
                PageIndex = request.PageIndex,
                Data = result,
                TotalRow = Convert.ToInt32(iTotalRow.Value)
            };
            response.Data = responseData;

        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }

        return response;
    }

    //GET BY ID
    public BaseResponse<MODELHoSoMau> GetById(GetByIdRequest request)
    {
        var response = new BaseResponse<MODELHoSoMau>();
        try
        {
            var result = new MODELHoSoMau();
            var data = _unitOfWork.GetRepository<ENTITIES.DBContent.NGHIEPVU_HOSOMAU>()
                .Find(x => x.Id == request.Id && !x.IsDeleted);
            if (data is null)
            {
                throw new Exception("Không tìm thấy thông tin");
            }
            else
            {
                result = _mapper.Map<MODELHoSoMau>(data);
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
    public BaseResponse<PostHoSoMauRequest> GetByPost(GetByIdRequest request)
    {
        var response = new BaseResponse<PostHoSoMauRequest>();
        try
        {
            var result = new PostHoSoMauRequest();
            var data = _unitOfWork.GetRepository<ENTITIES.DBContent.NGHIEPVU_HOSOMAU>().Find(x => x.Id == request.Id);
            if (data is null)
            {
                result.Id = Guid.NewGuid();
                result.IsEdit = false;
            }
            else
            {
                result = _mapper.Map<PostHoSoMauRequest>(data);
                result.IsEdit = true;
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
    public BaseResponse<MODELHoSoMau> Insert(PostHoSoMauRequest request)
    {
        var response = new BaseResponse<MODELHoSoMau>();
        try
        {
            var isExist = _unitOfWork.GetRepository<ENTITIES.DBContent.NGHIEPVU_HOSOMAU>()
                .Find(x => x.LoaiHoSoId == request.LoaiHoSoId && !x.IsDeleted);
            if (isExist is not null)
            {
                throw new Exception("Dữ liệu đã tồn tại");
            }
            var add = _mapper.Map<ENTITIES.DBContent.NGHIEPVU_HOSOMAU>(request);
            add.NguoiTao = _contextAccessor.HttpContext.User.Identity.Name;
            add.NgayTao = DateTime.Now;
            add.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;
            add.NgaySua = DateTime.Now;
            _unitOfWork.GetRepository<ENTITIES.DBContent.NGHIEPVU_HOSOMAU>().Add(add);
            _unitOfWork.Commit();

            response.Data = _mapper.Map<MODELHoSoMau>(add);
        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }

        return response;
    }

    //UPDATE
    public BaseResponse<MODELHoSoMau> Update(PostHoSoMauRequest request)
    {
        var response = new BaseResponse<MODELHoSoMau>();
        try
        {
            var isExist = _unitOfWork.GetRepository<ENTITIES.DBContent.NGHIEPVU_HOSOMAU>()
                .Find(x => x.Id != request.Id && x.LoaiHoSoId == request.LoaiHoSoId && !x.IsDeleted);
            if (isExist is not null)
            {
                throw new Exception("Dữ liệu đã tồn tại");
            }
            var update = _unitOfWork.GetRepository<ENTITIES.DBContent.NGHIEPVU_HOSOMAU>().Find(x => x.Id == request.Id);
            if (update is not null)
            {
                _mapper.Map(request, update);
                update.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;
                update.NgaySua = DateTime.Now;

                _unitOfWork.GetRepository<ENTITIES.DBContent.NGHIEPVU_HOSOMAU>().Update(update);
                _unitOfWork.Commit();

                response.Data = _mapper.Map<MODELHoSoMau>(update);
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

    //DELETE
    public BaseResponse<string> Delete(DeleteRequest request)
    {
        var response = new BaseResponse<string>();
        try
        {
            var delete = _unitOfWork.GetRepository<ENTITIES.DBContent.NGHIEPVU_HOSOMAU>().Find(x => x.Id == request.Id);
            if (delete is not null)
            {
                delete.IsDeleted = true;
                delete.NguoiXoa = _contextAccessor.HttpContext.User.Identity.Name;
                delete.NgayXoa = DateTime.Now;

                _unitOfWork.GetRepository<ENTITIES.DBContent.NGHIEPVU_HOSOMAU>().Update(delete);
            }
            else
            {
                throw new Exception("Không tìm thấy dữ liệu");
            }
            _unitOfWork.Commit();
            response.Data = request.Id.ToString();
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
                var delete = _unitOfWork.GetRepository<ENTITIES.DBContent.NGHIEPVU_HOSOMAU>().Find(x => x.Id == id);
                if (delete is not null)
                {
                    delete.IsDeleted = true;
                    delete.NguoiXoa = _contextAccessor.HttpContext.User.Identity.Name;
                    delete.NgayXoa = DateTime.Now;

                    _unitOfWork.GetRepository<ENTITIES.DBContent.NGHIEPVU_HOSOMAU>().Update(delete);
                }
                else
                {
                    throw new Exception("Không tìm thấy dữ liệu");
                }
            }
            _unitOfWork.Commit();
            response.Data = string.Join(',', request);
        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }

        return response;
    }

    public BaseResponse<List<MODELHoSoMau_BieuMau>> GetListBieuMau(GetByIdRequest request)
    {
        var response = new BaseResponse<List<MODELHoSoMau_BieuMau>>();
        try
        {
            var data = _unitOfWork.GetRepository<NGHIEPVU_HOSOMAU_BIEUMAU>().GetAll(x => x.LienKetId == request.Id)
                .ToList();
            var items = data.Select(x => new MODELHoSoMau_BieuMau
            {
                TenBieuMau = x.TenBieuMau,
                TepDinhKem = _mapper.Map<MODELTepDinhKem>(x)
            }).ToList();
            items.ForEach(x => x.TepDinhKem.TenTapTinFull = x.TepDinhKem.TenFile + x.TepDinhKem.TenMoRong);
            response.Data = items;

            return response;
        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
            return response;
        }
    }

    public BaseResponse<MODELHoSoMau_BieuMau> InsertBieuMau(PostHoSoMau_BieuMauRequest request)
    {
        var response = new BaseResponse<MODELHoSoMau_BieuMau>();
        try
        {
            var add = _mapper.Map<ENTITIES.DBContent.NGHIEPVU_HOSOMAU_BIEUMAU>(request);
            add.Id = (request.TepDinhKem.Id != Guid.Empty ? request.TepDinhKem.Id : Guid.NewGuid());
            List<MODELTepDinhKem> lstAttachment = [];
            lstAttachment = MODELS.COMMON.CommonFunc.UploadData(add.Id, _webHostEnvironment.WebRootPath, "HOSOMAU_BIEUMAU", request.FolderUpload);
            if (lstAttachment.Any())
            {
                _mapper.Map(lstAttachment[0], add);
            }
            add.LienKetId = request.TepDinhKem.LienKetId;
            _unitOfWork.GetRepository<ENTITIES.DBContent.NGHIEPVU_HOSOMAU_BIEUMAU>().Add(add);

            _unitOfWork.Commit();

            response.Data = _mapper.Map<MODELHoSoMau_BieuMau>(add);
        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }
        return response;
    }

    public BaseResponse<MODELHoSoMau_BieuMau> UpdateBieuMau(PostHoSoMau_BieuMauRequest request)
    {
        var response = new BaseResponse<MODELHoSoMau_BieuMau>();
        try
        {
            //var isExist = _unitOfWork.GetRepository<ENTITIES.DBContent.NGHIEPVU_HOSOMAU>()
            //    .Find(x => x.Id != request.Id);
            //if(isExist is not null)
            //{
            //    throw new Exception("Dữ liệu đã tồn tại");
            //}
            var update = _unitOfWork.GetRepository<ENTITIES.DBContent.NGHIEPVU_HOSOMAU_BIEUMAU>().Find(x => x.Id == request.TepDinhKem.Id);
            if (update is not null)
            {
                var cu = new NGHIEPVU_HOSOMAU_BIEUMAU { Id = update.Id, TenFile = update.TenFile, TenMoRong = update.TenMoRong, DoLon = update.DoLon, Url = update.Url, TenBieuMau = update.TenBieuMau };
                _mapper.Map(request, update);
                var newFile = MODELS.COMMON.CommonFunc.UploadData(update.Id, _webHostEnvironment.WebRootPath, "HOSOMAU_BIEUMAU", request.FolderUpload);
                if (newFile.Any())
                {
                    LuuBan(cu, "Thay tệp");   // phase33c: giữ bản cũ thành phiên bản trước khi xoá
                    string fileDelete = Path.Combine(_webHostEnvironment.WebRootPath, update.Url);
                    if (System.IO.File.Exists(fileDelete))
                        System.IO.File.Delete(fileDelete);
                    _mapper.Map(newFile[0], update);
                    update.Id = request.TepDinhKem.Id;
                    update.LienKetId = request.TepDinhKem.LienKetId;
                }
                _unitOfWork.GetRepository<ENTITIES.DBContent.NGHIEPVU_HOSOMAU_BIEUMAU>().Update(update);
                _unitOfWork.Commit();
                GhiBanCho();

                response.Data = _mapper.Map<MODELHoSoMau_BieuMau>(update);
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

    public BaseResponse<string> DeleteListBieuMau(DeleteListRequest request)
    {
        var response = new BaseResponse<string>();
        try
        {
            foreach (var id in request.Ids)
            {
                var delete = _unitOfWork.GetRepository<ENTITIES.DBContent.NGHIEPVU_HOSOMAU_BIEUMAU>().Find(x => x.Id == id);
                if (delete is not null)
                {
                    string fileDelete = Path.Combine(_webHostEnvironment.WebRootPath, delete.Url);
                    if (System.IO.File.Exists(fileDelete))
                        MODELS.COMMON.TepThungRac.Giu(fileDelete);   // 06/12/2026: vào thùng rác (phục hồi được) thay vì xoá hẳn
                    _unitOfWork.GetRepository<ENTITIES.DBContent.NGHIEPVU_HOSOMAU_BIEUMAU>().Delete(delete);
                }
                else
                {
                    throw new Exception("Không tìm thấy dữ liệu");
                }
            }
            _unitOfWork.Commit();
            response.Data = string.Join(',', request);
        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }

        return response;
    }

    #region Hồ sơ mẫu: tự định nghĩa, trích từ dự án, gợi ý theo loại hợp đồng
    // Loại "" dùng cho mọi hợp đồng
    private static readonly (string Loai, string Ten, string GiayTo)[] HOSO_GOIY =
    {
        ("", "Hồ sơ hợp đồng", "Hợp đồng đã ký|Phụ lục hợp đồng|Quyết định trúng thầu hoặc chỉ định thầu|Báo giá, dự toán được chấp thuận|Bảo lãnh thực hiện hợp đồng, tạm ứng"),
        ("", "Hồ sơ triển khai", "Kế hoạch thực hiện|Quyết định phân công nhân sự|Biên bản họp khởi động|Biên bản làm việc|Báo cáo tiến độ"),
        ("TUVAN", "Hồ sơ sản phẩm tư vấn", "Đề cương được duyệt|Phiếu và biên bản khảo sát|Báo cáo hiện trạng|Báo cáo giải pháp|Tổng hợp giải trình góp ý|Sản phẩm tư vấn hoàn chỉnh"),
        ("COSAN,MOI", "Hồ sơ phần mềm", "Biên bản xác nhận yêu cầu|Tài liệu đặc tả|Tài liệu thiết kế|Kịch bản và biên bản kiểm thử|Biên bản cài đặt|Tài liệu hướng dẫn sử dụng|Tài liệu hướng dẫn quản trị|Biên bản đào tạo, chuyển giao"),
        ("KIEMTHU", "Hồ sơ kiểm thử", "Kế hoạch kiểm thử|Kịch bản kiểm thử|Dữ liệu kiểm thử|Nhật ký lỗi|Báo cáo kết quả kiểm thử"),
        ("SOHOA", "Hồ sơ số hóa, chỉnh lý", "Biên bản khảo sát khối lượng|Phương án chỉnh lý, số hóa|Biên bản giao nhận tài liệu|Biên bản kiểm tra chất lượng|Biên bản bàn giao dữ liệu|Biên bản hoàn trả tài liệu gốc"),
        ("", "Hồ sơ nghiệm thu", "Đề nghị nghiệm thu|Biên bản nghiệm thu|Biên bản bàn giao sản phẩm|Biên bản bàn giao tài liệu"),
        ("", "Hồ sơ thanh toán", "Đề nghị thanh toán|Bảng xác định khối lượng hoàn thành|Hóa đơn giá trị gia tăng|Chứng từ thu tiền|Biên bản thanh lý hợp đồng"),
        ("COSAN,MOI", "Hồ sơ bảo hành", "Kế hoạch bảo hành|Biên bản xử lý sự cố|Biên bản hết bảo hành|Bảo lãnh bảo hành")
    };

    /// <summary>Tên các hồ sơ gợi ý của một loại hợp đồng</summary>
    public static List<string> TenGoiY(string maLoai) => HOSO_GOIY.Where(x => x.Loai == "" || x.Loai.Split(',').Contains(maLoai)).Select(x => x.Ten).ToList();

    public static int SoSanhTen(string? a, string? b) => string.Compare(a, b, new System.Globalization.CultureInfo("vi-VN"), System.Globalization.CompareOptions.IgnoreCase);
    // Thứ tự giấy tờ nằm ở đầu tên (01. 02. ...), màn hình mới bỏ phần này khi hiện
    private static readonly System.Text.RegularExpressions.Regex SO_THU_TU = new(@"^\s*\d{2}\.\s+");
    public static string TenGiayTo(string? t) => SO_THU_TU.Replace(t ?? "", "").Trim();
    private static string Chuan(string? t) => System.Text.RegularExpressions.Regex.Replace((t ?? "").Trim().ToLower(), @"\s+", " ");
    private string NguoiDung => _contextAccessor.HttpContext?.User?.Identity?.Name ?? "";

    public BaseResponse<MODELDsMauHoSo> DsMau()
    {
        var response = new BaseResponse<MODELDsMauHoSo>();
        try
        {
            var loai = _unitOfWork.GetRepository<DM_LOAIHOSO>().GetAll(x => !x.IsDeleted).ToList().ToDictionary(x => x.Id, x => x.TenGoi);
            var bieuMau = _unitOfWork.GetRepository<NGHIEPVU_HOSOMAU_BIEUMAU>().GetAll().ToList().ToLookup(x => x.LienKetId);
            var soCu = Pb?.BmSoBanCu() ?? new();   // phase33c: số bản cũ mỗi giấy tờ
            var dung = _unitOfWork.GetRepository<DUAN_HOSODUAN>().GetAll(x => !x.IsDeleted).Select(x => x.LoaiHoSoId).ToList().GroupBy(x => x).ToDictionary(g => g.Key, g => g.Count());
            var kq = new MODELDsMauHoSo();
            foreach (var m in _unitOfWork.GetRepository<ENTITIES.DBContent.NGHIEPVU_HOSOMAU>().GetAll(x => !x.IsDeleted).ToList().Where(x => x.LoaiHoSoId.HasValue && loai.ContainsKey(x.LoaiHoSoId.Value)))
            {
                var ds = bieuMau[m.Id].OrderBy(x => x.TenBieuMau, Comparer<string>.Create(SoSanhTen)).Select(x => new MODELMauGiayTo { Id = x.Id, Ten = TenGiayTo(x.TenBieuMau), TenTep = string.IsNullOrEmpty(x.Url) ? null : x.TenFile + x.TenMoRong, Url = string.IsNullOrEmpty(x.Url) ? null : x.Url, SoBanCu = soCu.GetValueOrDefault(x.Id), PhienBan = string.IsNullOrEmpty(x.Url) ? 0 : soCu.GetValueOrDefault(x.Id) + 1 }).ToList();
                kq.Mau.Add(new MODELMauHoSo { Id = m.Id, LoaiHoSoId = m.LoaiHoSoId!.Value, Ten = loai[m.LoaiHoSoId.Value], SoDuAn = dung.GetValueOrDefault(m.LoaiHoSoId.Value), GiayTo = ds });
            }
            kq.Mau.Sort((a, b) => SoSanhTen(a.Ten, b.Ten));
            var co = kq.Mau.Select(x => Chuan(x.Ten)).ToHashSet();
            kq.GoiY = HOSO_GOIY.Where(x => !co.Contains(Chuan(x.Ten))).Select(x => new MODELMauHoSo { Ten = x.Ten, GiayTo = x.GiayTo.Split('|').Select(t => new MODELMauGiayTo { Ten = t }).ToList() }).ToList();
            response.Data = kq;
        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }
        return response;
    }

    // Ghi một mẫu (không commit); trả về loại hồ sơ của mẫu
    private Guid Ghi(MODELMauHoSo request, List<string> tepBo)
    {
        var ten = (request.Ten ?? "").Trim();
        if (ten.Length == 0) throw new Exception("Nhập tên hồ sơ mẫu.");
        if (ten.Length > 250) throw new Exception("Tên hồ sơ mẫu quá dài.");
        var giayTo = request.GiayTo.Where(x => TenGiayTo(x.Ten).Length > 0).ToList();
        if (giayTo.Count == 0) throw new Exception("Hồ sơ mẫu phải có ít nhất một giấy tờ.");
        if (giayTo.Any(x => x.Ten.Trim().Length > 490)) throw new Exception("Tên giấy tờ quá dài.");
        var trung = giayTo.GroupBy(x => Chuan(TenGiayTo(x.Ten))).FirstOrDefault(g => g.Count() > 1);
        if (trung != null) throw new Exception("Giấy tờ bị trùng tên: " + trung.First().Ten.Trim());

        var now = DateTime.Now; var user = NguoiDung;
        var repoMau = _unitOfWork.GetRepository<ENTITIES.DBContent.NGHIEPVU_HOSOMAU>(); var repoLoai = _unitOfWork.GetRepository<DM_LOAIHOSO>(); var repoBm = _unitOfWork.GetRepository<NGHIEPVU_HOSOMAU_BIEUMAU>();
        var mau = request.Id is Guid mid && mid != Guid.Empty ? repoMau.Find(x => x.Id == mid && !x.IsDeleted) ?? throw new Exception("Không tìm thấy hồ sơ mẫu.") : null;
        var loai = repoLoai.GetAll(x => !x.IsDeleted).ToList().FirstOrDefault(x => Chuan(x.TenGoi) == Chuan(ten));
        if (mau == null)
        {
            if (loai != null && repoMau.GetAll(x => !x.IsDeleted && x.LoaiHoSoId == loai.Id).Any()) throw new Exception("Đã có hồ sơ mẫu " + ten + ".");
            if (loai == null)
            {
                loai = new DM_LOAIHOSO { Id = Guid.NewGuid(), MaLoaiHoSo = "HS" + now.ToString("yyMMddHHmmssfff") + Guid.NewGuid().ToString("N")[..3], TenGoi = ten, NgayTao = now, NguoiTao = user, NgaySua = now, NguoiSua = user, IsActived = true, IsDeleted = false };
                repoLoai.Add(loai);
            }
            mau = new ENTITIES.DBContent.NGHIEPVU_HOSOMAU { Id = Guid.NewGuid(), LoaiHoSoId = loai.Id, NgayTao = now, NguoiTao = user, NgaySua = now, NguoiSua = user, IsActived = true, IsDeleted = false };
            repoMau.Add(mau);
        }
        else
        {
            if (loai != null && loai.Id != mau.LoaiHoSoId) throw new Exception("Đã có loại hồ sơ " + ten + ".");
            if (loai == null)
            {
                loai = repoLoai.Find(x => x.Id == mau.LoaiHoSoId && !x.IsDeleted) ?? throw new Exception("Không tìm thấy loại hồ sơ của mẫu.");
                loai.TenGoi = ten; loai.NgaySua = now; loai.NguoiSua = user; repoLoai.Update(loai);
            }
            mau.NgaySua = now; mau.NguoiSua = user; repoMau.Update(mau);
        }

        var cu = repoBm.GetAll(x => x.LienKetId == mau.Id).ToList();
        var giu = giayTo.Where(x => x.Id.HasValue).Select(x => x.Id!.Value).ToHashSet();
        var bo = cu.Where(x => !giu.Contains(x.Id)).ToList();
        if (bo.Count > 0)
        {
            var boIds = bo.Select(x => x.Id).ToList();
            var dang = _unitOfWork.GetRepository<DUAN_HOSODUAN_TEPDINHKEM>().GetAll(x => boIds.Contains(x.BieuMauId)).Select(x => x.BieuMauId).ToList();
            var vuong = bo.FirstOrDefault(x => dang.Contains(x.Id));
            if (vuong != null) throw new Exception($"Không bỏ được giấy tờ \"{vuong.TenBieuMau}\" vì dự án đã nộp tệp.");
            foreach (var x in bo) { if (!string.IsNullOrEmpty(x.Url)) tepBo.Add(x.Url); repoBm.Delete(x); }
        }
        var stt = 0;
        foreach (var g in giayTo)
        {
            var x = cu.FirstOrDefault(y => y.Id == g.Id); var moi = x == null;
            x ??= new NGHIEPVU_HOSOMAU_BIEUMAU { Id = Guid.NewGuid(), LienKetId = mau.Id, TenFile = "", TenMoRong = "", Url = "" };
            x.TenBieuMau = (++stt).ToString("00") + ". " + TenGiayTo(g.Ten);
            // phase33c: thay / bỏ tệp → bản đang dùng lưu thành phiên bản cũ (chép trước khi tải tệp mới, vì tệp mới có thể trùng tên)
            if (!moi && !string.IsNullOrEmpty(x.Url) && (!string.IsNullOrEmpty(g.FolderUpload) || g.TuTepId != null || g.BoTep))
                LuuBan(x, (!string.IsNullOrEmpty(g.FolderUpload) || g.TuTepId != null ? "Thay tệp" : "Bỏ tệp")
                          + (string.IsNullOrWhiteSpace(g.GhiChuPhienBan) ? "" : ": " + g.GhiChuPhienBan.Trim()));
            var tep = string.IsNullOrEmpty(g.FolderUpload) ? g.TuTepId is Guid tu ? ChepTep(tu, x.Id) : null : NhanTep(g.FolderUpload, x.Id);
            if ((tep != null || g.BoTep) && !string.IsNullOrEmpty(x.Url)) tepBo.Add(x.Url);
            if (tep != null) { x.TenFile = tep.TenFile; x.TenMoRong = tep.TenMoRong; x.DoLon = tep.DoLon ?? 0; x.Url = tep.Url; tepBo.Remove(x.Url); }
            else if (g.BoTep) { x.TenFile = ""; x.TenMoRong = ""; x.DoLon = 0; x.Url = ""; }
            if (moi) repoBm.Add(x); else repoBm.Update(x);
        }
        return loai.Id;
    }

    // ===== 05/12/2026 — phiên bản tệp biểu mẫu (phase33c: NGHIEPVU_HOSOMAU_BIEUMAU_PHIENBAN, ghi bằng ADO qua HoSoTepDbService) =====
    // Thay / bỏ / khôi phục tệp: bản đang dùng chép sang Files/HOSOMAU_BIEUMAU/{id}/v{n}/ + một dòng phiên bản (ghi sau khi commit).
    // Chưa có bảng (PROD chưa chạy phase33c) → không lưu phiên bản, giữ cách cũ.
    private REPONSITORY.DUAN.HOSODUAN.IHoSoTepDbService? Pb => _contextAccessor.HttpContext?.RequestServices.GetService(typeof(REPONSITORY.DUAN.HOSODUAN.IHoSoTepDbService)) as REPONSITORY.DUAN.HOSODUAN.IHoSoTepDbService;
    private bool? _coPb; private readonly List<Action> _banCho = new(); private readonly Dictionary<Guid, int> _banSo = new();
    private void LuuBan(NGHIEPVU_HOSOMAU_BIEUMAU x, string lyDo)
    {
        if (string.IsNullOrEmpty(x.Url)) return;
        if (lyDo.Length > 500) lyDo = lyDo[..500];   // cột LyDo nvarchar(500)
        var db = Pb; if (db == null || !(_coPb ??= db.CoPhienBan())) return;
        var goc = Path.GetFullPath(_webHostEnvironment.WebRootPath);
        var nguon = Path.GetFullPath(Path.Combine(goc, x.Url.Replace('\\', '/').TrimStart('/').Replace('/', Path.DirectorySeparatorChar)));
        if (!nguon.StartsWith(goc, StringComparison.OrdinalIgnoreCase) || !System.IO.File.Exists(nguon)) return;   // tệp cũ đã mất trên máy chủ → không có gì để lưu
        var n = _banSo.TryGetValue(x.Id, out var d) ? d + 1 : db.BmPhienBanTiep(x.Id); _banSo[x.Id] = n;
        var ten = Path.GetFileName(nguon); var thuMuc = Path.Combine(goc, "Files", "HOSOMAU_BIEUMAU", x.Id.ToString(), "v" + n);
        Directory.CreateDirectory(thuMuc); System.IO.File.Copy(nguon, Path.Combine(thuMuc, ten), true);
        var (id, tf, mr, dl, tb, url) = (x.Id, x.TenFile, x.TenMoRong, (double?)x.DoLon, x.TenBieuMau, $"Files/HOSOMAU_BIEUMAU/{x.Id}/v{n}/{ten}");
        _banCho.Add(() => db.BmGhiPhienBan(id, n, tf, mr, dl, url, tb, lyDo));
    }
    private void GhiBanCho() { foreach (var a in _banCho) a(); _banCho.Clear(); _banSo.Clear(); }

    public BaseResponse<List<MODELBmPhienBan>> DsPhienBan(Guid bieuMauId)
    {
        var response = new BaseResponse<List<MODELBmPhienBan>>();
        try
        {
            var x = _unitOfWork.GetRepository<NGHIEPVU_HOSOMAU_BIEUMAU>().Find(y => y.Id == bieuMauId) ?? throw new Exception("Không tìm thấy giấy tờ của hồ sơ mẫu.");
            var mau = _unitOfWork.GetRepository<ENTITIES.DBContent.NGHIEPVU_HOSOMAU>().Find(y => y.Id == x.LienKetId);
            var cu = (Pb?.BmPhienBan(bieuMauId) ?? new()).Select(r => new MODELBmPhienBan
            {
                PhienBan = Convert.ToInt32(r["PhienBan"]), TenTep = r["TenFile"] + "" + r["TenMoRong"], Url = r["Url"] as string, DoLon = r["DoLon"] as double?,
                TenGiayTo = TenGiayTo(r["TenBieuMau"] as string), LyDo = r["LyDo"] as string, Ngay = r["NgayTao"] as DateTime?, Nguoi = r["NguoiTao"] as string
            }).ToList();
            var kq = new List<MODELBmPhienBan>();
            if (!string.IsNullOrEmpty(x.Url)) kq.Add(new MODELBmPhienBan { PhienBan = cu.Count + 1, HienTai = true, TenTep = x.TenFile + x.TenMoRong, Url = x.Url, DoLon = x.DoLon, TenGiayTo = TenGiayTo(x.TenBieuMau), Ngay = mau?.NgaySua, Nguoi = mau?.NguoiSua });
            kq.AddRange(cu);
            response.Data = kq;
        }
        catch (Exception ex) { response.Error = true; response.Message = ex.Message; }
        return response;
    }

    // Khôi phục một bản cũ thành bản hiện tại: bản đang dùng (nếu có) cũng được lưu thành phiên bản → không mất gì, luôn khôi phục ngược lại được
    public BaseResponse<string> KhoiPhucPhienBan(KhoiPhucPhienBanRequest request)
    {
        var response = new BaseResponse<string>();
        try
        {
            var db = Pb ?? throw new Exception("Không đọc được phiên bản.");
            if (!(_coPb ??= db.CoPhienBan())) throw new Exception("Máy chủ chưa bật quản lý phiên bản biểu mẫu (chờ chạy phase33c).");
            var repo = _unitOfWork.GetRepository<NGHIEPVU_HOSOMAU_BIEUMAU>();
            var x = repo.Find(y => y.Id == request.BieuMauId) ?? throw new Exception("Không tìm thấy giấy tờ của hồ sơ mẫu.");
            var v = db.BmPhienBan(x.Id).FirstOrDefault(r => Convert.ToInt32(r["PhienBan"]) == request.PhienBan) ?? throw new Exception("Không tìm thấy phiên bản v" + request.PhienBan + ".");
            var goc = Path.GetFullPath(_webHostEnvironment.WebRootPath);
            var nguon = Path.GetFullPath(Path.Combine(goc, ((string)v["Url"]!).Replace('\\', '/').TrimStart('/').Replace('/', Path.DirectorySeparatorChar)));
            if (!nguon.StartsWith(goc, StringComparison.OrdinalIgnoreCase) || !System.IO.File.Exists(nguon)) throw new Exception("Tệp của phiên bản v" + request.PhienBan + " không còn trên máy chủ.");
            var urlCu = x.Url;
            LuuBan(x, "Khôi phục v" + request.PhienBan);
            var ten = Path.GetFileName(nguon); var thuMuc = Path.Combine(goc, "Files", "HOSOMAU_BIEUMAU", x.Id.ToString());
            Directory.CreateDirectory(thuMuc); System.IO.File.Copy(nguon, Path.Combine(thuMuc, ten), true);
            x.TenFile = v["TenFile"] as string ?? Path.GetFileNameWithoutExtension(ten); x.TenMoRong = v["TenMoRong"] as string ?? Path.GetExtension(ten);
            x.DoLon = v["DoLon"] as double? ?? new FileInfo(nguon).Length; x.Url = $"Files/HOSOMAU_BIEUMAU/{x.Id}/{ten}";
            repo.Update(x);
            var mau = _unitOfWork.GetRepository<ENTITIES.DBContent.NGHIEPVU_HOSOMAU>().Find(y => y.Id == x.LienKetId);
            if (mau != null) { mau.NgaySua = DateTime.Now; mau.NguoiSua = NguoiDung; _unitOfWork.GetRepository<ENTITIES.DBContent.NGHIEPVU_HOSOMAU>().Update(mau); }
            _unitOfWork.Commit();
            GhiBanCho();
            var moi = db.BmPhienBanTiep(x.Id);   // bản hiện tại = số bản cũ + 1
            if (!string.IsNullOrEmpty(urlCu) && !string.Equals(urlCu, x.Url, StringComparison.OrdinalIgnoreCase)) XoaTep(new[] { urlCu });   // bản cũ đã chép sang v{n}
            response.Data = "Đã khôi phục v" + request.PhienBan + " thành bản hiện tại (v" + moi + ").";
        }
        catch (Exception ex) { response.Error = true; response.Message = ex.Message; }
        return response;
    }

    private MODELTepDinhKem? NhanTep(string folder, Guid id)
    {
        if (!Guid.TryParse(folder, out var f)) throw new Exception("Thư mục tải lên không hợp lệ.");
        return MODELS.COMMON.CommonFunc.UploadData(id, _webHostEnvironment.WebRootPath, "HOSOMAU_BIEUMAU", f.ToString()).FirstOrDefault();
    }

    // Chép tệp của hồ sơ dự án thành tệp mẫu, tệp gốc giữ nguyên
    private MODELTepDinhKem? ChepTep(Guid tepId, Guid id)
    {
        var t = _unitOfWork.GetRepository<DUAN_HOSODUAN_TEPDINHKEM>().Find(x => x.Id == tepId) ?? throw new Exception("Không tìm thấy tệp để trích.");
        var goc = Path.GetFullPath(_webHostEnvironment.WebRootPath);
        var nguon = Path.GetFullPath(Path.Combine(goc, t.Url.Replace('\\', '/').TrimStart('/').Replace('/', Path.DirectorySeparatorChar)));
        if (!nguon.StartsWith(goc, StringComparison.OrdinalIgnoreCase) || !System.IO.File.Exists(nguon)) throw new Exception($"Tệp {t.TenFile}{t.TenMoRong} không còn trên máy chủ.");
        var thuMuc = Path.Combine(goc, "Files", "HOSOMAU_BIEUMAU", id.ToString());
        Directory.CreateDirectory(thuMuc);
        System.IO.File.Copy(nguon, Path.Combine(thuMuc, t.TenFile + t.TenMoRong), true);
        return new MODELTepDinhKem { TenFile = t.TenFile, TenMoRong = t.TenMoRong, DoLon = t.DoLon, Url = $"Files/HOSOMAU_BIEUMAU/{id}/{t.TenFile}{t.TenMoRong}" };
    }

    private void XoaTep(IEnumerable<string> url)
    {
        foreach (var u in url.Distinct())
        {
            var p = Path.Combine(_webHostEnvironment.WebRootPath, u);
            if (System.IO.File.Exists(p)) System.IO.File.Delete(p);
        }
    }

    public BaseResponse<string> LuuMau(MODELMauHoSo request)
    {
        var response = new BaseResponse<string>();
        try
        {
            var bo = new List<string>();
            Ghi(request, bo);
            _unitOfWork.Commit();
            GhiBanCho();
            XoaTep(bo);
            response.Data = "Đã lưu hồ sơ mẫu " + request.Ten.Trim();
        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }
        return response;
    }

    public BaseResponse<string> XoaMau(Guid id)
    {
        var response = new BaseResponse<string>();
        try
        {
            var m = _unitOfWork.GetRepository<ENTITIES.DBContent.NGHIEPVU_HOSOMAU>().Find(x => x.Id == id && !x.IsDeleted) ?? throw new Exception("Không tìm thấy hồ sơ mẫu.");
            var dung = _unitOfWork.GetRepository<DUAN_HOSODUAN>().GetAll(x => !x.IsDeleted && x.LoaiHoSoId == m.LoaiHoSoId).Count();
            if (dung > 0) throw new Exception($"Hồ sơ mẫu đang dùng ở {dung} dự án.");
            m.IsDeleted = true; m.NguoiXoa = NguoiDung; m.NgayXoa = DateTime.Now;
            _unitOfWork.GetRepository<ENTITIES.DBContent.NGHIEPVU_HOSOMAU>().Update(m);
            _unitOfWork.Commit();
            response.Data = "Đã xóa hồ sơ mẫu";
        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }
        return response;
    }

    public BaseResponse<string> TaoMauGoiY(TaoMauGoiYRequest request)
    {
        var response = new BaseResponse<string>();
        try
        {
            var ds = DsMau();
            if (ds.Error) throw new Exception(ds.Message);
            var tao = ds.Data.GoiY.Where(x => request.Ten.Any(t => Chuan(t) == Chuan(x.Ten))).ToList();
            foreach (var x in tao) Ghi(x, new List<string>());
            if (tao.Count > 0) _unitOfWork.Commit();
            response.Data = $"Đã thêm {tao.Count} hồ sơ mẫu";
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

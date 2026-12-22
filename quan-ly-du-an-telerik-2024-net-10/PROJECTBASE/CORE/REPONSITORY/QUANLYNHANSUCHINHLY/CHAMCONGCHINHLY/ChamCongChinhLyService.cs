using Aspose.Cells;
using AutoDependencyRegistration.Attributes;
using DATABASECONNECT.Infrastructure;
using ENTITIES.DBContent;
using Microsoft.AspNetCore.Http;
using Microsoft.Data.SqlClient;
using MODELS;
using MODELS.BASE;
using MODELS.NGHIEPVU.NHOMQUANLYNHANSU.CHAMCONG.Requests;
using MODELS.QUANLYNHANSUCHINHLY.CHAMCONGCHINHLY.Dtos;
using System.Globalization;

namespace REPONSITORY.QUANLYNHANSUCHINHLY.CHAMCONGCHINHLY
{
    [RegisterClassAsTransient]
    public class ChamCongChinhLyService : IChamCongChinhLyService
    {
        private readonly IUnitOfWork _unitOfWork;
        private readonly IHttpContextAccessor _contextAccessor;

        public ChamCongChinhLyService(IHttpContextAccessor contextAccessor, IUnitOfWork unitOfWork)
        {
            _contextAccessor = contextAccessor;
            _unitOfWork = unitOfWork;
        }

        public BaseResponse<object> Import(IFormFile file, HashSet<Guid>? nhanSuDuocPhep = null)
        {
            var response = new BaseResponse<object>();
            try
            {
                if (file == null || file.Length == 0)
                    throw new Exception("Vui lòng chọn file Excel hợp lệ.");

                using var stream = file.OpenReadStream();
                var workbook = new Workbook(stream);
                var cells = workbook.Worksheets[0].Cells;
                if (cells.MaxDataRow < 1)
                    throw new Exception("File không có dữ liệu để import.");

                int cccdColumn = FindHeaderColumn(cells, "CCCD", "Số CCCD", "So CCCD", "CCCD/CMND", "CMND/CCCD", "Căn cước", "Can cuoc");
                int statusColumn = FindHeaderColumn(cells, "Trạng thái", "Trang thai");
                int dateColumn = FindHeaderColumn(cells, "Ngày", "Ngay");
                if (cccdColumn < 0 || statusColumn < 0 || dateColumn < 0)
                    throw new Exception("File thiếu một trong các cột bắt buộc: CCCD, Trạng thái, Ngày.");
                // Cột Tài khoản không bắt buộc: chỉ dùng để hiển thị khi CCCD chưa khớp nhân sự
                // và để khớp với dữ liệu cũ (import trước đây chưa có CCCD)
                int accountColumn = FindHeaderColumn(cells, "Tài khoản", "Tai khoan");

                var rawRecords = new List<(string CCCD, string TaiKhoan, DateTime ThoiGian)>();
                int skippedFailed = 0;
                int skippedInvalid = 0;
                for (int row = 1; row <= cells.MaxDataRow; row++)
                {
                    string cccd = ReadCCCD(cells[row, cccdColumn]);
                    string taiKhoan = accountColumn >= 0 ? (cells[row, accountColumn].StringValue?.Trim() ?? string.Empty) : string.Empty;
                    string trangThai = cells[row, statusColumn].StringValue?.Trim() ?? string.Empty;
                    if (string.IsNullOrWhiteSpace(cccd) && string.IsNullOrWhiteSpace(taiKhoan) && string.IsNullOrWhiteSpace(trangThai)) continue;
                    if (!trangThai.Equals("Thành công", StringComparison.OrdinalIgnoreCase))
                    {
                        skippedFailed++;
                        continue;
                    }
                    if (string.IsNullOrWhiteSpace(cccd) || !TryReadDateTime(cells[row, dateColumn], out var thoiGian))
                    {
                        skippedInvalid++;
                        continue;
                    }
                    rawRecords.Add((cccd, taiKhoan, thoiGian));
                }
                if (rawRecords.Count == 0)
                    throw new Exception("Không tìm thấy lượt chấm công thành công và hợp lệ (có CCCD) trong file.");

                // MAP NHÂN SỰ THEO CCCD: chỉ map khi CCCD thuộc đúng 1 nhân sự
                var cccdList = rawRecords.Select(x => x.CCCD).Distinct().ToList();
                var employeesByCccd = _unitOfWork.GetRepository<THONGTINNHANSU>().GetAll(x => !x.IsDeleted && x.CCCD != null)
                    .ToList()
                    .Select(x => new { NhanSu = x, CCCD = NormalizeCCCD(x.CCCD) })
                    .Where(x => cccdList.Contains(x.CCCD))
                    .GroupBy(x => x.CCCD)
                    .ToDictionary(g => g.Key, g => g.Select(x => x.NhanSu).ToList());
                var cccdKhongTimThay = cccdList.Where(x => !employeesByCccd.ContainsKey(x)).ToList();
                var cccdTrungNhieuNhanSu = employeesByCccd.Where(x => x.Value.Count > 1).Select(x => x.Key).ToList();
                THONGTINNHANSU? FindEmployee(string cccd) =>
                    employeesByCccd.TryGetValue(cccd, out var list) && list.Count == 1 ? list[0] : null;

                var grouped = rawRecords.GroupBy(x => new { x.CCCD, Ngay = x.ThoiGian.Date }).ToList();
                var ngayList = grouped.Select(x => x.Key.Ngay).Distinct().ToList();
                var ngayMin = ngayList.Min();
                var ngayMax = ngayList.Max();
                var taiKhoanList = rawRecords.Where(x => !string.IsNullOrEmpty(x.TaiKhoan)).Select(x => x.TaiKhoan.ToUpperInvariant()).Distinct().ToList();
                var existing = _unitOfWork.GetRepository<CHINHLY_DULIEUCHAMCONG>()
                    .GetAll(x => !x.IsDeleted && x.Ngay >= ngayMin && x.Ngay < ngayMax.AddDays(1))
                    .ToList()
                    .Where(x => cccdList.Contains(NormalizeCCCD(x.CCCD))
                             || (string.IsNullOrWhiteSpace(x.CCCD) && taiKhoanList.Contains((x.MaNhanSu ?? string.Empty).Trim().ToUpperInvariant())))
                    .ToList();

                int inserted = 0, updated = 0, skippedNgoaiPhamVi = 0;
                var now = DateTime.Now;
                var currentUser = _contextAccessor.HttpContext?.User?.Identity?.Name ?? "system";
                foreach (var group in grouped)
                {
                    var cccd = group.Key.CCCD;
                    var ngay = group.Key.Ngay;
                    var gioVaoFile = group.Min(x => x.ThoiGian);
                    var gioRaFile = group.Count() > 1 ? group.Max(x => x.ThoiGian) : (DateTime?)null;
                    var taiKhoanFile = group.Select(x => x.TaiKhoan).LastOrDefault(x => !string.IsNullOrWhiteSpace(x)) ?? string.Empty;
                    var nhanSu = FindEmployee(cccd);
                    // 10/12/2026 — phạm vi dự án: người chỉ quản lý theo phân công chỉ nhập cho người lao động thuộc dự án được giao (CCCD chưa khớp hồ sơ cũng bỏ qua)
                    if (nhanSuDuocPhep != null && (nhanSu == null || !nhanSuDuocPhep.Contains(nhanSu.Id))) { skippedNgoaiPhamVi++; continue; }
                    // Mã nhân sự lấy từ hồ sơ nhân sự; nếu chưa khớp thì giữ tài khoản trên file để còn tra cứu
                    var maNhanSu = nhanSu?.MaNhanSu?.Trim() ?? taiKhoanFile;

                    // Ưu tiên khớp theo CCCD + ngày; nếu không có thì khớp dòng cũ (chưa có CCCD) theo tài khoản + ngày
                    var entity = existing.FirstOrDefault(x => x.Ngay.Date == ngay && NormalizeCCCD(x.CCCD) == cccd)
                        ?? (string.IsNullOrEmpty(taiKhoanFile) ? null : existing.FirstOrDefault(x => x.Ngay.Date == ngay
                                && string.IsNullOrWhiteSpace(x.CCCD)
                                && string.Equals(x.MaNhanSu?.Trim(), taiKhoanFile, StringComparison.OrdinalIgnoreCase)));
                    if (entity == null)
                    {
                        entity = new CHINHLY_DULIEUCHAMCONG
                        {
                            Id = Guid.NewGuid(),
                            NhanSuId = nhanSu?.Id,
                            MaNhanSu = maNhanSu,
                            CCCD = cccd,
                            Ngay = ngay,
                            GioVao = gioVaoFile,
                            GioRa = gioRaFile,
                            NgayTao = now,
                            NguoiTao = currentUser,
                            NgaySua = now,
                            NguoiSua = currentUser,
                            IsDeleted = false
                        };
                        _unitOfWork.GetRepository<CHINHLY_DULIEUCHAMCONG>().Add(entity);
                        inserted++;
                    }
                    else
                    {
                        var oldGioVao = entity.GioVao;
                        var oldGioRa = entity.GioRa;
                        entity.GioVao = oldGioVao.HasValue ? (oldGioVao.Value <= gioVaoFile ? oldGioVao : gioVaoFile) : gioVaoFile;
                        var latest = new[] { oldGioVao, oldGioRa, gioVaoFile, gioRaFile }.Where(x => x.HasValue).Select(x => x!.Value).Max();
                        var distinctTimes = new[] { oldGioVao, oldGioRa, gioVaoFile, gioRaFile }.Where(x => x.HasValue).Select(x => x!.Value).Distinct().Count();
                        entity.GioRa = distinctTimes > 1 ? latest : null;
                        entity.CCCD = cccd;
                        entity.NhanSuId = nhanSu?.Id ?? entity.NhanSuId;
                        if (!string.IsNullOrEmpty(maNhanSu)) entity.MaNhanSu = maNhanSu;
                        entity.NgaySua = now;
                        entity.NguoiSua = currentUser;
                        _unitOfWork.GetRepository<CHINHLY_DULIEUCHAMCONG>().Update(entity);
                        updated++;
                    }
                }
                _unitOfWork.Commit();
                response.Data = new
                {
                    SoLuotHopLe = rawRecords.Count,
                    SoMaVaNgay = grouped.Count,
                    SoThemMoi = inserted,
                    SoCapNhat = updated,
                    SoBoQuaThatBai = skippedFailed,
                    SoBoQuaKhongHopLe = skippedInvalid,
                    CCCDKhongTimThayNhanSu = cccdKhongTimThay,
                    CCCDTrungNhieuNhanSu = cccdTrungNhieuNhanSu,
                    SoBoQuaNgoaiPhamVi = skippedNgoaiPhamVi
                };
                var message = $"Import hoàn tất: thêm {inserted}, cập nhật {updated}, bỏ qua {skippedFailed + skippedInvalid} lượt.";
                if (skippedNgoaiPhamVi > 0) message += $" {skippedNgoaiPhamVi} người·ngày bỏ qua vì không thuộc dự án được phân công quản lý chấm công.";
                if (cccdKhongTimThay.Count > 0)
                    message += $" {cccdKhongTimThay.Count} CCCD không tìm thấy nhân sự: {string.Join(", ", cccdKhongTimThay.Take(10))}{(cccdKhongTimThay.Count > 10 ? ", ..." : "")}.";
                if (cccdTrungNhieuNhanSu.Count > 0)
                    message += $" {cccdTrungNhieuNhanSu.Count} CCCD trùng nhiều nhân sự (chưa map): {string.Join(", ", cccdTrungNhieuNhanSu.Take(10))}{(cccdTrungNhieuNhanSu.Count > 10 ? ", ..." : "")}.";
                response.Message = message;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }
            return response;
        }

        public BaseResponse<GetListPagingResponse> GetList(GetListChamCongRequest request)
        {
            var response = new BaseResponse<GetListPagingResponse>();
            try
            {
                var iTotalRow = new SqlParameter
                {
                    ParameterName = "@oTotalRow",
                    SqlDbType = System.Data.SqlDbType.BigInt,
                    Direction = System.Data.ParameterDirection.Output
                };

                var parameters = new[]
                {
                    new SqlParameter("@iTuNgay", request.TuNgay.HasValue ? request.TuNgay.Value.Date : DBNull.Value),
                    new SqlParameter("@iDenNgay", request.DenNgay.HasValue ? request.DenNgay.Value.Date : DBNull.Value),
                    new SqlParameter("@iTextSearch", string.IsNullOrWhiteSpace(request.TextSearch) ? string.Empty : request.TextSearch.Trim()),
                    new SqlParameter("@iPageIndex", request.PageIndex),
                    new SqlParameter("@iRowsPerPage", request.RowPerPage),
                    new SqlParameter("@iDuAnId", request.DuAnId.HasValue ? request.DuAnId.Value : DBNull.Value),   // 06/12: lọc dự án (trước OUTPUT)
                    // 08/12: khoá «Tất cả dự án» theo dự án người quản lý chấm công; 09/12 bật lại — SP 8 tham số đã chạy DEV + PROD (md5 khớp).
                    new SqlParameter("@iUserName", string.IsNullOrWhiteSpace(request.UserName) ? (object)DBNull.Value : request.UserName),
                    iTotalRow
                };

                var result = _unitOfWork.GetRepository<MODELChinhLyDuLieuChamCong>()
                    .ExcuteStoredProcedure("sp_CHAMCONGCHINHLY_GetListPaging", parameters)
                    .ToList();
                GetListPagingResponse responseData = new GetListPagingResponse();
                responseData.PageIndex = request.PageIndex;
                responseData.Data = result;
                responseData.TotalRow = Convert.ToInt32(iTotalRow.Value);

                response.Data = responseData;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }
            return response;
        }

        /// <summary>10/12/2026 — mọi dòng giờ vào/ra trong ids đều thuộc người trong tập được phép (dòng chưa gắn hồ sơ → không).</summary>
        public bool ThuocNhanSu(IEnumerable<Guid> ids, HashSet<Guid> nhanSuDuocPhep)
        {
            var ds = (ids ?? Enumerable.Empty<Guid>()).Distinct().ToList();
            if (ds.Count == 0) return true;
            var dong = _unitOfWork.GetRepository<CHINHLY_DULIEUCHAMCONG>().GetAll(x => ds.Contains(x.Id)).Select(x => x.NhanSuId).ToList();
            return dong.All(x => x.HasValue && nhanSuDuocPhep.Contains(x.Value));
        }

        public BaseResponse<string> DeleteList(DeleteListRequest request)
        {
            var response = new BaseResponse<string>();
            try
            {
                foreach (var id in request.Ids)
                {
                    var delete = _unitOfWork.GetRepository<ENTITIES.DBContent.CHINHLY_DULIEUCHAMCONG>().Find(x => x.Id == id);
                    if (delete != null)
                    {
                        delete.IsDeleted = true;
                        delete.NguoiXoa = _contextAccessor.HttpContext?.User?.Identity?.Name;
                        delete.NgayXoa = DateTime.Now;

                        _unitOfWork.GetRepository<ENTITIES.DBContent.CHINHLY_DULIEUCHAMCONG>().Update(delete);
                    }
                    else
                    {
                        throw new Exception("Dữ liệu không tồn tại");
                    }
                }
                _unitOfWork.Commit();
                response.Data = string.Join(',', request.Ids);
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }
            return response;
        }

        /// <summary>Chuẩn hóa CCCD: chỉ giữ chữ số (bỏ khoảng trắng, dấu chấm, gạch...).</summary>
        private static string NormalizeCCCD(string? value)
        {
            if (string.IsNullOrWhiteSpace(value)) return string.Empty;
            return new string(value.Where(char.IsDigit).ToArray());
        }

        /// <summary>
        /// Đọc CCCD từ ô Excel. Nếu Excel lưu ô dạng số thì số 0 ở đầu đã mất
        /// nên bù lại cho đủ 12 số (CCCD) hoặc 9 số (CMND cũ).
        /// </summary>
        private static string ReadCCCD(Cell cell)
        {
            if (cell.Value is double number)
            {
                var digits = ((long)Math.Round(number)).ToString(CultureInfo.InvariantCulture);
                if (digits.Length < 9) return digits.PadLeft(9, '0');
                if (digits.Length < 12) return digits.PadLeft(12, '0');
                return digits;
            }
            return NormalizeCCCD(cell.StringValue);
        }

        private static int FindHeaderColumn(Cells cells, params string[] candidates)
        {
            for (int column = 0; column <= cells.MaxDataColumn; column++)
            {
                var header = cells[0, column].StringValue?.Trim() ?? string.Empty;
                if (candidates.Any(candidate => string.Equals(header, candidate, StringComparison.OrdinalIgnoreCase))) return column;
            }
            return -1;
        }

        private static bool TryReadDateTime(Cell cell, out DateTime value)
        {
            value = default;
            if (cell.Value is DateTime dateTime)
            {
                value = dateTime;
                return true;
            }
            if (cell.Value is double oaDate)
            {
                try { value = DateTime.FromOADate(oaDate); return true; }
                catch (ArgumentException) { return false; }
            }
            var text = cell.StringValue?.Trim();
            return DateTime.TryParseExact(text, new[] { "yyyy-MM-dd HH:mm:ss", "yyyy-MM-dd H:mm:ss", "dd/MM/yyyy HH:mm:ss", "M/d/yyyy h:mm:ss tt" }, CultureInfo.InvariantCulture, DateTimeStyles.None, out value)
                || DateTime.TryParse(text, CultureInfo.CurrentCulture, DateTimeStyles.None, out value);
        }
    }
}

using Microsoft.AspNetCore.Mvc;

namespace BE.Controllers.QUANLYNHANSUCHINHLY
{
    // 10/12/2026 — phạm vi dự án (chủ dự án «Chỉ dự án được giao»): xem BE/Helper/PhamViDuAn.cs
    public partial class ChamCongNhanSuDuAnController
    {
        private const int PV_XEM = BE.Helper.PhamViDuAn.XEM, PV_SUA = BE.Helper.PhamViDuAn.SUA;
        private string? PhamViLoi(int bit, Guid? duAnId, Guid? chamCongId = null, IEnumerable<Guid>? congViecIds = null)
            => BE.Helper.PhamViDuAn.Loi(HttpContext, bit, duAnId, chamCongId, congViecIds);
        private HashSet<string>? DuAnTrongPhamVi() => BE.Helper.PhamViDuAn.DuAnDuocXem(HttpContext);
    }

    public partial class NhanSuDuAnController
    {
        private string? PhamViLoi(int bit, Guid? duAnId) => BE.Helper.PhamViDuAn.Loi(HttpContext, bit, duAnId);
    }
}

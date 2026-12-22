/* ============================================================================
   sb-dm-vaitro.js — Danh mục «Vai trò dự án» (nhánh con Vị trí việc làm). 09/12/2026. CHỈ FE.
   Trục riêng với chức vụ HR: KHÔNG đổi lương cá nhân. Cờ TinhCong/TinhChiPhi mới ảnh hưởng chi phí/kế toán dự án.
   Endpoint: POST /QuanLyDuAn/VaiTroDanhMuc?tt=DOC|LUU|XOA  (LUU/XOA: SP tự kiểm quản trị).
   Dùng: window.SBVaiTroDM.ve(el)  — el là khung chứa (tab trong màn ViTriViecLam).
   ========================================================================= */
(function ($) {
    if (!$ || window.SBVaiTroDM) return;
    var E = function (v) { return (window.kendo ? kendo.htmlEncode(v == null ? "" : String(v)) : String(v == null ? "" : v)); };
    var API = "/QuanLyDuAn/VaiTroDanhMuc";
    var $el = null, ds = [], win = null;

    function ok(m) { if (window.showSuccessNotify) showSuccessNotify(m); }
    function loi(m) { if (window.showErrorNotify) showErrorNotify(m || "Có lỗi."); else alert(m); }

    function goi(tt, obj) {
        return $.ajax({
            url: API + "?tt=" + encodeURIComponent(tt), type: "POST", dataType: "json",
            data: { json: JSON.stringify(obj || {}), tt: tt }, global: false
        });
    }

    SBVaiTroDM = window.SBVaiTroDM = {
        ve: function (el) {
            $el = $(el); if (!$el.length) return;
            $el.html(
                "<div class='dmvt'>" +
                "<div class='dmvt-dau'>" +
                "<div class='dmvt-tt'><i class='fas fa-tags' aria-hidden='true'></i> Danh mục Vai trò dự án" +
                "<small>Nhánh con của Vị trí việc làm — tách khỏi chức vụ/lương. Cờ «Tính chi phí» mới ảnh hưởng chi phí &amp; kế toán dự án.</small></div>" +
                "<button type='button' class='btn btn-light border dmvt-them'><i class='fas fa-plus' aria-hidden='true'></i> Thêm vai trò</button>" +
                "</div><div class='dmvt-grid'></div></div>");
            $el.off("click.dmvt").on("click.dmvt", ".dmvt-them", function () { moForm(null); })
                .on("click.dmvt", "[data-sua]", function () { moForm(timDong(this.getAttribute("data-sua"))); })
                .on("click.dmvt", "[data-an]", function () { doiHienThi(timDong(this.getAttribute("data-an"))); })
                .on("click.dmvt", "[data-xoa]", function () { xoa(timDong(this.getAttribute("data-xoa"))); });
            nap();
        }
    };

    function timDong(id) { for (var i = 0; i < ds.length; i++) if (String(ds[i].Id) === String(id)) return ds[i]; return null; }

    function nap() {
        $el.find(".dmvt-grid").html("<div class='dmvt-cho'><i class='fas fa-circle-notch fa-spin'></i> Đang tải…</div>");
        goi("DOC", { ChiHieuLuc: 0 }).done(function (r) {
            var rows = (r && r.IsSuccess && r.Data && r.Data.B && r.Data.B[0]) ? r.Data.B[0] : [];
            ds = rows || [];
            veGrid();
        }).fail(function () { $el.find(".dmvt-grid").html("<div class='vt-empty'>Không tải được danh mục — tải lại trang.</div>"); });
    }

    function co(b, nhan, cls) { return b ? "<span class='dmvt-co " + (cls || "") + "'><i class='fas fa-check'></i>" + nhan + "</span>" : "<span class='dmvt-co is-off'>" + nhan + "</span>"; }

    function veGrid() {
        if (!ds.length) { $el.find(".dmvt-grid").html("<div class='vt-empty'><i class='fas fa-tags'></i>Chưa có vai trò nào — bấm «Thêm vai trò».</div>"); return; }
        var h = "<table class='dmvt-tbl'><thead><tr>" +
            "<th>Vai trò</th><th>Nhóm</th><th>Chọn</th><th>Ảnh hưởng</th><th>Tuyến kế toán</th><th class='tc'>Đang dùng</th><th class='tc'>Trạng thái</th><th class='tc'>Thao tác</th>" +
            "</tr></thead><tbody>";
        ds.forEach(function (d) {
            var sys = d.IsHeThong ? "<span class='dmvt-sys' title='Vai trò hệ thống — không xoá'>Hệ thống</span>" : "";
            var ketoan = (d.NhomChiPhiMa ? "<div><small>Nhóm CP:</small> " + E(d.NhomChiPhiMa) + "</div>" : "") +
                (d.TaiKhoanKeToan ? "<div><small>TK:</small> " + E(d.TaiKhoanKeToan) + "</div>" : "");
            h += "<tr class='" + (d.IsActived ? "" : "is-off") + "'>" +
                "<td><b>" + E(d.Ten) + "</b> " + sys + "<br><code class='dmvt-ma'>" + E(d.Ma) + "</code></td>" +
                "<td>" + (d.NhomVaiTro ? E(d.NhomVaiTro) : "<span class='text-muted'>—</span>") + "</td>" +
                "<td>" + (d.LoaiChon === "MOT" ? "1 người" : "Nhiều người") + "</td>" +
                "<td>" + co(d.TinhCong, "Tính công") + " " + co(d.TinhChiPhi, "Tính chi phí", "is-cp") + "</td>" +
                "<td>" + (ketoan || "<span class='text-muted'>—</span>") + "</td>" +
                "<td class='tc'>" + (d.SoGan > 0 ? "<span class='dmvt-dem'>" + d.SoGan + "</span>" : "<span class='text-muted'>0</span>") + "</td>" +
                "<td class='tc'>" + (d.IsActived ? "<span class='dmvt-tt-on'>Đang dùng</span>" : "<span class='dmvt-tt-off'>Đã ẩn</span>") + "</td>" +
                "<td class='tc dmvt-tt-thao'>" +
                "<button type='button' class='vt-action' data-sua='" + d.Id + "' title='Sửa'><i class='fas fa-pen'></i></button>" +
                "<button type='button' class='vt-action' data-an='" + d.Id + "' title='" + (d.IsActived ? "Ẩn" : "Hiện") + "'><i class='fas fa-" + (d.IsActived ? "eye-slash" : "eye") + "'></i></button>" +
                (d.IsHeThong ? "" : "<button type='button' class='vt-action' data-xoa='" + d.Id + "' title='Xoá'><i class='fas fa-trash-alt'></i></button>") +
                "</td></tr>";
        });
        h += "</tbody></table>";
        $el.find(".dmvt-grid").html(h);
    }

    function moForm(d) {
        var moi = !d; d = d || { LoaiChon: "NHIEU", ThuTu: (ds.length + 1) * 10, TinhCong: false, TinhChiPhi: false, IsActived: true };
        var sys = !!d.IsHeThong;
        var html =
            "<form class='dmvt-form'>" +
            "<input type='hidden' name='Id' value='" + E(d.Id || "") + "'>" +
            "<div class='dmvt-f'><label>Tên vai trò <b>*</b></label><input class='k-textbox' name='Ten' value='" + E(d.Ten || "") + "' required></div>" +
            "<div class='dmvt-2'>" +
            "<div class='dmvt-f'><label>Nhóm</label><input class='k-textbox' name='NhomVaiTro' value='" + E(d.NhomVaiTro || "") + "' placeholder='Kỹ thuật / Kiểm thử / Quản lý…'></div>" +
            "<div class='dmvt-f'><label>Số người</label><select name='LoaiChon'><option value='NHIEU'" + (d.LoaiChon !== "MOT" ? " selected" : "") + ">Nhiều người</option><option value='MOT'" + (d.LoaiChon === "MOT" ? " selected" : "") + ">Chỉ 1 người</option></select></div>" +
            "</div>" +
            "<div class='dmvt-2'>" +
            "<div class='dmvt-f'><label>Thứ tự</label><input class='k-textbox' type='number' name='ThuTu' value='" + E(d.ThuTu != null ? d.ThuTu : 0) + "'></div>" +
            "<div class='dmvt-f'><label>Mã (ổn định)</label><input class='k-textbox' name='Ma' value='" + E(d.Ma || "") + "'" + (sys || !moi ? " readonly" : "") + " placeholder='tự sinh nếu để trống'></div>" +
            "</div>" +
            "<fieldset class='dmvt-anh'><legend>Ảnh hưởng (mặc định tắt — không đụng lương)</legend>" +
            "<label class='dmvt-ck'><input type='checkbox' name='TinhCong'" + (d.TinhCong ? " checked" : "") + "> Tính vào bảng công / sản lượng</label>" +
            "<label class='dmvt-ck'><input type='checkbox' name='TinhChiPhi'" + (d.TinhChiPhi ? " checked" : "") + "> Cấu thành chi phí nhân công dự án</label>" +
            "<div class='dmvt-ketoan' style='" + (d.TinhChiPhi ? "" : "display:none") + "'>" +
            "<div class='dmvt-f'><label>Nhóm chi phí (tuyến)</label><input class='k-textbox' name='NhomChiPhiMa' value='" + E(d.NhomChiPhiMa || "") + "'></div>" +
            "<div class='dmvt-f'><label>Tài khoản kế toán</label><input class='k-textbox' name='TaiKhoanKeToan' value='" + E(d.TaiKhoanKeToan || "") + "'></div>" +
            "<small class='dmvt-note'>Chỉ là tuyến hạch toán — số tiền vẫn lấy từ lương/giờ công thực.</small>" +
            "</div></fieldset>" +
            "<label class='dmvt-ck'><input type='checkbox' name='IsActived'" + (d.IsActived ? " checked" : "") + "> Đang dùng (bỏ tích = ẩn khỏi màn chọn)</label>" +
            "<div class='dmvt-form-nut'><button type='submit' class='btn btn-primary'><i class='fas fa-save'></i> Lưu</button>" +
            "<button type='button' class='btn btn-light border dmvt-huy'>Huỷ</button></div>" +
            "</form>";
        var $w = $("<div>").html(html);
        win = $w.kendoWindow({
            title: moi ? "Thêm vai trò dự án" : "Sửa vai trò dự án", modal: true, visible: false,
            width: 520, resizable: false, actions: ["Close"]
        }).data("kendoWindow");
        win.center().open();
        var $f = $w.find("form");
        $f.find("[name=TinhChiPhi]").on("change", function () { $f.find(".dmvt-ketoan").toggle(this.checked); });
        $f.find(".dmvt-huy").on("click", function () { win.close(); });
        $f.on("submit", function (e) {
            e.preventDefault();
            var o = {};
            $f.serializeArray().forEach(function (x) { o[x.name] = x.value; });
            o.TinhCong = $f.find("[name=TinhCong]").is(":checked") ? 1 : 0;
            o.TinhChiPhi = $f.find("[name=TinhChiPhi]").is(":checked") ? 1 : 0;
            o.IsActived = $f.find("[name=IsActived]").is(":checked") ? 1 : 0;
            if (!o.Ten || !o.Ten.trim()) { loi("Nhập tên vai trò."); return; }
            var $btn = $f.find("button[type=submit]").prop("disabled", true);
            goi("LUU", o).done(function (r) {
                if (r && r.IsSuccess) { ok("Đã lưu vai trò dự án"); win.close(); nap(); }
                else { loi(r && r.Message); $btn.prop("disabled", false); }
            }).fail(function () { loi("Lỗi kết nối."); $btn.prop("disabled", false); });
        });
    }

    function doiHienThi(d) {
        if (!d) return;
        goi("LUU", { Id: d.Id, Ten: d.Ten, Ma: d.Ma, NhomVaiTro: d.NhomVaiTro, LoaiChon: d.LoaiChon, ThuTu: d.ThuTu, TinhCong: d.TinhCong ? 1 : 0, TinhChiPhi: d.TinhChiPhi ? 1 : 0, NhomChiPhiMa: d.NhomChiPhiMa, TaiKhoanKeToan: d.TaiKhoanKeToan, IsActived: d.IsActived ? 0 : 1 })
            .done(function (r) { if (r && r.IsSuccess) { ok(d.IsActived ? "Đã ẩn" : "Đã hiện lại"); nap(); } else loi(r && r.Message); })
            .fail(function () { loi("Lỗi kết nối."); });
    }

    function xoa(d) {
        if (!d) return;
        var tiep = function () {
            goi("XOA", { Id: d.Id }).done(function (r) {
                if (r && r.IsSuccess) {
                    var kq = (r.Data && r.Data.B && r.Data.B[0] && r.Data.B[0][0]) ? r.Data.B[0][0].KetQua : "";
                    ok(kq === "ANHIEN" ? "Đang có người gán — đã ẩn thay vì xoá" : "Đã xoá vai trò"); nap();
                } else loi(r && r.Message);
            }).fail(function () { loi("Lỗi kết nối."); });
        };
        if (window.kendo && kendo.confirm) kendo.confirm("Xoá vai trò «" + d.Ten + "»? (Nếu đang có người gán sẽ chỉ ẩn để giữ dữ liệu.)").done(tiep);
        else if (confirm("Xoá vai trò «" + d.Ten + "»?")) tiep();
    }
})(window.jQuery);

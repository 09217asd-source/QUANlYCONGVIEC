/* ============================================================================
   sb-sapxep-nhom.js — 09/12/2026
   SẮP XẾP / DI DỜI CHỨC NĂNG VÀO NHÓM QUYỀN (tab «Sắp xếp chức năng vào nhóm» ở /VaiTro)
   Chủ dự án: «cập nhật di dời các quyền vào các nhóm quyền, làm cho thao tác dễ dàng, dễ hiểu».
   - Cây giống menu: nhóm quyền (2 cấp) → chức năng bên trong; thu/bung từng nhóm.
   - Chọn 1 / nhiều chức năng → «Di dời sang nhóm…»; hoặc đổi nhanh ô nhóm từng dòng.
   - Gộp thay đổi rồi «Lưu di dời (N)» (nhập lý do) → ghi SYS_MENU.NhomQuyenId + lịch sử; «Hoàn tác» bỏ nháp.
   - «＋ Nhóm mới» / đổi tên nhóm (chỉ admin). API: POST /VaiTro/TraCuu/{sapxep-doc|sapxep-luu|sapxep-phuchoi|sapxep-nhom}
   ============================================================================ */
(function (w, $) {
    if (!$) return;
    var E = function (v) { return kendo.htmlEncode(v == null ? "" : String(v)); };
    var A = function (v) { return String(v == null ? "" : v).replace(/'/g, "&#39;").replace(/"/g, "&quot;"); };
    var chuan = function (t) { return String(t || "").toLowerCase().normalize("NFD").replace(/[̀-ͯ]/g, "").replace(/đ/g, "d"); };
    function api(id, d) {
        return $.ajax({ url: "/VaiTro/TraCuu/" + id, type: "POST", contentType: "application/json; charset=utf-8", data: JSON.stringify(d || {}), dataType: "json", global: false })
            .then(function (r) { return r && r.IsSuccess ? r.Data : $.Deferred().reject((r && r.Message) || "Không đọc được dữ liệu.").promise(); }, function () { return $.Deferred().reject("Mất kết nối máy chủ.").promise(); });
    }
    function bao(m, loi) { if (loi) { if (w.showErrorNotify) showErrorNotify(E(m)); else alert(m); } else if (w.showSuccessNotify) showSuccessNotify(E(m)); else alert(m); }
    var QUYEN = [[1, "X", "Xem"], [2, "T", "Thêm"], [4, "S", "Sửa"], [8, "Xo", "Xoá"], [16, "D", "Duyệt"], [32, "TK", "Thống kê"]];

    w.SBSapXepNhom = {
        tab: function ($o, opt) {
            opt = opt || {}; var sua = !!opt.sua;
            var NHOM = [], CN = [], cua = {}, moi = {}, chon = {}, q = "", moCay = {}, loLast = null;

            $o.addClass("sxn").html("<div class='sxn-trong'><i class='fas fa-spinner fa-spin mr-1' aria-hidden='true'></i>Đang đọc nhóm quyền…</div>");

            function nhomEff(c) { return (c.ControllerName in moi) ? moi[c.ControllerName] : (c.NhomQuyenId || ""); }
            function doi(c) { return nhomEff(c) !== (c.NhomQuyenId || ""); }
            function soDoi() { var n = 0; CN.forEach(function (c) { if (doi(c)) n++; }); return n; }
            function soChon() { return Object.keys(chon).length; }
            function nhomById(id) { for (var i = 0; i < NHOM.length; i++) if (NHOM[i].Id === id) return NHOM[i]; return null; }
            function tenNhom(id) { var n = nhomById(id); return n ? n.TenGoi : "(ngoài nhóm)"; }
            function nhanCay(n) { var p = n.ParentId ? nhomById(n.ParentId) : null; return (p ? p.TenGoi + " › " : "") + n.TenGoi; }
            function coFlags(c) { return QUYEN.filter(function (q2) { var k = q2[0]; return (k === 1 && c.CoXem) || (k === 2 && c.CoThem) || (k === 4 && c.CoCapNhat) || (k === 8 && c.CoXoa) || (k === 16 && c.CoDuyet) || (k === 32 && c.CoThongKe); }); }

            function optNhom(sel, boTrong) {
                return (boTrong ? "" : "<option value=''>(ngoài nhóm)</option>") +
                    NHOM.slice().sort(function (a, b) { return nhanCay(a).localeCompare(nhanCay(b), "vi"); })
                        .map(function (n) { return "<option value='" + n.Id + "'" + (sel === n.Id ? " selected" : "") + ">" + E(nhanCay(n)) + "</option>"; }).join("");
            }

            function tai() {
                api("sapxep-doc").then(function (d) {
                    NHOM = (d.Nhom || []).map(function (n) { n.Id = String(n.Id); n.ParentId = n.ParentId ? String(n.ParentId) : ""; return n; });
                    CN = (d.ChucNang || []).map(function (c) { c.NhomQuyenId = c.NhomQuyenId ? String(c.NhomQuyenId) : ""; return c; });
                    cua = {}; CN.forEach(function (c) { cua[c.ControllerName] = c.NhomQuyenId || ""; });
                    moi = {}; chon = {}; ve();
                }, function (m) { $o.html("<div class='sxn-trong'>" + E(m) + "</div>"); });
            }

            function ve() {
                // gom chức năng theo nhóm hiệu lực
                var theo = {}; CN.forEach(function (c) { var k = nhomEff(c) || ""; (theo[k] = theo[k] || []).push(c); });
                var nd = soDoi(), nc = soChon();
                // thứ tự nhóm: theo Sort rồi tên, nhóm cha trước con; cuối cùng là (ngoài nhóm)
                var dsNhom = NHOM.slice().sort(function (a, b) { return (a.Sort - b.Sort) || a.TenGoi.localeCompare(b.TenGoi, "vi"); });
                var html = "<div class='sxn-dau'>" +
                    "<div class='sxn-tim'><i class='fas fa-search' aria-hidden='true'></i><input type='search' class='form-control' data-v='tim' placeholder='Tìm chức năng, nhóm…' value='" + A(q) + "' aria-label='Tìm chức năng' /></div>" +
                    (sua ? "<button type='button' class='btn btn-light border' data-v='themnhom'><i class='fas fa-folder-plus mr-1' aria-hidden='true'></i>Nhóm mới</button>" : "") +
                    "<span class='sxn-dau__phai'>" +
                    (sua && nd ? "<button type='button' class='btn btn-light border' data-v='hoantac'><i class='fas fa-undo mr-1' aria-hidden='true'></i>Hoàn tác</button><button type='button' class='btn btn-primary' data-v='luu'><i class='fas fa-save mr-1' aria-hidden='true'></i>Lưu di dời (" + nd + ")</button>" :
                        (loLast ? "<button type='button' class='btn btn-light border' data-v='phuchoi'><i class='fas fa-history mr-1' aria-hidden='true'></i>Hoàn tác lần lưu</button>" : "")) +
                    "</span></div>";

                if (!sua) html += "<div class='sxn-ghi'><i class='fas fa-info-circle' aria-hidden='true'></i> Chỉ tài khoản <b>admin</b> được sắp xếp — bạn đang xem.</div>";

                html += "<div class='sxn-cay'>";
                function khoiNhom(key, ten, dsCn, bung, soCn) {
                    var moK = (!!q) || !!moCay[key] || bung;
                    var h = "<div class='sxn-nh" + (key === "" ? " sxn-nh--ngoai" : "") + "'>" +
                        "<button type='button' class='sxn-nh__bung" + (moK ? " is-mo" : "") + "' data-bung='" + E(key) + "' aria-label='Thu/bung'><i class='fas fa-chevron-right' aria-hidden='true'></i></button>" +
                        "<span class='sxn-nh__ten'>" + E(ten) + "</span>" +
                        (sua && key !== "" ? "<button type='button' class='sxn-nh__sua' data-suanhom='" + E(key) + "' title='Đổi tên / nhóm cha' aria-label='Sửa nhóm'><i class='fas fa-pen' aria-hidden='true'></i></button>" : "") +
                        "<span class='sxn-nh__dem'>" + dsCn.length + "</span></div>";
                    h += "<div class='sxn-ds' data-con='" + E(key) + "'" + (moK ? "" : " hidden") + ">";
                    if (!dsCn.length) h += "<div class='sxn-rong'>Không có chức năng</div>";
                    dsCn.forEach(function (c) {
                        var d2 = doi(c), fl = coFlags(c);
                        h += "<div class='sxn-la" + (d2 ? " is-doi" : "") + "' data-c='" + E(c.ControllerName) + "'>" +
                            (sua ? "<label class='sxn-la__chon'><input type='checkbox' data-chon='" + E(c.ControllerName) + "'" + (chon[c.ControllerName] ? " checked" : "") + " aria-label='Chọn " + A(c.TenGoi) + "' /></label>" : "") +
                            "<span class='sxn-la__ten'>" + E(c.TenGoi) + (d2 ? " <i class='sxn-la__di' title='Sẽ chuyển từ " + A(tenNhom(cua[c.ControllerName])) + "'>→ " + E(tenNhom(nhomEff(c))) + "</i>" : "") + "<small class='sxn-la__ct'>" + E(c.ControllerName) + "</small></span>" +
                            "<span class='sxn-la__op'>" + fl.map(function (x) { return "<i title='" + x[2] + "'>" + x[1] + "</i>"; }).join("") + "</span>" +
                            (sua ? "<select class='form-control sxn-la__chuyen' data-chuyen='" + E(c.ControllerName) + "' aria-label='Chuyển nhóm'>" + optNhom(nhomEff(c)) + "</select>" : "<span class='sxn-la__nhomxem'>" + E(tenNhom(nhomEff(c))) + "</span>") +
                            "</div>";
                    });
                    h += "</div>";
                    return h;
                }
                dsNhom.forEach(function (n) { html += khoiNhom(n.Id, nhanCay(n), theo[n.Id] || [], false, (theo[n.Id] || []).length); });
                if ((theo[""] || []).length) html += khoiNhom("", "(ngoài nhóm)", theo[""], true);
                html += "</div>";

                // thanh di dời hàng loạt khi có chọn
                if (sua && nc) html += "<div class='sxn-bar'><span><b>" + nc + "</b> chức năng đã chọn</span>" +
                    "<select class='form-control' data-v='bar-nhom' aria-label='Nhóm đích'>" + optNhom("") + "</select>" +
                    "<button type='button' class='btn btn-primary' data-v='bar-didoi'><i class='fas fa-arrows-alt-h mr-1' aria-hidden='true'></i>Di dời</button>" +
                    "<button type='button' class='btn btn-light border' data-v='bar-bo'>Bỏ chọn</button></div>";

                $o.html(html);
            }

            // ---- sự kiện ----
            $o.off(".sxn")
                .on("input.sxn", "[data-v='tim']", function () { q = chuan(this.value); ve(); })
                .on("click.sxn", "[data-bung]", function () { var k = this.getAttribute("data-bung"); moCay[k] = !$(this).hasClass("is-mo"); ve(); })
                .on("change.sxn", "[data-chon]", function () { var c = this.getAttribute("data-chon"); if (this.checked) chon[c] = 1; else delete chon[c]; ve(); })
                .on("change.sxn", "[data-chuyen]", function () { var c = this.getAttribute("data-chuyen"), v = this.value || ""; if (v === (cua[c] || "")) delete moi[c]; else moi[c] = v; ve(); })
                .on("click.sxn", "[data-v='bar-bo']", function () { chon = {}; ve(); })
                .on("click.sxn", "[data-v='bar-didoi']", function () {
                    var v = $o.find("[data-v='bar-nhom']").val() || "";
                    Object.keys(chon).forEach(function (c) { if (v === (cua[c] || "")) delete moi[c]; else moi[c] = v; });
                    chon = {}; ve(); bao("Đã xếp vào nháp — bấm «Lưu di dời» để áp dụng.");
                })
                .on("click.sxn", "[data-v='hoantac']", function () { if (!soDoi() || confirm("Bỏ " + soDoi() + " thay đổi nháp chưa lưu?")) { moi = {}; chon = {}; ve(); } })
                .on("click.sxn", "[data-v='luu']", function () {
                    var ds = CN.filter(doi).map(function (c) { return { c: c.ControllerName, nhom: nhomEff(c) }; });
                    if (!ds.length) return;
                    var lyDo = prompt("Lý do di dời " + ds.length + " chức năng (bắt buộc):", "");
                    if (lyDo === null) return; if (!lyDo.trim()) return bao("Nhập lý do.", 1);
                    var $b = $o.find("[data-v='luu']").prop("disabled", true);
                    api("sapxep-luu", { Json: JSON.stringify(ds), LyDo: lyDo.trim() }).then(function (d) {
                        loLast = d && d.Lo; bao("Đã di dời " + ((d && d.SoDoi) || ds.length) + " chức năng.");
                        ds.forEach(function (x) { cua[x.c] = x.nhom || ""; var c = CN.filter(function (y) { return y.ControllerName === x.c; })[0]; if (c) c.NhomQuyenId = x.nhom || ""; });
                        moi = {}; chon = {}; ve();
                    }, function (m) { $b.prop("disabled", false); bao(m, 1); });
                })
                .on("click.sxn", "[data-v='phuchoi']", function () {
                    if (!loLast || !confirm("Hoàn tác lần di dời vừa lưu?")) return;
                    api("sapxep-phuchoi", { Lo: loLast }).then(function (d) { bao("Đã hoàn tác " + ((d && d.DaPhucHoi) || 0) + " chức năng."); loLast = null; tai(); }, function (m) { bao(m, 1); });
                })
                .on("click.sxn", "[data-v='themnhom']", function () {
                    var ten = prompt("Tên nhóm quyền mới:", ""); if (ten === null) return; if (!ten.trim()) return bao("Nhập tên nhóm.", 1);
                    api("sapxep-nhom", { TenGoi: ten.trim() }).then(function () { bao("Đã thêm nhóm."); var g = moi; tai(); }, function (m) { bao(m, 1); });
                })
                .on("click.sxn", "[data-suanhom]", function () {
                    var id = this.getAttribute("data-suanhom"), n = nhomById(id); if (!n) return;
                    var ten = prompt("Đổi tên nhóm:", n.TenGoi); if (ten === null) return; if (!ten.trim()) return bao("Nhập tên nhóm.", 1);
                    api("sapxep-nhom", { Id: id, TenGoi: ten.trim(), ParentId: n.ParentId || null, Sort: n.Sort }).then(function () { bao("Đã đổi tên nhóm."); tai(); }, function (m) { bao(m, 1); });
                });

            tai();
            return { tai: tai };
        }
    };
})(window, window.jQuery);

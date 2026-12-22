/* =====================================================================================================================
   13/12/2026 — ĐỐI TƯỢNG CHI PHÍ — Đợt A (DOCUMENTS/DuAn/duan_doituong_chiphi_dotA_13-12.sql)
   Mọi chi phí xuất phát từ hợp đồng dự án: việc nhân viên nhập vào dự án «chung» (giỏ chung = dự án nội bộ chưa gắn trung tâm)
   được gán về hợp đồng / trung tâm chi phí — KHÔNG đổi dự án của việc, không đổi giờ / KPI / lương; lịch sử + hoàn tác theo lần.
   Nguồn: /ChamCongNhanVien/ChamNhanhApi/dtc-* → BE chamnhanh-dtc-* → dbo.sp_DUAN_DoiTuongCP (SP tự kiểm quyền).
   · SBDoiTuong.khoi(el)  khối ở Kế toán › Định mức chi phí: độ phủ hợp đồng theo tháng · việc chung chờ gán (gợi ý, áp, gán, bỏ, hoàn tác)
                           · «⋯ Danh mục trung tâm & dự án nội bộ» (quyền Sửa định mức chi phí).
   Người không có chức năng «Dự án · Đối tượng chi phí» chỉ thấy việc của mình / nhân viên mình (SP lọc).
   Đợt B (duan_doituong_chiphi_dotB_13-12.sql → sp_DUAN_DoiTuongCP_CaNhan):
   · SBDoiTuong.hop()        hàng chờ gán trong khung nổi (bản gọn) — mở từ dải «Việc của tôi còn», cảnh báo Nộp tuần, chuông ?sbdtc=1
   · SBDoiTuong.theViec(id)  sau khi lưu một việc ở dự án chung (sb:qlcvDaLuu) → thẻ nhỏ góc dưới phải «Gán về …?» (Gán / Chọn khác / Để sau)
   ===================================================================================================================== */
(function (w, $) {
    "use strict";
    if (w.SBDoiTuong) return;
    var API = "/ChamCongNhanVien/ChamNhanhApi/";
    function api(l, d) {
        return $.ajax({ url: API + l, type: "POST", contentType: "application/json; charset=utf-8", data: JSON.stringify(d || {}), dataType: "json", global: false })
            .then(function (r) { if (!r || !r.IsSuccess) return $.Deferred().reject((r && r.Message) || "Lỗi máy chủ."); return r.Data; },
                function (x) { return $.Deferred().reject(x && x.status === 401 ? "Hết phiên đăng nhập, hãy đăng nhập lại." : "Không kết nối được máy chủ."); });
    }
    function E(s) { return String(s == null ? "" : s).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }
    function g(n) { n = Number(n || 0); return (Math.round(n * 10) / 10).toLocaleString("vi-VN"); }
    function pt(a, b) { return b > 0 ? Math.round(1000 * a / b) / 10 : 0; }
    function ngay(s) { s = String(s || ""); return s.length >= 10 ? s.slice(8, 10) + "/" + s.slice(5, 7) : ""; }
    function bao(ok, m) { if (ok) { if (typeof showSuccessNotify === "function") showSuccessNotify(m); else if (w.toastr) toastr.success(m); else alert(m); } else if (typeof showErrorNotify === "function") showErrorNotify(m); else if (w.toastr) toastr.error(m); else alert(m); }
    function json(v) { if (typeof v === "string") { try { return JSON.parse(v); } catch (e) { return null; } } return v; }
    var TIN = { 3: ["Cao", "is-luc"], 2: ["Vừa", "is-xanh"], 1: ["Thấp", "is-xam"] };
    var TIEUTHUC = { GIO: "Giờ trực tiếp", DOANHTHU: "Doanh thu", GIATRIHD: "Giá trị hợp đồng", NGUOI: "Số người", KHONG: "Để riêng (không phân bổ)" };
    var nam = new Date().getFullYear();
    var homNay = function () { var d = new Date(); return d.getFullYear() + "-" + ("0" + (d.getMonth() + 1)).slice(-2) + "-" + ("0" + d.getDate()).slice(-2); };

    /* ---------- hộp chung (✕ / Esc / bấm nền) ---------- */
    function hop(tieuDe, html) {
        $(".dtc-nen").remove();
        var $n = $("<div class='dtc-nen' role='presentation'><div class='dtc-hop' role='dialog' aria-modal='true' aria-label='" + E(tieuDe) + "'>" +
            "<div class='dtc-hop__dau'><b>" + E(tieuDe) + "</b><button type='button' class='dtc-x' data-dtc-dong title='Đóng (Esc)' aria-label='Đóng'><i class='fas fa-times'></i></button></div>" +
            "<div class='dtc-hop__than'>" + html + "</div></div></div>").appendTo("body");
        var dong = function () { $n.remove(); $(document).off("keydown.dtchop"); };
        $n.on("click", "[data-dtc-dong]", dong).on("mousedown", function (e) { if (e.target === $n[0]) dong(); });
        $(document).on("keydown.dtchop", function (e) { if (e.key === "Escape") { e.stopPropagation(); dong(); } });
        return { $n: $n, dong: dong };
    }

    function khoi(el, o) {
        var $el = $(el); if (!$el.length) return; o = o || {};
        var st = { tu: o.tu || nam + "-01-01", den: o.den || homNay(), loc: "CHO", tim: "", ds: [], chon: {}, quyen: {}, dm: null, loCuoi: null };
        $el.html(
            "<div class='dtc" + (o.gon ? " is-gon" : "") + "'>" +
            "<div class='dtc-dau'><h2><i class='fas fa-sitemap'></i> Đối tượng chi phí — đưa việc chung về hợp đồng</h2>" +
            "<p>Mọi chi phí, kể cả lương, quy về hợp đồng dự án. Việc nhân viên nhập vào dự án «chung» được gán về hợp đồng hoặc trung tâm chi phí " +
            "(kinh doanh – xúc tiến, quản lý…) để phân bổ cuối tháng. Gán không đổi dự án của việc, không đổi giờ, KPI hay lương; có lịch sử và hoàn tác.</p></div>" +
            "<div class='dtc-phu' data-dtc-phu><div class='dtc-trong'>Đang tải…</div></div>" +
            "<div class='dtc-loc'>" +
            "<label class='dtc-o'><span>Từ</span><input type='date' class='form-control' data-dtc-tu value='" + st.tu + "'></label>" +
            "<label class='dtc-o'><span>Đến</span><input type='date' class='form-control' data-dtc-den value='" + st.den + "'></label>" +
            "<div class='dtc-chips' role='group' aria-label='Lọc'>" +
            "<button type='button' class='dtc-chip on' data-dtc-loc='CHO'>Chờ gán <b data-dem='Cho'></b></button>" +
            "<button type='button' class='dtc-chip' data-dtc-loc='GOIY'>Có gợi ý <b data-dem='GoiY'></b></button>" +
            "<button type='button' class='dtc-chip' data-dtc-loc='DAGAN'>Đã gán <b data-dem='DaGan'></b></button>" +
            "<button type='button' class='dtc-chip' data-dtc-loc='TAT'>Tất cả <b data-dem='Tat'></b></button></div>" +
            "<input type='search' class='form-control dtc-tim' placeholder='Tìm việc / người / mã mẫu…' data-dtc-tim>" +
            "</div>" +
            "<div class='dtc-thao'>" +
            "<button type='button' class='btn btn-light border' data-dtc-goiy title='Tính lại gợi ý cho việc chưa gán trong khoảng ngày'><i class='fas fa-magic'></i> Tính gợi ý</button>" +
            "<button type='button' class='btn btn-primary' data-dtc-ap disabled><i class='fas fa-check-double'></i> Áp gợi ý <span data-dtc-sl></span></button>" +
            "<button type='button' class='btn btn-light border' data-dtc-gan disabled><i class='fas fa-share'></i> Gán về…</button>" +
            "<button type='button' class='btn btn-light border' data-dtc-bo disabled><i class='fas fa-unlink'></i> Bỏ gán</button>" +
            "<button type='button' class='btn btn-light border' data-dtc-hoantac hidden><i class='fas fa-undo'></i> Hoàn tác lần vừa rồi</button>" +
            "<span class='dtc-gio' data-dtc-gio></span>" +
            "</div>" +
            "<div class='dtc-bang' data-dtc-bang><div class='dtc-trong'>Đang tải…</div></div>" +
            "<details class='dtc-dm' data-dtc-dmk><summary><i class='fas fa-ellipsis-h'></i> Danh mục trung tâm chi phí &amp; dự án nội bộ</summary><div data-dtc-dm><div class='dtc-trong'>Đang tải…</div></div></details>" +
            "</div>");

        /* ----- độ phủ hợp đồng ----- */
        function napPhu() {
            api("dtc-phu", { Tu: st.tu, Den: st.den }).done(function (d) {
                d = json(d) || {}; var th = d.Thang || [];
                if (!th.length) { $el.find("[data-dtc-phu]").html("<div class='dtc-trong'>Không có giờ công trong khoảng ngày.</div>"); return; }
                var T = 0, H = 0, C = 0, M = 0;
                th.forEach(function (x) { T += +x.Tong || 0; H += +x.HopDong || 0; C += +x.TrungTam || 0; M += +x.ChuaGan || 0; });
                var thanh = function (x) {
                    var t = +x.Tong || 0;
                    return "<div class='dtc-thanh' title='Hợp đồng " + g(x.HopDong) + " · trung tâm " + g(x.TrungTam) + " · chưa gán " + g(x.ChuaGan) + " giờ'>" +
                        "<i class='hd' style='width:" + pt(x.HopDong, t) + "%'></i><i class='tt' style='width:" + pt(x.TrungTam, t) + "%'></i><i class='cg' style='width:" + pt(x.ChuaGan, t) + "%'></i></div>";
                };
                $el.find("[data-dtc-phu]").html(
                    "<div class='dtc-so'>" +
                    "<div><small>Độ phủ hợp đồng</small><b class='is-hd'>" + pt(H, T) + "%</b><small>" + g(H) + " / " + g(T) + " giờ</small></div>" +
                    "<div><small>Trung tâm chi phí</small><b class='is-tt'>" + pt(C, T) + "%</b><small>" + g(C) + " giờ</small></div>" +
                    "<div><small>Chưa gán (việc chung)</small><b class='is-cg'>" + pt(M, T) + "%</b><small>" + g(M) + " giờ</small></div></div>" +
                    "<div class='dtc-thang'>" + th.map(function (x) {
                        return "<div class='dtc-thang__d'><span>" + E(String(x.Thang).slice(5, 7) + "/" + String(x.Thang).slice(0, 4)) + "</span>" + thanh(x) + "<small>" + pt(x.HopDong, x.Tong) + "%</small></div>";
                    }).join("") + "</div>" +
                    "<div class='dtc-chu'><i class='hd'></i> Hợp đồng <i class='tt'></i> Trung tâm chi phí <i class='cg'></i> Chưa gán</div>");
            }).fail(function () { $el.find("[data-dtc-phu]").empty(); });   // không có quyền xem toàn công ty → ẩn
        }

        /* ----- danh sách ----- */
        function napDs() {
            $el.find("[data-dtc-bang]").html("<div class='dtc-trong'>Đang tải…</div>");
            api("dtc-ds", { Tu: st.tu, Den: st.den, Loc: st.loc, Tim: st.tim }).done(function (d) {
                d = json(d) || {}; st.ds = d.Dong || []; st.quyen = json(d.Quyen) || {}; st.chon = {};
                var dem = json(d.Dem) || {};
                $el.find("[data-dem]").each(function () { var v = dem[$(this).data("dem")]; $(this).text(v ? "(" + v + ")" : ""); });
                $el.find("[data-dtc-gio]").text(dem.GioCho ? g(dem.GioCho) + " giờ chờ gán" : "");
                veBang();
            }).fail(function (m) { $el.find("[data-dtc-bang]").html("<div class='dtc-trong'>" + E(m) + "</div>"); });
        }
        function nhanGoiY(r) {
            if (!r.GyMaDuAn && !r.GyTrungTam) return "<span class='dtc-mo'>—</span>";
            var tin = TIN[r.DoTinCay] || TIN[1];
            return "<span class='dtc-tag " + (r.GyMaDuAn ? "is-hd" : "is-tt") + "' title='" + E(r.GyTenDuAn || "") + "'>" + E(r.GyMaDuAn || r.GyTenTrungTam || r.GyTrungTam) + "</span>" +
                " <span class='dtc-tin " + tin[1] + "'>" + tin[0] + "</span><small>" + E(r.LyDo || "") + "</small>";
        }
        function nhanGan(r) {
            if (!r.GanMaDuAn && !r.GanTrungTam) return "<span class='dtc-mo'>Chưa gán</span>";
            return "<span class='dtc-tag " + (r.GanMaDuAn ? "is-hd" : "is-tt") + "' title='" + E(r.GanTenDuAn || "") + "'>" + E(r.GanMaDuAn || r.GanTenTrungTam || r.GanTrungTam) + "</span>" +
                "<small>" + E(r.NguoiGan || "") + (r.NgayGan ? " · " + ngay(r.NgayGan) : "") + (r.Nguon === "GOIY" ? " · theo gợi ý" : "") + "</small>";
        }
        function veBang() {
            if (!st.ds.length) { $el.find("[data-dtc-bang]").html("<div class='dtc-trong'>Không có dữ liệu</div>"); capNhatNut(); return; }
            var coGan = st.ds.some(function (r) { return r.CoGan; });
            $el.find("[data-dtc-bang]").html("<table class='dtc-t'><thead><tr>" +
                (coGan ? "<th class='dtc-ck'><input type='checkbox' data-dtc-tatca aria-label='Chọn tất cả'></th>" : "") +
                "<th>Việc</th><th>Người khai</th><th class='so'>Giờ</th><th>Gợi ý</th><th>Đối tượng</th></tr></thead><tbody>" +
                st.ds.map(function (r) {
                    return "<tr data-id='" + E(r.CongViecId) + "'>" +
                        (coGan ? "<td class='dtc-ck'>" + (r.CoGan ? "<input type='checkbox' data-dtc-ck aria-label='Chọn việc'>" : "") + "</td>" : "") +
                        "<td><b>" + E(r.TenCongViec) + "</b><small>" + E([r.MaMau, r.DuAnChung, (r.NgayDau ? ngay(r.NgayDau) + (r.NgayCuoi && r.NgayCuoi !== r.NgayDau ? " – " + ngay(r.NgayCuoi) : "") : "")].filter(Boolean).join(" · ")) + "</small></td>" +
                        "<td>" + E(r.HoTen || r.NguoiTao) + "</td><td class='so'>" + g(r.Gio) + "</td>" +
                        "<td class='dtc-gy'>" + nhanGoiY(r) + "</td><td>" + nhanGan(r) + "</td></tr>";
                }).join("") + "</tbody></table>" + (st.ds.length >= 300 ? "<p class='dtc-mo'>Hiện 300 việc đầu (gợi ý trước, giờ nhiều trước) — thu hẹp khoảng ngày hoặc tìm để xem thêm.</p>" : ""));
            capNhatNut();
        }
        function idsChon() { return Object.keys(st.chon).filter(function (k) { return st.chon[k]; }); }
        function capNhatNut() {
            var ids = idsChon(), coGy = ids.filter(function (id) { var r = st.ds.find(function (x) { return x.CongViecId === id; }); return r && (r.GyMaDuAn || r.GyTrungTam); }).length;
            var coDaGan = ids.filter(function (id) { var r = st.ds.find(function (x) { return x.CongViecId === id; }); return r && (r.GanMaDuAn || r.GanTrungTam); }).length;
            $el.find("[data-dtc-ap]").prop("disabled", !coGy).find("[data-dtc-sl]").text(coGy ? "(" + coGy + ")" : "");
            $el.find("[data-dtc-gan]").prop("disabled", !ids.length);
            $el.find("[data-dtc-bo]").prop("disabled", !coDaGan);
            $el.find("[data-dtc-hoantac]").prop("hidden", !st.loCuoi);
        }
        function gan(thamSo, thongBao) {
            var ids = idsChon(); if (!ids.length) return $.Deferred().reject().promise();
            thamSo.Ids = ids; thamSo.Tu = st.tu; thamSo.Den = st.den;
            return api("dtc-gan", thamSo).done(function (r) {
                r = json(r) || {}; st.loCuoi = r.LoId || null;
                bao(true, (thongBao || "Đã gán") + " " + (r.SoDong || 0) + " việc (" + g(r.Gio) + " giờ).");
                napDs(); if (!o.gon) napPhu(); if (o.sauGan) o.sauGan();
            }).fail(function (m) { bao(false, m); });
        }

        /* ----- hộp chọn đích ----- */
        function chonDich() {
            var tt = (st.dm && st.dm.TrungTam || []).filter(function (t) { return t.IsActived; });
            var h = hop("Gán " + idsChon().length + " việc về…",
                "<p class='dtc-mo'>Chọn một hợp đồng / dự án hoặc một trung tâm chi phí.</p>" +
                "<h3 class='dtc-h3'>Hợp đồng / dự án</h3><input type='search' class='form-control' placeholder='Gõ mã hoặc tên dự án…' data-dtc-dtim>" +
                "<div class='dtc-dsda' data-dtc-dsda><div class='dtc-trong'>Gõ để tìm</div></div>" +
                "<h3 class='dtc-h3'>Trung tâm chi phí</h3><div class='dtc-tts'>" +
                (tt.length ? tt.map(function (t) { return "<button type='button' class='btn btn-light border' data-dtc-tt='" + E(t.Ma) + "' title='" + E(t.MoTa || "") + "'>" + E(t.TenGoi) + "</button>"; }).join("") : "<span class='dtc-mo'>Chưa có trung tâm</span>") +
                "</div>");
            var hen;
            var tim = function (q) {
                api("dtc-duan-tim", { Tim: q }).done(function (d) {
                    d = json(d) || [];
                    h.$n.find("[data-dtc-dsda]").html(d.length ? d.map(function (x) {
                        return "<button type='button' class='dtc-da' data-dtc-da='" + E(x.DuAnId) + "'><b>" + E(x.MaDuAn) + "</b><small>" + E(x.TenDuAn) + "</small></button>";
                    }).join("") : "<div class='dtc-trong'>Không có dự án phù hợp</div>");
                });
            };
            tim("");
            h.$n.on("input", "[data-dtc-dtim]", function () { var q = this.value; clearTimeout(hen); hen = setTimeout(function () { tim(q); }, 250); })
                .on("click", "[data-dtc-da]", function () { var id = $(this).data("dtcDa"), ten = $(this).find("b").text(); gan({ DuAnId: id }, "Đã gán về " + ten + ":").done(h.dong); })
                .on("click", "[data-dtc-tt]", function () { var ma = $(this).data("dtcTt"), ten = $(this).text(); gan({ TrungTamMa: ma }, "Đã gán về " + ten + ":").done(h.dong); });
            setTimeout(function () { h.$n.find("[data-dtc-dtim]").trigger("focus"); }, 50);
        }

        /* ----- danh mục trung tâm & dự án nội bộ ----- */
        function napDm() {
            return api("dtc-dm", { Tu: st.tu, Den: st.den }).done(function (d) {
                d = json(d) || {}; d.Quyen = json(d.Quyen) || {}; st.dm = d;
                var sua = !!d.Quyen.SuaDm, dis = sua ? "" : " disabled";
                var tts = d.TrungTam || [], das = d.DuAnNoiBo || [];
                var opt = function (chon) {
                    return "<option value=''>— Giỏ chung: gán từng việc —</option>" + tts.filter(function (t) { return t.IsActived || t.Ma === chon; }).map(function (t) {
                        return "<option value='" + E(t.Ma) + "'" + (t.Ma === chon ? " selected" : "") + ">" + E(t.TenGoi) + "</option>";
                    }).join("");
                };
                $el.find("[data-dtc-dm]").html(
                    "<p class='dtc-mo'>Trung tâm chi phí là mẫu chung — mỗi công ty bật / tắt, đổi tên, chọn tiêu thức phân bổ (dùng khi chốt tháng). " +
                    "«Chỉ báo cáo quản trị»: không trừ vào lợi nhuận gộp hợp đồng, chỉ vào lợi nhuận sau phân bổ." + (sua ? "" : " Bạn chỉ xem — cần quyền Sửa «Kế toán · Định mức chi phí dự án».") + "</p>" +
                    "<div class='dtc-cuon'><table class='dtc-t dtc-t-dm'><thead><tr><th>Mã</th><th>Tên</th><th>Tiêu thức phân bổ</th><th class='giua'>Chỉ báo cáo quản trị</th><th class='giua'>Dùng</th><th class='so'>Thứ tự</th></tr></thead><tbody>" +
                    tts.map(function (t) {
                        return "<tr data-ma='" + E(t.Ma) + "'><td><b>" + E(t.Ma) + "</b></td>" +
                            "<td><input class='form-control form-control-sm' data-f='TenGoi' maxlength='200' value='" + E(t.TenGoi) + "'" + dis + "><input class='form-control form-control-sm mt-1' data-f='MoTa' maxlength='500' placeholder='Mô tả' value='" + E(t.MoTa || "") + "'" + dis + "></td>" +
                            "<td><select class='form-control form-control-sm' data-f='TieuThuc'" + dis + ">" + Object.keys(TIEUTHUC).map(function (k) { return "<option value='" + k + "'" + (k === t.TieuThuc ? " selected" : "") + ">" + TIEUTHUC[k] + "</option>"; }).join("") + "</select></td>" +
                            "<td class='giua'><input type='checkbox' data-f='ChiQuanTri'" + (t.ChiQuanTri ? " checked" : "") + dis + " aria-label='Chỉ báo cáo quản trị'></td>" +
                            "<td class='giua'><input type='checkbox' data-f='IsActived'" + (t.IsActived ? " checked" : "") + dis + " aria-label='Dùng'></td>" +
                            "<td class='so'><input type='number' class='form-control form-control-sm dtc-sott' data-f='ThuTu' value='" + (+t.ThuTu || 0) + "'" + dis + "></td></tr>";
                    }).join("") + "</tbody></table></div>" +
                    (sua ? "<div class='dtc-them'><input class='form-control form-control-sm' data-dtc-mamoi maxlength='20' placeholder='Mã mới (VD: BAOHANH)'><input class='form-control form-control-sm' data-dtc-tenmoi maxlength='200' placeholder='Tên trung tâm'><button type='button' class='btn btn-light border btn-sm' data-dtc-themtt><i class='fas fa-plus'></i> Thêm</button></div>" : "") +
                    "<h3 class='dtc-h3'>Dự án nội bộ</h3><p class='dtc-mo'>Dự án nội bộ (đánh dấu ở khối «Dự án nội bộ / chi phí chung») gắn một trung tâm thì cả dự án tính vào trung tâm đó; để «Giỏ chung» thì từng việc được gán ở danh sách trên.</p>" +
                    (das.length ? "<div class='dtc-cuon'><table class='dtc-t'><thead><tr><th>Dự án</th><th class='so'>Giờ trong khoảng</th><th>Tính vào</th></tr></thead><tbody>" +
                        das.map(function (x) { return "<tr data-da='" + E(x.DuAnId) + "'><td><b>" + E(x.MaDuAn) + "</b><small>" + E(x.TenDuAn) + "</small></td><td class='so'>" + g(x.Gio) + "</td><td><select class='form-control form-control-sm' data-f='TrungTamMa'" + dis + ">" + opt(x.TrungTamMa) + "</select></td></tr>"; }).join("") +
                        "</tbody></table></div>" : "<div class='dtc-trong'>Chưa có dự án nội bộ</div>") +
                    (sua ? "<div class='dtc-luudm'><button type='button' class='btn btn-primary' data-dtc-luudm disabled><i class='fas fa-save'></i> Lưu danh mục</button></div>" : ""));
            }).fail(function (m) { $el.find("[data-dtc-dm]").html("<div class='dtc-trong'>" + E(m) + "</div>"); });
        }
        function luuDm() {
            var $d = $el.find("[data-dtc-dm]"), tt = [], da = [];
            $d.find("tr[data-ma]").each(function () {
                var $r = $(this);
                tt.push({ Ma: $r.data("ma"), TenGoi: $r.find("[data-f=TenGoi]").val(), MoTa: $r.find("[data-f=MoTa]").val(), TieuThuc: $r.find("[data-f=TieuThuc]").val(),
                          ChiQuanTri: $r.find("[data-f=ChiQuanTri]").prop("checked") ? 1 : 0, IsActived: $r.find("[data-f=IsActived]").prop("checked") ? 1 : 0, ThuTu: +$r.find("[data-f=ThuTu]").val() || 0 });
            });
            $d.find("tr[data-da]").each(function () { da.push({ DuAnId: $(this).data("da"), TrungTamMa: $(this).find("[data-f=TrungTamMa]").val() || null }); });
            var $b = $d.find("[data-dtc-luudm]").prop("disabled", true);
            api("dtc-dm-luu", { TrungTam: tt, DuAn: da }).done(function (r) {
                r = json(r) || {}; bao(true, "Đã lưu: " + (r.SoTrungTam || 0) + " trung tâm, " + (r.SoDuAn || 0) + " dự án nội bộ.");
                napDm(); napDs(); napPhu();
            }).fail(function (m) { $b.prop("disabled", false); bao(false, m); });
        }

        /* ----- sự kiện ----- */
        var henTim;
        $el.on("change", "[data-dtc-tu], [data-dtc-den]", function () {
                st.tu = $el.find("[data-dtc-tu]").val() || st.tu; st.den = $el.find("[data-dtc-den]").val() || st.den; st.loCuoi = null; napDs(); if (!o.gon) napPhu();
            })
            .on("click", "[data-dtc-loc]", function () { st.loc = $(this).data("dtcLoc"); $el.find("[data-dtc-loc]").removeClass("on"); $(this).addClass("on"); napDs(); })
            .on("input", "[data-dtc-tim]", function () { var v = this.value; clearTimeout(henTim); henTim = setTimeout(function () { st.tim = v.trim(); napDs(); }, 350); })
            .on("change", "[data-dtc-tatca]", function () { var on = this.checked; $el.find("[data-dtc-ck]").each(function () { this.checked = on; st.chon[$(this).closest("tr").data("id")] = on; }); capNhatNut(); })
            .on("change", "[data-dtc-ck]", function () { st.chon[$(this).closest("tr").data("id")] = this.checked; capNhatNut(); })
            .on("click", "[data-dtc-goiy]", function () {
                var $b = $(this).prop("disabled", true);
                api("dtc-goiy", { Tu: st.tu, Den: st.den }).done(function (r) { r = json(r) || {}; bao(true, "Đã tính gợi ý cho " + (r.SoGoiY || 0) + " / " + (r.SoViec || 0) + " việc chưa gán."); napDs(); })
                    .fail(function (m) { bao(false, m); }).always(function () { $b.prop("disabled", false); });
            })
            .on("click", "[data-dtc-ap]", function () { gan({ ApGoiY: 1 }, "Đã áp gợi ý:"); })
            .on("click", "[data-dtc-gan]", function () { (st.dm ? $.when() : napDm()).always(chonDich); })
            .on("click", "[data-dtc-bo]", function () { gan({ Bo: 1 }, "Đã bỏ gán"); })
            .on("click", "[data-dtc-hoantac]", function () {
                if (!st.loCuoi) return;
                api("dtc-phuchoi", { LoId: st.loCuoi }).done(function (r) {
                    r = json(r) || {}; st.loCuoi = null;
                    bao(true, "Đã hoàn tác " + (r.SoDong || 0) + " việc" + (r.BoQua ? " (" + r.BoQua + " việc đã đổi sau đó, giữ nguyên)" : "") + ".");
                    napDs(); if (!o.gon) napPhu(); if (o.sauGan) o.sauGan();
                }).fail(function (m) { bao(false, m); });
            })
            .on("toggle", "[data-dtc-dmk]", function () { if (this.open && !st.dm) napDm(); })
            .on("change input", "[data-dtc-dm] [data-f]", function () { $el.find("[data-dtc-luudm]").prop("disabled", false); })
            .on("click", "[data-dtc-themtt]", function () {
                var ma = ($el.find("[data-dtc-mamoi]").val() || "").trim().toUpperCase().replace(/[^A-Z0-9_]/g, ""), ten = ($el.find("[data-dtc-tenmoi]").val() || "").trim();
                if (!ma || !ten) { bao(false, "Nhập mã (chữ không dấu, số) và tên trung tâm."); return; }
                if ($el.find("tr[data-ma='" + ma + "']").length) { bao(false, "Mã đã có."); return; }
                $el.find(".dtc-t-dm tbody").append("<tr data-ma='" + E(ma) + "'><td><b>" + E(ma) + "</b></td><td><input class='form-control form-control-sm' data-f='TenGoi' maxlength='200' value='" + E(ten) + "'><input class='form-control form-control-sm mt-1' data-f='MoTa' maxlength='500' placeholder='Mô tả'></td>" +
                    "<td><select class='form-control form-control-sm' data-f='TieuThuc'>" + Object.keys(TIEUTHUC).map(function (k) { return "<option value='" + k + "'>" + TIEUTHUC[k] + "</option>"; }).join("") + "</select></td>" +
                    "<td class='giua'><input type='checkbox' data-f='ChiQuanTri' aria-label='Chỉ báo cáo quản trị'></td><td class='giua'><input type='checkbox' data-f='IsActived' checked aria-label='Dùng'></td>" +
                    "<td class='so'><input type='number' class='form-control form-control-sm dtc-sott' data-f='ThuTu' value='100'></td></tr>");
                $el.find("[data-dtc-mamoi], [data-dtc-tenmoi]").val(""); $el.find("[data-dtc-luudm]").prop("disabled", false);
            })
            .on("click", "[data-dtc-luudm]", luuDm);
        if (!o.gon) napPhu(); else $el.find("[data-dtc-phu]").remove();
        napDs();
    }

    /* ---------- Đợt B: hàng chờ trong khung nổi ---------- */
    function moHop(o) {
        o = o || {};
        var h = hop("Việc chung chờ gán hợp đồng", "<div data-dtc-khung></div>");
        h.$n.find(".dtc-hop").addClass("is-rong");
        khoi(h.$n.find("[data-dtc-khung]"), { gon: true, tu: o.tu, den: o.den, sauGan: o.sauGan });
        return h;
    }

    /* ---------- Đợt B: thẻ gợi ý sau khi lưu một việc ---------- */
    var KHOA_BO = "sbdtc_debosau";
    function daBo(id) { try { return (JSON.parse(localStorage.getItem(KHOA_BO) || "[]")).indexOf(id) >= 0; } catch (e) { return false; } }
    function boSau(id) { try { var a = JSON.parse(localStorage.getItem(KHOA_BO) || "[]"); a.push(id); localStorage.setItem(KHOA_BO, JSON.stringify(a.slice(-300))); } catch (e) { } }
    function theViec(id) {
        if (!id || daBo(String(id).toUpperCase())) return;
        api("dtc-viec", { Id: id }).done(function (d) {
            d = json(d) || {}; if (!d.Can) return;
            var gy = json(d.GoiY), tin = gy ? (TIN[gy.DoTinCay] || TIN[1]) : null;
            $(".dtc-the").remove();
            var $t = $("<div class='dtc-the' role='dialog' aria-label='Gán việc về hợp đồng'>" +
                "<div class='dtc-the__dau'><i class='fas fa-sitemap'></i><b>Việc này thuộc hợp đồng nào?</b><button type='button' class='dtc-x' data-bo title='Để sau (Esc)' aria-label='Đóng'><i class='fas fa-times'></i></button></div>" +
                "<p><b>" + E(d.TenCongViec) + "</b> · " + g(d.Gio) + " giờ đang ở dự án chung «" + E(d.DuAnChung) + "». Gán để giờ này vào chi phí đúng hợp đồng (không đổi giờ, KPI, lương).</p>" +
                (gy ? "<div class='dtc-the__gy'>Gợi ý: <span class='dtc-tag " + (gy.MaDuAn ? "is-hd" : "is-tt") + "' title='" + E(gy.TenDuAn || "") + "'>" + E(gy.MaDuAn || gy.TenTrungTam || gy.TrungTamMa) + "</span> <span class='dtc-tin " + tin[1] + "'>" + tin[0] + "</span><small>" + E(gy.LyDo || "") + "</small></div>" : "") +
                "<div class='dtc-the__nut'>" + (gy ? "<button type='button' class='btn btn-primary' data-ap><i class='fas fa-check'></i> Gán theo gợi ý</button>" : "") +
                "<button type='button' class='btn btn-light border' data-chon><i class='fas fa-share'></i> " + (gy ? "Chọn khác" : "Chọn hợp đồng") + "</button>" +
                "<button type='button' class='btn btn-light border' data-bo>Để sau</button></div></div>").appendTo("body");
            var dong = function () { $t.remove(); $(document).off("keydown.dtcthe"); };
            $(document).on("keydown.dtcthe", function (e) { if (e.key === "Escape" && !$(".dtc-nen").length) { boSau(String(d.Id).toUpperCase()); dong(); } });
            var gan = function (ts, tb) {
                ts.Ids = [d.Id]; ts.Tu = d.Tu; ts.Den = d.Den;
                return api("dtc-gan", ts).done(function () { bao(true, tb); dong(); $(document).trigger("sb:dtcDaGan"); }).fail(function (m) { bao(false, m); });
            };
            $t.on("click", "[data-bo]", function () { boSau(String(d.Id).toUpperCase()); dong(); })
              .on("click", "[data-ap]", function () { gan({ ApGoiY: 1 }, "Đã gán về " + (gy.MaDuAn || gy.TenTrungTam) + "."); })
              .on("click", "[data-chon]", function () { chonDichMot(function (ts, ten) { return gan(ts, "Đã gán về " + ten + "."); }); });
        });
    }
    /* hộp chọn đích dùng riêng cho một việc (không cần danh sách) */
    function chonDichMot(f) {
        api("dtc-dm", {}).done(function (dm) {
            dm = json(dm) || {};
            var tt = (dm.TrungTam || []).filter(function (t) { return t.IsActived; });
            var h = hop("Gán việc về…", "<h3 class='dtc-h3'>Hợp đồng / dự án</h3><input type='search' class='form-control' placeholder='Gõ mã hoặc tên dự án…' data-dtc-dtim>" +
                "<div class='dtc-dsda' data-dtc-dsda><div class='dtc-trong'>Gõ để tìm</div></div><h3 class='dtc-h3'>Trung tâm chi phí</h3><div class='dtc-tts'>" +
                tt.map(function (t) { return "<button type='button' class='btn btn-light border' data-dtc-tt='" + E(t.Ma) + "' title='" + E(t.MoTa || "") + "'>" + E(t.TenGoi) + "</button>"; }).join("") + "</div>");
            var hen, tim = function (q) {
                api("dtc-duan-tim", { Tim: q }).done(function (d) {
                    d = json(d) || [];
                    h.$n.find("[data-dtc-dsda]").html(d.length ? d.map(function (x) { return "<button type='button' class='dtc-da' data-dtc-da='" + E(x.DuAnId) + "'><b>" + E(x.MaDuAn) + "</b><small>" + E(x.TenDuAn) + "</small></button>"; }).join("") : "<div class='dtc-trong'>Không có dự án phù hợp</div>");
                });
            };
            tim("");
            h.$n.on("input", "[data-dtc-dtim]", function () { var q = this.value; clearTimeout(hen); hen = setTimeout(function () { tim(q); }, 250); })
                .on("click", "[data-dtc-da]", function () { f({ DuAnId: $(this).data("dtcDa") }, $(this).find("b").text()).done(h.dong); })
                .on("click", "[data-dtc-tt]", function () { f({ TrungTamMa: $(this).data("dtcTt") }, $(this).text()).done(h.dong); });
            setTimeout(function () { h.$n.find("[data-dtc-dtim]").trigger("focus"); }, 50);
        }).fail(function (m) { bao(false, m); });
    }

    /* ---------- Đợt C: phân bổ cuối tháng + lời / lỗ 2 tầng (sp_DUAN_PhanBoTT) ---------- */
    var TT_TEN = { GIO: "giờ trực tiếp", DOANHTHU: "thu trong tháng", GIATRIHD: "giá trị HĐ", NGUOI: "số người", KHONG: "để riêng" };
    function tieuThuc(t) { t = String(t || ""); var lui = t.indexOf(">GIO") > 0; t = t.replace(">GIO", ""); return (TT_TEN[t] || t) + (lui ? " (không có số → theo giờ)" : ""); }
    function tr(n) { n = Number(n || 0); if (!n) return "—"; var a = Math.abs(n); return (n < 0 ? "−" : "") + (a >= 1e9 ? (Math.round(a / 1e8) / 10).toLocaleString("vi-VN") + " tỷ" : a >= 1e6 ? (Math.round(a / 1e5) / 10).toLocaleString("vi-VN") + " tr" : Math.round(a).toLocaleString("vi-VN")); }
    function lnTd(n) { return "<td class='so" + (Number(n) < 0 ? " is-am" : "") + "'>" + tr(n) + "</td>"; }
    function bangDuAn(ds) {
        if (!ds || !ds.length) return "<div class='dtc-trong'>Không có dữ liệu</div>";
        var T = { Thu: 0, TT: 0, PB1: 0, PB2: 0 };
        var rows = ds.map(function (x) {
            var tt = (+x.LuongTT || 0) + (+x.Gan || 0) + (+x.Khac || 0), gop = (+x.Thu || 0) - tt - (+x.PB1 || 0), qt = gop - (+x.PB2 || 0);
            T.Thu += +x.Thu || 0; T.TT += tt; T.PB1 += +x.PB1 || 0; T.PB2 += +x.PB2 || 0;
            return "<tr><td><b>" + E(x.MaDuAn || "") + "</b><small>" + E(x.TenDuAn || "") + "</small></td><td class='so'>" + tr(x.Thu) + "</td>" +
                "<td class='so' title='Lương trực tiếp " + tr(x.LuongTT) + " · việc chung gán về " + tr(x.Gan) + " · chi phí khác " + tr(x.Khac) + "'>" + tr(tt) + (x.Gan ? "<small>gán về " + tr(x.Gan) + "</small>" : "") + "</td>" +
                "<td class='so'>" + tr(x.PB1) + "</td>" + lnTd(gop) + "<td class='so'>" + tr(x.PB2) + "</td>" + lnTd(qt) + "</tr>";
        }).join("");
        var gopT = T.Thu - T.TT - T.PB1;
        return "<div class='dtc-cuon'><table class='dtc-t dtc-t-pb'><thead><tr><th>Dự án / hợp đồng</th><th class='so'>Thu thực tế</th><th class='so'>Chi phí trực tiếp</th><th class='so'>Phân bổ vận hành</th>" +
            "<th class='so'>Lợi nhuận gộp</th><th class='so'>Phân bổ quản trị</th><th class='so'>Lợi nhuận sau phân bổ</th></tr></thead><tbody>" + rows + "</tbody>" +
            "<tfoot><tr><th>Cộng " + ds.length + " dự án</th><th class='so'>" + tr(T.Thu) + "</th><th class='so'>" + tr(T.TT) + "</th><th class='so'>" + tr(T.PB1) + "</th><th class='so" + (gopT < 0 ? " is-am" : "") + "'>" + tr(gopT) + "</th>" +
            "<th class='so'>" + tr(T.PB2) + "</th><th class='so" + (gopT - T.PB2 < 0 ? " is-am" : "") + "'>" + tr(gopT - T.PB2) + "</th></tr></tfoot></table></div>";
    }
    function phanBo(el) {
        var $el = $(el); if (!$el.length) return;
        var st = { nam: nam, thang: null };
        $el.html("<div class='dtc dtc-pb'><div class='dtc-dau'><h2><i class='fas fa-balance-scale'></i> Phân bổ cuối tháng — lợi nhuận 2 tầng</h2>" +
            "<p>Mỗi tháng toàn bộ lương và chi phí được tách: phần trực tiếp của hợp đồng, phần việc chung đã gán về hợp đồng, và các quỹ chung (trung tâm chi phí, việc chung chưa gán, lương ngoài giờ khai báo) " +
            "phân bổ vào dự án đang làm theo tiêu thức của từng trung tâm. <b>Lợi nhuận gộp</b> trừ phân bổ vận hành; <b>lợi nhuận sau phân bổ</b> trừ thêm phân bổ quản trị. Chỉ là báo cáo quản trị — không đổi lương, giờ, chi phí gốc. " +
            "«Chốt tháng» lưu ảnh chụp để báo cáo năm không đổi khi dữ liệu sửa sau.</p></div>" +
            "<div class='dtc-loc'><label class='dtc-o'><span>Năm</span><select class='form-control' data-pb-nam>" + [nam - 1, nam].map(function (y) { return "<option" + (y === nam ? " selected" : "") + ">" + y + "</option>"; }).join("") + "</select></label>" +
            "<div class='dtc-chips dtc-thangs' data-pb-thangs role='group' aria-label='Tháng'></div></div>" +
            "<div data-pb-ct></div><h3 class='dtc-h3' data-pb-namtd></h3><div data-pb-namds><div class='dtc-trong'>Đang tải…</div></div></div>");
        function napNam() {
            api("pbt-nam", { Nam: st.nam }).done(function (d) {
                d = json(d) || {}; var th = d.Thang || [], soChot = th.filter(function (x) { return x.DaChot; }).length;
                $el.find("[data-pb-thangs]").html(th.map(function (x) {
                    return "<button type='button' class='dtc-chip" + (x.Thang === st.thang ? " on" : "") + (x.DaChot ? " is-chot" : "") + "' data-pb-thang='" + x.Thang + "'" + (x.DaQua || x.DaChot ? "" : " disabled") +
                        " title='" + (x.DaChot ? "Đã chốt" + (x.NguoiChot ? " bởi " + E(x.NguoiChot) : "") : x.DaQua ? "Chưa chốt — bấm để xem số tạm" : "Chưa đến") + "'>" + (x.DaChot ? "<i class='fas fa-lock'></i> " : "") + "T" + x.Thang + "</button>";
                }).join(""));
                $el.find("[data-pb-namtd]").text("Cả năm " + st.nam + " — cộng " + soChot + " tháng đã chốt");
                $el.find("[data-pb-namds]").html(soChot ? bangDuAn(d.DuAn) : "<div class='dtc-trong'>Chưa chốt tháng nào — bấm một tháng để xem số tạm rồi «Chốt tháng».</div>");
            }).fail(function (m) { $el.find("[data-pb-namds]").html("<div class='dtc-trong'>" + E(m) + "</div>"); });
        }
        function napThang() {
            var $c = $el.find("[data-pb-ct]").html("<div class='dtc-trong'><i class='fas fa-circle-notch fa-spin'></i> Đang tính tháng " + st.thang + "/" + st.nam + "…</div>");
            api("pbt-thang", { Nam: st.nam, Thang: st.thang }).done(function (d) {
                d = json(d) || {}; var dc = json(d.DoiChieu) || {}, q = json(d.Quyen) || {}, ng = d.Nguon || [];
                var tong = +dc.TongNguon || 0, ngoai = ng.filter(function (x) { return x.Nguon === "NGOAIGIO"; })[0], chua = ng.filter(function (x) { return x.Nguon === "CHUAGAN"; })[0];
                var LTT = { DACHI: "lương đã chi", TAMTINH: "lương tạm tính (chưa chi)", UOCTINH: "lương ước tính (chưa có bảng lương)" };
                $c.html("<div class='dtc-pb-dau'><b>Tháng " + st.thang + "/" + st.nam + "</b> " +
                    (d.DaChot ? "<span class='dtc-tag is-hd'><i class='fas fa-lock'></i> Đã chốt" + (d.ChotBoi ? " · " + E(d.ChotBoi) : "") + (d.NgayChot ? " · " + ngay(d.NgayChot) : "") + "</span>" : "<span class='dtc-tag is-tt'>Số tạm — chưa chốt</span>") +
                    (d.LuongTrangThai ? " <small>" + E(LTT[d.LuongTrangThai] || d.LuongTrangThai) + "</small>" : "") +
                    "<span class='dtc-pb-nut'>" + (q.Chot && !d.DaChot ? "<button type='button' class='btn btn-primary' data-pb-chot><i class='fas fa-lock'></i> Chốt tháng</button>" : "") +
                    (q.Chot && d.DaChot ? "<button type='button' class='btn btn-light border' data-pb-mo><i class='fas fa-lock-open'></i> Mở chốt</button>" : "") +
                    "<button type='button' class='dtc-x' data-pb-dong title='Đóng tháng' aria-label='Đóng'><i class='fas fa-times'></i></button></span></div>" +
                    "<div class='dtc-pb-dc" + (Math.abs(+dc.Lech || 0) > 1000 ? " is-lech" : "") + "'><i class='fas " + (Math.abs(+dc.Lech || 0) > 1000 ? "fa-exclamation-triangle" : "fa-check-circle") + "'></i> " +
                    "Tổng lương + chi phí <b>" + tr(tong) + "</b> = trực tiếp " + tr(dc.TrucTiep) + " + việc chung gán về " + tr(dc.Gan) + " + phân bổ vận hành " + tr(dc.PB1) + " + phân bổ quản trị " + tr(dc.PB2) + " + để riêng " + tr(dc.DeRieng) +
                    (Math.abs(+dc.Lech || 0) >= 1 ? " · lệch " + tr(dc.Lech) : " · khớp") + "</div>" +
                    (ngoai && tong ? "<p class='dtc-mo'><i class='fas fa-info-circle'></i> " + pt(ngoai.ChiPhi, dc.TongLuong || tong) + "% lương tháng nằm ngoài giờ khai báo (" + tr(ngoai.ChiPhi) + ") — giờ công khai thiếu so với giờ chuẩn; khai đủ giờ thì phần này giảm và chi phí vào thẳng hợp đồng." +
                        (chua ? " Việc chung chưa gán: " + tr(chua.ChiPhi) + "." : "") + "</p>" : "") +
                    "<div class='dtc-cuon'><table class='dtc-t'><thead><tr><th>Quỹ chung</th><th>Tiêu thức</th><th class='giua'>Tầng</th><th class='so'>Số tiền</th><th class='so'>Đã phân bổ</th><th class='so'>Dự án nhận</th></tr></thead><tbody>" +
                    (ng.length ? ng.map(function (x) {
                        return "<tr><td><b>" + E(x.TenGoi || x.Nguon) + "</b><small>" + (x.Luong ? "lương " + tr(x.Luong) : "") + (x.ChiPhi - (x.Luong || 0) ? " · chi phí khác " + tr(x.ChiPhi - (x.Luong || 0)) : "") + "</small></td>" +
                            "<td>" + E(tieuThuc(x.TieuThuc)) + "</td><td class='giua'>" + (x.Tang === 1 ? "Vận hành" : "Quản trị") + "</td><td class='so'>" + tr(x.ChiPhi) + "</td><td class='so'>" + (x.DaPhanBo ? tr(x.DaPhanBo) : "<span class='is-am'>để riêng</span>") + "</td><td class='so'>" + (x.SoDuAn || "—") + "</td></tr>";
                    }).join("") : "<tr><td colspan='6' class='dtc-trong'>Không có quỹ chung</td></tr>") + "</tbody></table></div>" +
                    "<h3 class='dtc-h3'>Theo dự án — tháng " + st.thang + "</h3>" + bangDuAn(d.DuAn) +
                    ((d.LichSu || []).length ? "<details class='dtc-pb-ls'><summary>Lịch sử chốt / mở</summary>" + d.LichSu.map(function (l) { return "<div>" + (l.HanhDong === "MO" ? "Mở chốt" : "Chốt") + " · " + E(l.Nguoi) + " · " + ngay(l.Ngay) + (l.LyDo ? " — " + E(l.LyDo) : "") + "</div>"; }).join("") + "</details>" : ""));
            }).fail(function (m) { $c.html("<div class='dtc-trong'>" + E(m) + "</div>"); });
        }
        $el.on("change", "[data-pb-nam]", function () { st.nam = +this.value; st.thang = null; $el.find("[data-pb-ct]").empty(); napNam(); })
            .on("click", "[data-pb-thang]", function () { st.thang = +$(this).data("pbThang"); $el.find("[data-pb-thang]").removeClass("on"); $(this).addClass("on"); napThang(); })
            .on("click", "[data-pb-dong]", function () { st.thang = null; $el.find("[data-pb-thang]").removeClass("on"); $el.find("[data-pb-ct]").empty(); })
            .on("click", "[data-pb-chot]", function () {
                var $b = $(this).prop("disabled", true);
                api("pbt-chot", { Nam: st.nam, Thang: st.thang }).done(function () { bao(true, "Đã chốt phân bổ tháng " + st.thang + "/" + st.nam + "."); napThang(); napNam(); })
                    .fail(function (m) { bao(false, m); $b.prop("disabled", false); });
            })
            .on("click", "[data-pb-mo]", function () {
                var h = hop("Mở chốt tháng " + st.thang + "/" + st.nam, "<p class='dtc-mo'>Ảnh chụp hiện tại được lưu vào lịch sử; sau khi mở, tháng được tính lại từ dữ liệu mới nhất cho tới khi chốt lại.</p>" +
                    "<label class='dtc-o' style='width:100%'><span>Lý do (bắt buộc)</span><input class='form-control' data-pb-lydo maxlength='500'></label>" +
                    "<div class='dtc-luudm'><button type='button' class='btn btn-light border' data-dtc-dong>Huỷ</button> <button type='button' class='btn btn-primary' data-pb-xacnhan><i class='fas fa-lock-open'></i> Mở chốt</button></div>");
                setTimeout(function () { h.$n.find("[data-pb-lydo]").trigger("focus"); }, 50);
                h.$n.on("click", "[data-pb-xacnhan]", function () {
                    var ly = (h.$n.find("[data-pb-lydo]").val() || "").trim(); if (!ly) { bao(false, "Nhập lý do mở chốt."); return; }
                    api("pbt-mo", { Nam: st.nam, Thang: st.thang, LyDo: ly }).done(function () { h.dong(); bao(true, "Đã mở chốt."); napThang(); napNam(); }).fail(function (m) { bao(false, m); });
                });
            });
        napNam();
    }

    /* ---------- Đợt D: dự án tiềm năng (đang xúc tiến) + sản phẩm (sp_DUAN_DoiTuongCP_D) ---------- */
    var TN_TEN = { TIEMNANG: "Đang xúc tiến", DAKY: "Đã ký", HUY: "Không ký được" };
    function timDuAn(tieuDe, ghiChu, f) {
        var h = hop(tieuDe, (ghiChu ? "<p class='dtc-mo'>" + ghiChu + "</p>" : "") +
            "<input type='search' class='form-control' placeholder='Gõ mã hoặc tên dự án…' data-dtc-dtim><div class='dtc-dsda' data-dtc-dsda><div class='dtc-trong'>Gõ để tìm</div></div>");
        var hen, tim = function (q) {
            api("dtc-duan-tim", { Tim: q }).done(function (d) {
                d = json(d) || [];
                h.$n.find("[data-dtc-dsda]").html(d.length ? d.map(function (x) { return "<button type='button' class='dtc-da' data-dtc-da='" + E(x.DuAnId) + "'><b>" + E(x.MaDuAn) + "</b><small>" + E(x.TenDuAn) + "</small></button>"; }).join("") : "<div class='dtc-trong'>Không có dự án phù hợp</div>");
            });
        };
        tim("");
        h.$n.on("input", "[data-dtc-dtim]", function () { var q = this.value; clearTimeout(hen); hen = setTimeout(function () { tim(q); }, 250); })
            .on("click", "[data-dtc-da]", function () { var p = f($(this).data("dtcDa"), $(this).find("b").text()); if (p && p.done) p.done(h.dong); else h.dong(); });
        setTimeout(function () { h.$n.find("[data-dtc-dtim]").trigger("focus"); }, 50);
        return h;
    }
    function tiemNang(el) {
        var $el = $(el); if (!$el.length) return;
        var st = { d: null };
        function nap() {
            api("dtd-ds", {}).done(function (d) { st.d = json(d) || {}; ve(); })
                .fail(function () { $el.empty(); });   // không có quyền → ẩn cả khối
        }
        function ve() {
            var d = st.d, sua = !!(d.Quyen && d.Quyen.Sua), dis = sua ? "" : " disabled";
            var tn = d.TiemNang || [], sp = d.SanPham || [], vs = d.ViecSanPham || [];
            var spOpt = function (chon) {
                return "<option value=''>— Chung mọi sản phẩm —</option>" + sp.filter(function (s) { return s.IsActived || s.Ma === chon; })
                    .map(function (s) { return "<option value='" + E(s.Ma) + "'" + (s.Ma === chon ? " selected" : "") + ">" + E(s.TenGoi) + "</option>"; }).join("");
            };
            $el.html("<div class='dtc dtc-tn'><div class='dtc-dau'><h2><i class='fas fa-handshake'></i> Dự án tiềm năng &amp; sản phẩm</h2>" +
                "<p><b>Dự án tiềm năng</b>: dự án đang xúc tiến, chưa ký. Khi phân bổ cuối tháng, mọi lương và chi phí của nó vào quỹ «Kinh doanh – xúc tiến». " +
                "Ký được: «Đã ký» tại chính dự án đó thì thành hợp đồng bình thường; ký thành hợp đồng ở dự án khác thì chọn «Chuyển về hợp đồng…» — chi phí đã bỏ ra chuyển sang hợp đồng đó. " +
                "Tháng đã chốt giữ nguyên; muốn tính lại thì mở chốt tháng đó rồi chốt lại.</p>" +
                "<p><b>Sản phẩm</b>: việc chung đã gán trung tâm «Phát triển sản phẩm» chọn thêm sản phẩm → quỹ riêng của sản phẩm chỉ phân bổ vào hợp đồng dùng sản phẩm đó.</p></div>" +
                "<div class='dtc-tn-dau'><h3 class='dtc-h3'>Dự án tiềm năng (" + tn.length + ")</h3>" + (sua ? "<button type='button' class='btn btn-light border' data-tn-them><i class='fas fa-plus'></i> Đánh dấu dự án tiềm năng</button>" : "") + "</div>" +
                (tn.length ? "<div class='dtc-cuon'><table class='dtc-t'><thead><tr><th>Dự án</th><th>Tình trạng</th><th>Chi phí chuyển về</th><th class='so'>Giờ đã khai</th><th>Ghi chú</th><th>Người sửa</th><th></th></tr></thead><tbody>" +
                    tn.map(function (x) {
                        return "<tr data-tn='" + E(x.DuAnId) + "'><td><b>" + E(x.MaDuAn) + "</b><small>" + E(x.TenDuAn) + "</small></td>" +
                            "<td><select class='form-control form-control-sm' data-tn-tt" + dis + ">" + Object.keys(TN_TEN).map(function (k) { return "<option value='" + k + "'" + (k === x.TrangThai ? " selected" : "") + ">" + TN_TEN[k] + "</option>"; }).join("") + "</select></td>" +
                            "<td>" + (x.TrangThai === "TIEMNANG" || x.TrangThai === "HUY" ? "<span class='dtc-tag is-tt'>Quỹ xúc tiến</span>"
                                : x.DichDuAnId ? "<span class='dtc-tag is-hd'>" + E(x.DichMa) + "</span><small>" + E(x.DichTen) + "</small>" : "<span class='dtc-mo'>Chính dự án này</span>") +
                                (sua && x.TrangThai === "DAKY" ? " <button type='button' class='btn btn-light border btn-sm' data-tn-dich>Chuyển về hợp đồng…</button>" : "") + "</td>" +
                            "<td class='so'>" + g(x.Gio) + "</td>" +
                            "<td><input type='text' class='form-control form-control-sm' maxlength='500' data-tn-gc value='" + E(x.GhiChu) + "'" + dis + "></td>" +
                            "<td><small>" + E(x.NguoiSua) + " · " + ngay(x.NgaySua) + "</small></td>" +
                            "<td>" + (sua ? "<button type='button' class='dtc-x' data-tn-xoa title='Bỏ đánh dấu' aria-label='Bỏ đánh dấu'><i class='fas fa-times'></i></button>" : "") + "</td></tr>";
                    }).join("") + "</tbody></table></div>" : "<div class='dtc-trong'>Chưa có dự án tiềm năng nào</div>") +
                "<div class='dtc-tn-dau'><h3 class='dtc-h3'>Sản phẩm (" + sp.length + ")</h3></div>" +
                (sua ? "<div class='dtc-tn-them'><input type='text' class='form-control' maxlength='16' placeholder='Mã (VD: SBERP)' data-sp-ma><input type='text' class='form-control' maxlength='200' placeholder='Tên sản phẩm' data-sp-ten>" +
                    "<button type='button' class='btn btn-light border' data-sp-them><i class='fas fa-plus'></i> Thêm sản phẩm</button></div>" : "") +
                (sp.length ? "<div class='dtc-cuon'><table class='dtc-t'><thead><tr><th>Sản phẩm</th><th>Hợp đồng dùng sản phẩm</th><th class='so'>Việc phát triển</th><th>Đang dùng</th></tr></thead><tbody>" +
                    sp.map(function (s) {
                        var hd = s.HopDong || [];
                        return "<tr data-sp='" + E(s.Ma) + "'><td><b>" + E(s.TenGoi) + "</b><small>" + E(s.Ma) + "</small></td><td><div class='dtc-tn-tags'>" +
                            hd.map(function (h) { return "<span class='dtc-tag is-hd' title='" + E(h.TenDuAn) + "'>" + E(h.MaDuAn) + (sua ? " <button type='button' class='dtc-tn-bo' data-sp-bo='" + E(h.DuAnId) + "' aria-label='Bỏ gắn " + E(h.MaDuAn) + "'>×</button>" : "") + "</span>"; }).join("") +
                            (hd.length ? "" : "<span class='dtc-mo'>Chưa gắn hợp đồng — quỹ chia mọi dự án theo giờ</span>") +
                            (sua ? "<button type='button' class='btn btn-light border btn-sm' data-sp-gan><i class='fas fa-plus'></i> Gắn hợp đồng</button>" : "") + "</div></td>" +
                            "<td class='so'>" + (s.SoViec || 0) + "</td><td class='giua'><input type='checkbox' data-sp-act" + (s.IsActived ? " checked" : "") + dis + " aria-label='Đang dùng'></td></tr>";
                    }).join("") + "</tbody></table></div>" : "<div class='dtc-trong'>Chưa có sản phẩm</div>") +
                "<div class='dtc-tn-dau'><h3 class='dtc-h3'>Việc đã gán «Phát triển sản phẩm» (" + vs.length + ")</h3></div>" +
                (vs.length ? "<div class='dtc-cuon'><table class='dtc-t'><thead><tr><th>Việc</th><th>Dự án chung</th><th>Sản phẩm</th></tr></thead><tbody>" +
                    vs.map(function (v) { return "<tr data-vs='" + E(v.CongViecId) + "'><td>" + E(v.TenCongViec) + "</td><td>" + E(v.DuAnChung) + "</td><td><select class='form-control form-control-sm' data-vs-sp" + dis + ">" + spOpt(v.SanPhamMa) + "</select></td></tr>"; }).join("") +
                    "</tbody></table></div>" : "<div class='dtc-trong'>Chưa có việc nào gán trung tâm «Phát triển sản phẩm» (gán ở bảng «Việc chung» phía trên)</div>") +
                "</div>");
        }
        function luuTn(id, ts, tb) {
            var x = (st.d.TiemNang || []).find(function (r) { return r.DuAnId === id; }) || {};
            var d = $.extend({ DuAnId: id, TrangThai: x.TrangThai || "TIEMNANG", DichDuAnId: x.DichDuAnId || null, GhiChu: x.GhiChu || null }, ts);
            return api("dtd-tn-luu", d).done(function () { if (tb) bao(true, tb); nap(); }).fail(function (m) { bao(false, m); nap(); });
        }
        $el.on("click", "[data-tn-them]", function () {
            timDuAn("Đánh dấu dự án tiềm năng", "Chọn dự án đang xúc tiến (chưa ký hợp đồng).", function (id, ma) { return luuTn(id, { TrangThai: "TIEMNANG" }, "Đã đánh dấu " + ma + " là dự án tiềm năng."); });
        }).on("change", "[data-tn-tt]", function () {
            luuTn($(this).closest("tr").data("tn"), { TrangThai: this.value, DichDuAnId: null }, "Đã lưu tình trạng.");
        }).on("change", "[data-tn-gc]", function () {
            luuTn($(this).closest("tr").data("tn"), { GhiChu: this.value }, "Đã lưu ghi chú.");
        }).on("click", "[data-tn-dich]", function () {
            var id = $(this).closest("tr").data("tn");
            timDuAn("Chuyển chi phí về hợp đồng", "Dự án đã ký thành hợp đồng ở dự án nào? Chi phí xúc tiến sẽ cộng vào dự án đó.", function (dich, ma) {
                return luuTn(id, { TrangThai: "DAKY", DichDuAnId: dich }, "Chi phí sẽ chuyển về " + ma + ".");
            });
        }).on("click", "[data-tn-xoa]", function () {
            var $r = $(this).closest("tr");
            if (!confirm("Bỏ đánh dấu dự án tiềm năng " + $r.find("b").first().text() + "? Dự án sẽ tính như hợp đồng bình thường.")) return;
            api("dtd-tn-xoa", { DuAnId: $r.data("tn") }).done(function () { bao(true, "Đã bỏ đánh dấu."); nap(); }).fail(function (m) { bao(false, m); });
        }).on("click", "[data-sp-them]", function () {
            api("dtd-sp-luu", { Ma: $el.find("[data-sp-ma]").val(), TenGoi: $el.find("[data-sp-ten]").val(), IsActived: 1 }).done(function () { bao(true, "Đã thêm sản phẩm."); nap(); }).fail(function (m) { bao(false, m); });
        }).on("change", "[data-sp-act]", function () {
            var ma = $(this).closest("tr").data("sp"), s = (st.d.SanPham || []).find(function (r) { return r.Ma === ma; }) || {};
            api("dtd-sp-luu", { Ma: ma, TenGoi: s.TenGoi, IsActived: this.checked ? 1 : 0 }).done(function () { nap(); }).fail(function (m) { bao(false, m); nap(); });
        }).on("click", "[data-sp-gan]", function () {
            var ma = $(this).closest("tr").data("sp");
            timDuAn("Gắn hợp đồng dùng sản phẩm", null, function (id, mda) { return api("dtd-sp-gan", { SanPhamMa: ma, DuAnId: id }).done(function () { bao(true, "Đã gắn " + mda + "."); nap(); }).fail(function (m) { bao(false, m); }); });
        }).on("click", "[data-sp-bo]", function () {
            api("dtd-sp-gan", { SanPhamMa: $(this).closest("tr").data("sp"), DuAnId: $(this).data("spBo"), Bo: 1 }).done(function () { nap(); }).fail(function (m) { bao(false, m); });
        }).on("change", "[data-vs-sp]", function () {
            api("dtd-sp-viec", { CongViecId: $(this).closest("tr").data("vs"), SanPhamMa: this.value }).done(function () { bao(true, "Đã lưu sản phẩm của việc."); nap(); }).fail(function (m) { bao(false, m); nap(); });
        });
        $(document).on("sb:dtcDaGan sb:dtdNap", function () { if ($.contains(document, $el[0])) nap(); });
        nap();
    }

    /* ---------- Đợt E: khởi tạo quản trị chi phí + mẫu ngành (sp_DUAN_DoiTuongCP_E) ---------- */
    var KT_IC = { OK: ["fa-check-circle", "is-ok", "Xong"], NEN: ["fa-exclamation-circle", "is-nen", "Nên làm"], THIEU: ["fa-times-circle", "is-thieu", "Thiếu"] };
    function khoiTao(el, o) {
        var $el = $(el); if (!$el.length) return; o = o || {};
        var st = { d: null, nganh: null, mo: null };
        function nap() {
            api("dtk-ds", {}).done(function (d) { st.d = json(d) || {}; ve(); }).fail(function () { $el.empty(); });
        }
        function ve() {
            var d = st.d, bs = d.Buoc || [], ms = d.Mau || [], sua = !!(d.Quyen && d.Quyen.Sua);
            var xong = bs.filter(function (b) { return b.TrangThai === "OK"; }).length, thieu = bs.filter(function (b) { return b.TrangThai === "THIEU"; }).length;
            if (st.mo === null) st.mo = thieu > 0;
            if (!st.nganh && ms.length) st.nganh = ms[0].Nganh;
            var m = ms.find(function (x) { return x.Nganh === st.nganh; }) || { TrungTam: [] }, tt = m.TrungTam || [], moi = tt.filter(function (x) { return !x.DaCo; }).length;
            $el.html("<details class='dtc dtc-kt'" + (st.mo ? " open" : "") + "><summary><span class='dtc-kt__td'><i class='fas fa-tasks'></i> Khởi tạo quản trị chi phí</span>" +
                "<span class='dtc-kt__dem'><b>" + xong + "/" + bs.length + "</b> bước xong" + (thieu ? " · <span class='is-thieu'>" + thieu + " bước thiếu</span>" : "") + "</span></summary>" +
                "<p class='dtc-mo'>Các bước để lời / lỗ và phân bổ chi phí dự án ra đúng. Tình trạng đọc từ dữ liệu hiện có; bấm «Đi tới» để làm ở khối tương ứng.</p>" +
                "<ol class='dtc-kt__ds'>" + bs.map(function (b) {
                    var ic = KT_IC[b.TrangThai] || KT_IC.NEN, ngoai = b.Link && b.Link.charAt(0) !== "#";
                    return "<li class='dtc-kt__b " + ic[1] + "'><i class='fas " + ic[0] + "' title='" + ic[2] + "' aria-label='" + ic[2] + "'></i>" +
                        "<div class='dtc-kt__nd'><b>" + E(b.Ten) + "</b><span>" + E(b.SoLieu) + "</span><small>" + E(b.HuongDan) + "</small></div>" +
                        (b.Link ? "<a class='btn btn-light border' href='" + E(b.Link) + "'" + (ngoai ? " target='_blank' rel='noopener'" : " data-kt-den") + ">Đi tới</a>" : "") + "</li>";
                }).join("") + "</ol>" +
                "<h3 class='dtc-h3'>Mẫu trung tâm chi phí theo ngành</h3>" +
                "<p class='dtc-mo'>Áp mẫu chỉ <b>thêm</b> trung tâm còn thiếu; trung tâm đã có giữ nguyên tên, tiêu thức, bật / tắt.</p>" +
                "<div class='dtc-chips' role='group' aria-label='Ngành'>" + ms.map(function (x) {
                    return "<button type='button' class='btn btn-light border" + (x.Nganh === st.nganh ? " active" : "") + "' data-kt-nganh='" + E(x.Nganh) + "' aria-pressed='" + (x.Nganh === st.nganh) + "'>" + E(x.TenNganh) + "</button>";
                }).join("") + "</div>" +
                "<div class='dtc-cuon'><table class='dtc-t'><thead><tr><th>Trung tâm</th><th>Phân bổ theo</th><th></th></tr></thead><tbody>" + tt.map(function (x) {
                    return "<tr><td><b>" + E(x.TenGoi) + "</b><small>" + E(x.Ma) + (x.MoTa ? " · " + E(x.MoTa) : "") + "</small></td>" +
                        "<td>" + E(TT_TEN[x.TieuThuc] || x.TieuThuc) + (x.ChiQuanTri ? " <span class='dtc-tag'>chỉ quản trị</span>" : "") + "</td>" +
                        "<td>" + (x.DaCo ? "<span class='dtc-mo'>Đã có</span>" : "<span class='dtc-tag is-hd'>Sẽ thêm</span>") + "</td></tr>";
                }).join("") + "</tbody></table></div>" +
                (sua ? "<div class='dtc-kt__ap'><button type='button' class='btn btn-primary' data-kt-ap" + (moi ? "" : " disabled") + ">" + (moi ? "Áp mẫu — thêm " + moi + " trung tâm" : "Đã có đủ trung tâm của mẫu") + "</button></div>" : "") +
                "</details>");
        }
        $el.on("toggle", "details", function () { st.mo = this.open; })
          .on("click", "[data-kt-nganh]", function () { st.nganh = $(this).data("ktNganh"); ve(); })
          .on("click", "[data-kt-den]", function (e) {
              var $t = $($(this).attr("href")); if (!$t.length) return;
              e.preventDefault(); $t[0].scrollIntoView({ behavior: "smooth", block: "start" });
          })
          .on("click", "[data-kt-ap]", function () {
              var $b = $(this).prop("disabled", true);
              api("dtk-mau-ap", { Nganh: st.nganh }).done(function (r) {
                  r = json(r) || {}; var n = (r.Them || []).length;
                  bao(true, n ? "Đã thêm " + n + " trung tâm: " + r.Them.map(function (x) { return x.TenGoi; }).join(", ") + "." : "Không có trung tâm nào cần thêm.");
                  nap(); if (n && o.sauApMau) o.sauApMau();
              }).fail(function (m) { bao(false, m); $b.prop("disabled", false); });
          });
        $(document).on("sb:dtcDaGan sb:dtdNap", function () { if ($.contains(document, $el[0])) nap(); });
        nap();
    }

    w.SBDoiTuong = { khoi: khoi, hop: moHop, theViec: theViec, phanBo: phanBo, tiemNang: tiemNang, khoiTao: khoiTao, api: api };
})(window, jQuery);

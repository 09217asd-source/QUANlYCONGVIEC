/* sb-dongvien.js (16/12/2026) — LỜI ĐỘNG VIÊN khi chấm công lao động (chủ dự án «phải có lời động viên khi mọi người chấm công lao động hàng ngày»,
   «điểm nào có chấm công nghiêm túc hàng ngày … những lời động viên thật hay nhất»).
   Một nơi giữ câu chữ, dùng chung: trang quét QR của người lao động (ChamNhanhQr.cshtml), người có tài khoản (sb-hieuung.js mục 12) và «Điểm danh hôm nay» (sb-ddhn.js). Không cần jQuery, không gọi máy chủ.
   - SBDongVien.nguoi({ loai: 'VAO'|'RA'|'NGAY' (đã có mặt hôm nay, không rõ giờ), gio: 'HH:mm', caBatDau, chuoi, ngay: 'yyyy-mm-dd', ten }) → { bt, chu, phu }: câu theo tình huống, mỗi người mỗi ngày một câu khác
     (xoay lần lượt hết bộ câu rồi mới lặp). Đi muộn không trách, làm khuya thì nhắc nghỉ ngơi.
   - SBDongVien.diem(chuoi, soNguoi) → { bt, nhan, chu } hoặc null khi chuỗi dưới 3 ngày.
   - SBDongVien.chuoi([ 'yyyy-mm-dd', … ], homNay): số ngày có chấm công liên tiếp, Chủ nhật không làm không đứt chuỗi.
   Sửa / thêm câu: sửa ngay các mảng dưới đây. */
(function (w) {
    "use strict";
    var CAU = {
        SOM: [["🌅", "Bạn có mặt từ sớm. Cảm ơn bạn đã mở đầu ngày mới thật đẹp!"], ["🌟", "Đến sớm là món quà cho cả tổ. Chúc bạn một ngày làm việc nhẹ nhàng!"],
              ["☀️", "Buổi sáng của công trường sáng hơn vì có bạn. Cảm ơn bạn!"], ["🐓", "Dậy sớm không dễ, vậy mà bạn vẫn làm được. Nể bạn thật!"], ["🌿", "Đến sớm, thong thả bắt đầu. Nhớ ăn sáng rồi hãy làm nhé!"]],
        VAO: [["💪", "Có bạn là cả tổ yên tâm. Chúc một ngày làm việc an toàn!"], ["😊", "Chào bạn! Mong hôm nay việc trôi chảy, người khoẻ, lòng vui."], ["🤝", "Cảm ơn bạn đã có mặt. Việc lớn nào cũng nhờ những người như bạn."],
              ["🌻", "Từng phần việc nhỏ hôm nay của bạn đều có giá trị. Cố lên nhé!"], ["🧡", "Công sức của bạn luôn được ghi nhận. Chúc bạn một ngày thật tốt!"], ["🚀", "Bắt đầu thôi! Làm chắc từng việc, xong việc nào nhẹ việc đó."],
              ["🍀", "Chúc bạn một ngày suôn sẻ. Mệt thì nghỉ một chút rồi làm tiếp nhé!"], ["👷", "An toàn là trên hết. Cả nhà đang chờ bạn về vui vẻ chiều nay."]],
        NGAY: [["🧡", "Hôm nay bạn đã có mặt. Cảm ơn bạn đã đồng hành mỗi ngày!"], ["🌟", "Bạn vẫn đều đặn như mọi ngày. Sự bền bỉ của bạn rất đáng quý!"], ["🤝", "Có bạn trong đội là một điều may mắn. Cảm ơn bạn!"],
               ["🌻", "Cảm ơn bạn đã giữ nếp chấm công. Chúc bạn một ngày nhiều niềm vui!"], ["💪", "Việc hôm nay có bạn lo là yên tâm rồi. Giữ sức khoẻ nhé!"], ["☕", "Nhớ uống nước và nghỉ mắt một chút nhé. Cảm ơn bạn vì hôm nay!"], ["🍀", "Mỗi ngày bạn cố gắng một chút, cả đội tiến thêm một bước."]],
        MUON: [["🙂", "Bạn đến rồi là tốt rồi. Cứ bình tĩnh bắt nhịp nhé!"], ["💪", "Đường xa hay việc bận, bạn vẫn có mặt. Cảm ơn bạn!"], ["🌤️", "Chưa muộn để có một ngày làm việc tốt. Cố lên bạn nhé!"]],
        CHIEU: [["☕", "Buổi chiều có thêm bạn là thêm sức. Cảm ơn bạn!"], ["💪", "Vào ca chiều thôi! Nhớ uống đủ nước, giữ sức khoẻ nhé."], ["🌈", "Chúc bạn một buổi chiều việc gọn, lòng nhẹ."]],
        DEM: [["🌙", "Cảm ơn bạn đã làm ca tối. Nhớ giữ ấm và giữ sức nhé!"], ["⭐", "Giờ này vẫn có bạn, thật đáng quý. Làm vừa sức thôi nhé!"]],
        RA: [["👏", "Xong một ngày rồi! Cảm ơn bạn vì những gì đã làm hôm nay."], ["🏡", "Bạn vất vả rồi. Về nhà nghỉ ngơi và ăn một bữa thật ngon nhé!"], ["🌇", "Hôm nay bạn đã làm tốt phần việc của mình. Hẹn gặp lại bạn!"],
             ["🧡", "Cảm ơn bạn. Hồ sơ gọn thêm, việc xong thêm đều nhờ tay bạn."], ["😊", "Thêm một ngày công xứng đáng. Đi đường cẩn thận nhé!"], ["🎉", "Hoàn thành ngày làm việc! Tự thưởng cho mình chút thư giãn nhé."],
             ["🤗", "Cả đội cảm ơn bạn. Nghỉ ngơi cho khoẻ, mai mình lại cùng làm!"]],
        RASOM: [["👏", "Xong phần việc rồi! Cảm ơn bạn đã làm thật gọn."], ["🍚", "Nghỉ tay thôi! Nhớ ăn uống đầy đủ để giữ sức nhé."], ["😊", "Cảm ơn bạn vì những gì đã làm trong ca này. Nghỉ ngơi nhé!"]],
        RADEM: [["🌙", "Muộn rồi, bạn vất vả quá. Về cẩn thận và ngủ một giấc thật ngon nhé!"], ["💤", "Cảm ơn bạn đã cố gắng đến giờ này. Nghỉ ngơi là việc quan trọng nhất lúc này!"], ["🛵", "Trời tối, đi chậm một chút nhé. Cảm ơn bạn vì ngày dài hôm nay!"]],
        CUOITUAN: [["🔥", "Cuối tuần mà bạn vẫn có mặt. Công ty thật lòng cảm ơn bạn!"], ["🌼", "Cảm ơn bạn đã dành ngày Chủ nhật cho công việc. Nhớ bù cho mình một buổi nghỉ nhé!"]]
    };
    // mốc chuỗi ngày: chỉ hiện ở đúng mốc / từ 3 ngày trở lên
    var MOC = [[60, "🏆", "Hai tháng bền bỉ. Bạn là tấm gương cho cả đội!"], [30, "🥇", "Một tháng đều đặn. Bạn là chỗ dựa vững chắc của cả đội!"], [21, "💎", "Ba tuần không nghỉ nhịp. Sự kiên trì của bạn thật đáng quý!"],
               [14, "🌟", "Hai tuần đều tay. Ai cũng thấy sự cố gắng của bạn!"], [7, "🔥", "Trọn bảy ngày liền. Phong độ tuyệt vời!"], [3, "✨", "Ba ngày liền rồi. Giữ nhịp này nhé!"]];
    function phut(g) { var m = /^(\d{1,2}):(\d{2})/.exec(g || ""); return m ? +m[1] * 60 + +m[2] : null; }
    function soNgay(s) { var p = String(s || "").slice(0, 10).split("-"); return p.length === 3 ? Math.floor(Date.UTC(+p[0], +p[1] - 1, +p[2]) / 864e5) : 0; }
    function bam(s) { var h = 0; s = String(s || ""); for (var i = 0; i < s.length; i++) h = (h * 31 + s.charCodeAt(i)) >>> 0; return h; }
    function laCn(s) { return ((soNgay(s) + 4) % 7) === 0; }   // 01/01/1970 là thứ Năm
    function nguoi(o) {
        o = o || {};
        var g = phut(o.gio), ca = phut(o.caBatDau); if (ca === null) ca = 480;
        var k = o.loai === "RA" ? (g !== null && (g >= 1200 || g < 240) ? "RADEM" : g !== null && g < 900 ? "RASOM" : "RA")
            : laCn(o.ngay) ? "CUOITUAN" : o.loai === "NGAY" ? "NGAY" : g === null ? "VAO" : g >= 1080 || g < 240 ? "DEM" : g >= 690 ? "CHIEU" : g > ca + 15 ? "MUON" : g <= ca - 15 ? "SOM" : "VAO";
        var ds = CAU[k], c = ds[(soNgay(o.ngay) + bam(o.ten)) % ds.length], ch = +o.chuoi || 0, phu = "";
        if (ch >= 3) {
            var moc = MOC.filter(function (m) { return m[0] === ch; })[0];
            phu = moc ? moc[1] + " " + ch + " ngày chấm công liên tiếp. " + moc[2] : "🔥 Bạn đã chấm công " + ch + " ngày liên tiếp.";
        }
        return { bt: c[0], chu: c[1], phu: phu };
    }
    function diem(ch, so) {
        ch = +ch || 0; if (ch < 3) return null;
        var m = MOC.filter(function (x) { return ch >= x[0]; })[0];
        var loi = ch >= 30 ? "Một điểm làm việc mẫu mực. Cảm ơn cả đội!" : ch >= 14 ? "Nề nếp tuyệt vời. Cả đội rất đáng tự hào!" : ch >= 7 ? "Cả tuần đều đặn. Cảm ơn mọi người đã nghiêm túc mỗi ngày!" : "Khởi đầu rất tốt. Cùng giữ nhịp nhé!";
        return { bt: m[1], nhan: "Chấm công đều " + ch + " ngày liền", chu: "Điểm này đã chấm công đều " + ch + " ngày liền" + (so > 1 ? ", hôm nay có " + so + " người" : "") + ". " + loi };
    }
    function chuoi(ds, homNay) {
        var co = {}, n = 0, d = soNgay(homNay), i; (ds || []).forEach(function (x) { co[soNgay(x)] = 1; });
        for (i = d; i > d - 120; i--) { if (co[i]) n++; else if (i !== d && (i + 4) % 7 !== 0) break; }
        return n;
    }
    w.SBDongVien = { nguoi: nguoi, diem: diem, chuoi: chuoi };
})(window);

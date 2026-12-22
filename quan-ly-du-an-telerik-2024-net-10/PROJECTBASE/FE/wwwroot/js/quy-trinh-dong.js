/* global $, kendo */
(function () {
    "use strict";
    document.querySelectorAll("#qtd, .qt-inline").forEach(init);
    function init(root) {
    if (root.dataset.ready) return;
    root.dataset.ready="1";
    const inline=root.classList.contains("qt-inline");
    const get = id => root.querySelector(inline?"[data-qt="+id+"]":"#qt-"+id);
    const task = root.dataset.viec === "1";
    const detail = get("detail"), form = get("form"), editor = get("edit"), msg = get("msg");
    const field = name => form.elements.namedItem(name);
    const mayAdd = root.dataset.them === "1", mayApprove = root.dataset.duyet === "1";
    const labels = { NHAP:"Nháp",CHO:"Chờ duyệt",TRA:"Trả lại",DUYET:"Duyệt",THU:"Chạy thử",
        GUI:"Gửi duyệt",TUCHOT:"Tự chốt",DOISOAT:"Đối soát giờ",PHANCONG:"Phân công lại",
        LAM:"Đang làm",THIEU:"Chờ phân công",XONG:"Hoàn thành",GIO:"Chờ đối soát giờ" };
    let data, rows = [], grid, busy = false;
    const ten = (list,id) => list.find(x => x.Id === id)?.Ten || id || "Mọi loại";
    function node(parent, tag, text, cls) {
        const n = document.createElement(tag);
        if (text != null) n.textContent = text;
        if (cls) n.className = cls;
        parent.append(n);
        return n;
    }
    function button(parent,label,act,primary) {
        const b = node(parent,"button",label,primary?"qt-primary":"");
        b.type = "button";
        b.onclick = () => run(act);
        return b;
    }
    function options(sel, list, first, id) {
        sel.replaceChildren(new Option(first,""));
        list.forEach(x => sel.add(new Option(x.Ten,x.Id)));
        if (id) sel.value = id;
    }
    function show(text, error=false) {
        msg.textContent = text;
        msg.classList.toggle("qt-error",error);
        if (error) msg.scrollIntoView({block:"center"});
    }
    async function run(fn) {
        if (busy) return;
        busy = true;
        root.setAttribute("aria-busy","true");
        try { await fn(); }
        catch (e) { show(e.message || "Chưa thực hiện được thao tác.",true); }
        finally { busy=false; root.removeAttribute("aria-busy"); }
    }
    async function api(action, values={}) {
        const response = await fetch(root.dataset.base + action, {
            method:"POST",credentials:"same-origin",
            headers:{"Content-Type":"application/json", RequestVerificationToken:(inline?get("token"):root.querySelector("[name=__RequestVerificationToken]")).value},
            body:JSON.stringify(values)
        });
        if (!response.ok || !response.headers.get("content-type")?.includes("json"))
            throw Error("Không nhận được kết quả. Tải lại trang và kiểm tra phiên đăng nhập.");
        const r = await response.json();
        if (!r.IsSuccess) throw Error(r.Message || "Không thể thực hiện yêu cầu.");
        return r.Data;
    }
    function displayTime(t) {
        if (!t) return "—";
        return t.slice(8,10)+"/"+t.slice(5,7)+"/"+t.slice(0,4)+" "+t.slice(11,16);
    }
    function latest(project,kind,now=false) {
        return data.DanhSach.filter(p=>p.DuAnId===project && (p.LoaiCongViecId||null)===(kind||null)
            && p.TrangThai==="DUYET" && (!now || p.HieuLuc<=data.HienTai))
            .sort((a,b)=>b.HieuLuc.localeCompare(a.HieuLuc))[0];
    }
    function status(p) {
        if (task || p.TrangThai!=="DUYET") return labels[p.TrangThai] || p.TrangThai;
        if (p.HieuLuc>data.HienTai) return "Chờ hiệu lực";
        return latest(p.DuAnId,p.LoaiCongViecId,true)?.Id!==p.Id ? "Lịch sử" : p.Khoa ? "Đã khóa" : "Đang áp dụng";
    }
    function route(p) {
        if (p.Khoa) return "Ngừng nhận việc mới";
        if (p.TuChot) return "Tự chốt nếu đủ quyền";
        return JSON.parse(p.CapJson).map(c=>c.Ten+" · "+ten(data.Nguoi,c.NguoiId)).join(" → ");
    }
    function filter() {
        const q=get("tim").value.trim().toLowerCase(), f=get("loc").value;
        const selected=rows.filter(r=>(!f || (f==="CAN"?!!r.ThaoTac:f==="GIO"?r.TrangThai==="GIO"||r.TrangThai?.includes("Chờ đối soát giờ")||r.ThaoTac?.includes("DOISOAT"):r.TrangThai===f))
            && [r.TieuDe,r.Ma,r.PhamVi,r.NguoiNhan,r.TinhTrang].join(" ").toLowerCase().includes(q));
        grid.dataSource.data(selected);
        grid.dataSource.page(1);
        show(selected.length+" / "+rows.length+(task?" công việc":" phiên bản"));
    }
    async function load(id) {
        if(inline) {
            const taskId=root.dataset.id;
            show("");
            if(taskId) {
                const p=await api("ChiTiet",{Id:taskId});
                root.hidden=!p;
                root.dataset.linked=p?"1":"0";
                const legacy=root.closest("#qvGoc")?.querySelector("#qvCho");
                if(legacy?.querySelector("[data-qv=duyetht]")) legacy.hidden=!!p;
                if(p) inspect(item(p));
            } else {
                const list=(await api("DanhSach")).filter(p=>p.ThaoTac);
                const box=get("list");
                box.replaceChildren();
                detail.hidden=true;
                node(box,"strong","Cần tôi xử lý ("+list.length+")");
                list.forEach(p=>button(box,p.TenCongViec+" · "+status(p)+" · Cấp "+p.Cap,
                    async()=>{const current=await api("ChiTiet",{Id:p.Id}); if(current) inspect(item(current));else await load();}));
                const current=list.find(p=>p.Id===id);
                if(current) inspect(item(current));
            }
            return;
        }
        const value = await api(task?"DanhSach":"GetList");
        data = value;
        if (!task) get("donvi").textContent = value.DonVi || "QUẢN TRỊ";
        rows = (task?value:value.DanhSach).map(p=>({
            ...p, TieuDe:task ? p.TenCongViec : p.Ten,
            PhamVi:task ? p.NguoiNhan : ten(value.DuAn,p.DuAnId)+" · "+ten(value.Loai,p.LoaiCongViecId),
            Ban:p.Ma+" · V"+p.PhienBan, TinhTrang:status(p),
            Moc: task?"Lượt "+p.Luot+" · Cấp "+p.Cap:displayTime(p.HieuLuc)
        }));
        detail.hidden = true;
        if (editor) editor.hidden = true;
        filter();
        const row=rows.find(r=>r.Id===id);
        if (row) inspect(row);
    }
    function item(p) {
        return {...p,TieuDe:p.TenCongViec,Ban:p.Ma+" · V"+p.PhienBan,PhamVi:p.NguoiNhan,
            TinhTrang:status(p),Moc:"Lượt "+p.Luot+" · Cấp "+p.Cap};
    }
    function inspect(r) {
        detail.replaceChildren();
        detail.hidden=false;
        if (editor) editor.hidden=true;
        node(detail,"h2",r.TieuDe+" · "+r.Ban);
        node(detail,"p",[r.PhamVi,r.TinhTrang,r.Moc].join(" · "));
        if (task) work(r);
        else review(r);
        if(!root.dataset.id) detail.scrollIntoView({block:"nearest"});
    }
    function review(r) {
        node(detail,"p","Người lập: "+ten(data.Nguoi,r.NguoiTao)+" · "+displayTime(r.NgayTao));
        node(detail,"p","Lý do: "+(r.LyDo||"—"));
        const old = data.DanhSach.find(p=>p.Id===r.GocId);
        if (old) node(detail,"p","Trước · "+old.Ma+" V"+old.PhienBan+" · "+route(old));
        node(detail,"p","Bản này · "+route(r));
        node(detail,"p",r.DangXuLy+" việc đang xử lý · "+r.DaDong+" việc đã đóng");
        const logs=data.NhatKy.filter(n=>n.PhienBanId===r.Id);
        const own=r.NguoiTao===data.Toi;
        let reason;
        if (mayApprove && !own && r.TrangThai==="CHO") {
            reason=node(node(detail,"label","Lý do phê duyệt hoặc trả lại"),"textarea");
            reason.maxLength=1000;
            reason.required=true;
        }
        const tools=node(detail,"div",null,"qt-tools");
        if (mayAdd) button(tools,r.TrangThai==="DUYET"?"Sao chép / khôi phục":"Sửa thành bản mới",()=>edit(r));
        function command(name,key) {
            button(tools,labels[key],async ()=>{
                if (reason && !reason.value.trim()) throw Error("Nhập lý do trước khi xác nhận.");
                const result=await api(name,{Id:r.Id,LyDo:reason?.value.trim()});
                await load(r.Id);
                show(labels[key]+": "+result);
                msg.scrollIntoView({block:"nearest"});
            },key!=="TRA");
        }
        if (mayAdd && own && r.TrangThai==="NHAP") {
            command("ChayThu","THU");
            if (logs.some(n=>n.Lenh==="THU")) command("Gui","GUI");
        }
        if (reason) { command("Duyet","DUYET");command("Tra","TRA"); }
        node(detail,"h3","Lịch sử phiên bản");
        logs.forEach(n=>node(detail,"p",displayTime(n.ThoiDiem)+" · "+ten(data.Nguoi,n.NguoiId)
            +" · "+(labels[n.Lenh]||n.Lenh)+"\n"+n.ChiTiet,"qt-log"));
    }
    function themCap(c={}) {
        const parent = get("cap");
        const row=node(parent,"div",null,"qt-row");
        const role=node(row,"input");
        role.placeholder="Tên cấp duyệt"; role.maxLength=150; role.value=c.Ten||"";
        role.setAttribute("aria-label","Tên cấp duyệt");
        const who=node(row,"select");
        who.setAttribute("aria-label","Người duyệt");
        options(who,data.NguoiDuyet,"Chọn người duyệt",c.NguoiId);
        button(row,"↑",()=>{ if(row.previousElementSibling) parent.insertBefore(row,row.previousElementSibling); });
        button(row,"↓",()=>{ if(row.nextElementSibling) parent.insertBefore(row.nextElementSibling,row); });
        button(row,"Xóa cấp",()=>row.remove());
    }
    function source() {
        const old=latest(field("DuAnId").value,field("LoaiCongViecId").value);
        get("goc").textContent=old?"Bản gần nhất: "+old.Ma+" V"+old.PhienBan+" · "+route(old):"Phạm vi mới";
        return old?.Id || null;
    }
    function edit(p) {
        editor.hidden=false;
        detail.hidden=true;
        form.reset();
        options(field("DuAnId"),data.DuAn,"Chọn dự án",p?.DuAnId);
        options(field("LoaiCongViecId"),data.Loai,"Mọi loại",p?.LoaiCongViecId);
        field("Ma").value=p?.Ma||"";
        field("Ten").value=p?.Ten||"";
        field("HieuLuc").value=data.HienTai.slice(0,16);
        field("CheDo").value=p?.Khoa?"KHOA":p?.TuChot?"TU":"CAP";
        get("tuyen").hidden=field("CheDo").value!=="CAP";
        get("cap").replaceChildren();
        const levels=p?JSON.parse(p.CapJson):[];
        if(levels.length) levels.forEach(themCap);
        else themCap();
        source();
        editor.scrollIntoView({block:"start"});
    }
    async function save() {
        const mode=field("CheDo").value;
        const levels=mode==="CAP"?Array.from(get("cap").children,row=>({
            Ten:row.querySelector("input").value.trim(),NguoiId:row.querySelector("select").value
        })):[];
        if (mode==="CAP" && (!levels.length || levels.some(c=>!c.Ten||!c.NguoiId)))
            throw Error("Mỗi cấp cần có tên và người duyệt.");
        const r=await api("Post",{
            DuAnId:field("DuAnId").value,LoaiCongViecId:field("LoaiCongViecId").value||null,GocId:source(),
            Ma:field("Ma").value.trim(),Ten:field("Ten").value.trim(),HieuLuc:field("HieuLuc").value,
            Khoa:mode==="KHOA",TuChot:mode==="TU",Cap:levels,LyDo:field("LyDo").value.trim()
        });
        await load(r.Id);
        show("Đã lưu bản nháp V"+r.PhienBan+". Chạy thử trước khi gửi duyệt.");
    }
    function uuid() {
        const a=crypto.getRandomValues(new Uint8Array(16));
        a[6]=(a[6]&15)|64; a[8]=(a[8]&63)|128;
        const h=Array.from(a,x=>x.toString(16).padStart(2,"0")).join("");
        return [h.slice(0,8),h.slice(8,12),h.slice(12,16),h.slice(16,20),h.slice(20)].join("-");
    }
    function work(r) {
        const cmds=(r.ThaoTac||"").split(",").map(x=>x.trim()).filter(x=>labels[x]);
        if (cmds.length) {
            const notes=node(node(detail,"label","Kết quả thực hiện hoặc lý do xử lý"),"textarea");
            notes.rows=3;notes.maxLength=2000;
            let hours,person;
            if(cmds.includes("DUYET")) {
                hours=node(node(detail,"label","Số giờ duyệt"),"input");
                hours.type="number";hours.step="0.01";hours.min="0";hours.max="24";hours.required=!inline;
                if(inline) hours.setAttribute("form","qt-independent-hours");
            }
            if(cmds.includes("PHANCONG")) {
                person=node(node(detail,"label","Người nhận thay thế"),"select");
                api("GetNguoi").then(ds=>options(person,ds,"Chọn người nhận",null)).catch(e=>show(e.message,true));
            }
            const tools=node(detail,"div",null,"qt-tools");
            let previous="",requestId;
            cmds.forEach(cmd=>button(tools,labels[cmd],async ()=>{
                const note=notes.value.trim();
                if(["GUI","TUCHOT","TRA","PHANCONG"].includes(cmd)&&!note) throw Error("Nhập kết quả thực hiện hoặc lý do xử lý.");
                if(cmd==="DUYET"&&!hours.value) throw Error("Nhập số giờ duyệt.");
                if(cmd==="DUYET"&&!hours.reportValidity()) return;
                if(cmd==="PHANCONG"&&!person.value) throw Error("Chọn người nhận thay thế.");
                const req={Id:r.Id,Revision:r.Revision,Lenh:cmd,NoiDung:note,
                    NguoiId:cmd==="PHANCONG"?person.value:null,SoGio:cmd==="DUYET"?Number(hours.value):0};
                const str=JSON.stringify(req);
                if(previous!==str){ previous=str; requestId=uuid(); }
                req.YeuCauId=requestId;
                const result=await api("XuLy",req);
                detail.replaceChildren();
                try { await load(r.Id); }
                catch(e) { throw Error("Đã lưu. Chưa tải lại được trạng thái. "+e.message); }
                show(result||"Đã cập nhật thành công.");
                if(inline) $(document).trigger("sb:qlcvDaLuu",[{id:r.Id}]);
                msg.scrollIntoView({block:"nearest"});
            },cmd!=="TRA"));
        }
        node(detail,"h3","Lịch sử xử lý");
        node(detail,"p",r.LichSu || "Chưa có thao tác.","qt-log");
    }
    $(function(){
        if(inline) {
            get("tai").onclick=()=>run(()=>load());
            run(()=>load());
            return;
        }
        grid=$(get("grid")).kendoGrid({
            dataSource:{data:[],pageSize:12},pageable:true,sortable:true,scrollable:true,
            noRecords:{template:"Chưa có dữ liệu phù hợp."},
            columns:[
                {field:"TieuDe",width:230,title:task?"Công việc":"Quy trình",template:r=>'<button type="button" class="qt-link">'+kendo.htmlEncode(r.TieuDe||"Xem")+'</button>'},
                {field:"Ban",width:140,title:"Phiên bản"},{field:"PhamVi",width:240,title:task?"Người nhận":"Phạm vi"},
                {field:"TinhTrang",width:160,title:"Trạng thái"},{field:"Moc",width:185,title:task?"Tiến độ":"Hiệu lực từ"}
            ]
        }).data("kendoGrid");
        $(get("grid")).on("click","tbody tr[data-uid]",function(){if(!busy) inspect(grid.dataItem(this));});
        get("tim").oninput=filter;
        get("loc").onchange=filter;
        get("tai").onclick=()=>run(()=>load());
        if (form && mayAdd) {
            get("tao").onclick=()=>run(()=>edit());
            field("DuAnId").onchange=field("LoaiCongViecId").onchange=source;
            field("CheDo").onchange=()=>get("tuyen").hidden=field("CheDo").value!=="CAP";
            get("themcap").onclick=()=>themCap();
            get("huy").onclick=()=>editor.hidden=true;
            form.onsubmit=e=>{ e.preventDefault();run(save); };
        }
        run(()=>load());
    });
    }
})();

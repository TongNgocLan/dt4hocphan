let ds_hoc_phan_dt = [];
let ds_giang_vien_dt = [];
let ds_lop_dt_cache = [];
let ds_duyet_diem_cache = [];
let tu_khoa_dao_tao = "";
let lop_cho_xoa_id = null;

function nhan_trang_thai_lop_tv(trang_thai) {
    if (trang_thai === "MO_DANG_KY") return { text: "Đang mở ĐK", cls: "bg-emerald-100 text-emerald-700" };
    if (trang_thai === "DANG_HOC") return { text: "Đang học", cls: "bg-blue-100 text-[#1e3a8a]" };
    if (trang_thai === "DA_HUY") return { text: "Đã hủy", cls: "bg-red-100 text-red-700" };
    return { text: "Đã khóa", cls: "bg-slate-200 text-slate-700" };
}

function nhan_trang_thai_duyet_tv(trang_thai) {
    if (trang_thai === "DA_DUYET") return { text: "Đã duyệt", cls: "bg-emerald-100 text-emerald-700" };
    if (trang_thai === "TU_CHOI") return { text: "Từ chối", cls: "bg-red-100 text-red-700" };
    return { text: "Chờ duyệt", cls: "bg-amber-100 text-amber-800" };
}

function goi_y_ma_lop_moi() {
    const o_hp = document.getElementById("lop_hoc_phan_hp_id");
    const o_ma = document.getElementById("lop_ma");
    const o_hk_topbar = document.getElementById("chon_hoc_ky_topbar");
    if (!o_hp || !o_ma || !o_hp.value) return;

    const hp = ds_hoc_phan_dt.find((x) => Number(x.id) === Number(o_hp.value));
    if (!hp) return;

    const nhan_hk = o_hk_topbar && o_hk_topbar.selectedOptions.length ? o_hk_topbar.selectedOptions[0].textContent : "";
    const khop_hk = nhan_hk.match(/HK(\d)\s*·\s*(\d{4})-(\d{4})/);
    const ma_hk = khop_hk ? `${khop_hk[2]}_${khop_hk[3]}_HK${khop_hk[1]}` : "HK";
    o_ma.value = `LHP_${ma_hk}_${hp.ma_hoc_phan}_N1`;
}

function ap_dung_ca_hoc_nhanh() {
    const o_ca = document.getElementById("lh_ca_hoc");
    const o_bd = document.getElementById("lh_tiet_bd");
    const o_kt = document.getElementById("lh_tiet_kt");
    if (!o_ca || !o_bd || !o_kt) return;
    if (o_ca.value === "tu_chon") return;
    const [bd, kt] = o_ca.value.split("-");
    o_bd.value = bd;
    o_kt.value = kt;
}

function goi_y_buoi_tiep_theo() {
    const o_lop = document.getElementById("lh_lop_hoc_phan_id");
    const o_buoi = document.getElementById("lh_buoi");
    if (!o_lop || !o_buoi) return;
    const lop = ds_lop_dt_cache.find((x) => Number(x.lop_hoc_phan_id) === Number(o_lop.value));
    if (!lop) return;
    const max_buoi = (lop.ds_buoi_hoc || []).reduce((m, b) => Math.max(m, Number(b.thu_tu_buoi || 1)), 0);
    o_buoi.value = String(max_buoi + 1);
}

function chon_lop_de_xep_lich(lop_id) {
    const o_lop = document.getElementById("lh_lop_hoc_phan_id");
    const form = document.getElementById("form_xep_lich_hoc");
    if (!o_lop) return;
    o_lop.value = String(lop_id);
    goi_y_buoi_tiep_theo();
    if (form) form.scrollIntoView({ behavior: "smooth", block: "center" });
}

function mo_modal_sua_lop(lop_id) {
    const lop = ds_lop_dt_cache.find((x) => x.lop_hoc_phan_id === lop_id);
    const modal = document.getElementById("modal_sua_lop_hoc_phan");
    if (!lop || !modal) return;

    const o_hp = document.getElementById("sua_lop_hp_id");
    const o_gv = document.getElementById("sua_lop_gv_id");
    if (o_hp && !o_hp.options.length) {
        o_hp.innerHTML = ds_hoc_phan_dt
            .map((h) => `<option value="${h.id}">${escape_html(h.ma_hoc_phan)} - ${escape_html(h.ten_hoc_phan)}</option>`)
            .join("");
    }
    if (o_gv && !o_gv.options.length) {
        o_gv.innerHTML = ds_giang_vien_dt
            .map((g) => `<option value="${g.id}">${escape_html(g.ma_giang_vien)} - ${escape_html(g.tai_khoan__ho_ten)}</option>`)
            .join("");
    }

    document.getElementById("sua_lop_id").value = String(lop.lop_hoc_phan_id);
    document.getElementById("sua_lop_ma").value = lop.ma_lop_hoc_phan;
    if (o_hp) o_hp.value = String(lop.hoc_phan_id);
    if (o_gv) o_gv.value = String(lop.giang_vien_id);
    document.getElementById("sua_lop_si_so").value = String(lop.si_so_toi_da);
    document.getElementById("sua_lop_trang_thai").value = lop.trang_thai_lop;
    modal.classList.remove("hidden");
}

function dong_modal_sua_lop() {
    const modal = document.getElementById("modal_sua_lop_hoc_phan");
    if (modal) modal.classList.add("hidden");
}

function mo_modal_xoa_lop(lop_id) {
    const lop = ds_lop_dt_cache.find((x) => x.lop_hoc_phan_id === lop_id);
    const modal = document.getElementById("modal_xoa_lop_hoc_phan");
    if (!lop || !modal) return;
    lop_cho_xoa_id = lop_id;
    document.getElementById("noi_dung_xoa_lop").textContent = `Bạn có chắc chắn muốn xóa lớp ${lop.ma_lop_hoc_phan} (${lop.ten_hoc_phan})? Lịch học gắn với lớp này cũng sẽ bị xóa.`;
    modal.classList.remove("hidden");
}

function dong_modal_xoa_lop() {
    const modal = document.getElementById("modal_xoa_lop_hoc_phan");
    if (modal) modal.classList.add("hidden");
    lop_cho_xoa_id = null;
}

async function tai_danh_muc_dao_tao() {
    const o_khoa = document.getElementById("hp_khoa_id");
    if (o_khoa && !o_khoa.options.length) {
        const ds_khoa = await goi_api("/api/khoa/");
        o_khoa.innerHTML = (ds_khoa || []).map((k) => `<option value="${k.id}">${escape_html(k.ten_khoa)}</option>`).join("");
    }

    const o_lop_hp = document.getElementById("lop_hoc_phan_hp_id");
    if (o_lop_hp || document.getElementById("modal_sua_lop_hoc_phan")) {
        ds_hoc_phan_dt = (await goi_api(`/api/hoc-phan/?tu_khoa=${encodeURIComponent(tu_khoa_dao_tao)}`)) || [];
        if (o_lop_hp) {
            o_lop_hp.innerHTML = ds_hoc_phan_dt
                .map((h) => `<option value="${h.id}">${escape_html(h.ma_hoc_phan)} - ${escape_html(h.ten_hoc_phan)} (${h.so_tin_chi} TC)</option>`)
                .join("");
            goi_y_ma_lop_moi();
        }
    }

    const o_gv = document.getElementById("lop_giang_vien_id");
    if (o_gv || document.getElementById("modal_sua_lop_hoc_phan")) {
        ds_giang_vien_dt = (await goi_api("/api/giang-vien/")) || [];
        if (o_gv && !o_gv.options.length) {
            o_gv.innerHTML = ds_giang_vien_dt
                .map((g) => `<option value="${g.id}">${escape_html(g.ma_giang_vien)} - ${escape_html(g.tai_khoan__ho_ten)}</option>`)
                .join("");
        }
    }

    const o_phong = document.getElementById("lh_phong_hoc_id");
    if (o_phong && !o_phong.options.length) {
        const ds_p = await goi_api("/api/phong-hoc/");
        o_phong.innerHTML = (ds_p || []).map((p) => `<option value="${p.id}">${escape_html(p.ma_phong)} (${escape_html(p.toa_nha)}, ${p.suc_chua} chỗ)</option>`).join("");
    }
}

async function tai_bang_hoc_phan_dt() {
    const tbody = document.getElementById("bang_dt_hoc_phan_body");
    if (!tbody) return;
    ds_hoc_phan_dt = (await goi_api(`/api/hoc-phan/?tu_khoa=${encodeURIComponent(tu_khoa_dao_tao)}`)) || [];
    tbody.innerHTML = ds_hoc_phan_dt
        .map(
            (h) => `
            <tr class="border-b border-slate-100 hover:bg-slate-50">
                <td class="py-2.5 px-3 text-xs font-semibold text-[#1e3a8a]">${escape_html(h.ma_hoc_phan)}</td>
                <td class="py-2.5 px-3 text-xs font-medium text-slate-800">${escape_html(h.ten_hoc_phan)}</td>
                <td class="py-2.5 px-3 text-xs text-slate-600">${escape_html(h.khoa__ten_khoa)}</td>
                <td class="py-2.5 px-3 text-xs text-center">${h.so_tin_chi}</td>
                <td class="py-2.5 px-3 text-xs text-center">${h.so_tiet_ly_thuyet} / ${h.so_tiet_thuc_hanh}</td>
                <td class="py-2.5 px-3 text-xs text-right">
                    <button type="button" onclick="bat_tat_hoc_phan(${h.id}, ${!h.dang_ap_dung})" class="px-2.5 py-1 rounded-full text-[11px] font-semibold ${h.dang_ap_dung ? "bg-emerald-100 text-emerald-700" : "bg-slate-200 text-slate-600"}">
                        ${h.dang_ap_dung ? "Đang áp dụng" : "Tạm ngưng"}
                    </button>
                </td>
            </tr>
        `
        )
        .join("");
}

async function bat_tat_hoc_phan(hoc_phan_id, dang_ap_dung) {
    try {
        await goi_api(`/api/hoc-phan/${hoc_phan_id}/`, {
            method: "PATCH",
            body: JSON.stringify({ dang_ap_dung }),
        });
        hien_thong_bao("Đã cập nhật trạng thái học phần.");
        await tai_bang_hoc_phan_dt();
    } catch (loi) {
        hien_thong_bao(loi.message, "loi", loi.ma_loi);
    }
}

function ve_bang_lop_dt() {
    const bang_lop = document.getElementById("bang_dt_lop_body");
    if (!bang_lop) return;

    const tk = ((document.getElementById("loc_dt_tu_khoa_lop") || {}).value || "").trim().toLowerCase();
    const tt = (document.getElementById("loc_dt_trang_thai_lop") || {}).value || "";
    const lich_loc = (document.getElementById("loc_dt_chua_xep_lich") || {}).value || "";

    let ds = ds_lop_dt_cache.slice();
    if (tk) {
        ds = ds.filter(
            (l) =>
                (l.ma_lop_hoc_phan || "").toLowerCase().includes(tk) ||
                (l.ma_hoc_phan || "").toLowerCase().includes(tk) ||
                (l.ten_hoc_phan || "").toLowerCase().includes(tk) ||
                (l.ten_giang_vien || "").toLowerCase().includes(tk)
        );
    }
    if (tt) ds = ds.filter((l) => l.trang_thai_lop === tt);
    if (lich_loc === "DA_XEP") ds = ds.filter((l) => (l.ds_buoi_hoc || []).length > 0);
    else if (lich_loc === "CHUA_XEP") ds = ds.filter((l) => !(l.ds_buoi_hoc || []).length);

    const tom_tat = document.getElementById("tom_tat_lop_mo_dt");
    if (tom_tat) tom_tat.textContent = `Hiển thị ${ds.length} / ${ds_lop_dt_cache.length} lớp học phần`;

    if (!ds.length) {
        bang_lop.innerHTML = `<tr><td colspan="7" class="py-8 text-center text-sm text-slate-400">Không có lớp học phần phù hợp.</td></tr>`;
        return;
    }

    bang_lop.innerHTML = ds
        .map((l) => {
            const tt_ui = nhan_trang_thai_lop_tv(l.trang_thai_lop);
            const buoi_html = (l.ds_buoi_hoc || []).length
                ? (l.ds_buoi_hoc || [])
                      .map(
                          (b) => `
                          <div class="inline-flex items-center gap-1.5 px-2 py-0.5 rounded-md bg-slate-100 text-[11px] text-slate-700 mr-1 mb-1">
                              <span>B${b.thu_tu_buoi || 1}: ${b.thu === 8 ? "CN" : "T" + b.thu} (t${b.tiet_bd}-${b.tiet_kt}) · ${escape_html(b.phong)}</span>
                              <button type="button" onclick="xoa_buoi_hoc_dt(${b.id})" title="Xóa buổi học này" class="text-red-500 hover:text-red-700 font-bold">✕</button>
                          </div>`
                      )
                      .join("")
                : `<span class="text-[11px] text-amber-700 bg-amber-50 px-2 py-0.5 rounded">Chưa xếp lịch</span>`;

            const nut_trang_thai =
                l.trang_thai_lop === "MO_DANG_KY"
                    ? `<button type="button" onclick="doi_trang_thai_lop_dt(${l.lop_hoc_phan_id}, 'DA_KHOA')" class="px-2 py-1 rounded-lg border border-slate-200 text-[11px] font-semibold text-slate-600 hover:bg-slate-100">Khóa</button>`
                    : `<button type="button" onclick="doi_trang_thai_lop_dt(${l.lop_hoc_phan_id}, 'MO_DANG_KY')" class="px-2 py-1 rounded-lg border border-blue-200 text-[11px] font-semibold text-[#1e3a8a] hover:bg-blue-50">Mở</button>`;

            return `
                <tr class="border-b border-slate-100 hover:bg-slate-50">
                    <td class="py-2.5 px-3 text-xs font-semibold text-[#1e3a8a]">${escape_html(l.ma_lop_hoc_phan)}</td>
                    <td class="py-2.5 px-3 text-xs text-slate-800">
                        <div class="font-medium">${escape_html(l.ten_hoc_phan)}</div>
                        <div class="text-[11px] text-slate-400">${escape_html(l.ma_hoc_phan)} · ${l.so_tin_chi} TC</div>
                    </td>
                    <td class="py-2.5 px-3 text-xs text-slate-600">${escape_html(l.ten_giang_vien)}</td>
                    <td class="py-2.5 px-3 text-xs">${buoi_html}</td>
                    <td class="py-2.5 px-3 text-xs text-center font-medium">${l.so_da_dang_ky}/${l.si_so_toi_da}</td>
                    <td class="py-2.5 px-3 text-xs">
                        <span class="px-2.5 py-0.5 rounded-full text-[11px] font-semibold ${tt_ui.cls}">${tt_ui.text}</span>
                    </td>
                    <td class="py-2.5 px-3 text-xs text-right whitespace-nowrap space-x-1">
                        <button type="button" onclick="chon_lop_de_xep_lich(${l.lop_hoc_phan_id})" class="px-2 py-1 rounded-lg bg-orange-50 border border-orange-200 text-[11px] font-semibold text-orange-700 hover:bg-orange-100">+ Lịch</button>
                        <button type="button" onclick="mo_modal_sua_lop(${l.lop_hoc_phan_id})" class="px-2 py-1 rounded-lg border border-blue-200 bg-blue-50 text-[11px] font-semibold text-[#1e3a8a] hover:bg-blue-100">Sửa</button>
                        ${nut_trang_thai}
                        <button type="button" onclick="mo_modal_xoa_lop(${l.lop_hoc_phan_id})" class="px-2 py-1 rounded-lg border border-red-200 bg-red-50 text-[11px] font-semibold text-red-700 hover:bg-red-100">Xóa</button>
                    </td>
                </tr>
            `;
        })
        .join("");
}

async function tai_lop_va_hoc_ky_dt() {
    const bang_hk = document.getElementById("bang_dt_hoc_ky_body");
    const bang_lop = document.getElementById("bang_dt_lop_body");
    const o_chon_lop_lich = document.getElementById("lh_lop_hoc_phan_id");
    const o_loc_duyet_lop = document.getElementById("loc_duyet_lop_id");

    if (bang_hk) {
        const ds_hk = (await goi_api("/api/hoc-ky/")) || [];
        bang_hk.innerHTML = ds_hk
            .map(
                (hk) => `
                <tr class="border-b border-slate-100 hover:bg-slate-50">
                    <td class="py-2.5 px-3 text-xs font-semibold text-[#1e3a8a]">${escape_html(hk.ma_hoc_ky)}</td>
                    <td class="py-2.5 px-3 text-xs text-slate-700">${escape_html(hk.ten_hoc_ky)}</td>
                    <td class="py-2.5 px-3 text-xs text-center">${hk.so_tin_chi_toi_da}</td>
                    <td class="py-2.5 px-3 text-xs">
                        <span class="px-2.5 py-0.5 rounded-full text-[11px] font-semibold ${hk.dang_mo_dang_ky ? "nhan_cam" : "bg-slate-200 text-slate-700"}">
                            ${hk.dang_mo_dang_ky ? "Đang mở đăng ký" : "Đã đóng"}
                        </span>
                    </td>
                    <td class="py-2.5 px-3 text-xs text-right">
                        <button type="button" onclick="bat_tat_cong_hoc_ky(${hk.id}, ${!hk.dang_mo_dang_ky})"
                            class="px-3 py-1 rounded-lg text-[11px] font-semibold border transition ${hk.dang_mo_dang_ky ? "border-slate-300 text-slate-700 hover:bg-slate-100" : "border-[#1e3a8a] text-[#1e3a8a] bg-blue-50 hover:bg-blue-100"}">
                            ${hk.dang_mo_dang_ky ? "Đóng cổng ĐK" : "Mở cổng ĐK"}
                        </button>
                    </td>
                </tr>
            `
            )
            .join("");
    }

    const hoc_ky_id = lay_hoc_ky_dang_chon();
    ds_lop_dt_cache = (await goi_api(`/api/lop-hoc-phan/?hoc_ky_id=${hoc_ky_id || ""}&tu_khoa=${encodeURIComponent(tu_khoa_dao_tao)}`)) || [];

    if (o_chon_lop_lich) {
        const gt_cu = o_chon_lop_lich.value;
        o_chon_lop_lich.innerHTML = ds_lop_dt_cache
            .map((l) => `<option value="${l.lop_hoc_phan_id}">${escape_html(l.ma_lop_hoc_phan)} - ${escape_html(l.ten_hoc_phan)}</option>`)
            .join("");
        if (gt_cu && ds_lop_dt_cache.some((l) => String(l.lop_hoc_phan_id) === gt_cu)) {
            o_chon_lop_lich.value = gt_cu;
        }
        goi_y_buoi_tiep_theo();
    }

    if (o_loc_duyet_lop) {
        const gt_cu = o_loc_duyet_lop.value;
        o_loc_duyet_lop.innerHTML =
            `<option value="">Tất cả lớp trong kỳ</option>` +
            ds_lop_dt_cache
                .map((l) => `<option value="${l.lop_hoc_phan_id}">${escape_html(l.ma_lop_hoc_phan)} - ${escape_html(l.ten_hoc_phan)}</option>`)
                .join("");
        if (gt_cu && ds_lop_dt_cache.some((l) => String(l.lop_hoc_phan_id) === gt_cu)) {
            o_loc_duyet_lop.value = gt_cu;
        }
        await tai_danh_sach_duyet_diem_dt();
    }

    if (bang_lop) ve_bang_lop_dt();
    goi_y_ma_lop_moi();
}

async function tai_danh_sach_duyet_diem_dt() {
    const tbody = document.getElementById("bang_dt_duyet_diem_body");
    if (!tbody) return;

    const hoc_ky_id = lay_hoc_ky_dang_chon();
    const lop_id = (document.getElementById("loc_duyet_lop_id") || {}).value || "";
    const tt = (document.getElementById("loc_duyet_trang_thai") || {}).value || "";

    const tham_so = new URLSearchParams();
    if (hoc_ky_id) tham_so.set("hoc_ky_id", String(hoc_ky_id));
    if (lop_id) tham_so.set("lop_hoc_phan_id", lop_id);
    if (tt) tham_so.set("trang_thai_duyet", tt);
    else tham_so.set("trang_thai_duyet", "");

    ds_duyet_diem_cache = (await goi_api(`/api/dao-tao/duyet-diem/?${tham_so.toString()}`)) || [];

    const tom_tat = document.getElementById("tom_tat_duyet_diem");
    const so_cho = ds_duyet_diem_cache.filter((x) => x.trang_thai_duyet === "CHO_DUYET").length;
    if (tom_tat) tom_tat.textContent = `${ds_duyet_diem_cache.length} bản ghi (${so_cho} chờ duyệt)`;

    const nut_all = document.getElementById("nut_duyet_tat_ca");
    if (nut_all) nut_all.disabled = so_cho === 0;

    if (!ds_duyet_diem_cache.length) {
        tbody.innerHTML = `<tr><td colspan="9" class="py-8 text-center text-sm text-slate-400">Không có bản ghi điểm phù hợp điều kiện lọc.</td></tr>`;
        return;
    }

    tbody.innerHTML = ds_duyet_diem_cache
        .map((r) => {
            const tt_ui = nhan_trang_thai_duyet_tv(r.trang_thai_duyet);
            const hanh_dong =
                r.trang_thai_duyet === "DA_DUYET"
                    ? `<span class="text-[11px] text-slate-400">${escape_html(r.ten_nguoi_duyet || "Đã duyệt")}</span>`
                    : `
                        <button type="button" onclick="xu_ly_duyet_diem_dt(${r.ket_qua_id}, 'DA_DUYET')" class="nut_chinh px-2.5 py-1 rounded text-[11px] font-semibold">Duyệt</button>
                        <button type="button" onclick="xu_ly_duyet_diem_dt(${r.ket_qua_id}, 'TU_CHOI')" class="px-2.5 py-1 rounded border border-red-200 bg-red-50 text-red-700 text-[11px] font-semibold hover:bg-red-100">Từ chối</button>
                    `;
            return `
                <tr class="border-b border-slate-100 hover:bg-slate-50">
                    <td class="py-2.5 px-3 text-xs">
                        <div class="font-semibold text-[#1e3a8a]">${escape_html(r.ma_lop_hoc_phan)}</div>
                        <div class="text-[11px] text-slate-500">${escape_html(r.ten_hoc_phan)} · GV: ${escape_html(r.ten_nguoi_nhap || r.ten_giang_vien)}</div>
                    </td>
                    <td class="py-2.5 px-3 text-xs font-semibold text-[#0f2557]">${escape_html(r.ma_sinh_vien)}</td>
                    <td class="py-2.5 px-3 text-xs text-slate-800">${escape_html(r.ho_ten)}</td>
                    <td class="py-2.5 px-3 text-xs text-center">${r.diem_chuyen_can.toFixed(2)}</td>
                    <td class="py-2.5 px-3 text-xs text-center">${r.diem_giua_ky.toFixed(2)}</td>
                    <td class="py-2.5 px-3 text-xs text-center">${r.diem_cuoi_ky.toFixed(2)}</td>
                    <td class="py-2.5 px-3 text-xs text-center font-semibold">${r.diem_tong_ket.toFixed(2)} (${escape_html(r.diem_chu)})</td>
                    <td class="py-2.5 px-3 text-xs text-center">
                        <span class="px-2.5 py-0.5 rounded-full text-[11px] font-semibold ${tt_ui.cls}">${tt_ui.text}</span>
                    </td>
                    <td class="py-2.5 px-3 text-xs text-right whitespace-nowrap space-x-1">${hanh_dong}</td>
                </tr>
            `;
        })
        .join("");
}

async function xu_ly_duyet_diem_dt(ket_qua_id, hanh_dong) {
    try {
        await goi_api("/api/dao-tao/duyet-diem/", {
            method: "POST",
            body: JSON.stringify({ ket_qua_id, hanh_dong }),
        });
        hien_thong_bao(hanh_dong === "DA_DUYET" ? "Đã duyệt điểm vào cơ sở dữ liệu." : "Đã từ chối bảng điểm.");
        await tai_danh_sach_duyet_diem_dt();
    } catch (loi) {
        mo_popup_loi_nghiep_vu("Không thể duyệt điểm", loi.message, loi.ma_loi);
    }
}

async function duyet_tat_ca_cho_duyet() {
    const ds_id = ds_duyet_diem_cache.filter((x) => x.trang_thai_duyet === "CHO_DUYET").map((x) => x.ket_qua_id);
    if (!ds_id.length) {
        hien_thong_bao("Không có bản ghi nào đang chờ duyệt.", "loi");
        return;
    }
    try {
        const kq = await goi_api("/api/dao-tao/duyet-diem/", {
            method: "POST",
            body: JSON.stringify({ ds_ket_qua_id: ds_id, hanh_dong: "DA_DUYET" }),
        });
        hien_thong_bao(`Đã duyệt thành công ${kq.so_ban_ghi} bản ghi điểm vào cơ sở dữ liệu.`);
        await tai_danh_sach_duyet_diem_dt();
    } catch (loi) {
        mo_popup_loi_nghiep_vu("Không thể duyệt hàng loạt", loi.message, loi.ma_loi);
    }
}

async function bat_tat_cong_hoc_ky(hoc_ky_id, dang_mo_dang_ky) {
    try {
        await goi_api(`/api/hoc-ky/${hoc_ky_id}/`, {
            method: "PATCH",
            body: JSON.stringify({ dang_mo_dang_ky }),
        });
        hien_thong_bao(
            dang_mo_dang_ky
                ? "Đã mở cổng đăng ký học kỳ và đồng bộ mở lại các lớp đã khóa."
                : "Đã đóng cổng đăng ký học kỳ và tự động khóa các lớp đang mở trong kỳ."
        );
        await tai_danh_sach_hoc_ky_topbar();
        await tai_lop_va_hoc_ky_dt();
    } catch (loi) {
        hien_thong_bao(loi.message, "loi", loi.ma_loi);
    }
}

async function doi_trang_thai_lop_dt(lop_id, trang_thai) {
    try {
        await goi_api(`/api/lop-hoc-phan/${lop_id}/`, {
            method: "PATCH",
            body: JSON.stringify({ trang_thai }),
        });
        hien_thong_bao("Đã cập nhật trạng thái lớp học phần.");
        await tai_lop_va_hoc_ky_dt();
    } catch (loi) {
        hien_thong_bao(loi.message, "loi", loi.ma_loi);
    }
}

async function xoa_buoi_hoc_dt(lich_hoc_id) {
    try {
        await goi_api(`/api/lich-hoc/${lich_hoc_id}/`, { method: "DELETE" });
        hien_thong_bao("Đã xóa buổi học khỏi lớp.");
        await tai_lop_va_hoc_ky_dt();
    } catch (loi) {
        hien_thong_bao(loi.message, "loi", loi.ma_loi);
    }
}

document.addEventListener("DOMContentLoaded", async () => {
    await tai_danh_sach_hoc_ky_topbar();
    await tai_danh_muc_dao_tao();
    await Promise.all([tai_bang_hoc_phan_dt(), tai_lop_va_hoc_ky_dt()]);

    const o_hp_lop = document.getElementById("lop_hoc_phan_hp_id");
    if (o_hp_lop) o_hp_lop.addEventListener("change", goi_y_ma_lop_moi);

    const o_lich_lop = document.getElementById("lh_lop_hoc_phan_id");
    if (o_lich_lop) o_lich_lop.addEventListener("change", goi_y_buoi_tiep_theo);

    const form_hp = document.getElementById("form_tao_hoc_phan");
    if (form_hp) {
        form_hp.addEventListener("submit", async (e) => {
            e.preventDefault();
            try {
                await goi_api("/api/hoc-phan/", {
                    method: "POST",
                    body: JSON.stringify({
                        ma_hoc_phan: document.getElementById("hp_ma").value.trim().toUpperCase(),
                        ten_hoc_phan: document.getElementById("hp_ten").value.trim(),
                        khoa_id: Number(document.getElementById("hp_khoa_id").value),
                        so_tin_chi: Number(document.getElementById("hp_tin_chi").value),
                        so_tiet_ly_thuyet: Number(document.getElementById("hp_lt").value),
                        so_tiet_thuc_hanh: Number(document.getElementById("hp_th").value),
                        mo_ta: (document.getElementById("hp_mo_ta") || {}).value || "",
                    }),
                });
                form_hp.reset();
                hien_thong_bao("Đã thêm học phần mới.");
                await Promise.all([tai_danh_muc_dao_tao(), tai_bang_hoc_phan_dt()]);
            } catch (loi) {
                mo_popup_loi_nghiep_vu("Không thể thêm học phần", loi.message, loi.ma_loi);
            }
        });
    }

    const form_lop = document.getElementById("form_mo_lop_hoc_phan");
    if (form_lop) {
        form_lop.addEventListener("submit", async (e) => {
            e.preventDefault();
            try {
                await goi_api("/api/lop-hoc-phan/", {
                    method: "POST",
                    body: JSON.stringify({
                        ma_lop_hoc_phan: document.getElementById("lop_ma").value.trim().toUpperCase(),
                        hoc_phan_id: Number(document.getElementById("lop_hoc_phan_hp_id").value),
                        hoc_ky_id: lay_hoc_ky_dang_chon(),
                        giang_vien_id: Number(document.getElementById("lop_giang_vien_id").value),
                        si_so_toi_da: Number(document.getElementById("lop_si_so").value),
                    }),
                });
                hien_thong_bao("Đã mở lớp học phần mới.");
                await tai_lop_va_hoc_ky_dt();
            } catch (loi) {
                mo_popup_loi_nghiep_vu("Không thể mở lớp học phần", loi.message, loi.ma_loi);
            }
        });
    }

    const form_sua_lop = document.getElementById("form_sua_lop_hoc_phan");
    if (form_sua_lop) {
        form_sua_lop.addEventListener("submit", async (e) => {
            e.preventDefault();
            const lop_id = Number(document.getElementById("sua_lop_id").value);
            try {
                await goi_api(`/api/lop-hoc-phan/${lop_id}/`, {
                    method: "PATCH",
                    body: JSON.stringify({
                        ma_lop_hoc_phan: document.getElementById("sua_lop_ma").value.trim().toUpperCase(),
                        hoc_phan_id: Number(document.getElementById("sua_lop_hp_id").value),
                        giang_vien_id: Number(document.getElementById("sua_lop_gv_id").value),
                        si_so_toi_da: Number(document.getElementById("sua_lop_si_so").value),
                        trang_thai: document.getElementById("sua_lop_trang_thai").value,
                    }),
                });
                dong_modal_sua_lop();
                hien_thong_bao("Đã cập nhật thông tin lớp học phần.");
                await tai_lop_va_hoc_ky_dt();
            } catch (loi) {
                mo_popup_loi_nghiep_vu("Không thể sửa lớp học phần", loi.message, loi.ma_loi);
            }
        });
    }

    const nut_xoa_lop = document.getElementById("nut_xac_nhan_xoa_lop");
    if (nut_xoa_lop) {
        nut_xoa_lop.addEventListener("click", async () => {
            if (!lop_cho_xoa_id) return;
            try {
                await goi_api(`/api/lop-hoc-phan/${lop_cho_xoa_id}/`, { method: "DELETE" });
                dong_modal_xoa_lop();
                hien_thong_bao("Đã xóa lớp học phần.");
                await tai_lop_va_hoc_ky_dt();
            } catch (loi) {
                dong_modal_xoa_lop();
                mo_popup_loi_nghiep_vu("Không thể xóa lớp học phần", loi.message, loi.ma_loi);
            }
        });
    }

    const form_lich = document.getElementById("form_xep_lich_hoc");
    if (form_lich) {
        form_lich.addEventListener("submit", async (e) => {
            e.preventDefault();
            try {
                await goi_api("/api/lich-hoc/", {
                    method: "POST",
                    body: JSON.stringify({
                        lop_hoc_phan_id: Number(document.getElementById("lh_lop_hoc_phan_id").value),
                        thu_tu_buoi: Number(document.getElementById("lh_buoi").value),
                        phong_hoc_id: Number(document.getElementById("lh_phong_hoc_id").value),
                        thu_trong_tuan: Number(document.getElementById("lh_thu").value),
                        tiet_bat_dau: Number(document.getElementById("lh_tiet_bd").value),
                        tiet_ket_thuc: Number(document.getElementById("lh_tiet_kt").value),
                    }),
                });
                hien_thong_bao("Đã xếp lịch học cho lớp.");
                await tai_lop_va_hoc_ky_dt();
            } catch (loi) {
                mo_popup_loi_nghiep_vu("Trigger chặn trùng lịch / phòng", loi.message, loi.ma_loi);
            }
        });
    }

    ["loc_dt_tu_khoa_lop", "loc_dt_trang_thai_lop", "loc_dt_chua_xep_lich"].forEach((id) => {
        const el = document.getElementById(id);
        if (el) el.addEventListener(id === "loc_dt_tu_khoa_lop" ? "input" : "change", ve_bang_lop_dt);
    });

    ["loc_duyet_lop_id", "loc_duyet_trang_thai"].forEach((id) => {
        const el = document.getElementById(id);
        if (el) el.addEventListener("change", tai_danh_sach_duyet_diem_dt);
    });

    window.addEventListener("dt4:doi_hoc_ky", tai_lop_va_hoc_ky_dt);
    window.addEventListener("dt4:tim_kiem", async (e) => {
        tu_khoa_dao_tao = e.detail.tu_khoa || "";
        await Promise.all([tai_bang_hoc_phan_dt(), tai_lop_va_hoc_ky_dt()]);
    });
});

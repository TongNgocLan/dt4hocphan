let ds_lop_gv_cache = [];

function nhan_trang_thai_duyet_gv(trang_thai) {
    if (trang_thai === "DA_DUYET") return { text: "Đã duyệt", cls: "bg-emerald-100 text-emerald-700" };
    if (trang_thai === "CHO_DUYET") return { text: "Chờ đào tạo duyệt", cls: "bg-amber-100 text-amber-800" };
    if (trang_thai === "TU_CHOI") return { text: "Từ chối - Cần sửa", cls: "bg-red-100 text-red-700" };
    return { text: "Chưa nhập", cls: "bg-slate-100 text-slate-500" };
}

function ve_luoi_lich_day_gv(ds_buoi) {
    const khung = document.getElementById("luoi_lich_day_gv");
    if (!khung) return;

    const cac_ca = [
        { ten: "Ca 1", gio: "07:00", bd: 1, kt: 3 },
        { ten: "Ca 2", gio: "09:35", bd: 4, kt: 6 },
        { ten: "Ca 3", gio: "13:00", bd: 7, kt: 9 },
        { ten: "Ca 4", gio: "15:35", bd: 10, kt: 12 },
    ];
    const cac_thu = [2, 3, 4, 5, 6, 7];

    let html = `<div class="grid grid-cols-7 gap-1 text-[10px] font-semibold text-slate-500 text-center pb-1">
        <div></div><div>T2</div><div>T3</div><div>T4</div><div>T5</div><div>T6</div><div>T7</div>
    </div>`;

    cac_ca.forEach((ca) => {
        html += `<div class="grid grid-cols-7 gap-1 mb-1">`;
        html += `<div class="text-[10px] text-slate-400 flex flex-col items-center justify-center leading-tight">
            <span class="font-semibold">${ca.ten}</span>
            <span class="text-[9px]">${ca.gio}</span>
        </div>`;
        cac_thu.forEach((thu) => {
            const b = (ds_buoi || []).find((x) => x.thu_trong_tuan === thu && x.tiet_bat_dau <= ca.kt && ca.bd <= x.tiet_ket_thuc);
            if (b) {
                const mau_idx = b.lop_hoc_phan_id % 5;
                html += `<div class="o_lich_tuan o_lich_mau_${mau_idx}" title="${escape_html(b.ten_hoc_phan)} (${escape_html(b.ma_phong)})">
                    <div class="font-bold truncate">${escape_html(b.ma_hoc_phan)}</div>
                    <div class="text-[9px] truncate">${escape_html(b.ma_phong)}</div>
                </div>`;
            } else {
                html += `<div class="h-11 rounded-md bg-slate-50 border border-slate-100"></div>`;
            }
        });
        html += `</div>`;
    });
    khung.innerHTML = html;
}

async function tai_du_lieu_giang_vien() {
    const hoc_ky_id = lay_hoc_ky_dang_chon();
    const q = hoc_ky_id ? `?hoc_ky_id=${hoc_ky_id}` : "";

    const [ds_lop, ds_lich] = await Promise.all([
        goi_api(`/api/giang-vien/lop-day/${q}`),
        goi_api(`/api/giang-vien/lich-day/${q}`),
    ]);

    ds_lop_gv_cache = ds_lop || [];
    const el_so_lop = document.getElementById("gv_kpi_so_lop");
    const el_tong_sv = document.getElementById("gv_kpi_tong_sv");
    const el_so_buoi = document.getElementById("gv_kpi_so_buoi");
    if (el_so_lop) el_so_lop.textContent = String(ds_lop_gv_cache.length);
    if (el_tong_sv) el_tong_sv.textContent = String(ds_lop_gv_cache.reduce((s, l) => s + Number(l.so_da_dang_ky || 0), 0));
    if (el_so_buoi) el_so_buoi.textContent = String((ds_lich || []).length);

    const tbody_lop = document.getElementById("bang_gv_lop_day_body");
    if (tbody_lop) {
        if (!ds_lop_gv_cache.length) {
            tbody_lop.innerHTML = `<tr><td colspan="6" class="py-8 text-center text-sm text-slate-400">Bạn chưa được phân công lớp nào trong học kỳ này.</td></tr>`;
        } else {
            tbody_lop.innerHTML = ds_lop_gv_cache
                .map(
                    (l) => `
                    <tr class="border-b border-slate-100 hover:bg-slate-50">
                        <td class="py-2.5 px-3 text-xs font-semibold text-[#1e3a8a]">${escape_html(l.ma_lop_hoc_phan)}</td>
                        <td class="py-2.5 px-3 text-xs text-slate-800">
                            <div class="font-medium">${escape_html(l.ten_hoc_phan)}</div>
                            <div class="text-[11px] text-slate-400">${escape_html(l.ma_hoc_phan)} · ${l.so_tin_chi} TC</div>
                        </td>
                        <td class="py-2.5 px-3 text-xs text-slate-600">${escape_html(l.lich_hoc_tom_tat || "Chưa xếp")} (${escape_html(l.phong_hoc_tom_tat || "-")})</td>
                        <td class="py-2.5 px-3 text-xs text-center">${l.so_da_dang_ky}/${l.si_so_toi_da}</td>
                        <td class="py-2.5 px-3 text-xs text-center">${l.so_da_duyet || 0} duyệt / ${l.so_cho_duyet || 0} chờ</td>
                        <td class="py-2.5 px-3 text-xs text-right">
                            <a href="/giang-vien/nhap-diem/?lop_id=${l.lop_hoc_phan_id}" class="nut_chinh inline-block px-3 py-1 rounded text-xs font-semibold">Nhập điểm</a>
                        </td>
                    </tr>
                `
                )
                .join("");
        }
    }

    ve_luoi_lich_day_gv(ds_lich || []);

    const o_chon_lop = document.getElementById("gv_chon_lop_nhap_diem");
    if (o_chon_lop) {
        if (!ds_lop_gv_cache.length) {
            o_chon_lop.innerHTML = `<option value="">Không có lớp giảng dạy trong học kỳ này</option>`;
            const tb = document.getElementById("bang_gv_nhap_diem_body");
            if (tb) tb.innerHTML = `<tr><td colspan="9" class="py-8 text-center text-sm text-slate-400">Chưa có lớp học phần được phân công.</td></tr>`;
            return;
        }
        const lop_url = new URLSearchParams(window.location.search).get("lop_id");
        o_chon_lop.innerHTML = ds_lop_gv_cache
            .map((l) => `<option value="${l.lop_hoc_phan_id}">${escape_html(l.ma_lop_hoc_phan)} - ${escape_html(l.ten_hoc_phan)} (${l.so_da_dang_ky} SV)</option>`)
            .join("");
        if (lop_url && ds_lop_gv_cache.some((l) => String(l.lop_hoc_phan_id) === lop_url)) {
            o_chon_lop.value = lop_url;
        }
        await tai_bang_diem_giang_vien(Number(o_chon_lop.value));
    }
}

function cap_nhat_xem_truoc_diem_gv(dang_ky_id) {
    const o_cc = document.getElementById(`gv_dcc_${dang_ky_id}`);
    const o_gk = document.getElementById(`gv_dgk_${dang_ky_id}`);
    const o_ck = document.getElementById(`gv_dck_${dang_ky_id}`);
    const o_tk = document.getElementById(`gv_dtk_${dang_ky_id}`);
    if (!o_cc || !o_gk || !o_ck || !o_tk) return;
    if (o_cc.value === "" || o_gk.value === "" || o_ck.value === "") return;

    const tk = Math.round((Number(o_cc.value) * 0.2 + Number(o_gk.value) * 0.3 + Number(o_ck.value) * 0.5) * 100) / 100;
    let chu = "F";
    let he4 = 0.0;
    if (tk >= 8.5) { chu = "A"; he4 = 4.0; }
    else if (tk >= 8.0) { chu = "B+"; he4 = 3.5; }
    else if (tk >= 7.0) { chu = "B"; he4 = 3.0; }
    else if (tk >= 6.5) { chu = "C+"; he4 = 2.5; }
    else if (tk >= 5.5) { chu = "C"; he4 = 2.0; }
    else if (tk >= 5.0) { chu = "D+"; he4 = 1.5; }
    else if (tk >= 4.0) { chu = "D"; he4 = 1.0; }
    o_tk.textContent = `${tk.toFixed(2)} (${chu} · ${he4.toFixed(1)})`;
}

async function tai_bang_diem_giang_vien(lop_id) {
    const tbody = document.getElementById("bang_gv_nhap_diem_body");
    if (!tbody || !lop_id) return;
    const ds = (await goi_api(`/api/dao-tao/lop-hoc-phan/${lop_id}/sinh-vien/`)) || [];
    if (!ds.length) {
        tbody.innerHTML = `<tr><td colspan="9" class="py-8 text-center text-sm text-slate-400">Lớp chưa có sinh viên đăng ký hợp lệ.</td></tr>`;
        return;
    }
    tbody.innerHTML = ds
        .map((sv) => {
            const tt = nhan_trang_thai_duyet_gv(sv.trang_thai_duyet);
            const da_duyet = sv.trang_thai_duyet === "DA_DUYET";
            const thuoc_tinh_khoa = da_duyet ? "disabled" : "";
            const cls_o = da_duyet
                ? "w-20 px-2 py-1 border border-slate-200 bg-slate-100 text-slate-500 rounded text-xs text-center"
                : "w-20 px-2 py-1 border border-slate-300 rounded text-xs text-center";
            return `
                <tr class="border-b border-slate-100 hover:bg-slate-50">
                    <td class="py-2.5 px-3 text-xs font-semibold text-[#1e3a8a]">${escape_html(sv.ma_sinh_vien)}</td>
                    <td class="py-2.5 px-3 text-xs text-slate-800">${escape_html(sv.ho_ten)}</td>
                    <td class="py-2.5 px-3 text-xs text-slate-500">${escape_html(sv.lop_hanh_chinh)}</td>
                    <td class="py-2.5 px-3 text-xs text-center">
                        <input id="gv_dcc_${sv.dang_ky_id}" ${thuoc_tinh_khoa} oninput="cap_nhat_xem_truoc_diem_gv(${sv.dang_ky_id})" type="number" min="0" max="10" step="0.1" value="${sv.diem_chuyen_can !== null ? sv.diem_chuyen_can : ""}" class="${cls_o}">
                    </td>
                    <td class="py-2.5 px-3 text-xs text-center">
                        <input id="gv_dgk_${sv.dang_ky_id}" ${thuoc_tinh_khoa} oninput="cap_nhat_xem_truoc_diem_gv(${sv.dang_ky_id})" type="number" min="0" max="10" step="0.1" value="${sv.diem_giua_ky !== null ? sv.diem_giua_ky : ""}" class="${cls_o}">
                    </td>
                    <td class="py-2.5 px-3 text-xs text-center">
                        <input id="gv_dck_${sv.dang_ky_id}" ${thuoc_tinh_khoa} oninput="cap_nhat_xem_truoc_diem_gv(${sv.dang_ky_id})" type="number" min="0" max="10" step="0.1" value="${sv.diem_cuoi_ky !== null ? sv.diem_cuoi_ky : ""}" class="${cls_o}">
                    </td>
                    <td id="gv_dtk_${sv.dang_ky_id}" class="py-2.5 px-3 text-xs text-center font-semibold">
                        ${sv.diem_tong_ket !== null ? `${sv.diem_tong_ket.toFixed(2)} (${escape_html(sv.diem_chu)} · ${Number(sv.diem_he_4 || 0).toFixed(1)})` : "-"}
                    </td>
                    <td id="gv_tt_${sv.dang_ky_id}" class="py-2.5 px-3 text-xs text-center">
                        <span class="px-2.5 py-0.5 rounded-full text-[11px] font-semibold ${tt.cls}">${tt.text}</span>
                    </td>
                    <td class="py-2.5 px-3 text-xs text-right">
                        ${
                            da_duyet
                                ? `<span class="text-[11px] text-slate-400">Đã chốt điểm</span>`
                                : `<button type="button" onclick="luu_diem_sinh_vien_gv(${sv.dang_ky_id})" class="nut_chinh px-3 py-1 rounded text-xs font-semibold">Gửi duyệt</button>`
                        }
                    </td>
                </tr>
            `;
        })
        .join("");
}

async function luu_diem_sinh_vien_gv(dang_ky_id) {
    const diem_chuyen_can = document.getElementById(`gv_dcc_${dang_ky_id}`).value;
    const diem_giua_ky = document.getElementById(`gv_dgk_${dang_ky_id}`).value;
    const diem_cuoi_ky = document.getElementById(`gv_dck_${dang_ky_id}`).value;
    if (diem_chuyen_can === "" || diem_giua_ky === "" || diem_cuoi_ky === "") {
        hien_thong_bao("Vui lòng nhập đủ 3 đầu điểm: Chuyên cần, Giữa kỳ và Cuối kỳ.", "loi");
        return;
    }
    try {
        const kq = await goi_api("/api/dao-tao/nhap-diem/", {
            method: "POST",
            body: JSON.stringify({
                dang_ky_id,
                diem_chuyen_can: Number(diem_chuyen_can),
                diem_giua_ky: Number(diem_giua_ky),
                diem_cuoi_ky: Number(diem_cuoi_ky),
            }),
        });
        document.getElementById(`gv_dtk_${dang_ky_id}`).textContent = `${kq.diem_tong_ket.toFixed(2)} (${kq.diem_chu} · ${Number(kq.diem_he_4).toFixed(1)})`;
        const tt = nhan_trang_thai_duyet_gv(kq.trang_thai_duyet || "CHO_DUYET");
        document.getElementById(`gv_tt_${dang_ky_id}`).innerHTML = `<span class="px-2.5 py-0.5 rounded-full text-[11px] font-semibold ${tt.cls}">${tt.text}</span>`;
        hien_thong_bao("Đã gửi điểm lên Phòng Đào tạo chờ duyệt.");
    } catch (loi) {
        mo_popup_loi_nghiep_vu("Lỗi nhập điểm", loi.message, loi.ma_loi);
    }
}

document.addEventListener("DOMContentLoaded", async () => {
    await tai_danh_sach_hoc_ky_topbar();
    await tai_du_lieu_giang_vien();

    const o_chon_lop = document.getElementById("gv_chon_lop_nhap_diem");
    if (o_chon_lop) {
        o_chon_lop.addEventListener("change", () => tai_bang_diem_giang_vien(Number(o_chon_lop.value)));
    }

    window.addEventListener("dt4:doi_hoc_ky", tai_du_lieu_giang_vien);
});

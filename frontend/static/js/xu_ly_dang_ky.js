let tu_khoa_loc_hien_tai = "";
let danh_sach_lop_cache = [];
let danh_sach_buoi_tkb_cache = [];
let bang_diem_cache = null;
let tab_loc_dk_hien_tai = "tat_ca";
let tab_loc_bento_hien_tai = "du_dieu_kien";
let lop_xem_truoc_id = null;
let lop_cho_huy = null;
let dang_mo_cong_hk = true;

function tao_nhan_trang_thai_sv(lop) {
    if (lop.da_dang_ky) {
        return `<span class="inline-flex items-center px-2 py-0.5 rounded-full text-[11px] font-semibold bg-emerald-100 text-emerald-800">✓ Đã đăng ký</span>`;
    }
    if (lop.trang_thai_sv === "DA_HOAN_THANH") {
        return `<span class="inline-flex items-center px-2 py-0.5 rounded-full text-[11px] font-semibold bg-teal-50 text-teal-800 border border-teal-200">Đã đạt ${escape_html(lop.diem_chu_cu || "")}</span>`;
    }
    if (lop.trang_thai_sv === "DU_DIEU_KIEN" && lop.cho_phep_hoc_lai) {
        const nhan = lop.diem_chu_cu === "F" ? `Học lại (Điểm cũ: F)` : `Học cải thiện (Điểm cũ: ${lop.diem_chu_cu})`;
        return `<span class="inline-flex items-center px-2 py-0.5 rounded-full text-[11px] font-semibold bg-amber-100 text-amber-800">${escape_html(nhan)}</span>`;
    }
    if (lop.trang_thai_sv === "DU_DIEU_KIEN") {
        return `<span class="inline-flex items-center px-2 py-0.5 rounded-full text-[11px] font-semibold bg-blue-50 text-[#1e3a8a]">Đủ điều kiện</span>`;
    }
    if (lop.trang_thai_sv === "TRUNG_LICH") {
        return `<span class="inline-flex items-center px-2 py-0.5 rounded-full text-[11px] font-semibold bg-red-50 text-red-700" title="${escape_html(lop.ly_do_chan)}">${escape_html(lop.ly_do_chan)}</span>`;
    }
    if (lop.trang_thai_sv === "DA_DK_CUNG_MON") {
        return `<span class="inline-flex items-center px-2 py-0.5 rounded-full text-[11px] font-semibold bg-slate-100 text-slate-600">Đã ĐK lớp khác</span>`;
    }
    if (lop.trang_thai_sv === "HET_CHO") {
        return `<span class="inline-flex items-center px-2 py-0.5 rounded-full text-[11px] font-semibold bg-red-100 text-red-700">Hết chỗ</span>`;
    }
    return `<span class="inline-flex items-center px-2 py-0.5 rounded-full text-[11px] font-semibold bg-slate-100 text-slate-500">Đã khóa</span>`;
}

function tao_nhan_si_so(lop) {
    const ty_le = lop.si_so_toi_da > 0 ? Math.min(100, Math.round((lop.so_da_dang_ky * 100) / lop.si_so_toi_da)) : 0;
    let nhan_cho = `<span class="text-[11px] font-medium text-slate-600">${lop.so_da_dang_ky}/${lop.si_so_toi_da}</span>`;
    if (lop.so_cho_con_lai === 1) {
        nhan_cho = `<span class="nhan_cam inline-flex items-center px-2 py-0.5 rounded-full text-[10px] font-semibold">1 chỗ cuối</span>`;
    } else if (lop.so_cho_con_lai <= 0) {
        nhan_cho = `<span class="text-[11px] font-semibold text-red-600">Đầy (${lop.so_da_dang_ky}/${lop.si_so_toi_da})</span>`;
    }
    return `
        <div class="flex items-center gap-2 mt-1">
            ${nhan_cho}
            <div class="w-16 thanh_tien_do"><div class="thanh_tien_do_muc ${lop.so_cho_con_lai <= 1 ? "bg-[#f97316]" : "bg-[#1e3a8a]"}" style="width:${ty_le}%"></div></div>
        </div>
    `;
}

function tao_nut_hanh_dong_lop(lop) {
    if (lop.da_dang_ky) {
        return `<button type="button" onclick="mo_modal_xac_nhan_huy(${lop.lop_hoc_phan_id}, '${escape_html(lop.ma_lop_hoc_phan)}', '${escape_html(lop.ten_hoc_phan)}')" class="px-3 py-1.5 rounded-lg text-xs font-semibold border border-red-200 text-red-700 bg-red-50 hover:bg-red-100 transition">Hủy</button>`;
    }
    if (lop.trang_thai_sv === "DA_HOAN_THANH") {
        return `<span class="px-2.5 py-1 rounded-full text-[11px] font-semibold bg-slate-100 text-slate-500">Đã đạt ≥ C+</span>`;
    }
    if (!lop.dang_mo_dang_ky || lop.trang_thai_lop !== "MO_DANG_KY") {
        return `<span class="text-xs text-slate-400">Đã khóa</span>`;
    }
    if (lop.so_cho_con_lai <= 0) {
        return `<span class="px-2.5 py-1 rounded-full text-[11px] font-semibold bg-slate-100 text-slate-500">Hết chỗ</span>`;
    }
    if (lop.du_dieu_kien) {
        const chu_nut = lop.cho_phep_hoc_lai ? "Đăng ký lại" : "Đăng ký";
        return `<button type="button" onclick="goi_api_dang_ky(${lop.lop_hoc_phan_id})" class="nut_chinh px-3.5 py-1.5 rounded-lg text-xs font-semibold">${chu_nut}</button>`;
    }
    return `<button type="button" onclick="goi_api_dang_ky(${lop.lop_hoc_phan_id})" title="${escape_html(lop.ly_do_chan)}" class="px-3 py-1.5 rounded-lg text-xs font-semibold border border-slate-200 text-slate-500 bg-slate-50 hover:bg-slate-100">Đăng ký</button>`;
}

function dat_bo_loc_nhanh(che_do) {
    tab_loc_bento_hien_tai = che_do;
    document.querySelectorAll("[data-loc-bento]").forEach((nut) => {
        const dang_chon = nut.getAttribute("data-loc-bento") === che_do;
        nut.className = dang_chon
            ? "px-2.5 py-1 rounded-md font-semibold bg-[#1e3a8a] text-white"
            : "px-2.5 py-1 rounded-md font-medium text-slate-600 hover:text-slate-900";
    });
    ve_bang_lop_hoc_phan();
}

function dat_tab_loc_dk(tab) {
    tab_loc_dk_hien_tai = tab;
    document.querySelectorAll("[data-loc-tab]").forEach((nut) => {
        const dang_chon = nut.getAttribute("data-loc-tab") === tab;
        nut.className = dang_chon
            ? "px-3 py-1.5 rounded-full font-semibold bg-[#1e3a8a] text-white"
            : "px-3 py-1.5 rounded-full font-medium bg-slate-100 text-slate-700 hover:bg-slate-200";
    });
    ve_bang_lop_hoc_phan();
}

async function tai_tong_quan_sinh_vien() {
    if (!document.getElementById("kpi_tin_chi") && !document.getElementById("huy_hieu_so_lop_dk")) return;
    const hoc_ky_id = lay_hoc_ky_dang_chon();
    const url = hoc_ky_id ? `/api/sinh-vien/tong-quan/?hoc_ky_id=${hoc_ky_id}` : "/api/sinh-vien/tong-quan/";
    const tq = await goi_api(url);
    if (!tq || !tq.hoc_ky) return;

    dang_mo_cong_hk = Boolean(tq.hoc_ky.dang_mo_dang_ky);

    const el_huy_hieu = document.getElementById("huy_hieu_so_lop_dk");
    if (el_huy_hieu) {
        if (tq.so_lop_da_dk > 0) {
            el_huy_hieu.textContent = String(tq.so_lop_da_dk);
            el_huy_hieu.classList.remove("hidden");
        } else {
            el_huy_hieu.classList.add("hidden");
        }
    }

    const kpi_tc = document.getElementById("kpi_tin_chi");
    const thanh_tc = document.getElementById("kpi_thanh_tin_chi");
    const mo_ta_tc = document.getElementById("kpi_mo_ta_tin_chi");
    const kpi_gpa = document.getElementById("kpi_gpa");
    const kpi_xl = document.getElementById("kpi_xep_loai");
    const kpi_dat = document.getElementById("kpi_hoc_phan_dat");
    const kpi_tc_tl = document.getElementById("kpi_tin_chi_tich_luy");
    const kpi_cong = document.getElementById("kpi_cong_dk");
    const kpi_han = document.getElementById("kpi_han_dang_ky");
    const kpi_hang = document.getElementById("kpi_xep_hang_nganh");

    if (kpi_tc) kpi_tc.textContent = `${tq.tin_chi_da_dk}/${tq.tin_chi_toi_da}`;
    if (thanh_tc && tq.tin_chi_toi_da > 0) {
        const pt = Math.min(100, Math.round((tq.tin_chi_da_dk * 100) / tq.tin_chi_toi_da));
        thanh_tc.style.width = `${pt}%`;
    }
    if (mo_ta_tc) {
        const con_lai = Math.max(0, tq.tin_chi_toi_da - tq.tin_chi_da_dk);
        mo_ta_tc.textContent = `${tq.so_lop_da_dk} lớp đã chọn · Còn đăng ký thêm được ${con_lai} tín chỉ`;
    }
    if (kpi_gpa) kpi_gpa.textContent = Number(tq.gpa_tich_luy || 0).toFixed(2);
    if (kpi_xl) kpi_xl.textContent = tq.xep_loai_hoc_luc || "-";
    if (kpi_dat) kpi_dat.textContent = `${tq.so_hoc_phan_dat || 0} môn`;
    if (kpi_tc_tl) kpi_tc_tl.textContent = `${tq.tong_tin_chi_dat || 0} / ${tq.tong_tin_chi_yeu_cau || 135} tín chỉ tốt nghiệp`;
    if (kpi_hang && tq.thu_hang_nganh) {
        kpi_hang.textContent = `Hạng #${tq.thu_hang_nganh} toàn ngành (TB ${Number(tq.gpa_tb_nganh || 0).toFixed(2)})`;
    }
    if (kpi_cong) {
        if (tq.hoc_ky.dang_mo_dang_ky) {
            kpi_cong.textContent = "Đang mở";
            kpi_cong.className = "nhan_cam inline-flex items-center px-3.5 py-1 rounded-full text-sm font-semibold";
        } else {
            kpi_cong.textContent = "Đã đóng";
            kpi_cong.className = "inline-flex items-center px-3.5 py-1 rounded-full text-sm font-semibold bg-slate-200 text-slate-700";
        }
    }
    if (kpi_han && tq.hoc_ky.han_ket_thuc_dang_ky) {
        kpi_han.textContent = `Hạn ĐK: ${dinh_dang_thoi_gian(tq.hoc_ky.han_ket_thuc_dang_ky).slice(0, 10)}`;
    }
}

function lay_ds_sau_loc_co_ban() {
    const ma_khoa_loc = (document.getElementById("loc_khoa_dang_ky") || {}).value || "";
    const thu_loc = (document.getElementById("loc_thu_dang_ky") || {}).value || "";

    let ds_loc = danh_sach_lop_cache.slice();
    if (ma_khoa_loc) {
        ds_loc = ds_loc.filter((x) => x.ma_khoa === ma_khoa_loc);
    }
    if (thu_loc) {
        const thu_so = Number(thu_loc);
        const mau_thu = thu_so === 8 ? "chủ nhật" : `thứ ${thu_so}`;
        ds_loc = ds_loc.filter((x) => {
            const ds_buoi = Array.isArray(x.ds_buoi_hoc) ? x.ds_buoi_hoc : [];
            if (ds_buoi.length) {
                return ds_buoi.some((b) => Number(b.thu) === thu_so);
            }
            return (x.lich_hoc_tom_tat || "").toLowerCase().includes(mau_thu);
        });
    }
    return ds_loc;
}

function dat_lai_bo_loc_dk() {
    const o_tk = document.getElementById("loc_tu_khoa_dk");
    const o_khoa = document.getElementById("loc_khoa_dang_ky");
    const o_thu = document.getElementById("loc_thu_dang_ky");
    const can_tai_lai = Boolean(tu_khoa_loc_hien_tai);
    tu_khoa_loc_hien_tai = "";
    if (o_tk) o_tk.value = "";
    if (o_khoa) o_khoa.value = "";
    if (o_thu) o_thu.value = "";
    tab_loc_dk_hien_tai = "tat_ca";
    dat_tab_loc_dk("tat_ca");
    if (can_tai_lai) tai_lop_hoc_phan();
}

async function tai_lop_hoc_phan() {
    if (!document.getElementById("bang_lop_hoc_phan_body") && !document.getElementById("danh_sach_phieu_dk")) return;

    const hoc_ky_id = lay_hoc_ky_dang_chon();
    const tham_so = new URLSearchParams();
    if (hoc_ky_id) tham_so.set("hoc_ky_id", String(hoc_ky_id));
    if (tu_khoa_loc_hien_tai) tham_so.set("tu_khoa", tu_khoa_loc_hien_tai);

    const ds = await goi_api(`/api/lop-hoc-phan/?${tham_so.toString()}`);
    danh_sach_lop_cache = ds || [];

    cap_nhat_bo_dem_tab_dk();
    ve_bang_lop_hoc_phan();
    ve_phieu_dang_ky();
}

function cap_nhat_bo_dem_tab_dk(ds_co_ban = null) {
    const nguon = Array.isArray(ds_co_ban) ? ds_co_ban : lay_ds_sau_loc_co_ban();
    const gan = (id, gt) => {
        const el = document.getElementById(id);
        if (el) el.textContent = String(gt);
    };
    gan("dem_tat_ca", nguon.length);
    gan("dem_du_dk", nguon.filter((x) => x.du_dieu_kien).length);
    gan("dem_da_dk", nguon.filter((x) => x.da_dang_ky).length);
    gan("dem_sap_het", nguon.filter((x) => x.dang_mo_dang_ky && x.trang_thai_lop === "MO_DANG_KY" && x.so_cho_con_lai >= 1 && x.so_cho_con_lai <= 5).length);
    gan("dem_chan", nguon.filter((x) => ["DA_HOAN_THANH", "TRUNG_LICH", "DA_DK_CUNG_MON", "HET_CHO"].includes(x.trang_thai_sv)).length);
}

function ve_bang_lop_hoc_phan() {
    const bang_body = document.getElementById("bang_lop_hoc_phan_body");
    if (!bang_body) return;

    const la_bento = bang_body.getAttribute("data-che-do") === "bento";
    const ds_co_ban = la_bento ? danh_sach_lop_cache.slice() : lay_ds_sau_loc_co_ban();
    if (!la_bento) cap_nhat_bo_dem_tab_dk(ds_co_ban);

    let ds_loc = ds_co_ban;
    const che_do_tab = la_bento ? tab_loc_bento_hien_tai : tab_loc_dk_hien_tai;
    if (che_do_tab === "du_dieu_kien") ds_loc = ds_loc.filter((x) => x.du_dieu_kien);
    else if (che_do_tab === "da_dang_ky") ds_loc = ds_loc.filter((x) => x.da_dang_ky);
    else if (che_do_tab === "sap_het_cho") ds_loc = ds_loc.filter((x) => x.dang_mo_dang_ky && x.trang_thai_lop === "MO_DANG_KY" && x.so_cho_con_lai >= 1 && x.so_cho_con_lai <= 5);
    else if (che_do_tab === "chua_du_dk") ds_loc = ds_loc.filter((x) => ["DA_HOAN_THANH", "TRUNG_LICH", "DA_DK_CUNG_MON", "HET_CHO"].includes(x.trang_thai_sv));

    const el_tom_tat_loc = document.getElementById("tom_tat_ket_qua_loc_dk");
    if (el_tom_tat_loc) {
        el_tom_tat_loc.textContent = `Hiển thị ${ds_loc.length} / ${danh_sach_lop_cache.length} lớp học phần`;
    }

    if (!ds_loc.length) {
        const thu_loc = (document.getElementById("loc_thu_dang_ky") || {}).value || "";
        const nhan_thu = thu_loc ? (thu_loc === "8" ? "Chủ nhật" : `Thứ ${thu_loc}`) : "";
        const thong_diep = nhan_thu
            ? `Không có lớp học phần nào học vào ${nhan_thu} phù hợp với bộ lọc hiện tại.`
            : "Không có lớp học phần phù hợp bộ lọc hiện tại.";
        bang_body.innerHTML = `<tr><td colspan="5" class="py-8 text-center text-sm text-slate-400">${thong_diep}</td></tr>`;
        return;
    }

    const ds_hien_thi = la_bento ? ds_loc.slice(0, 7) : ds_loc;
    bang_body.innerHTML = ds_hien_thi
        .map(
            (lop) => `
            <tr class="border-b border-slate-100 hover:bg-blue-50/40 transition"
                onmouseenter="xem_truoc_lich_lop(${lop.lop_hoc_phan_id})"
                onmouseleave="xoa_xem_truoc_lich()">
                <td class="py-3 px-3 text-xs text-slate-800">
                    <div class="font-bold text-[#0f2557]">${escape_html(lop.ma_hoc_phan)} · ${escape_html(lop.ten_hoc_phan)}</div>
                    <div class="text-[11px] text-slate-500 mt-0.5">${escape_html(lop.ma_lop_hoc_phan)} · GV: ${escape_html(lop.ten_giang_vien)}</div>
                </td>
                <td class="py-3 px-3 text-xs font-semibold text-slate-700 whitespace-nowrap">${lop.so_tin_chi} TC</td>
                <td class="py-3 px-3 text-xs text-slate-600">
                    <div>${escape_html(lop.lich_hoc_tom_tat || "Chưa xếp lịch")}</div>
                    <div class="text-[11px] text-slate-400">${escape_html(lop.phong_hoc_tom_tat || "-")}</div>
                </td>
                <td class="py-3 px-3 text-xs">
                    ${tao_nhan_trang_thai_sv(lop)}
                    ${tao_nhan_si_so(lop)}
                </td>
                <td class="py-3 px-3 text-right whitespace-nowrap space-x-1">
                    ${la_bento ? "" : `<button type="button" onclick="xem_chi_tiet_lop_modal(${lop.lop_hoc_phan_id})" class="px-2.5 py-1.5 rounded-lg text-[11px] font-medium border border-slate-200 text-slate-600 hover:bg-slate-100">Chi tiết</button>`}
                    ${tao_nut_hanh_dong_lop(lop)}
                </td>
            </tr>
        `
        )
        .join("");
}

function ve_phieu_dang_ky() {
    const khung = document.getElementById("danh_sach_phieu_dk");
    const tom_tat = document.getElementById("tom_tat_phieu_dk");
    if (!khung) return;

    const ds_da_dk = danh_sach_lop_cache.filter((x) => x.da_dang_ky);
    const tong_tc = ds_da_dk.reduce((s, x) => s + Number(x.so_tin_chi || 0), 0);
    if (tom_tat) tom_tat.textContent = `${ds_da_dk.length} lớp học phần · ${tong_tc} tín chỉ`;

    if (!ds_da_dk.length) {
        khung.innerHTML = `<div class="p-4 text-xs text-slate-400 text-center bg-slate-50 rounded-lg border border-dashed border-slate-200">Bạn chưa đăng ký lớp nào trong học kỳ này.</div>`;
        return;
    }

    khung.innerHTML = ds_da_dk
        .map(
            (lop) => `
            <div class="p-3 rounded-lg bg-slate-50 border border-slate-200 flex items-start justify-between gap-2">
                <div class="min-w-0">
                    <div class="text-xs font-bold text-[#0f2557] truncate">${escape_html(lop.ma_hoc_phan)} · ${escape_html(lop.ten_hoc_phan)}</div>
                    <div class="text-[11px] text-slate-500 mt-0.5">${escape_html(lop.lich_hoc_tom_tat || "")} · ${lop.so_tin_chi} TC</div>
                </div>
                ${lop.dang_mo_dang_ky
                    ? `<button type="button" onclick="mo_modal_xac_nhan_huy(${lop.lop_hoc_phan_id}, '${escape_html(lop.ma_lop_hoc_phan)}', '${escape_html(lop.ten_hoc_phan)}')" class="an_khi_in text-[11px] font-semibold text-red-600 hover:underline shrink-0">Hủy</button>`
                    : ""}
            </div>
        `
        )
        .join("");
}

function xem_truoc_lich_lop(lop_id) {
    if (!document.getElementById("luoi_tkb_bento") || !document.getElementById("danh_sach_phieu_dk")) return;
    lop_xem_truoc_id = lop_id;
    ve_luoi_tkb_bento();
}

function xoa_xem_truoc_lich() {
    if (!document.getElementById("luoi_tkb_bento") || !document.getElementById("danh_sach_phieu_dk")) return;
    lop_xem_truoc_id = null;
    ve_luoi_tkb_bento();
}

async function goi_api_dang_ky(lop_hoc_phan_id) {
    try {
        const kq = await goi_api("/api/dang-ky/", {
            method: "POST",
            body: JSON.stringify({ lop_hoc_phan_id }),
        });
        hien_thong_bao(kq.thong_bao || "Đăng ký học phần thành công.", "thanh_cong");
        const modal = document.getElementById("modal_chi_tiet_lop");
        if (modal) modal.classList.add("hidden");
        await Promise.all([tai_tong_quan_sinh_vien(), tai_lop_hoc_phan(), tai_va_ve_tkb_tuan(), tai_lich_su_dang_ky()]);
    } catch (loi) {
        mo_popup_loi_nghiep_vu("Đăng ký học phần không thành công", loi.message, loi.ma_loi);
    }
}

function mo_modal_xac_nhan_huy(lop_hoc_phan_id, ma_lop, ten_mon) {
    const modal = document.getElementById("modal_xac_nhan_huy");
    if (!modal) {
        goi_api_huy_dang_ky(lop_hoc_phan_id, ma_lop, "Sinh viên chủ động hủy học phần");
        return;
    }
    lop_cho_huy = { lop_hoc_phan_id, ma_lop };
    document.getElementById("noi_dung_xac_nhan_huy").textContent = `Bạn có chắc chắn muốn hủy lớp ${ma_lop} (${ten_mon})? Chỗ trống sẽ được mở lại cho sinh viên khác.`;
    document.getElementById("ly_do_huy_nhap").value = "";
    modal.classList.remove("hidden");
}

function dong_modal_xac_nhan_huy() {
    const modal = document.getElementById("modal_xac_nhan_huy");
    if (modal) modal.classList.add("hidden");
    lop_cho_huy = null;
}

async function goi_api_huy_dang_ky(lop_hoc_phan_id, ma_lop, ly_do_huy = "") {
    try {
        const kq = await goi_api("/api/dang-ky/huy/", {
            method: "POST",
            body: JSON.stringify({
                lop_hoc_phan_id,
                ly_do_huy: ly_do_huy || `Hủy lớp ${ma_lop} trên cổng đăng ký`,
            }),
        });
        dong_modal_xac_nhan_huy();
        hien_thong_bao(kq.thong_bao || "Đã hủy đăng ký học phần.", "thanh_cong");
        await Promise.all([tai_tong_quan_sinh_vien(), tai_lop_hoc_phan(), tai_va_ve_tkb_tuan(), tai_lich_su_dang_ky()]);
    } catch (loi) {
        mo_popup_loi_nghiep_vu("Không thể hủy học phần", loi.message, loi.ma_loi);
    }
}

function xem_chi_tiet_lop_modal(lop_id) {
    const modal = document.getElementById("modal_chi_tiet_lop");
    const lop = danh_sach_lop_cache.find((x) => x.lop_hoc_phan_id === lop_id);
    if (!modal || !lop) return;

    document.getElementById("tieu_de_modal_chi_tiet").textContent = `${lop.ma_hoc_phan} · ${lop.ten_hoc_phan}`;
    document.getElementById("phu_de_modal_chi_tiet").textContent = `Lớp ${lop.ma_lop_hoc_phan} · ${lop.so_tin_chi} tín chỉ · Giảng viên: ${lop.ten_giang_vien}`;
    document.getElementById("mo_ta_modal_chi_tiet").textContent = lop.mo_ta || "Chưa có mô tả chi tiết cho học phần này.";

    const khung_lich = document.getElementById("thong_tin_lich_modal");
    if (khung_lich) {
        const ds_buoi = lop.ds_buoi_hoc || [];
        const lich_html = ds_buoi.length
            ? ds_buoi
                  .map(
                      (b) =>
                          `<div class="px-3 py-2 rounded-lg bg-slate-50 border border-slate-200">Buổi ${b.thu_tu_buoi || 1}: <strong>${b.thu === 8 ? "Chủ nhật" : "Thứ " + b.thu}</strong> · Tiết ${b.tiet_bd}-${b.tiet_kt} · Phòng ${escape_html(b.phong)} (${escape_html(b.toa_nha)}) · Tuần ${b.tuan_bd}-${b.tuan_kt}</div>`
                  )
                  .join("")
            : `<div class="text-slate-400">Lớp chưa được xếp lịch học cụ thể.</div>`;
        khung_lich.innerHTML = `
            <div class="font-semibold text-slate-700">Lịch học &amp; Phòng học</div>
            ${lich_html}
        `;
    }

    const chan = document.getElementById("chan_modal_chi_tiet");
    if (chan) {
        chan.innerHTML = `
            <button type="button" onclick="document.getElementById('modal_chi_tiet_lop').classList.add('hidden')" class="px-4 py-2 rounded-lg border border-slate-200 text-xs font-semibold text-slate-600">Đóng</button>
            ${lop.du_dieu_kien ? `<button type="button" onclick="goi_api_dang_ky(${lop.lop_hoc_phan_id})" class="nut_chinh px-4 py-2 rounded-lg text-xs font-semibold">Đăng ký lớp này</button>` : ""}
        `;
    }
    modal.classList.remove("hidden");
}

function ve_luoi_tkb_bento() {
    const luoi_bento = document.getElementById("luoi_tkb_bento");
    if (!luoi_bento) return;

    const lop_preview = lop_xem_truoc_id ? danh_sach_lop_cache.find((x) => x.lop_hoc_phan_id === lop_xem_truoc_id) : null;
    const nhan_preview = document.getElementById("trang_thai_xem_truoc_tkb");
    if (nhan_preview) {
        nhan_preview.textContent = lop_preview
            ? `Đang thử: ${lop_preview.ma_hoc_phan}`
            : "Rê chuột vào lớp để thử";
    }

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
            const buoi = danh_sach_buoi_tkb_cache.find((b) => b.thu_trong_tuan === thu && b.tiet_bat_dau <= ca.kt && ca.bd <= b.tiet_ket_thuc);
            const buoi_thu = lop_preview && !lop_preview.da_dang_ky
                ? (lop_preview.ds_buoi_hoc || []).find((b) => b.thu === thu && b.tiet_bd <= ca.kt && ca.bd <= b.tiet_kt)
                : null;

            if (buoi_thu && buoi) {
                html += `<div class="o_lich_tuan o_xem_truoc_trung text-center">
                    <div class="font-bold truncate">Trùng!</div>
                    <div class="text-[9px] truncate">${escape_html(buoi.ma_hoc_phan)}</div>
                </div>`;
            } else if (buoi_thu) {
                html += `<div class="o_lich_tuan o_xem_truoc_hop_le text-center">
                    <div class="font-bold truncate">+ ${escape_html(lop_preview.ma_hoc_phan)}</div>
                    <div class="text-[9px] truncate">${escape_html(buoi_thu.phong)}</div>
                </div>`;
            } else if (buoi) {
                const mau_idx = buoi.lop_hoc_phan_id % 5;
                html += `<div class="o_lich_tuan o_lich_mau_${mau_idx}" title="${escape_html(buoi.ten_hoc_phan)} (${escape_html(buoi.ma_phong)})">
                    <div class="font-bold truncate">${escape_html(buoi.ma_hoc_phan)}</div>
                    <div class="text-[9px] truncate">${escape_html(buoi.ma_phong)}</div>
                </div>`;
            } else {
                html += `<div class="h-11 rounded-md bg-slate-50 border border-slate-100"></div>`;
            }
        });
        html += `</div>`;
    });
    luoi_bento.innerHTML = html;
}

async function tai_va_ve_tkb_tuan() {
    const luoi_bento = document.getElementById("luoi_tkb_bento");
    const bang_tkb = document.getElementById("bang_tkb_chi_tiet");
    if (!luoi_bento && !bang_tkb) return;

    const hoc_ky_id = lay_hoc_ky_dang_chon();
    const url = hoc_ky_id ? `/api/sinh-vien/thoi-khoa-bieu/?hoc_ky_id=${hoc_ky_id}` : "/api/sinh-vien/thoi-khoa-bieu/";
    danh_sach_buoi_tkb_cache = (await goi_api(url)) || [];

    ve_luoi_tkb_bento();

    if (bang_tkb) {
        if (!danh_sach_buoi_tkb_cache.length) {
            bang_tkb.innerHTML = `<tr><td colspan="7" class="py-8 text-center text-sm text-slate-400">Chưa có lớp học phần nào được đăng ký trong học kỳ này.</td></tr>`;
            return;
        }
        bang_tkb.innerHTML = danh_sach_buoi_tkb_cache
            .map(
                (b) => `
                <tr class="border-b border-slate-100 hover:bg-slate-50">
                    <td class="py-3 px-4 text-xs font-semibold text-[#1e3a8a]">Thứ ${b.thu_trong_tuan}</td>
                    <td class="py-3 px-4 text-xs text-slate-700">Tiết ${b.tiet_bat_dau} - ${b.tiet_ket_thuc} (Tuần ${b.tuan_bat_dau}-${b.tuan_ket_thuc})</td>
                    <td class="py-3 px-4 text-xs font-medium text-slate-900">${escape_html(b.ma_hoc_phan)} - ${escape_html(b.ten_hoc_phan)} (${b.so_tin_chi} TC)</td>
                    <td class="py-3 px-4 text-xs text-slate-600">${escape_html(b.ma_lop_hoc_phan)}</td>
                    <td class="py-3 px-4 text-xs text-slate-700">${escape_html(b.ma_phong)} (${escape_html(b.toa_nha)})</td>
                    <td class="py-3 px-4 text-xs text-slate-600">${escape_html(b.ten_giang_vien)}</td>
                    <td class="py-3 px-4 text-right an_khi_in">
                        ${dang_mo_cong_hk
                            ? `<button type="button" onclick="goi_api_huy_dang_ky(${b.lop_hoc_phan_id}, '${escape_html(b.ma_lop_hoc_phan)}')" class="text-xs font-semibold text-red-600 hover:underline">Hủy lớp</button>`
                            : `<span class="text-[11px] text-slate-400">Đã khóa</span>`}
                    </td>
                </tr>
            `
            )
            .join("");
    }
}

async function tai_lich_su_dang_ky() {
    const tbody = document.getElementById("bang_lich_su_dang_ky_body");
    if (!tbody) return;
    const hoc_ky_id = lay_hoc_ky_dang_chon();
    const url = hoc_ky_id ? `/api/sinh-vien/lich-su-dang-ky/?hoc_ky_id=${hoc_ky_id}` : "/api/sinh-vien/lich-su-dang-ky/";
    const ds = (await goi_api(url)) || [];

    if (!ds.length) {
        tbody.innerHTML = `<tr><td colspan="6" class="py-6 text-center text-xs text-slate-400">Chưa có giao dịch đăng ký / hủy nào trong học kỳ này.</td></tr>`;
        return;
    }
    tbody.innerHTML = ds
        .map(
            (r) => `
            <tr class="border-b border-slate-100 hover:bg-slate-50">
                <td class="py-2.5 px-3 text-xs font-semibold text-[#1e3a8a]">${escape_html(r.ma_lop_hoc_phan)}</td>
                <td class="py-2.5 px-3 text-xs text-slate-800">${escape_html(r.ma_hoc_phan)} - ${escape_html(r.ten_hoc_phan)}</td>
                <td class="py-2.5 px-3 text-xs text-center">${r.so_tin_chi}</td>
                <td class="py-2.5 px-3 text-xs">
                    ${r.trang_thai === "DA_DANG_KY"
                        ? '<span class="px-2 py-0.5 rounded-full text-[11px] font-semibold bg-emerald-100 text-emerald-700">Đã đăng ký</span>'
                        : '<span class="px-2 py-0.5 rounded-full text-[11px] font-semibold bg-slate-100 text-slate-600">Đã hủy</span>'}
                </td>
                <td class="py-2.5 px-3 text-xs text-slate-500">${dinh_dang_thoi_gian(r.thoi_gian_huy || r.thoi_gian_dang_ky)}</td>
                <td class="py-2.5 px-3 text-xs text-slate-500">${escape_html(r.ly_do_huy || "Đăng ký hợp lệ")}</td>
            </tr>
        `
        )
        .join("");
}

function chuyen_tab_bang_diem(tab) {
    const k_ct = document.getElementById("khung_tab_bang_diem");
    const k_caithien = document.getElementById("khung_tab_goi_y_cai_thien");
    if (!k_ct || !k_caithien) return;

    if (tab === "cai_thien") {
        k_ct.classList.add("hidden");
        k_caithien.classList.remove("hidden");
    } else {
        k_caithien.classList.add("hidden");
        k_ct.classList.remove("hidden");
    }

    document.querySelectorAll("[data-tab-bang-diem]").forEach((nut) => {
        const dang_chon = nut.getAttribute("data-tab-bang-diem") === tab;
        nut.className = dang_chon
            ? "px-3.5 py-1.5 rounded-lg font-semibold bg-[#1e3a8a] text-white transition inline-flex items-center gap-1.5"
            : "px-3.5 py-1.5 rounded-lg font-medium text-slate-600 hover:text-slate-900 transition inline-flex items-center gap-1.5";
    });
}

function ve_goi_y_cai_thien(dl) {
    const tbody = document.getElementById("bang_goi_y_cai_thien_body");
    if (!tbody) return;
    const ds = dl.goi_y_cai_thien || [];

    const huy_hieu = document.getElementById("huy_hieu_so_mon_cai_thien");
    if (huy_hieu) {
        if (ds.length > 0) {
            huy_hieu.textContent = String(ds.length);
            huy_hieu.classList.remove("hidden");
        } else {
            huy_hieu.classList.add("hidden");
        }
    }

    const el_so_mon = document.getElementById("ct_so_mon");
    const el_tong_tc = document.getElementById("ct_tong_tc");
    const el_gpa_dk = document.getElementById("ct_gpa_du_kien");
    if (el_so_mon) el_so_mon.textContent = `${ds.length} môn`;
    if (el_tong_tc) el_tong_tc.textContent = `${ds.reduce((s, x) => s + Number(x.so_tin_chi || 0), 0)} tín chỉ`;
    if (el_gpa_dk) el_gpa_dk.textContent = Number(dl.gpa_du_kien_cai_thien || dl.gpa_tich_luy || 0).toFixed(2);

    if (!ds.length) {
        tbody.innerHTML = `<tr><td colspan="8" class="py-8 text-center text-sm text-emerald-700 font-medium">Các học phần của bạn đều đạt từ điểm C+ trở lên, không có môn thuộc diện học lại / cải thiện.</td></tr>`;
        return;
    }

    tbody.innerHTML = ds
        .map((m) => {
            const cls_uu_tien =
                m.muc_uu_tien === "CAO"
                    ? "bg-red-100 text-red-700"
                    : m.muc_uu_tien === "TRUNG_BINH"
                      ? "bg-amber-100 text-amber-800"
                      : "bg-blue-50 text-[#1e3a8a]";
            return `
                <tr class="border-b border-slate-100 hover:bg-slate-50">
                    <td class="py-3 px-3 text-xs">
                        <span class="px-2.5 py-0.5 rounded-full text-[11px] font-semibold ${cls_uu_tien}">${escape_html(m.nhan_uu_tien)}</span>
                    </td>
                    <td class="py-3 px-3 text-xs font-semibold text-[#1e3a8a]">${escape_html(m.ma_hoc_phan)}</td>
                    <td class="py-3 px-3 text-xs font-medium text-slate-800">${escape_html(m.ten_hoc_phan)}</td>
                    <td class="py-3 px-3 text-xs text-center">${m.so_tin_chi}</td>
                    <td class="py-3 px-3 text-xs text-center font-semibold">
                        ${m.diem_tong_ket.toFixed(2)} (${escape_html(m.diem_chu)} · ${m.diem_he_4.toFixed(1)})
                    </td>
                    <td class="py-3 px-3 text-xs text-center font-semibold text-emerald-700">+${Number(m.gpa_tang_du_kien || 0).toFixed(2)}</td>
                    <td class="py-3 px-3 text-xs text-slate-600">${escape_html(m.ly_do)}</td>
                    <td class="py-3 px-3 text-xs text-right"><a href="/dang-ky-hoc-phan/?tu_khoa=${encodeURIComponent(m.ma_hoc_phan)}" class="nut_chinh inline-block px-3 py-1 rounded-lg text-xs font-semibold">Đăng ký lại</a></td>
                </tr>
            `;
        })
        .join("");
}

function ve_bang_diem_chi_tiet() {
    const bang = document.getElementById("bang_diem_chi_tiet_body");
    if (!bang || !bang_diem_cache) return;

    const hk_loc = (document.getElementById("loc_bd_hoc_ky") || {}).value || "";
    const kq_loc = (document.getElementById("loc_bd_ket_qua") || {}).value || "";

    let ds = (bang_diem_cache.chi_tiet || []).slice();
    if (hk_loc) ds = ds.filter((d) => d.ma_hoc_ky === hk_loc);
    if (kq_loc === "DAT") ds = ds.filter((d) => d.dat_mon);
    else if (kq_loc === "CHUA_DAT") ds = ds.filter((d) => !d.dat_mon);

    if (!ds.length) {
        bang.innerHTML = `<tr><td colspan="10" class="py-8 text-center text-sm text-slate-400">Không có môn học phù hợp điều kiện lọc.</td></tr>`;
        return;
    }

    bang.innerHTML = ds
        .map(
            (d) => `
            <tr class="border-b border-slate-100 hover:bg-slate-50">
                <td class="py-3 px-3 text-xs text-slate-500">${escape_html(d.ma_hoc_ky)}</td>
                <td class="py-3 px-3 text-xs font-semibold text-[#1e3a8a]">${escape_html(d.ma_hoc_phan)}</td>
                <td class="py-3 px-3 text-xs text-slate-800 font-medium">${escape_html(d.ten_hoc_phan)}</td>
                <td class="py-3 px-3 text-xs text-center">${d.so_tin_chi}</td>
                <td class="py-3 px-3 text-xs text-center">${d.diem_chuyen_can.toFixed(2)}</td>
                <td class="py-3 px-3 text-xs text-center">${d.diem_giua_ky.toFixed(2)}</td>
                <td class="py-3 px-3 text-xs text-center">${d.diem_cuoi_ky.toFixed(2)}</td>
                <td class="py-3 px-3 text-xs text-center font-bold text-slate-900">${d.diem_tong_ket.toFixed(2)}</td>
                <td class="py-3 px-3 text-xs text-center font-semibold">${escape_html(d.diem_chu)} (${d.diem_he_4.toFixed(1)})</td>
                <td class="py-3 px-3 text-xs text-center">
                    ${d.dat_mon
                        ? '<span class="px-2 py-0.5 rounded-full text-[11px] font-semibold bg-emerald-100 text-emerald-700">Đạt</span>'
                        : '<span class="px-2 py-0.5 rounded-full text-[11px] font-semibold bg-red-100 text-red-700">Chưa đạt</span>'}
                </td>
            </tr>
        `
        )
        .join("");
}

async function tai_bang_diem_gpa() {
    const bang = document.getElementById("bang_diem_chi_tiet_body");
    if (!bang) return;

    const dl = await goi_api("/api/sinh-vien/bang-diem/");
    if (!dl) return;
    bang_diem_cache = dl;

    const el_gpa = document.getElementById("bd_gpa_tich_luy");
    const el_xl = document.getElementById("bd_xep_loai");
    const el_hang = document.getElementById("bd_thu_hang");
    const el_tc = document.getElementById("bd_tin_chi_dat");
    const el_thanh_tc = document.getElementById("bd_thanh_tin_chi");
    const el_hp = document.getElementById("bd_so_hoc_phan_dat");

    if (el_gpa) el_gpa.textContent = Number(dl.gpa_tich_luy || 0).toFixed(2);
    if (el_xl) el_xl.textContent = dl.xep_loai_hoc_luc || "-";
    if (el_hang) el_hang.textContent = dl.thu_hang_nganh ? `#${dl.thu_hang_nganh} / ${dl.tong_sv_nganh}` : "-";
    if (el_tc) el_tc.textContent = `${dl.tong_tin_chi_dat || 0} / ${dl.tong_tin_chi_yeu_cau || 135}`;
    if (el_thanh_tc && dl.tong_tin_chi_yeu_cau) {
        const pt = Math.min(100, Math.round(((dl.tong_tin_chi_dat || 0) * 100) / dl.tong_tin_chi_yeu_cau));
        el_thanh_tc.style.width = `${pt}%`;
    }
    if (el_hp) el_hp.textContent = String(dl.so_hoc_phan_dat || 0);

    const loc_hk = document.getElementById("loc_bd_hoc_ky");
    if (loc_hk && loc_hk.options.length <= 1) {
        const cac_hk = Array.from(new Set((dl.chi_tiet || []).map((x) => x.ma_hoc_ky)));
        cac_hk.forEach((ma) => {
            const opt = document.createElement("option");
            opt.value = ma;
            opt.textContent = ma;
            loc_hk.appendChild(opt);
        });
        loc_hk.addEventListener("change", ve_bang_diem_chi_tiet);
    }
    const loc_kq = document.getElementById("loc_bd_ket_qua");
    if (loc_kq) loc_kq.addEventListener("change", ve_bang_diem_chi_tiet);

    ve_bang_diem_chi_tiet();
    ve_goi_y_cai_thien(dl);
}

async function tai_va_ve_tien_quyet(hoc_phan_id, khung_id) {
    const khung = document.getElementById(khung_id);
    if (!khung) return;
    khung.innerHTML = `<div class="text-xs text-slate-400 py-4">Đang truy vấn chuỗi tiên quyết (Recursive CTE)...</div>`;

    const dl = await goi_api(`/api/hoc-phan/${hoc_phan_id}/tien-quyet/`);
    if (!dl || !dl.hoc_phan) {
        khung.innerHTML = `<div class="text-xs text-red-600 py-4">Không tải được dữ liệu tiên quyết.</div>`;
        return;
    }

    const hp = dl.hoc_phan;
    const ds = dl.chuoi_tien_quyet || [];
    const link_tim = document.getElementById("link_tim_lop_mon_nay");
    if (link_tim) link_tim.href = `/dang-ky-hoc-phan/?tu_khoa=${encodeURIComponent(hp.ma_hoc_phan)}`;

    const el_tom_tat = document.getElementById("tom_tat_tien_quyet_sv");
    if (el_tom_tat) {
        const bac_max = ds.length ? Math.max(...ds.map((x) => Number(x.cap_do || 0))) : 0;
        const mon_duy_nhat = new Map();
        ds.forEach((x) => mon_duy_nhat.set(x.hoc_phan_tien_quyet_id, x));
        const so_mon = mon_duy_nhat.size;
        const co_trang_thai_sv = ds.some((x) => x.da_dat !== null && x.da_dat !== undefined);
        const so_da_dat = co_trang_thai_sv ? Array.from(mon_duy_nhat.values()).filter((x) => x.da_dat).length : null;
        el_tom_tat.innerHTML = `
            <div>Học phần mục tiêu: <strong class="text-[#0f2557]">${escape_html(hp.ma_hoc_phan)} - ${escape_html(hp.ten_hoc_phan)}</strong> (${hp.so_tin_chi} TC)</div>
            <div class="flex flex-wrap items-center gap-3">
                <span class="px-2.5 py-1 rounded-full bg-blue-50 text-[#1e3a8a] font-semibold">Độ sâu đệ quy: ${bac_max} bậc</span>
                <span class="px-2.5 py-1 rounded-full bg-slate-100 text-slate-700 font-semibold">${so_mon} môn tiên quyết (${ds.length} nhánh)</span>
                ${so_da_dat !== null ? `<span class="px-2.5 py-1 rounded-full bg-emerald-100 text-emerald-800 font-semibold">Đã hoàn thành: ${so_da_dat}/${so_mon}</span>` : ""}
            </div>
        `;
    }

    const bang_dd = document.getElementById("bang_duong_dan_tien_quyet");
    if (!ds.length) {
        khung.innerHTML = `
            <div class="p-4 rounded-xl bg-blue-50 border-2 border-[#1e3a8a] inline-block">
                <div class="text-xs font-bold text-[#0f2557]">${escape_html(hp.ma_hoc_phan)}</div>
                <div class="text-xs text-slate-700">${escape_html(hp.ten_hoc_phan)}</div>
            </div>
            <div class="mt-3 text-xs text-emerald-700 font-medium">Học phần này không có môn tiên quyết.</div>
        `;
        if (bang_dd) {
            bang_dd.innerHTML = `<tr><td colspan="6" class="py-6 text-center text-xs text-slate-400">Học phần này không có ràng buộc tiên quyết.</td></tr>`;
        }
        return;
    }

    const theo_bac = {};
    ds.forEach((m) => {
        const cap = Number(m.cap_do || 1);
        if (!theo_bac[cap]) theo_bac[cap] = [];
        if (!theo_bac[cap].some((x) => x.hoc_phan_tien_quyet_id === m.hoc_phan_tien_quyet_id)) {
            theo_bac[cap].push(m);
        }
    });

    const cac_bac = Object.keys(theo_bac)
        .map(Number)
        .sort((a, b) => a - b);

    let html_so_do = `
        <div class="space-y-4">
            <div class="flex items-center gap-3 flex-wrap">
                <span class="w-16 text-[11px] font-bold uppercase text-slate-500">Mục tiêu</span>
                <div class="px-4 py-2.5 rounded-xl bg-blue-50 border-2 border-[#1e3a8a]">
                    <div class="text-xs font-bold text-[#0f2557]">${escape_html(hp.ma_hoc_phan)} · ${escape_html(hp.ten_hoc_phan)}</div>
                    <div class="text-[11px] text-slate-500">${hp.so_tin_chi} tín chỉ</div>
                </div>
            </div>
    `;

    cac_bac.forEach((bac) => {
        const ds_bac = theo_bac[bac];
        html_so_do += `
            <div class="flex items-start gap-3">
                <span class="w-16 pt-2 text-[11px] font-bold uppercase text-[#f97316] shrink-0">Bậc ${bac}</span>
                <div class="flex flex-wrap gap-2.5 flex-1">
                    ${ds_bac
                        .map((m) => {
                            const cls = m.da_dat
                                ? "bg-emerald-50 border-emerald-400 text-emerald-900"
                                : "bg-slate-50 border-slate-300 text-slate-800";
                            const nhan = m.da_dat === true ? "Đã đạt" : m.da_dat === false ? "Chưa đạt" : m.loai_rang_buoc;
                            return `
                                <div class="px-3.5 py-2 rounded-xl border ${cls} min-w-[200px]">
                                    <div class="flex items-center justify-between gap-2">
                                        <span class="text-xs font-bold">${escape_html(m.ma_hoc_phan)}</span>
                                        <span class="text-[10px] font-semibold px-2 py-0.5 rounded-full bg-white/80">${escape_html(nhan)}</span>
                                    </div>
                                    <div class="text-xs mt-0.5">${escape_html(m.ten_hoc_phan)}</div>
                                    <div class="text-[10px] text-slate-500 mt-1">Từ: ${escape_html(m.ma_hoc_phan_cha)} · ${m.so_tin_chi} TC</div>
                                </div>
                            `;
                        })
                        .join("")}
                </div>
            </div>
        `;
    });
    html_so_do += `</div>`;
    khung.innerHTML = html_so_do;

    if (bang_dd) {
        bang_dd.innerHTML = ds
            .map(
                (m) => `
                <tr class="border-b border-slate-100 hover:bg-slate-50">
                    <td class="py-2.5 px-4 text-xs text-center font-bold text-[#f97316]">${m.cap_do}</td>
                    <td class="py-2.5 px-4 text-xs font-semibold text-slate-700">${escape_html(m.ma_hoc_phan_cha)}</td>
                    <td class="py-2.5 px-4 text-xs font-medium text-[#0f2557]">${escape_html(m.ma_hoc_phan)} - ${escape_html(m.ten_hoc_phan)}</td>
                    <td class="py-2.5 px-4 text-xs text-center">${m.so_tin_chi}</td>
                    <td class="py-2.5 px-4 text-xs">${escape_html(m.loai_rang_buoc)}</td>
                    <td class="py-2.5 px-4 text-xs font-mono text-slate-600">${escape_html(m.duong_dan)}</td>
                </tr>
            `
            )
            .join("");
    }
}

async function khoi_tao_trang_chuoi_tien_quyet() {
    const o_chon = document.getElementById("chon_hoc_phan_tien_quyet");
    if (!o_chon) return;
    const ds_hp = (await goi_api("/api/hoc-phan/")) || [];
    o_chon.innerHTML = ds_hp
        .map((hp) => `<option value="${hp.id}" ${hp.ma_hoc_phan === "IT499" ? "selected" : ""}>${escape_html(hp.ma_hoc_phan)} - ${escape_html(hp.ten_hoc_phan)}</option>`)
        .join("");
    o_chon.addEventListener("change", () => tai_va_ve_tien_quyet(Number(o_chon.value), "khung_so_do_tien_quyet"));
    if (o_chon.value) await tai_va_ve_tien_quyet(Number(o_chon.value), "khung_so_do_tien_quyet");
}

document.addEventListener("DOMContentLoaded", async () => {
    const tham_so_url = new URLSearchParams(window.location.search);
    if (tham_so_url.get("tu_khoa")) {
        tu_khoa_loc_hien_tai = tham_so_url.get("tu_khoa").trim();
    }

    await tai_danh_sach_hoc_ky_topbar();

    const loc_tk = document.getElementById("loc_tu_khoa_dk");
    if (loc_tk) {
        if (tu_khoa_loc_hien_tai) loc_tk.value = tu_khoa_loc_hien_tai;
        let bo_dem_loc = null;
        loc_tk.addEventListener("input", () => {
            clearTimeout(bo_dem_loc);
            bo_dem_loc = setTimeout(() => {
                tu_khoa_loc_hien_tai = loc_tk.value.trim();
                tai_lop_hoc_phan();
            }, 220);
        });
    }

    const loc_khoa = document.getElementById("loc_khoa_dang_ky");
    if (loc_khoa) {
        try {
            const ds_khoa = await goi_api("/api/khoa/");
            (ds_khoa || []).forEach((k) => {
                const opt = document.createElement("option");
                opt.value = k.ma_khoa;
                opt.textContent = k.ten_khoa;
                loc_khoa.appendChild(opt);
            });
            loc_khoa.addEventListener("change", ve_bang_lop_hoc_phan);
        } catch (_) {}
    }

    const loc_thu = document.getElementById("loc_thu_dang_ky");
    if (loc_thu) loc_thu.addEventListener("change", ve_bang_lop_hoc_phan);

    const nut_huy_chot = document.getElementById("nut_xac_nhan_huy_chot");
    if (nut_huy_chot) {
        nut_huy_chot.addEventListener("click", () => {
            if (!lop_cho_huy) return;
            const ly_do = document.getElementById("ly_do_huy_nhap").value.trim();
            goi_api_huy_dang_ky(lop_cho_huy.lop_hoc_phan_id, lop_cho_huy.ma_lop, ly_do);
        });
    }

    await Promise.all([
        tai_tong_quan_sinh_vien(),
        tai_lop_hoc_phan(),
        tai_va_ve_tkb_tuan(),
        tai_lich_su_dang_ky(),
        tai_bang_diem_gpa(),
        khoi_tao_trang_chuoi_tien_quyet(),
    ]);

    window.addEventListener("dt4:doi_hoc_ky", async () => {
        await Promise.all([tai_tong_quan_sinh_vien(), tai_lop_hoc_phan(), tai_va_ve_tkb_tuan(), tai_lich_su_dang_ky()]);
    });

    window.addEventListener("dt4:tim_kiem", async (e) => {
        tu_khoa_loc_hien_tai = e.detail.tu_khoa || "";
        if (loc_tk) loc_tk.value = tu_khoa_loc_hien_tai;
        await tai_lop_hoc_phan();
    });
});

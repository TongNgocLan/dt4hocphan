let trang_tk = 1;
let trang_log = 1;
let tu_khoa_qt = "";

function nhan_vai_tro_tv(vai_tro) {
    if (vai_tro === "SINH_VIEN") return "Sinh viên";
    if (vai_tro === "GIANG_VIEN") return "Giảng viên";
    if (vai_tro === "BO_PHAN_DAO_TAO") return "Cán bộ đào tạo";
    if (vai_tro === "QUAN_TRI_VIEN") return "Quản trị viên";
    return vai_tro;
}

async function tai_danh_sach_tai_khoan_qt() {
    const tbody = document.getElementById("bang_qt_tai_khoan_body");
    if (!tbody) return;
    const vai_tro = (document.getElementById("loc_vai_tro_qt") || {}).value || "";
    const tham_so = new URLSearchParams({ trang: String(trang_tk), kich_thuoc: "15" });
    if (vai_tro) tham_so.set("vai_tro", vai_tro);
    if (tu_khoa_qt) tham_so.set("tu_khoa", tu_khoa_qt);

    const dl = await goi_api(`/api/quan-tri/tai-khoan/?${tham_so.toString()}`);
    if (!dl) return;
    const el_tong = document.getElementById("tong_tai_khoan_qt");
    if (el_tong) el_tong.textContent = `Tổng ${dl.tong} tài khoản (Trang ${dl.trang})`;

    tbody.innerHTML = (dl.ket_qua || [])
        .map(
            (tk) => `
            <tr class="border-b border-slate-100 hover:bg-slate-50">
                <td class="py-2.5 px-3 text-xs font-semibold text-[#1e3a8a]">${escape_html(tk.ten_dang_nhap)}</td>
                <td class="py-2.5 px-3 text-xs text-slate-800 font-medium">${escape_html(tk.ho_ten)}</td>
                <td class="py-2.5 px-3 text-xs text-slate-600">${escape_html(tk.email)}</td>
                <td class="py-2.5 px-3 text-xs">
                    <span class="px-2 py-0.5 rounded-full text-[11px] font-semibold bg-blue-50 text-[#1e3a8a]">${escape_html(nhan_vai_tro_tv(tk.vai_tro))}</span>
                </td>
                <td class="py-2.5 px-3 text-xs text-slate-500">${dinh_dang_thoi_gian(tk.lan_dang_nhap_cuoi)}</td>
                <td class="py-2.5 px-3 text-xs text-right">
                    <button type="button" onclick="bat_tat_tai_khoan(${tk.id}, ${!tk.dang_hoat_dong})"
                        class="px-2.5 py-1 rounded-full text-[11px] font-semibold ${tk.dang_hoat_dong ? "bg-emerald-100 text-emerald-700" : "bg-red-100 text-red-700"}">
                        ${tk.dang_hoat_dong ? "Hoạt động" : "Đang khóa"}
                    </button>
                </td>
            </tr>
        `
        )
        .join("");
}

async function bat_tat_tai_khoan(id, dang_hoat_dong) {
    try {
        await goi_api(`/api/quan-tri/tai-khoan/${id}/`, {
            method: "PATCH",
            body: JSON.stringify({ dang_hoat_dong }),
        });
        hien_thong_bao("Đã cập nhật trạng thái tài khoản.");
        await tai_danh_sach_tai_khoan_qt();
    } catch (loi) {
        hien_thong_bao(loi.message, "loi", loi.ma_loi);
    }
}

async function tai_nhat_ky_kiem_toan_qt() {
    const tbody = document.getElementById("bang_qt_nhat_ky_body");
    if (!tbody) return;

    const bang = (document.getElementById("loc_log_bang") || {}).value || "";
    const hanh_dong = (document.getElementById("loc_log_hanh_dong") || {}).value || "";
    const trang_thai = (document.getElementById("loc_log_trang_thai") || {}).value || "";

    const tham_so = new URLSearchParams({ trang: String(trang_log), kich_thuoc: "15" });
    if (bang) tham_so.set("bang_tac_dong", bang);
    if (hanh_dong) tham_so.set("loai_hanh_dong", hanh_dong);
    if (trang_thai) tham_so.set("trang_thai", trang_thai);
    if (tu_khoa_qt) tham_so.set("tu_khoa", tu_khoa_qt);

    const dl = await goi_api(`/api/quan-tri/nhat-ky-kiem-toan/?${tham_so.toString()}`);
    if (!dl) return;
    const el_tong = document.getElementById("tong_log_qt");
    if (el_tong) el_tong.textContent = `Tổng ${dl.tong.toLocaleString("vi-VN")} bản ghi · Trang ${dl.trang}`;

    tbody.innerHTML = (dl.ket_qua || [])
        .map(
            (r) => `
            <tr class="border-b border-slate-100 hover:bg-slate-50">
                <td class="py-2 px-3 text-xs text-slate-400">#${r.id}</td>
                <td class="py-2 px-3 text-xs font-medium text-slate-800">${escape_html(r.tai_khoan__ten_dang_nhap || "Hệ thống")}</td>
                <td class="py-2 px-3 text-xs font-semibold text-[#1e3a8a]">${escape_html(r.loai_hanh_dong)}</td>
                <td class="py-2 px-3 text-xs text-slate-600">${escape_html(r.bang_tac_dong)} (${r.ban_ghi_id || "-"})</td>
                <td class="py-2 px-3 text-xs">
                    <span class="px-2 py-0.5 rounded-full text-[11px] font-semibold ${r.trang_thai === "THANH_CONG" ? "bg-emerald-100 text-emerald-700" : "bg-red-100 text-red-700"}">${escape_html(r.trang_thai)}</span>
                </td>
                <td class="py-2 px-3 text-xs text-slate-500">${escape_html(r.dia_chi_ip || "-")}</td>
                <td class="py-2 px-3 text-xs text-slate-500 whitespace-nowrap">${dinh_dang_thoi_gian(r.thoi_gian_thuc_hien)}</td>
                <td class="py-2 px-3 text-[11px] text-slate-500 max-w-[260px] truncate" title="${escape_html(r.du_lieu_moi || "")}">${escape_html(r.du_lieu_moi || "-")}</td>
            </tr>
        `
        )
        .join("");
}

async function tai_thong_ke_he_thong_qt() {
    const bang = document.getElementById("bang_qt_thong_ke_lop_body");
    if (!bang) return;
    const hoc_ky_id = lay_hoc_ky_dang_chon();
    const dl = await goi_api(`/api/quan-tri/thong-ke/?hoc_ky_id=${hoc_ky_id || ""}`);
    if (!dl) return;

    const tq = dl.tong_quan || {};
    const gan = (id, gt) => {
        const el = document.getElementById(id);
        if (el) el.textContent = Number(gt || 0).toLocaleString("vi-VN");
    };
    gan("tk_tong_sv", tq.tong_sinh_vien);
    gan("tk_tong_dk", tq.tong_dang_ky_hieu_luc);
    gan("tk_tong_log", tq.tong_nhat_ky);
    gan("tk_su_co", tq.tong_su_co_that_bai);

    const ds_lop = dl.thong_ke_lop || [];
    bang.innerHTML = ds_lop
        .map(
            (l) => `
            <tr class="border-b border-slate-100 hover:bg-slate-50">
                <td class="py-2.5 px-3 text-xs font-semibold text-[#1e3a8a]">${escape_html(l.ma_lop_hoc_phan)}</td>
                <td class="py-2.5 px-3 text-xs text-slate-800">${escape_html(l.ma_hoc_phan)} - ${escape_html(l.ten_hoc_phan)}</td>
                <td class="py-2.5 px-3 text-xs text-center">${l.so_da_dang_ky}/${l.si_so_toi_da}</td>
                <td class="py-2.5 px-3 text-xs text-center">${l.so_co_diem}</td>
                <td class="py-2.5 px-3 text-xs text-center font-semibold">${l.diem_trung_binh !== null ? l.diem_trung_binh.toFixed(2) : "-"}</td>
                <td class="py-2.5 px-3 text-xs text-center">${l.ty_le_dat_phan_tram.toFixed(1)}%</td>
            </tr>
        `
        )
        .join("");
}

document.addEventListener("DOMContentLoaded", async () => {
    await tai_danh_sach_hoc_ky_topbar();
    await Promise.all([tai_danh_sach_tai_khoan_qt(), tai_nhat_ky_kiem_toan_qt(), tai_thong_ke_he_thong_qt()]);

    const form_tk = document.getElementById("form_tao_tai_khoan");
    if (form_tk) {
        form_tk.addEventListener("submit", async (e) => {
            e.preventDefault();
            try {
                await goi_api("/api/quan-tri/tai-khoan/", {
                    method: "POST",
                    body: JSON.stringify({
                        ten_dang_nhap: document.getElementById("tk_ten_dn").value.trim(),
                        mat_khau: document.getElementById("tk_mat_khau").value,
                        ho_ten: document.getElementById("tk_ho_ten").value.trim(),
                        email: document.getElementById("tk_email").value.trim(),
                        vai_tro: document.getElementById("tk_vai_tro").value,
                    }),
                });
                form_tk.reset();
                hien_thong_bao("Đã tạo tài khoản mới (đã băm Argon2).");
                await tai_danh_sach_tai_khoan_qt();
            } catch (loi) {
                mo_popup_loi_nghiep_vu("Không thể tạo tài khoản", loi.message, loi.ma_loi);
            }
        });
    }

    ["loc_vai_tro_qt"].forEach((id) => {
        const el = document.getElementById(id);
        if (el) el.addEventListener("change", () => { trang_tk = 1; tai_danh_sach_tai_khoan_qt(); });
    });
    ["loc_log_bang", "loc_log_hanh_dong", "loc_log_trang_thai"].forEach((id) => {
        const el = document.getElementById(id);
        if (el) el.addEventListener("change", () => { trang_log = 1; tai_nhat_ky_kiem_toan_qt(); });
    });

    const btn_truoc_tk = document.getElementById("btn_tk_truoc");
    const btn_sau_tk = document.getElementById("btn_tk_sau");
    if (btn_truoc_tk) btn_truoc_tk.addEventListener("click", () => { if (trang_tk > 1) { trang_tk--; tai_danh_sach_tai_khoan_qt(); } });
    if (btn_sau_tk) btn_sau_tk.addEventListener("click", () => { trang_tk++; tai_danh_sach_tai_khoan_qt(); });

    const btn_truoc_log = document.getElementById("btn_log_truoc");
    const btn_sau_log = document.getElementById("btn_log_sau");
    if (btn_truoc_log) btn_truoc_log.addEventListener("click", () => { if (trang_log > 1) { trang_log--; tai_nhat_ky_kiem_toan_qt(); } });
    if (btn_sau_log) btn_sau_log.addEventListener("click", () => { trang_log++; tai_nhat_ky_kiem_toan_qt(); });

    window.addEventListener("dt4:doi_hoc_ky", tai_thong_ke_he_thong_qt);
    window.addEventListener("dt4:tim_kiem", async (e) => {
        tu_khoa_qt = e.detail.tu_khoa || "";
        trang_tk = 1;
        trang_log = 1;
        await Promise.all([tai_danh_sach_tai_khoan_qt(), tai_nhat_ky_kiem_toan_qt()]);
    });
});

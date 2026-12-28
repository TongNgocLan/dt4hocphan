let vai_tro_dang_chon = "SINH_VIEN";

function chon_vai_tro(vai_tro) {
    vai_tro_dang_chon = vai_tro;
    document.querySelectorAll("[data-vai-tro]").forEach((nut) => {
        const khop = nut.getAttribute("data-vai-tro") === vai_tro;
        if (khop) {
            nut.className = "flex-1 py-2 px-3 rounded-full text-xs sm:text-sm font-semibold bg-[#1e3a8a] text-white shadow-sm transition";
        } else {
            nut.className = "flex-1 py-2 px-3 rounded-full text-xs sm:text-sm font-medium text-slate-600 hover:text-slate-900 transition";
        }
    });

    const o_ten = document.getElementById("ten_dang_nhap");
    if (o_ten) {
        if (vai_tro === "SINH_VIEN") o_ten.placeholder = "Mã sinh viên / Tài khoản (vd: sv0002)";
        else if (vai_tro === "GIANG_VIEN") o_ten.placeholder = "Mã giảng viên / Tài khoản (vd: gv001)";
        else if (vai_tro === "BO_PHAN_DAO_TAO") o_ten.placeholder = "Tài khoản đào tạo (vd: daotao01)";
        else o_ten.placeholder = "Tài khoản quản trị (vd: admin)";
    }
}

function bat_tat_mat_khau() {
    const o_mk = document.getElementById("mat_khau");
    const bieu_tuong = document.getElementById("bieu_tuong_mat");
    if (!o_mk) return;
    if (o_mk.type === "password") {
        o_mk.type = "text";
        if (bieu_tuong) bieu_tuong.textContent = "Ẩn";
    } else {
        o_mk.type = "password";
        if (bieu_tuong) bieu_tuong.textContent = "Hiện";
    }
}

async function xu_ly_dang_nhap(su_kien) {
    su_kien.preventDefault();
    const hop_loi = document.getElementById("thong_bao_loi_dang_nhap");
    const nut_gui = document.getElementById("nut_dang_nhap");
    hop_loi.classList.add("hidden");

    const ten_dang_nhap = document.getElementById("ten_dang_nhap").value.trim();
    const mat_khau = document.getElementById("mat_khau").value;
    const ghi_nho = document.getElementById("ghi_nho_dang_nhap").checked;

    if (!ten_dang_nhap || !mat_khau) {
        hop_loi.textContent = "Vui lòng nhập đầy đủ tài khoản và mật khẩu.";
        hop_loi.classList.remove("hidden");
        return;
    }

    nut_gui.disabled = true;
    nut_gui.textContent = "Đang xác thực...";

    try {
        const response = await fetch("/api/xac-thuc/dang-nhap/", {
            method: "POST",
            headers: { "Content-Type": "application/json" },
            credentials: "same-origin",
            body: JSON.stringify({
                ten_dang_nhap,
                mat_khau,
                vai_tro: vai_tro_dang_chon,
                ghi_nho,
            }),
        });
        const du_lieu = await response.json();
        if (!response.ok) {
            hop_loi.textContent = du_lieu.thong_bao || "Đăng nhập không thành công.";
            hop_loi.classList.remove("hidden");
            return;
        }

        localStorage.setItem("dt4_token", du_lieu.token);
        localStorage.setItem("dt4_tai_khoan", JSON.stringify(du_lieu.tai_khoan));

        const vt = du_lieu.tai_khoan.vai_tro;
        if (vt === "GIANG_VIEN") window.location.href = "/giang-vien/lop-day/";
        else if (vt === "BO_PHAN_DAO_TAO") window.location.href = "/dao-tao/hoc-phan/";
        else if (vt === "QUAN_TRI_VIEN") window.location.href = "/quan-tri/tai-khoan/";
        else window.location.href = "/tong-quan/";
    } catch (_) {
        hop_loi.textContent = "Không thể kết nối tới máy chủ. Vui lòng thử lại.";
        hop_loi.classList.remove("hidden");
    } finally {
        nut_gui.disabled = false;
        nut_gui.textContent = "Đăng nhập";
    }
}

document.addEventListener("DOMContentLoaded", async () => {
    const form = document.getElementById("form_dang_nhap");
    if (form) form.addEventListener("submit", xu_ly_dang_nhap);
    chon_vai_tro("SINH_VIEN");

    // Tai trang thai cong dang ky hien tai cho the glassmorphism
    try {
        const resp = await fetch("/api/hoc-ky/");
        if (resp.ok) {
            const ds = await resp.json();
            const hk_mo = ds.find((x) => x.dang_mo_dang_ky) || ds[0];
            const nhan = document.getElementById("nhan_trang_thai_cong_login");
            const mo_ta_hk = document.getElementById("mo_ta_hoc_ky_login");
            if (hk_mo && nhan && mo_ta_hk) {
                mo_ta_hk.textContent = `HK${hk_mo.thu_tu_hoc_ky} · ${hk_mo.nam_hoc_bat_dau}-${hk_mo.nam_hoc_ket_thuc}`;
                nhan.textContent = hk_mo.dang_mo_dang_ky ? "Đang mở đăng ký" : "Tạm đóng đăng ký";
            }
        }
    } catch (_) {}
});

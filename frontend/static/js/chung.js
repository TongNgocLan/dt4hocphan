function lay_token_luu_tru() {
    return localStorage.getItem("dt4_token") || "";
}

function escape_html(gia_tri) {
    if (gia_tri === null || gia_tri === undefined) return "";
    return String(gia_tri)
        .replace(/&/g, "&amp;")
        .replace(/</g, "&lt;")
        .replace(/>/g, "&gt;")
        .replace(/"/g, "&quot;")
        .replace(/'/g, "&#39;");
}

async function goi_api(duong_dan, tuy_chon = {}) {
    const tieu_de = Object.assign(
        { "Content-Type": "application/json" },
        tuy_chon.headers || {}
    );
    const token = lay_token_luu_tru();
    if (token && !tieu_de.Authorization) {
        tieu_de.Authorization = "Bearer " + token;
    }

    const cau_hinh = Object.assign({}, tuy_chon, {
        headers: tieu_de,
        credentials: "same-origin",
    });

    const response = await fetch(duong_dan, cau_hinh);
    let du_lieu = null;
    const kieu_noi_dung = response.headers.get("content-type") || "";
    if (kieu_noi_dung.includes("application/json")) {
        du_lieu = await response.json();
    } else {
        du_lieu = { thong_bao: await response.text() };
    }

    if (!response.ok) {
        if (response.status === 401 && !window.location.pathname.startsWith("/dang-nhap")) {
            localStorage.removeItem("dt4_token");
            window.location.href = "/dang-nhap/";
            return null;
        }
        const thong_bao = (du_lieu && (du_lieu.thong_bao || du_lieu.detail)) || "Yêu cầu không thành công.";
        const loi = new Error(thong_bao);
        loi.status = response.status;
        loi.ma_loi = du_lieu ? du_lieu.ma_loi : null;
        loi.du_lieu = du_lieu;
        throw loi;
    }
    return du_lieu;
}

function hien_thong_bao(noi_dung, loai = "thanh_cong", ma_loi = null) {
    const vung_toast = document.getElementById("vung_toast");
    if (!vung_toast) return;

    const the = document.createElement("div");
    const la_loi = loai === "loi";
    the.className = la_loi
        ? "max-w-md bg-white border border-red-200 border-l-4 border-l-red-600 rounded-xl shadow-lg p-4 flex items-start gap-3"
        : "max-w-md bg-white border border-emerald-200 border-l-4 border-l-emerald-600 rounded-xl shadow-lg p-4 flex items-start gap-3";

    const nhan_ma_loi = ma_loi ? `<span class="inline-block ml-1 px-1.5 py-0.5 text-[11px] font-semibold rounded bg-red-100 text-red-700">SQL ${escape_html(ma_loi)}</span>` : "";
    the.innerHTML = `
        <div class="mt-0.5 text-sm font-semibold ${la_loi ? "text-red-700" : "text-emerald-700"}">
            ${la_loi ? "Không thể thực hiện" : "Thành công"}${nhan_ma_loi}
            <p class="mt-1 text-xs font-normal text-slate-600">${escape_html(noi_dung)}</p>
        </div>
        <button type="button" class="ml-auto text-slate-400 hover:text-slate-600 text-xs font-bold">✕</button>
    `;
    the.querySelector("button").addEventListener("click", () => the.remove());
    vung_toast.appendChild(the);

    setTimeout(() => {
        if (the.parentNode) the.remove();
    }, la_loi ? 6500 : 3500);
}

function mo_popup_loi_nghiep_vu(tieu_de, noi_dung, ma_loi = null) {
    const hop_thoai = document.getElementById("hop_thoai_loi");
    if (!hop_thoai) {
        hien_thong_bao(noi_dung, "loi", ma_loi);
        return;
    }
    document.getElementById("tieu_de_popup_loi").textContent = tieu_de || "Ràng buộc nghiệp vụ từ SQL Server";
    document.getElementById("noi_dung_popup_loi").textContent = noi_dung;
    const nhan_ma = document.getElementById("ma_loi_popup");
    if (ma_loi) {
        nhan_ma.textContent = "Mã lỗi SQL Server: " + ma_loi;
        nhan_ma.classList.remove("hidden");
    } else {
        nhan_ma.classList.add("hidden");
    }
    hop_thoai.classList.remove("hidden");
}

function dong_popup_loi() {
    const hop_thoai = document.getElementById("hop_thoai_loi");
    if (hop_thoai) hop_thoai.classList.add("hidden");
}

async function dang_xuat() {
    try {
        await goi_api("/api/xac-thuc/dang-xuat/", { method: "POST" });
    } catch (_) {
        // Luon xoa token cuc bo ngay ca khi ket noi gian doan
    }
    localStorage.removeItem("dt4_token");
    localStorage.removeItem("dt4_tai_khoan");
    window.location.href = "/dang-nhap/";
}

function dinh_dang_thoi_gian(gia_tri) {
    if (!gia_tri) return "-";
    return String(gia_tri).replace("T", " ").slice(0, 19);
}

async function tai_danh_sach_hoc_ky_topbar() {
    const o_chon = document.getElementById("chon_hoc_ky_topbar");
    if (!o_chon) return null;

    const ds_hk = await goi_api("/api/hoc-ky/");
    if (!ds_hk || !ds_hk.length) return null;

    o_chon.innerHTML = "";
    let mac_dinh = ds_hk.find((x) => x.dang_mo_dang_ky) || ds_hk[0];
    const da_luu = sessionStorage.getItem("dt4_hoc_ky_id");
    if (da_luu && ds_hk.some((x) => String(x.id) === String(da_luu))) {
        mac_dinh = ds_hk.find((x) => String(x.id) === String(da_luu));
    }

    ds_hk.forEach((hk) => {
        const tuy_chon = document.createElement("option");
        tuy_chon.value = hk.id;
        tuy_chon.textContent = `HK${hk.thu_tu_hoc_ky} · ${hk.nam_hoc_bat_dau}-${hk.nam_hoc_ket_thuc}${hk.dang_mo_dang_ky ? " (Đang mở)" : ""}`;
        if (hk.id === mac_dinh.id) tuy_chon.selected = true;
        o_chon.appendChild(tuy_chon);
    });

    sessionStorage.setItem("dt4_hoc_ky_id", String(mac_dinh.id));
    if (!o_chon.dataset.daGanSuKien) {
        o_chon.dataset.daGanSuKien = "1";
        o_chon.addEventListener("change", () => {
            sessionStorage.setItem("dt4_hoc_ky_id", o_chon.value);
            window.dispatchEvent(new CustomEvent("dt4:doi_hoc_ky", { detail: { hoc_ky_id: Number(o_chon.value) } }));
        });
    }
    return Number(mac_dinh.id);
}

function lay_hoc_ky_dang_chon() {
    const o_chon = document.getElementById("chon_hoc_ky_topbar");
    if (o_chon && o_chon.value) return Number(o_chon.value);
    const da_luu = sessionStorage.getItem("dt4_hoc_ky_id");
    return da_luu ? Number(da_luu) : null;
}

document.addEventListener("DOMContentLoaded", () => {
    const nut_dong = document.getElementById("nut_dong_popup_loi");
    if (nut_dong) nut_dong.addEventListener("click", dong_popup_loi);

    const o_tim = document.getElementById("tim_kiem_topbar");
    if (o_tim) {
        const tham_so_url = new URLSearchParams(window.location.search);
        if (tham_so_url.get("tu_khoa")) {
            o_tim.value = tham_so_url.get("tu_khoa");
        }
        let bo_dem = null;
        o_tim.addEventListener("input", () => {
            clearTimeout(bo_dem);
            bo_dem = setTimeout(() => {
                window.dispatchEvent(new CustomEvent("dt4:tim_kiem", { detail: { tu_khoa: o_tim.value.trim() } }));
            }, 250);
        });
        o_tim.addEventListener("keydown", (su_kien) => {
            if (su_kien.key === "Enter" && !document.getElementById("bang_lop_hoc_phan_body")) {
                su_kien.preventDefault();
                const tu_khoa = o_tim.value.trim();
                window.location.href = tu_khoa ? `/dang-ky-hoc-phan/?tu_khoa=${encodeURIComponent(tu_khoa)}` : "/dang-ky-hoc-phan/";
            }
        });
    }
});

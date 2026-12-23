from django.shortcuts import redirect, render
from dang_ky.xac_thuc import lay_nguoi_dung_tu_request


def _duong_dan_mac_dinh_theo_vai_tro(vai_tro: str) -> str:
    if vai_tro == "GIANG_VIEN":
        return "/giang-vien/lop-day/"
    if vai_tro == "BO_PHAN_DAO_TAO":
        return "/dao-tao/hoc-phan/"
    if vai_tro == "QUAN_TRI_VIEN":
        return "/quan-tri/tai-khoan/"
    return "/tong-quan/"


def _yeu_cau_vai_tro(request, ds_vai_tro: tuple[str, ...]):
    nguoi_dung = lay_nguoi_dung_tu_request(request)
    if not nguoi_dung:
        return None, redirect("/dang-nhap/")
    if nguoi_dung.vai_tro not in ds_vai_tro:
        return None, redirect(_duong_dan_mac_dinh_theo_vai_tro(nguoi_dung.vai_tro))
    return nguoi_dung, None


def _tao_ngu_canh_giao_dien(nguoi_dung, trang_hien_tai: str, tieu_de: str) -> dict:
    return {
        "nguoi_dung": nguoi_dung,
        "trang_hien_tai": trang_hien_tai,
        "tieu_de": tieu_de,
    }


def trang_chu_view(request):
    nguoi_dung = lay_nguoi_dung_tu_request(request)
    if not nguoi_dung:
        return redirect("/dang-nhap/")
    return redirect(_duong_dan_mac_dinh_theo_vai_tro(nguoi_dung.vai_tro))


def dang_nhap_view(request):
    nguoi_dung = lay_nguoi_dung_tu_request(request)
    if nguoi_dung:
        return redirect(_duong_dan_mac_dinh_theo_vai_tro(nguoi_dung.vai_tro))
    return render(request, "dang_nhap.html")


def bang_dieu_khien_view(request):
    nguoi_dung, phan_hoi = _yeu_cau_vai_tro(request, ("SINH_VIEN",))
    if phan_hoi:
        return phan_hoi
    return render(request, "bang_dieu_khien.html", _tao_ngu_canh_giao_dien(nguoi_dung, "tong_quan", "Tổng quan"))


def dang_ky_hoc_phan_view(request):
    nguoi_dung, phan_hoi = _yeu_cau_vai_tro(request, ("SINH_VIEN",))
    if phan_hoi:
        return phan_hoi
    return render(
        request,
        "dang_ky_hoc_phan.html",
        _tao_ngu_canh_giao_dien(nguoi_dung, "dang_ky_hoc_phan", "Đăng ký học phần"),
    )


def thoi_khoa_bieu_view(request):
    nguoi_dung, phan_hoi = _yeu_cau_vai_tro(request, ("SINH_VIEN",))
    if phan_hoi:
        return phan_hoi
    return render(
        request,
        "thoi_khoa_bieu.html",
        _tao_ngu_canh_giao_dien(nguoi_dung, "thoi_khoa_bieu", "Thời khóa biểu"),
    )


def chuoi_tien_quyet_view(request):
    nguoi_dung, phan_hoi = _yeu_cau_vai_tro(
        request,
        ("SINH_VIEN", "GIANG_VIEN", "BO_PHAN_DAO_TAO", "QUAN_TRI_VIEN"),
    )
    if phan_hoi:
        return phan_hoi
    return render(
        request,
        "chuoi_tien_quyet.html",
        _tao_ngu_canh_giao_dien(nguoi_dung, "chuoi_tien_quyet", "Chuỗi môn tiên quyết"),
    )


def bang_diem_view(request):
    nguoi_dung, phan_hoi = _yeu_cau_vai_tro(request, ("SINH_VIEN",))
    if phan_hoi:
        return phan_hoi
    return render(
        request,
        "bang_diem.html",
        _tao_ngu_canh_giao_dien(nguoi_dung, "bang_diem", "Bảng điểm & GPA"),
    )


def giang_vien_lop_day_view(request):
    nguoi_dung, phan_hoi = _yeu_cau_vai_tro(request, ("GIANG_VIEN",))
    if phan_hoi:
        return phan_hoi
    return render(
        request,
        "giang_vien_lop_day.html",
        _tao_ngu_canh_giao_dien(nguoi_dung, "giang_vien_lop_day", "Lớp giảng dạy & Lịch dạy"),
    )


def giang_vien_nhap_diem_view(request):
    nguoi_dung, phan_hoi = _yeu_cau_vai_tro(request, ("GIANG_VIEN",))
    if phan_hoi:
        return phan_hoi
    return render(
        request,
        "giang_vien_nhap_diem.html",
        _tao_ngu_canh_giao_dien(nguoi_dung, "giang_vien_nhap_diem", "Nhập điểm sinh viên"),
    )


def dao_tao_hoc_phan_view(request):
    nguoi_dung, phan_hoi = _yeu_cau_vai_tro(request, ("BO_PHAN_DAO_TAO", "QUAN_TRI_VIEN"))
    if phan_hoi:
        return phan_hoi
    return render(
        request,
        "dao_tao_hoc_phan.html",
        _tao_ngu_canh_giao_dien(nguoi_dung, "dao_tao_hoc_phan", "Quản lý học phần"),
    )


def dao_tao_mo_lop_view(request):
    nguoi_dung, phan_hoi = _yeu_cau_vai_tro(request, ("BO_PHAN_DAO_TAO", "QUAN_TRI_VIEN"))
    if phan_hoi:
        return phan_hoi
    return render(
        request,
        "dao_tao_mo_lop.html",
        _tao_ngu_canh_giao_dien(nguoi_dung, "dao_tao_mo_lop", "Mở lớp & Xếp lịch"),
    )


def dao_tao_nhap_diem_view(request):
    nguoi_dung, phan_hoi = _yeu_cau_vai_tro(request, ("BO_PHAN_DAO_TAO", "QUAN_TRI_VIEN"))
    if phan_hoi:
        return phan_hoi
    return render(
        request,
        "dao_tao_nhap_diem.html",
        _tao_ngu_canh_giao_dien(nguoi_dung, "dao_tao_nhap_diem", "Duyệt điểm sinh viên"),
    )


def quan_tri_tai_khoan_view(request):
    nguoi_dung, phan_hoi = _yeu_cau_vai_tro(request, ("QUAN_TRI_VIEN",))
    if phan_hoi:
        return phan_hoi
    return render(
        request,
        "quan_tri_tai_khoan.html",
        _tao_ngu_canh_giao_dien(nguoi_dung, "quan_tri_tai_khoan", "Quản lý tài khoản"),
    )


def quan_tri_kiem_toan_view(request):
    nguoi_dung, phan_hoi = _yeu_cau_vai_tro(request, ("QUAN_TRI_VIEN",))
    if phan_hoi:
        return phan_hoi
    return render(
        request,
        "quan_tri_kiem_toan.html",
        _tao_ngu_canh_giao_dien(nguoi_dung, "quan_tri_kiem_toan", "Nhật ký kiểm toán"),
    )


def quan_tri_thong_ke_view(request):
    nguoi_dung, phan_hoi = _yeu_cau_vai_tro(request, ("QUAN_TRI_VIEN",))
    if phan_hoi:
        return phan_hoi
    return render(
        request,
        "quan_tri_thong_ke.html",
        _tao_ngu_canh_giao_dien(nguoi_dung, "quan_tri_thong_ke", "Thống kê hệ thống"),
    )

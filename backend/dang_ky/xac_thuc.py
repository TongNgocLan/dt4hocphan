import re
from datetime import datetime, timedelta, timezone
import jwt
from django.conf import settings
from rest_framework import authentication, exceptions, permissions
from dang_ky.models import GiangVien, SinhVien, TaiKhoan


TEN_COOKIE_TOKEN = "dt4_token"


class NguoiDungXacThuc:
    # Dai dien cho tai khoan da xac thuc trong request DRF va template view
    def __init__(self, tai_khoan: TaiKhoan, sinh_vien: SinhVien | None = None, giang_vien: GiangVien | None = None):
        self.tai_khoan = tai_khoan
        self.id = tai_khoan.id
        self.ten_dang_nhap = tai_khoan.ten_dang_nhap
        self.ho_ten = tai_khoan.ho_ten
        self.email = tai_khoan.email
        self.vai_tro = tai_khoan.vai_tro
        self.sinh_vien = sinh_vien
        self.giang_vien = giang_vien
        self.sinh_vien_id = sinh_vien.id if sinh_vien else None
        self.giang_vien_id = giang_vien.id if giang_vien else None
        self.is_authenticated = True
        self.is_active = tai_khoan.dang_hoat_dong


def tao_jwt_token(tai_khoan: TaiKhoan, ghi_nho: bool = False) -> str:
    # Thoi han 7 ngay neu chon ghi nho, mac dinh 12 gio
    hien_tai = datetime.now(timezone.utc)
    thoi_han = timedelta(days=7) if ghi_nho else timedelta(hours=12)
    payload = {
        "sub": str(tai_khoan.id),
        "ten_dang_nhap": tai_khoan.ten_dang_nhap,
        "vai_tro": tai_khoan.vai_tro,
        "iat": int(hien_tai.timestamp()),
        "exp": int((hien_tai + thoi_han).timestamp()),
    }
    return jwt.encode(payload, settings.SECRET_KEY, algorithm="HS256")


def giai_ma_jwt_token(token: str) -> dict | None:
    try:
        return jwt.decode(token, settings.SECRET_KEY, algorithms=["HS256"])
    except jwt.PyJWTError:
        return None


def lay_token_tu_request(request) -> str | None:
    header_auth = request.META.get("HTTP_AUTHORIZATION", "")
    if header_auth.startswith("Bearer "):
        token = header_auth[7:].strip()
        if token:
            return token
    cookie_token = request.COOKIES.get(TEN_COOKIE_TOKEN)
    if cookie_token:
        return cookie_token.strip()
    return None


def lay_nguoi_dung_tu_token(token: str | None) -> NguoiDungXacThuc | None:
    if not token:
        return None
    payload = giai_ma_jwt_token(token)
    if not payload or "sub" not in payload:
        return None
    try:
        tai_khoan_id = int(payload["sub"])
    except (TypeError, ValueError):
        return None

    tai_khoan = TaiKhoan.objects.filter(id=tai_khoan_id, dang_hoat_dong=True).first()
    if not tai_khoan:
        return None

    sinh_vien = None
    giang_vien = None
    if tai_khoan.vai_tro == "SINH_VIEN":
        sinh_vien = SinhVien.objects.select_related("nganh_hoc", "nganh_hoc__khoa").filter(tai_khoan_id=tai_khoan.id).first()
    elif tai_khoan.vai_tro == "GIANG_VIEN":
        giang_vien = GiangVien.objects.select_related("khoa").filter(tai_khoan_id=tai_khoan.id).first()

    return NguoiDungXacThuc(tai_khoan=tai_khoan, sinh_vien=sinh_vien, giang_vien=giang_vien)


def lay_nguoi_dung_tu_request(request) -> NguoiDungXacThuc | None:
    token = lay_token_tu_request(request)
    return lay_nguoi_dung_tu_token(token)


class XacThucJWT(authentication.BaseAuthentication):
    def authenticate(self, request):
        token = lay_token_tu_request(request)
        if not token:
            return None
        nguoi_dung = lay_nguoi_dung_tu_token(token)
        if not nguoi_dung:
            raise exceptions.AuthenticationFailed("Phiên đăng nhập không hợp lệ hoặc đã hết hạn.")
        return (nguoi_dung, token)

    def authenticate_header(self, request) -> str:
        return "Bearer"


class DaDangNhap(permissions.BasePermission):
    message = "Vui lòng đăng nhập để sử dụng chức năng này."

    def has_permission(self, request, view) -> bool:
        return bool(request.user and getattr(request.user, "is_authenticated", False))


class LaSinhVien(permissions.BasePermission):
    message = "Chức năng chỉ dành cho Sinh viên."

    def has_permission(self, request, view) -> bool:
        return bool(
            request.user
            and getattr(request.user, "is_authenticated", False)
            and request.user.vai_tro == "SINH_VIEN"
            and request.user.sinh_vien_id is not None
        )


class LaBoPhanDaoTaoHoacQuanTri(permissions.BasePermission):
    message = "Chức năng yêu cầu quyền Bộ phận đào tạo hoặc Quản trị viên."

    def has_permission(self, request, view) -> bool:
        return bool(
            request.user
            and getattr(request.user, "is_authenticated", False)
            and request.user.vai_tro in ("BO_PHAN_DAO_TAO", "QUAN_TRI_VIEN")
        )


class LaGiangVien(permissions.BasePermission):
    message = "Chức năng chỉ dành cho Giảng viên."

    def has_permission(self, request, view) -> bool:
        return bool(
            request.user
            and getattr(request.user, "is_authenticated", False)
            and request.user.vai_tro == "GIANG_VIEN"
            and request.user.giang_vien_id is not None
        )


class LaGiangVienDaoTaoHoacQuanTri(permissions.BasePermission):
    message = "Chức năng yêu cầu quyền Giảng viên, Bộ phận đào tạo hoặc Quản trị viên."

    def has_permission(self, request, view) -> bool:
        return bool(
            request.user
            and getattr(request.user, "is_authenticated", False)
            and (
                request.user.vai_tro in ("BO_PHAN_DAO_TAO", "QUAN_TRI_VIEN")
                or (request.user.vai_tro == "GIANG_VIEN" and request.user.giang_vien_id is not None)
            )
        )


class LaQuanTriVien(permissions.BasePermission):
    message = "Chức năng chỉ dành cho Quản trị viên."

    def has_permission(self, request, view) -> bool:
        return bool(
            request.user
            and getattr(request.user, "is_authenticated", False)
            and request.user.vai_tro == "QUAN_TRI_VIEN"
        )


def lay_dia_chi_ip(request) -> str:
    x_forwarded_for = request.META.get("HTTP_X_FORWARDED_FOR", "")
    if x_forwarded_for:
        return x_forwarded_for.split(",")[0].strip()[:45]
    return (request.META.get("REMOTE_ADDR") or "127.0.0.1")[:45]


def trich_xuat_loi_sql(exc: Exception) -> tuple[str, int | None]:
    # Uu tien doc thong diep Unicode goc trong args cua pyodbc truoc khi fallback sang str(exc)
    cac_phan = [str(arg) for arg in getattr(exc, "args", ()) if isinstance(arg, str)]
    chuoi_loi = "\n".join(cac_phan) if cac_phan else str(exc)
    khop_chi_tiet = re.search(r"\[SQL Server\](.*?)\((\d+)\)\s*\(SQLExecDirectW\)", chuoi_loi, flags=re.DOTALL)
    if khop_chi_tiet:
        thong_bao = khop_chi_tiet.group(1).strip()
        ma_loi = int(khop_chi_tiet.group(2))
        return thong_bao, ma_loi

    khop_don = re.search(r"\[SQL Server\]([^\(\r\n]+)", chuoi_loi)
    if khop_don:
        return khop_don.group(1).strip(), None

    if "UNIQUE KEY" in chuoi_loi or "duplicate key" in chuoi_loi.lower():
        return "Dữ liệu bị trùng lặp với bản ghi đã tồn tại.", None
    if "CHECK constraint" in chuoi_loi:
        return "Giá trị nhập vào không hợp lệ theo quy tắc kiểm tra dữ liệu.", None
    if "REFERENCE constraint" in chuoi_loi:
        return "Không thể thao tác do dữ liệu đang được liên kết ở bảng khác.", None
    return "Thao tác cơ sở dữ liệu không thành công. Vui lòng kiểm tra lại dữ liệu.", None

from django.db import DatabaseError
from drf_spectacular.utils import OpenApiParameter, extend_schema
from rest_framework import permissions, status
from rest_framework.response import Response
from rest_framework.views import APIView

from dang_ky.kho_du_lieu.kho_dang_ky import KhoDangKy
from dang_ky.kho_du_lieu.kho_dao_tao import KhoDaoTao
from dang_ky.kho_du_lieu.kho_hoc_phan import KhoHocPhan
from dang_ky.kho_du_lieu.kho_quan_tri import KhoQuanTri
from dang_ky.kho_du_lieu.kho_tai_khoan import KhoTaiKhoan
from dang_ky.serializers import (
    DangKyHocPhanSerializer,
    DangNhapSerializer,
    DuyetDiemSerializer,
    HocKyCapNhatSerializer,
    HocKyTaoSerializer,
    HocPhanCapNhatSerializer,
    HocPhanSerializer,
    HuyDangKySerializer,
    LichHocTaoSerializer,
    LopHocPhanCapNhatSerializer,
    LopHocPhanTaoSerializer,
    NhapDiemSerializer,
    TaiKhoanCapNhatSerializer,
    TaiKhoanTaoSerializer,
    TienQuyetTaoSerializer,
)
from dang_ky.xac_thuc import (
    TEN_COOKIE_TOKEN,
    DaDangNhap,
    LaBoPhanDaoTaoHoacQuanTri,
    LaGiangVien,
    LaGiangVienDaoTaoHoacQuanTri,
    LaQuanTriVien,
    LaSinhVien,
    lay_dia_chi_ip,
    tao_jwt_token,
    trich_xuat_loi_sql,
)


def _thong_tin_nguoi_dung_cong_khai(tai_khoan, sinh_vien=None, giang_vien=None) -> dict:
    du_lieu = {
        "id": tai_khoan.id,
        "ten_dang_nhap": tai_khoan.ten_dang_nhap,
        "ho_ten": tai_khoan.ho_ten,
        "email": tai_khoan.email,
        "vai_tro": tai_khoan.vai_tro,
    }
    if sinh_vien:
        du_lieu["sinh_vien"] = {
            "id": sinh_vien.id,
            "ma_sinh_vien": sinh_vien.ma_sinh_vien,
            "lop_hanh_chinh": sinh_vien.lop_hanh_chinh,
            "khoa_nhap_hoc": sinh_vien.khoa_nhap_hoc,
            "nganh_hoc": sinh_vien.nganh_hoc.ten_nganh,
            "khoa": sinh_vien.nganh_hoc.khoa.ten_khoa,
        }
    if giang_vien:
        du_lieu["giang_vien"] = {
            "id": giang_vien.id,
            "ma_giang_vien": giang_vien.ma_giang_vien,
            "hoc_vi": giang_vien.hoc_vi,
            "khoa": giang_vien.khoa.ten_khoa,
        }
    return du_lieu


class DangNhapAPIView(APIView):
    permission_classes = [permissions.AllowAny]

    @extend_schema(request=DangNhapSerializer, tags=["Xác thực"])
    def post(self, request):
        serializer = DangNhapSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        du_lieu = serializer.validated_data

        ip = lay_dia_chi_ip(request)
        tai_khoan = KhoTaiKhoan.xac_thuc_dang_nhap(du_lieu["ten_dang_nhap"], du_lieu["mat_khau"], ip)
        if not tai_khoan:
            return Response(
                {"thong_bao": "Tên đăng nhập hoặc mật khẩu không chính xác, hoặc tài khoản đã bị khóa."},
                status=status.HTTP_401_UNAUTHORIZED,
            )

        vai_tro_chon = du_lieu.get("vai_tro") or ""
        if vai_tro_chon and tai_khoan.vai_tro != vai_tro_chon:
            return Response(
                {"thong_bao": "Tài khoản không thuộc nhóm vai trò bạn đang chọn."},
                status=status.HTTP_403_FORBIDDEN,
            )

        ghi_nho = bool(du_lieu.get("ghi_nho", False))
        token = tao_jwt_token(tai_khoan, ghi_nho=ghi_nho)
        sv = getattr(tai_khoan, "sinh_vien", None) if tai_khoan.vai_tro == "SINH_VIEN" else None
        gv = getattr(tai_khoan, "giang_vien", None) if tai_khoan.vai_tro == "GIANG_VIEN" else None

        phan_hoi = Response(
            {
                "token": token,
                "tai_khoan": _thong_tin_nguoi_dung_cong_khai(tai_khoan, sv, gv),
            },
            status=status.HTTP_200_OK,
        )
        tuoi_cookie = 7 * 24 * 3600 if ghi_nho else 12 * 3600
        phan_hoi.set_cookie(
            key=TEN_COOKIE_TOKEN,
            value=token,
            max_age=tuoi_cookie,
            httponly=True,
            samesite="Lax",
        )
        return phan_hoi


class DangXuatAPIView(APIView):
    permission_classes = [permissions.AllowAny]

    @extend_schema(tags=["Xác thực"])
    def post(self, request):
        phan_hoi = Response({"thong_bao": "Đăng xuất thành công."}, status=status.HTTP_200_OK)
        phan_hoi.delete_cookie(TEN_COOKIE_TOKEN)
        return phan_hoi


class HoSoAPIView(APIView):
    permission_classes = [DaDangNhap]

    @extend_schema(tags=["Xác thực"])
    def get(self, request):
        return Response(
            _thong_tin_nguoi_dung_cong_khai(request.user.tai_khoan, request.user.sinh_vien, request.user.giang_vien)
        )


class KhoaListAPIView(APIView):
    permission_classes = [DaDangNhap]

    @extend_schema(tags=["Danh mục"])
    def get(self, request):
        return Response(KhoTaiKhoan.lay_danh_sach_khoa())


class NganhHocListAPIView(APIView):
    permission_classes = [DaDangNhap]

    @extend_schema(tags=["Danh mục"])
    def get(self, request):
        return Response(KhoTaiKhoan.lay_danh_sach_nganh())


class GiangVienListAPIView(APIView):
    permission_classes = [DaDangNhap]

    @extend_schema(tags=["Danh mục"])
    def get(self, request):
        return Response(KhoTaiKhoan.lay_danh_sach_giang_vien())


class PhongHocListAPIView(APIView):
    permission_classes = [DaDangNhap]

    @extend_schema(tags=["Danh mục"])
    def get(self, request):
        return Response(KhoHocPhan.lay_danh_sach_phong_hoc())


class HocKyAPIView(APIView):
    def get_permissions(self):
        if self.request.method == "GET":
            return [permissions.AllowAny()]
        return [LaBoPhanDaoTaoHoacQuanTri()]

    @extend_schema(tags=["Học kỳ & Lớp học phần"])
    def get(self, request):
        return Response(KhoHocPhan.lay_danh_sach_hoc_ky())

    @extend_schema(request=HocKyTaoSerializer, tags=["Học kỳ & Lớp học phần"])
    def post(self, request):
        serializer = HocKyTaoSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        try:
            hk = KhoHocPhan.tao_hoc_ky(serializer.validated_data)
            return Response({"id": hk.id, "ma_hoc_ky": hk.ma_hoc_ky}, status=status.HTTP_201_CREATED)
        except DatabaseError as exc:
            thong_bao, ma_loi = trich_xuat_loi_sql(exc)
            return Response({"thong_bao": thong_bao, "ma_loi": ma_loi}, status=status.HTTP_400_BAD_REQUEST)


class HocKyChiTietAPIView(APIView):
    permission_classes = [LaBoPhanDaoTaoHoacQuanTri]

    @extend_schema(request=HocKyCapNhatSerializer, tags=["Học kỳ & Lớp học phần"])
    def patch(self, request, hoc_ky_id: int):
        serializer = HocKyCapNhatSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        try:
            hk = KhoHocPhan.cap_nhat_hoc_ky(hoc_ky_id, serializer.validated_data)
            if not hk:
                return Response({"thong_bao": "Không tìm thấy học kỳ."}, status=status.HTTP_404_NOT_FOUND)
            return Response({"id": hk.id, "dang_mo_dang_ky": hk.dang_mo_dang_ky})
        except DatabaseError as exc:
            thong_bao, ma_loi = trich_xuat_loi_sql(exc)
            return Response({"thong_bao": thong_bao, "ma_loi": ma_loi}, status=status.HTTP_400_BAD_REQUEST)


class HocPhanAPIView(APIView):
    def get_permissions(self):
        if self.request.method == "GET":
            return [DaDangNhap()]
        return [LaBoPhanDaoTaoHoacQuanTri()]

    @extend_schema(
        parameters=[
            OpenApiParameter(name="tu_khoa", type=str, required=False),
            OpenApiParameter(name="khoa_id", type=int, required=False),
        ],
        tags=["Học phần & Tiên quyết"],
    )
    def get(self, request):
        tu_khoa = request.query_params.get("tu_khoa", "")
        khoa_id = request.query_params.get("khoa_id")
        try:
            khoa_id_int = int(khoa_id) if khoa_id else None
        except ValueError:
            khoa_id_int = None
        return Response(KhoHocPhan.lay_danh_sach_hoc_phan(tu_khoa=tu_khoa, khoa_id=khoa_id_int))

    @extend_schema(request=HocPhanSerializer, tags=["Học phần & Tiên quyết"])
    def post(self, request):
        serializer = HocPhanSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        try:
            hp = KhoHocPhan.tao_hoc_phan(serializer.validated_data)
            return Response({"id": hp.id, "ma_hoc_phan": hp.ma_hoc_phan}, status=status.HTTP_201_CREATED)
        except DatabaseError as exc:
            thong_bao, ma_loi = trich_xuat_loi_sql(exc)
            return Response({"thong_bao": thong_bao, "ma_loi": ma_loi}, status=status.HTTP_400_BAD_REQUEST)


class HocPhanChiTietAPIView(APIView):
    permission_classes = [LaBoPhanDaoTaoHoacQuanTri]

    @extend_schema(request=HocPhanCapNhatSerializer, tags=["Học phần & Tiên quyết"])
    def put(self, request, hoc_phan_id: int):
        return self._cap_nhat(request, hoc_phan_id)

    @extend_schema(request=HocPhanCapNhatSerializer, tags=["Học phần & Tiên quyết"])
    def patch(self, request, hoc_phan_id: int):
        return self._cap_nhat(request, hoc_phan_id)

    def _cap_nhat(self, request, hoc_phan_id: int):
        serializer = HocPhanCapNhatSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        try:
            hp = KhoHocPhan.cap_nhat_hoc_phan(hoc_phan_id, serializer.validated_data)
            if not hp:
                return Response({"thong_bao": "Không tìm thấy học phần."}, status=status.HTTP_404_NOT_FOUND)
            return Response({"id": hp.id, "ma_hoc_phan": hp.ma_hoc_phan, "ten_hoc_phan": hp.ten_hoc_phan})
        except DatabaseError as exc:
            thong_bao, ma_loi = trich_xuat_loi_sql(exc)
            return Response({"thong_bao": thong_bao, "ma_loi": ma_loi}, status=status.HTTP_400_BAD_REQUEST)


class ChuoiTienQuyetAPIView(APIView):
    permission_classes = [DaDangNhap]

    @extend_schema(tags=["Học phần & Tiên quyết"])
    def get(self, request, hoc_phan_id: int):
        du_lieu = KhoHocPhan.lay_chuoi_tien_quyet(hoc_phan_id, sinh_vien_id=request.user.sinh_vien_id)
        if not du_lieu:
            return Response({"thong_bao": "Không tìm thấy học phần."}, status=status.HTTP_404_NOT_FOUND)
        return Response(du_lieu)


class TienQuyetTaoAPIView(APIView):
    permission_classes = [LaBoPhanDaoTaoHoacQuanTri]

    @extend_schema(request=TienQuyetTaoSerializer, tags=["Học phần & Tiên quyết"])
    def post(self, request):
        serializer = TienQuyetTaoSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        try:
            tq = KhoHocPhan.tao_tien_quyet(serializer.validated_data)
            return Response({"id": tq.id}, status=status.HTTP_201_CREATED)
        except DatabaseError as exc:
            thong_bao, ma_loi = trich_xuat_loi_sql(exc)
            return Response({"thong_bao": thong_bao, "ma_loi": ma_loi}, status=status.HTTP_400_BAD_REQUEST)


class TienQuyetXoaAPIView(APIView):
    permission_classes = [LaBoPhanDaoTaoHoacQuanTri]

    @extend_schema(tags=["Học phần & Tiên quyết"])
    def delete(self, request, tien_quyet_id: int):
        if not KhoHocPhan.xoa_tien_quyet(tien_quyet_id):
            return Response({"thong_bao": "Không tìm thấy ràng buộc tiên quyết."}, status=status.HTTP_404_NOT_FOUND)
        return Response({"thong_bao": "Đã xóa ràng buộc tiên quyết."})


class LopHocPhanAPIView(APIView):
    def get_permissions(self):
        if self.request.method == "GET":
            return [DaDangNhap()]
        return [LaBoPhanDaoTaoHoacQuanTri()]

    @extend_schema(
        parameters=[
            OpenApiParameter(name="hoc_ky_id", type=int, required=False),
            OpenApiParameter(name="tu_khoa", type=str, required=False),
            OpenApiParameter(name="ma_khoa", type=str, required=False),
            OpenApiParameter(name="thu_trong_tuan", type=int, required=False),
        ],
        tags=["Học kỳ & Lớp học phần"],
    )
    def get(self, request):
        hk_raw = request.query_params.get("hoc_ky_id")
        thu_raw = request.query_params.get("thu_trong_tuan")
        try:
            hoc_ky_id = int(hk_raw) if hk_raw else None
        except ValueError:
            hoc_ky_id = None
        try:
            thu_trong_tuan = int(thu_raw) if thu_raw else None
        except ValueError:
            thu_trong_tuan = None
        tu_khoa = request.query_params.get("tu_khoa", "")
        ma_khoa = request.query_params.get("ma_khoa", "")
        du_lieu = KhoHocPhan.lay_danh_sach_lop_hoc_phan(
            hoc_ky_id=hoc_ky_id,
            tu_khoa=tu_khoa,
            ma_khoa=ma_khoa,
            sinh_vien_id=request.user.sinh_vien_id,
            thu_trong_tuan=thu_trong_tuan,
        )
        return Response(du_lieu)

    @extend_schema(request=LopHocPhanTaoSerializer, tags=["Học kỳ & Lớp học phần"])
    def post(self, request):
        serializer = LopHocPhanTaoSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        try:
            lop = KhoHocPhan.tao_lop_hoc_phan(serializer.validated_data)
            return Response({"id": lop.id, "ma_lop_hoc_phan": lop.ma_lop_hoc_phan}, status=status.HTTP_201_CREATED)
        except DatabaseError as exc:
            thong_bao, ma_loi = trich_xuat_loi_sql(exc)
            return Response({"thong_bao": thong_bao, "ma_loi": ma_loi}, status=status.HTTP_400_BAD_REQUEST)


class LopHocPhanChiTietAPIView(APIView):
    permission_classes = [LaBoPhanDaoTaoHoacQuanTri]

    @extend_schema(request=LopHocPhanCapNhatSerializer, tags=["Học kỳ & Lớp học phần"])
    def patch(self, request, lop_id: int):
        serializer = LopHocPhanCapNhatSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        try:
            lop = KhoHocPhan.cap_nhat_lop_hoc_phan(lop_id, serializer.validated_data)
            if not lop:
                return Response({"thong_bao": "Không tìm thấy lớp học phần."}, status=status.HTTP_404_NOT_FOUND)
            return Response(
                {
                    "id": lop.id,
                    "ma_lop_hoc_phan": lop.ma_lop_hoc_phan,
                    "trang_thai": lop.trang_thai,
                    "si_so_toi_da": lop.si_so_toi_da,
                }
            )
        except ValueError as exc:
            return Response({"thong_bao": str(exc)}, status=status.HTTP_400_BAD_REQUEST)
        except DatabaseError as exc:
            thong_bao, ma_loi = trich_xuat_loi_sql(exc)
            return Response({"thong_bao": thong_bao, "ma_loi": ma_loi}, status=status.HTTP_400_BAD_REQUEST)

    @extend_schema(tags=["Học kỳ & Lớp học phần"])
    def delete(self, request, lop_id: int):
        try:
            da_xoa, thong_bao = KhoHocPhan.xoa_lop_hoc_phan(lop_id)
            if not da_xoa:
                return Response({"thong_bao": thong_bao}, status=status.HTTP_404_NOT_FOUND)
            return Response({"thong_bao": thong_bao})
        except ValueError as exc:
            return Response({"thong_bao": str(exc)}, status=status.HTTP_400_BAD_REQUEST)
        except DatabaseError as exc:
            thong_bao, ma_loi = trich_xuat_loi_sql(exc)
            return Response({"thong_bao": thong_bao, "ma_loi": ma_loi}, status=status.HTTP_400_BAD_REQUEST)


class LichHocTheoLopAPIView(APIView):
    permission_classes = [DaDangNhap]

    @extend_schema(tags=["Học kỳ & Lớp học phần"])
    def get(self, request, lop_id: int):
        return Response(KhoHocPhan.lay_lich_hoc_cua_lop(lop_id))


class LichHocTaoAPIView(APIView):
    permission_classes = [LaBoPhanDaoTaoHoacQuanTri]

    @extend_schema(request=LichHocTaoSerializer, tags=["Học kỳ & Lớp học phần"])
    def post(self, request):
        serializer = LichHocTaoSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        try:
            lh = KhoHocPhan.tao_lich_hoc(serializer.validated_data)
            return Response({"id": lh.id}, status=status.HTTP_201_CREATED)
        except DatabaseError as exc:
            thong_bao, ma_loi = trich_xuat_loi_sql(exc)
            return Response({"thong_bao": thong_bao, "ma_loi": ma_loi}, status=status.HTTP_400_BAD_REQUEST)


class LichHocXoaAPIView(APIView):
    permission_classes = [LaBoPhanDaoTaoHoacQuanTri]

    @extend_schema(tags=["Học kỳ & Lớp học phần"])
    def delete(self, request, lich_hoc_id: int):
        if not KhoHocPhan.xoa_lich_hoc(lich_hoc_id):
            return Response({"thong_bao": "Không tìm thấy buổi học."}, status=status.HTTP_404_NOT_FOUND)
        return Response({"thong_bao": "Đã xóa buổi học."})


class DangKyHocPhanAPIView(APIView):
    permission_classes = [LaSinhVien]

    @extend_schema(request=DangKyHocPhanSerializer, tags=["Đăng ký học phần (SP)"])
    def post(self, request):
        serializer = DangKyHocPhanSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        try:
            ket_qua = KhoDangKy.dang_ky_hoc_phan(
                sinh_vien_id=request.user.sinh_vien_id,
                lop_hoc_phan_id=serializer.validated_data["lop_hoc_phan_id"],
                nguoi_thuc_hien_id=request.user.id,
                dia_chi_ip=lay_dia_chi_ip(request),
            )
            return Response(ket_qua, status=status.HTTP_201_CREATED)
        except DatabaseError as exc:
            thong_bao, ma_loi = trich_xuat_loi_sql(exc)
            return Response({"thanh_cong": False, "thong_bao": thong_bao, "ma_loi": ma_loi}, status=status.HTTP_400_BAD_REQUEST)


class HuyDangKyAPIView(APIView):
    permission_classes = [LaSinhVien]

    @extend_schema(request=HuyDangKySerializer, tags=["Đăng ký học phần (SP)"])
    def post(self, request):
        serializer = HuyDangKySerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        try:
            ket_qua = KhoDangKy.huy_dang_ky_hoc_phan(
                sinh_vien_id=request.user.sinh_vien_id,
                lop_hoc_phan_id=serializer.validated_data["lop_hoc_phan_id"],
                ly_do_huy=serializer.validated_data.get("ly_do_huy") or "Sinh viên chủ động hủy học phần",
                nguoi_thuc_hien_id=request.user.id,
                dia_chi_ip=lay_dia_chi_ip(request),
            )
            return Response(ket_qua, status=status.HTTP_200_OK)
        except DatabaseError as exc:
            thong_bao, ma_loi = trich_xuat_loi_sql(exc)
            return Response({"thanh_cong": False, "thong_bao": thong_bao, "ma_loi": ma_loi}, status=status.HTTP_400_BAD_REQUEST)


class SinhVienTongQuanAPIView(APIView):
    permission_classes = [LaSinhVien]

    @extend_schema(parameters=[OpenApiParameter(name="hoc_ky_id", type=int, required=False)], tags=["Sinh viên"])
    def get(self, request):
        hk_raw = request.query_params.get("hoc_ky_id")
        try:
            hoc_ky_id = int(hk_raw) if hk_raw else None
        except ValueError:
            hoc_ky_id = None
        return Response(KhoDangKy.lay_tong_quan_sinh_vien(request.user.sinh_vien_id, hoc_ky_id=hoc_ky_id))


class SinhVienThoiKhoaBieuAPIView(APIView):
    permission_classes = [LaSinhVien]

    @extend_schema(parameters=[OpenApiParameter(name="hoc_ky_id", type=int, required=False)], tags=["Sinh viên"])
    def get(self, request):
        hk_raw = request.query_params.get("hoc_ky_id")
        try:
            hoc_ky_id = int(hk_raw) if hk_raw else None
        except ValueError:
            hoc_ky_id = None
        return Response(KhoDangKy.lay_thoi_khoa_bieu(request.user.sinh_vien_id, hoc_ky_id=hoc_ky_id))


class SinhVienBangDiemAPIView(APIView):
    permission_classes = [LaSinhVien]

    @extend_schema(tags=["Sinh viên"])
    def get(self, request):
        return Response(KhoDangKy.lay_bang_diem(request.user.sinh_vien_id))


class SinhVienLichSuDangKyAPIView(APIView):
    permission_classes = [LaSinhVien]

    @extend_schema(parameters=[OpenApiParameter(name="hoc_ky_id", type=int, required=False)], tags=["Sinh viên"])
    def get(self, request):
        hk_raw = request.query_params.get("hoc_ky_id")
        try:
            hoc_ky_id = int(hk_raw) if hk_raw else None
        except ValueError:
            hoc_ky_id = None
        return Response(KhoDangKy.lay_lich_su_dang_ky(request.user.sinh_vien_id, hoc_ky_id=hoc_ky_id))


class GiangVienLopDayAPIView(APIView):
    permission_classes = [LaGiangVien]

    @extend_schema(parameters=[OpenApiParameter(name="hoc_ky_id", type=int, required=False)], tags=["Giảng viên"])
    def get(self, request):
        hk_raw = request.query_params.get("hoc_ky_id")
        try:
            hoc_ky_id = int(hk_raw) if hk_raw else None
        except ValueError:
            hoc_ky_id = None
        return Response(KhoDaoTao.lay_lop_giang_day(request.user.giang_vien_id, hoc_ky_id=hoc_ky_id))


class GiangVienLichDayAPIView(APIView):
    permission_classes = [LaGiangVien]

    @extend_schema(parameters=[OpenApiParameter(name="hoc_ky_id", type=int, required=False)], tags=["Giảng viên"])
    def get(self, request):
        hk_raw = request.query_params.get("hoc_ky_id")
        try:
            hoc_ky_id = int(hk_raw) if hk_raw else None
        except ValueError:
            hoc_ky_id = None
        return Response(KhoDaoTao.lay_lich_giang_day(request.user.giang_vien_id, hoc_ky_id=hoc_ky_id))


class DaoTaoDanhSachSinhVienLopAPIView(APIView):
    permission_classes = [LaGiangVienDaoTaoHoacQuanTri]

    @extend_schema(tags=["Bộ phận đào tạo"])
    def get(self, request, lop_id: int):
        if request.user.vai_tro == "GIANG_VIEN" and not KhoDaoTao.kiem_tra_lop_cua_giang_vien(
            lop_id, request.user.giang_vien_id
        ):
            return Response(
                {"thong_bao": "Bạn không được phân công giảng dạy lớp học phần này."},
                status=status.HTTP_403_FORBIDDEN,
            )
        return Response(KhoDaoTao.lay_sinh_vien_trong_lop(lop_id))


class DaoTaoNhapDiemAPIView(APIView):
    permission_classes = [LaGiangVienDaoTaoHoacQuanTri]

    @extend_schema(request=NhapDiemSerializer, tags=["Bộ phận đào tạo"])
    def post(self, request):
        serializer = NhapDiemSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        du_lieu = serializer.validated_data
        if request.user.vai_tro == "GIANG_VIEN" and not KhoDaoTao.kiem_tra_dang_ky_thuoc_giang_vien(
            du_lieu["dang_ky_id"], request.user.giang_vien_id
        ):
            return Response(
                {"thong_bao": "Bạn chỉ được nhập điểm cho sinh viên thuộc lớp mình giảng dạy."},
                status=status.HTTP_403_FORBIDDEN,
            )
        try:
            trang_thai_duyet = "CHO_DUYET" if request.user.vai_tro == "GIANG_VIEN" else "DA_DUYET"
            ket_qua = KhoDaoTao.nhap_diem_hoc_phan(
                dang_ky_id=du_lieu["dang_ky_id"],
                diem_chuyen_can=du_lieu["diem_chuyen_can"],
                diem_giua_ky=du_lieu["diem_giua_ky"],
                diem_cuoi_ky=du_lieu["diem_cuoi_ky"],
                nguoi_nhap_id=request.user.id,
                ghi_chu=du_lieu.get("ghi_chu"),
                trang_thai_duyet=trang_thai_duyet,
            )
            return Response(ket_qua)
        except DatabaseError as exc:
            thong_bao, ma_loi = trich_xuat_loi_sql(exc)
            return Response({"thong_bao": thong_bao, "ma_loi": ma_loi}, status=status.HTTP_400_BAD_REQUEST)


class DaoTaoDuyetDiemAPIView(APIView):
    permission_classes = [LaBoPhanDaoTaoHoacQuanTri]

    @extend_schema(
        parameters=[
            OpenApiParameter(name="hoc_ky_id", type=int, required=False),
            OpenApiParameter(name="lop_hoc_phan_id", type=int, required=False),
            OpenApiParameter(name="trang_thai_duyet", type=str, required=False),
        ],
        tags=["Bộ phận đào tạo"],
    )
    def get(self, request):
        hk_raw = request.query_params.get("hoc_ky_id")
        lop_raw = request.query_params.get("lop_hoc_phan_id")
        try:
            hoc_ky_id = int(hk_raw) if hk_raw else None
        except ValueError:
            hoc_ky_id = None
        try:
            lop_id = int(lop_raw) if lop_raw else None
        except ValueError:
            lop_id = None
        trang_thai = request.query_params.get("trang_thai_duyet", "CHO_DUYET")
        return Response(
            KhoDaoTao.lay_danh_sach_duyet_diem(
                hoc_ky_id=hoc_ky_id,
                lop_hoc_phan_id=lop_id,
                trang_thai_duyet=trang_thai,
            )
        )

    @extend_schema(request=DuyetDiemSerializer, tags=["Bộ phận đào tạo"])
    def post(self, request):
        serializer = DuyetDiemSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        du_lieu = serializer.validated_data
        ds_id = list(du_lieu.get("ds_ket_qua_id") or [])
        if du_lieu.get("ket_qua_id"):
            ds_id.append(du_lieu["ket_qua_id"])

        try:
            ket_qua = [
                KhoDaoTao.duyet_diem_hoc_phan(
                    ket_qua_id=kq_id,
                    trang_thai_duyet=du_lieu["hanh_dong"],
                    nguoi_duyet_id=request.user.id,
                    ghi_chu=du_lieu.get("ghi_chu"),
                )
                for kq_id in ds_id
            ]
            return Response(
                {
                    "so_ban_ghi": len(ket_qua),
                    "trang_thai_duyet": du_lieu["hanh_dong"],
                    "ket_qua": ket_qua,
                }
            )
        except DatabaseError as exc:
            thong_bao, ma_loi = trich_xuat_loi_sql(exc)
            return Response({"thong_bao": thong_bao, "ma_loi": ma_loi}, status=status.HTTP_400_BAD_REQUEST)


class QuanTriTaiKhoanAPIView(APIView):
    permission_classes = [LaQuanTriVien]

    @extend_schema(
        parameters=[
            OpenApiParameter(name="vai_tro", type=str, required=False),
            OpenApiParameter(name="tu_khoa", type=str, required=False),
            OpenApiParameter(name="trang", type=int, required=False),
            OpenApiParameter(name="kich_thuoc", type=int, required=False),
        ],
        tags=["Quản trị viên"],
    )
    def get(self, request):
        try:
            trang = max(1, int(request.query_params.get("trang", 1)))
        except ValueError:
            trang = 1
        try:
            kich_thuoc = min(100, max(1, int(request.query_params.get("kich_thuoc", 20))))
        except ValueError:
            kich_thuoc = 20
        return Response(
            KhoTaiKhoan.lay_danh_sach_tai_khoan(
                vai_tro=request.query_params.get("vai_tro", ""),
                tu_khoa=request.query_params.get("tu_khoa", ""),
                trang=trang,
                kich_thuoc=kich_thuoc,
            )
        )

    @extend_schema(request=TaiKhoanTaoSerializer, tags=["Quản trị viên"])
    def post(self, request):
        serializer = TaiKhoanTaoSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        try:
            tk = KhoTaiKhoan.tao_tai_khoan(serializer.validated_data)
            return Response(
                {
                    "id": tk.id,
                    "ten_dang_nhap": tk.ten_dang_nhap,
                    "ho_ten": tk.ho_ten,
                    "vai_tro": tk.vai_tro,
                    "dang_hoat_dong": tk.dang_hoat_dong,
                },
                status=status.HTTP_201_CREATED,
            )
        except DatabaseError as exc:
            thong_bao, ma_loi = trich_xuat_loi_sql(exc)
            return Response({"thong_bao": thong_bao, "ma_loi": ma_loi}, status=status.HTTP_400_BAD_REQUEST)


class QuanTriTaiKhoanChiTietAPIView(APIView):
    permission_classes = [LaQuanTriVien]

    @extend_schema(request=TaiKhoanCapNhatSerializer, tags=["Quản trị viên"])
    def patch(self, request, tai_khoan_id: int):
        serializer = TaiKhoanCapNhatSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        try:
            tk = KhoTaiKhoan.cap_nhat_tai_khoan(tai_khoan_id, serializer.validated_data)
            if not tk:
                return Response({"thong_bao": "Không tìm thấy tài khoản."}, status=status.HTTP_404_NOT_FOUND)
            return Response(
                {
                    "id": tk.id,
                    "ten_dang_nhap": tk.ten_dang_nhap,
                    "ho_ten": tk.ho_ten,
                    "vai_tro": tk.vai_tro,
                    "dang_hoat_dong": tk.dang_hoat_dong,
                }
            )
        except DatabaseError as exc:
            thong_bao, ma_loi = trich_xuat_loi_sql(exc)
            return Response({"thong_bao": thong_bao, "ma_loi": ma_loi}, status=status.HTTP_400_BAD_REQUEST)


class QuanTriNhatKyKiemToanAPIView(APIView):
    permission_classes = [LaQuanTriVien]

    @extend_schema(
        parameters=[
            OpenApiParameter(name="trang", type=int, required=False),
            OpenApiParameter(name="kich_thuoc", type=int, required=False),
            OpenApiParameter(name="bang_tac_dong", type=str, required=False),
            OpenApiParameter(name="loai_hanh_dong", type=str, required=False),
            OpenApiParameter(name="trang_thai", type=str, required=False),
            OpenApiParameter(name="tu_khoa", type=str, required=False),
        ],
        tags=["Quản trị viên"],
    )
    def get(self, request):
        try:
            trang = max(1, int(request.query_params.get("trang", 1)))
        except ValueError:
            trang = 1
        try:
            kich_thuoc = min(100, max(1, int(request.query_params.get("kich_thuoc", 20))))
        except ValueError:
            kich_thuoc = 20
        return Response(
            KhoQuanTri.lay_nhat_ky_kiem_toan(
                trang=trang,
                kich_thuoc=kich_thuoc,
                bang_tac_dong=request.query_params.get("bang_tac_dong", ""),
                loai_hanh_dong=request.query_params.get("loai_hanh_dong", ""),
                trang_thai=request.query_params.get("trang_thai", ""),
                tu_khoa=request.query_params.get("tu_khoa", ""),
            )
        )


class QuanTriThongKeAPIView(APIView):
    permission_classes = [LaQuanTriVien]

    @extend_schema(parameters=[OpenApiParameter(name="hoc_ky_id", type=int, required=False)], tags=["Quản trị viên"])
    def get(self, request):
        hk_raw = request.query_params.get("hoc_ky_id")
        try:
            hoc_ky_id = int(hk_raw) if hk_raw else None
        except ValueError:
            hoc_ky_id = None
        return Response(KhoQuanTri.lay_thong_ke_he_thong(hoc_ky_id=hoc_ky_id))

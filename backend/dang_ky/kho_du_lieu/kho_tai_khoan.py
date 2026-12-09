from datetime import datetime
from django.contrib.auth.hashers import check_password, make_password
from django.db import transaction
from django.db.models import Q
from dang_ky.models import GiangVien, Khoa, NganhHoc, NhatKyKiemToan, SinhVien, TaiKhoan


class KhoTaiKhoan:
    @staticmethod
    def xac_thuc_dang_nhap(ten_dang_nhap: str, mat_khau: str, dia_chi_ip: str) -> TaiKhoan | None:
        # Ho tro dang nhap bang ten_dang_nhap, ma_sinh_vien hoac ma_giang_vien khong phan biet hoa thuong
        khoa_tim = ten_dang_nhap.strip()
        tai_khoan = TaiKhoan.objects.filter(ten_dang_nhap__iexact=khoa_tim).first()
        if not tai_khoan:
            sv = SinhVien.objects.select_related("tai_khoan").filter(ma_sinh_vien__iexact=khoa_tim).first()
            if sv:
                tai_khoan = sv.tai_khoan
        if not tai_khoan:
            gv = GiangVien.objects.select_related("tai_khoan").filter(ma_giang_vien__iexact=khoa_tim).first()
            if gv:
                tai_khoan = gv.tai_khoan

        if not tai_khoan or not tai_khoan.dang_hoat_dong:
            return None

        if not check_password(mat_khau, tai_khoan.mat_khau_bam):
            NhatKyKiemToan.objects.create(
                tai_khoan=tai_khoan,
                bang_tac_dong="tai_khoan",
                ban_ghi_id=tai_khoan.id,
                loai_hanh_dong="DANG_NHAP",
                trang_thai="THAT_BAI",
                du_lieu_moi=f'{{"ten_dang_nhap":"{tai_khoan.ten_dang_nhap}"}}',
                dia_chi_ip=dia_chi_ip,
            )
            return None

        tai_khoan.lan_dang_nhap_cuoi = datetime.now()
        tai_khoan.save(update_fields=["lan_dang_nhap_cuoi"])
        NhatKyKiemToan.objects.create(
            tai_khoan=tai_khoan,
            bang_tac_dong="tai_khoan",
            ban_ghi_id=tai_khoan.id,
            loai_hanh_dong="DANG_NHAP",
            trang_thai="THANH_CONG",
            du_lieu_moi=f'{{"vai_tro":"{tai_khoan.vai_tro}"}}',
            dia_chi_ip=dia_chi_ip,
        )
        return tai_khoan

    @staticmethod
    def lay_danh_sach_khoa():
        return list(Khoa.objects.order_by("ma_khoa").values("id", "ma_khoa", "ten_khoa", "email_lien_he", "so_dien_thoai"))

    @staticmethod
    def lay_danh_sach_nganh():
        return list(
            NganhHoc.objects.select_related("khoa")
            .order_by("ma_nganh")
            .values("id", "ma_nganh", "ten_nganh", "khoa_id", "khoa__ten_khoa", "tong_tin_chi_yeu_cau")
        )

    @staticmethod
    def lay_danh_sach_giang_vien():
        return list(
            GiangVien.objects.select_related("tai_khoan", "khoa")
            .order_by("ma_giang_vien")
            .values(
                "id",
                "ma_giang_vien",
                "hoc_vi",
                "chuyen_mon",
                "khoa_id",
                "khoa__ten_khoa",
                "tai_khoan__ho_ten",
            )
        )

    @staticmethod
    def lay_danh_sach_tai_khoan(vai_tro: str = "", tu_khoa: str = "", trang: int = 1, kich_thuoc: int = 20) -> dict:
        queryset = TaiKhoan.objects.order_by("id")
        if vai_tro:
            queryset = queryset.filter(vai_tro=vai_tro)
        if tu_khoa:
            queryset = queryset.filter(
                Q(ten_dang_nhap__icontains=tu_khoa)
                | Q(ho_ten__icontains=tu_khoa)
                | Q(email__icontains=tu_khoa)
            )
        tong = queryset.count()
        bat_dau = (trang - 1) * kich_thuoc
        # Chi chon cac cot an toan, tuyet doi khong tra mat_khau_bam
        du_lieu = list(
            queryset[bat_dau : bat_dau + kich_thuoc].values(
                "id",
                "ten_dang_nhap",
                "email",
                "ho_ten",
                "so_dien_thoai",
                "vai_tro",
                "dang_hoat_dong",
                "ngay_tao",
                "lan_dang_nhap_cuoi",
            )
        )
        return {"tong": tong, "trang": trang, "kich_thuoc": kich_thuoc, "ket_qua": du_lieu}

    @staticmethod
    @transaction.atomic
    def tao_tai_khoan(du_lieu: dict) -> TaiKhoan:
        mat_khau_bam = make_password(du_lieu["mat_khau"])
        return TaiKhoan.objects.create(
            ten_dang_nhap=du_lieu["ten_dang_nhap"].strip(),
            mat_khau_bam=mat_khau_bam,
            email=du_lieu["email"].strip(),
            ho_ten=du_lieu["ho_ten"].strip(),
            so_dien_thoai=(du_lieu.get("so_dien_thoai") or "").strip() or None,
            vai_tro=du_lieu["vai_tro"],
            dang_hoat_dong=du_lieu.get("dang_hoat_dong", True),
        )

    @staticmethod
    def cap_nhat_tai_khoan(tai_khoan_id: int, du_lieu: dict) -> TaiKhoan | None:
        tk = TaiKhoan.objects.filter(id=tai_khoan_id).first()
        if not tk:
            return None
        for truong in ("ho_ten", "email", "so_dien_thoai", "vai_tro", "dang_hoat_dong"):
            if truong in du_lieu:
                setattr(tk, truong, du_lieu[truong])
        if du_lieu.get("mat_khau"):
            tk.mat_khau_bam = make_password(du_lieu["mat_khau"])
        tk.save()
        return tk

from datetime import datetime
from decimal import Decimal
from django.db import models
from django.db.models import F, Q


class Khoa(models.Model):
    ma_khoa = models.CharField(max_length=20, unique=True)
    ten_khoa = models.CharField(max_length=120, unique=True)
    email_lien_he = models.EmailField(max_length=120, null=True, blank=True)
    so_dien_thoai = models.CharField(max_length=20, null=True, blank=True)
    ngay_tao = models.DateTimeField(default=datetime.now)

    class Meta:
        db_table = "khoa"

    def __str__(self) -> str:
        return f"{self.ma_khoa} - {self.ten_khoa}"


class NganhHoc(models.Model):
    ma_nganh = models.CharField(max_length=20, unique=True)
    ten_nganh = models.CharField(max_length=150)
    khoa = models.ForeignKey(
        Khoa,
        on_delete=models.PROTECT,
        db_column="khoa_id",
        related_name="ds_nganh_hoc",
    )
    tong_tin_chi_yeu_cau = models.SmallIntegerField(default=130, db_default=130)

    class Meta:
        db_table = "nganh_hoc"
        constraints = [
            models.UniqueConstraint(fields=["khoa", "ten_nganh"], name="uq_nganh_hoc_khoa_ten"),
            models.CheckConstraint(
                condition=Q(tong_tin_chi_yeu_cau__gte=60, tong_tin_chi_yeu_cau__lte=220),
                name="ck_nganh_hoc_tin_chi",
            ),
        ]

    def __str__(self) -> str:
        return f"{self.ma_nganh} - {self.ten_nganh}"


class TaiKhoan(models.Model):
    ten_dang_nhap = models.CharField(max_length=50, unique=True)
    mat_khau_bam = models.CharField(max_length=255)
    email = models.EmailField(max_length=150, unique=True)
    ho_ten = models.CharField(max_length=120)
    so_dien_thoai = models.CharField(max_length=20, null=True, blank=True)
    vai_tro = models.CharField(max_length=20)
    dang_hoat_dong = models.BooleanField(default=True, db_default=True)
    ngay_tao = models.DateTimeField(default=datetime.now)
    lan_dang_nhap_cuoi = models.DateTimeField(null=True, blank=True)

    class Meta:
        db_table = "tai_khoan"
        constraints = [
            models.CheckConstraint(
                condition=Q(vai_tro__in=["SINH_VIEN", "GIANG_VIEN", "BO_PHAN_DAO_TAO", "QUAN_TRI_VIEN"]),
                name="ck_tai_khoan_vai_tro",
            ),
        ]

    def __str__(self) -> str:
        return f"{self.ten_dang_nhap} ({self.vai_tro})"


class SinhVien(models.Model):
    # Phan cap 1-1 tu tai_khoan de tach thong tin dinh danh va ho so sinh vien dat 3NF
    tai_khoan = models.OneToOneField(
        TaiKhoan,
        on_delete=models.CASCADE,
        db_column="tai_khoan_id",
        related_name="sinh_vien",
    )
    ma_sinh_vien = models.CharField(max_length=20, unique=True)
    nganh_hoc = models.ForeignKey(
        NganhHoc,
        on_delete=models.PROTECT,
        db_column="nganh_hoc_id",
        related_name="ds_sinh_vien",
    )
    lop_hanh_chinh = models.CharField(max_length=30)
    khoa_nhap_hoc = models.SmallIntegerField()
    ngay_sinh = models.DateField()
    gioi_tinh = models.CharField(max_length=10, default="NAM", db_default="NAM")
    trang_thai_hoc_tap = models.CharField(max_length=20, default="DANG_HOC", db_default="DANG_HOC")

    class Meta:
        db_table = "sinh_vien"
        constraints = [
            models.CheckConstraint(
                condition=Q(khoa_nhap_hoc__gte=2000, khoa_nhap_hoc__lte=2100),
                name="ck_sinh_vien_khoa_nhap_hoc",
            ),
            models.CheckConstraint(
                condition=Q(gioi_tinh__in=["NAM", "NU", "KHAC"]),
                name="ck_sinh_vien_gioi_tinh",
            ),
            models.CheckConstraint(
                condition=Q(trang_thai_hoc_tap__in=["DANG_HOC", "BAO_LUU", "TOT_NGHIEP", "THOI_HOC"]),
                name="ck_sinh_vien_trang_thai",
            ),
        ]

    def __str__(self) -> str:
        return self.ma_sinh_vien


class GiangVien(models.Model):
    # Phan cap 1-1 tu tai_khoan cho ho so giang vien
    tai_khoan = models.OneToOneField(
        TaiKhoan,
        on_delete=models.CASCADE,
        db_column="tai_khoan_id",
        related_name="giang_vien",
    )
    ma_giang_vien = models.CharField(max_length=20, unique=True)
    khoa = models.ForeignKey(
        Khoa,
        on_delete=models.PROTECT,
        db_column="khoa_id",
        related_name="ds_giang_vien",
    )
    hoc_vi = models.CharField(max_length=50, default="Thạc sĩ", db_default="Thạc sĩ")
    chuyen_mon = models.CharField(max_length=150, null=True, blank=True)

    class Meta:
        db_table = "giang_vien"

    def __str__(self) -> str:
        return self.ma_giang_vien


class HocPhan(models.Model):
    ma_hoc_phan = models.CharField(max_length=20, unique=True)
    ten_hoc_phan = models.CharField(max_length=150)
    khoa = models.ForeignKey(
        Khoa,
        on_delete=models.PROTECT,
        db_column="khoa_id",
        related_name="ds_hoc_phan",
    )
    so_tin_chi = models.SmallIntegerField()
    so_tiet_ly_thuyet = models.SmallIntegerField(default=30, db_default=30)
    so_tiet_thuc_hanh = models.SmallIntegerField(default=15, db_default=15)
    trong_so_qua_trinh = models.DecimalField(
        max_digits=3,
        decimal_places=2,
        default=Decimal("0.30"),
        db_default=Decimal("0.30"),
    )
    mo_ta = models.TextField(null=True, blank=True)
    dang_ap_dung = models.BooleanField(default=True, db_default=True)

    class Meta:
        db_table = "hoc_phan"
        constraints = [
            models.CheckConstraint(
                condition=Q(so_tin_chi__gte=1, so_tin_chi__lte=15),
                name="ck_hoc_phan_tin_chi",
            ),
            models.CheckConstraint(
                condition=Q(so_tiet_ly_thuyet__gte=0),
                name="ck_hoc_phan_tiet_lt",
            ),
            models.CheckConstraint(
                condition=Q(so_tiet_thuc_hanh__gte=0),
                name="ck_hoc_phan_tiet_th",
            ),
            models.CheckConstraint(
                condition=Q(trong_so_qua_trinh__gte=Decimal("0.00"), trong_so_qua_trinh__lte=Decimal("0.50")),
                name="ck_hoc_phan_trong_so",
            ),
            models.CheckConstraint(
                condition=Q(so_tiet_ly_thuyet__gt=0) | Q(so_tiet_thuc_hanh__gt=0),
                name="ck_hoc_phan_tong_tiet",
            ),
        ]

    def __str__(self) -> str:
        return f"{self.ma_hoc_phan} - {self.ten_hoc_phan}"


class TienQuyet(models.Model):
    # Quan he de quy M:N giua cac hoc phan de bieu dien chuoi tien quyet va song hanh
    hoc_phan = models.ForeignKey(
        HocPhan,
        on_delete=models.PROTECT,
        db_column="hoc_phan_id",
        related_name="ds_tien_quyet_yeu_cau",
    )
    hoc_phan_tien_quyet = models.ForeignKey(
        HocPhan,
        on_delete=models.PROTECT,
        db_column="hoc_phan_tien_quyet_id",
        related_name="ds_la_tien_quyet_cua",
    )
    loai_rang_buoc = models.CharField(max_length=20, default="TIEN_QUYET", db_default="TIEN_QUYET")
    diem_toi_thieu_dat = models.DecimalField(
        max_digits=4,
        decimal_places=2,
        default=Decimal("4.00"),
        db_default=Decimal("4.00"),
    )

    class Meta:
        db_table = "tien_quyet"
        constraints = [
            models.UniqueConstraint(
                fields=["hoc_phan", "hoc_phan_tien_quyet"],
                name="uq_tien_quyet_cap",
            ),
            models.CheckConstraint(
                condition=~Q(hoc_phan=F("hoc_phan_tien_quyet")),
                name="ck_tien_quyet_khac_nhau",
            ),
            models.CheckConstraint(
                condition=Q(loai_rang_buoc__in=["TIEN_QUYET", "SONG_HANH"]),
                name="ck_tien_quyet_loai",
            ),
            models.CheckConstraint(
                condition=Q(diem_toi_thieu_dat__gte=Decimal("0.00"), diem_toi_thieu_dat__lte=Decimal("10.00")),
                name="ck_tien_quyet_diem",
            ),
        ]


class HocKy(models.Model):
    ma_hoc_ky = models.CharField(max_length=20, unique=True)
    ten_hoc_ky = models.CharField(max_length=100)
    nam_hoc_bat_dau = models.SmallIntegerField()
    nam_hoc_ket_thuc = models.SmallIntegerField()
    thu_tu_hoc_ky = models.SmallIntegerField()
    ngay_bat_dau = models.DateField()
    ngay_ket_thuc = models.DateField()
    han_bat_dau_dang_ky = models.DateTimeField()
    han_ket_thuc_dang_ky = models.DateTimeField()
    so_tin_chi_toi_da = models.SmallIntegerField(default=24, db_default=24)
    dang_mo_dang_ky = models.BooleanField(default=False, db_default=False)

    class Meta:
        db_table = "hoc_ky"
        constraints = [
            models.UniqueConstraint(
                fields=["nam_hoc_bat_dau", "thu_tu_hoc_ky"],
                name="uq_hoc_ky_nam_thu_tu",
            ),
            models.CheckConstraint(
                condition=Q(nam_hoc_bat_dau__gte=2000, nam_hoc_bat_dau__lte=2100),
                name="ck_hoc_ky_nam_bat_dau",
            ),
            models.CheckConstraint(
                condition=Q(nam_hoc_ket_thuc=F("nam_hoc_bat_dau") + 1),
                name="ck_hoc_ky_nam_lien_ke",
            ),
            models.CheckConstraint(
                condition=Q(thu_tu_hoc_ky__in=[1, 2, 3]),
                name="ck_hoc_ky_thu_tu",
            ),
            models.CheckConstraint(
                condition=Q(ngay_ket_thuc__gt=F("ngay_bat_dau")),
                name="ck_hoc_ky_ngay_hop_le",
            ),
            models.CheckConstraint(
                condition=Q(han_ket_thuc_dang_ky__gt=F("han_bat_dau_dang_ky")),
                name="ck_hoc_ky_han_dk_hop_le",
            ),
            models.CheckConstraint(
                condition=Q(so_tin_chi_toi_da__gte=1, so_tin_chi_toi_da__lte=30),
                name="ck_hoc_ky_tin_chi_toi_da",
            ),
        ]

    def __str__(self) -> str:
        return self.ma_hoc_ky


class PhongHoc(models.Model):
    ma_phong = models.CharField(max_length=20, unique=True)
    toa_nha = models.CharField(max_length=50)
    tang = models.SmallIntegerField(default=1, db_default=1)
    suc_chua = models.SmallIntegerField()
    loai_phong = models.CharField(max_length=20, default="LY_THUYET", db_default="LY_THUYET")
    dang_hoat_dong = models.BooleanField(default=True, db_default=True)

    class Meta:
        db_table = "phong_hoc"
        constraints = [
            models.CheckConstraint(condition=Q(tang__gte=1, tang__lte=30), name="ck_phong_hoc_tang"),
            models.CheckConstraint(condition=Q(suc_chua__gte=10, suc_chua__lte=500), name="ck_phong_hoc_suc_chua"),
            models.CheckConstraint(
                condition=Q(loai_phong__in=["LY_THUYET", "THUC_HANH", "HOI_TRUONG"]),
                name="ck_phong_hoc_loai",
            ),
        ]

    def __str__(self) -> str:
        return f"{self.ma_phong} ({self.toa_nha})"


class LopHocPhan(models.Model):
    ma_lop_hoc_phan = models.CharField(max_length=30, unique=True)
    hoc_phan = models.ForeignKey(
        HocPhan,
        on_delete=models.PROTECT,
        db_column="hoc_phan_id",
        related_name="ds_lop_hoc_phan",
    )
    hoc_ky = models.ForeignKey(
        HocKy,
        on_delete=models.PROTECT,
        db_column="hoc_ky_id",
        related_name="ds_lop_hoc_phan",
    )
    giang_vien = models.ForeignKey(
        GiangVien,
        on_delete=models.PROTECT,
        db_column="giang_vien_id",
        related_name="ds_lop_giang_day",
    )
    si_so_toi_da = models.SmallIntegerField()
    trang_thai = models.CharField(max_length=20, default="MO_DANG_KY", db_default="MO_DANG_KY")
    ngay_tao = models.DateTimeField(default=datetime.now)

    class Meta:
        db_table = "lop_hoc_phan"
        constraints = [
            models.CheckConstraint(
                condition=Q(si_so_toi_da__gte=1, si_so_toi_da__lte=300),
                name="ck_lop_hoc_phan_si_so",
            ),
            models.CheckConstraint(
                condition=Q(trang_thai__in=["MO_DANG_KY", "DANG_HOC", "DA_KHOA", "DA_HUY"]),
                name="ck_lop_hoc_phan_trang_thai",
            ),
        ]

    def __str__(self) -> str:
        return self.ma_lop_hoc_phan


class LichHoc(models.Model):
    # Thuc the yeu phu thuoc hoan toan vao lop_hoc_phan qua (lop_hoc_phan_id, thu_tu_buoi)
    lop_hoc_phan = models.ForeignKey(
        LopHocPhan,
        on_delete=models.CASCADE,
        db_column="lop_hoc_phan_id",
        related_name="ds_lich_hoc",
    )
    thu_tu_buoi = models.SmallIntegerField()
    phong_hoc = models.ForeignKey(
        PhongHoc,
        on_delete=models.PROTECT,
        db_column="phong_hoc_id",
        related_name="ds_lich_hoc",
    )
    thu_trong_tuan = models.SmallIntegerField()
    tiet_bat_dau = models.SmallIntegerField()
    tiet_ket_thuc = models.SmallIntegerField()
    tuan_bat_dau = models.SmallIntegerField(default=1, db_default=1)
    tuan_ket_thuc = models.SmallIntegerField(default=15, db_default=15)

    class Meta:
        db_table = "lich_hoc"
        constraints = [
            models.UniqueConstraint(fields=["lop_hoc_phan", "thu_tu_buoi"], name="uq_lich_hoc_lop_buoi"),
            models.CheckConstraint(condition=Q(thu_tu_buoi__gte=1, thu_tu_buoi__lte=10), name="ck_lich_hoc_thu_tu_buoi"),
            models.CheckConstraint(condition=Q(thu_trong_tuan__gte=2, thu_trong_tuan__lte=8), name="ck_lich_hoc_thu"),
            models.CheckConstraint(condition=Q(tiet_bat_dau__gte=1, tiet_bat_dau__lte=12), name="ck_lich_hoc_tiet_bd"),
            models.CheckConstraint(condition=Q(tiet_ket_thuc__gte=1, tiet_ket_thuc__lte=12), name="ck_lich_hoc_tiet_kt"),
            models.CheckConstraint(condition=Q(tiet_ket_thuc__gte=F("tiet_bat_dau")), name="ck_lich_hoc_tiet_hop_le"),
            models.CheckConstraint(condition=Q(tuan_bat_dau__gte=1, tuan_bat_dau__lte=25), name="ck_lich_hoc_tuan_bd"),
            models.CheckConstraint(condition=Q(tuan_ket_thuc__gte=1, tuan_ket_thuc__lte=25), name="ck_lich_hoc_tuan_kt"),
            models.CheckConstraint(condition=Q(tuan_ket_thuc__gte=F("tuan_bat_dau")), name="ck_lich_hoc_tuan_hop_le"),
        ]


class DangKyHocPhan(models.Model):
    sinh_vien = models.ForeignKey(
        SinhVien,
        on_delete=models.PROTECT,
        db_column="sinh_vien_id",
        related_name="ds_dang_ky",
    )
    lop_hoc_phan = models.ForeignKey(
        LopHocPhan,
        on_delete=models.PROTECT,
        db_column="lop_hoc_phan_id",
        related_name="ds_dang_ky",
    )
    thoi_gian_dang_ky = models.DateTimeField(default=datetime.now)
    trang_thai = models.CharField(max_length=20, default="DA_DANG_KY", db_default="DA_DANG_KY")
    thoi_gian_huy = models.DateTimeField(null=True, blank=True)
    ly_do_huy = models.CharField(max_length=255, null=True, blank=True)

    class Meta:
        db_table = "dang_ky_hoc_phan"
        constraints = [
            models.UniqueConstraint(fields=["sinh_vien", "lop_hoc_phan"], name="uq_dang_ky_sv_lop"),
            models.CheckConstraint(
                condition=Q(trang_thai__in=["DA_DANG_KY", "DA_HUY"]),
                name="ck_dang_ky_trang_thai",
            ),
            models.CheckConstraint(
                condition=(
                    Q(trang_thai="DA_DANG_KY", thoi_gian_huy__isnull=True)
                    | Q(trang_thai="DA_HUY", thoi_gian_huy__isnull=False)
                ),
                name="ck_dang_ky_thoi_gian_huy",
            ),
        ]


class KetQuaHocTap(models.Model):
    # Luu 3 dau diem thanh phan va trang thai duyet cua phong dao tao; diem tong ket tinh dong de giu 3NF
    dang_ky = models.OneToOneField(
        DangKyHocPhan,
        on_delete=models.CASCADE,
        db_column="dang_ky_id",
        related_name="ket_qua",
    )
    diem_chuyen_can = models.DecimalField(max_digits=4, decimal_places=2)
    diem_giua_ky = models.DecimalField(max_digits=4, decimal_places=2)
    diem_cuoi_ky = models.DecimalField(max_digits=4, decimal_places=2)
    nguoi_nhap = models.ForeignKey(
        TaiKhoan,
        on_delete=models.SET_NULL,
        null=True,
        blank=True,
        db_column="nguoi_nhap_id",
        related_name="ds_ket_qua_da_nhap",
    )
    ngay_cap_nhat = models.DateTimeField(default=datetime.now)
    trang_thai_duyet = models.CharField(max_length=20, default="DA_DUYET", db_default="DA_DUYET")
    nguoi_duyet = models.ForeignKey(
        TaiKhoan,
        on_delete=models.PROTECT,
        null=True,
        blank=True,
        db_column="nguoi_duyet_id",
        related_name="ds_ket_qua_da_duyet",
    )
    ngay_duyet = models.DateTimeField(null=True, blank=True)
    ghi_chu = models.CharField(max_length=255, null=True, blank=True)

    class Meta:
        db_table = "ket_qua_hoc_tap"
        constraints = [
            models.CheckConstraint(
                condition=Q(diem_chuyen_can__gte=Decimal("0.00"), diem_chuyen_can__lte=Decimal("10.00")),
                name="ck_ket_qua_diem_cc",
            ),
            models.CheckConstraint(
                condition=Q(diem_giua_ky__gte=Decimal("0.00"), diem_giua_ky__lte=Decimal("10.00")),
                name="ck_ket_qua_diem_gk",
            ),
            models.CheckConstraint(
                condition=Q(diem_cuoi_ky__gte=Decimal("0.00"), diem_cuoi_ky__lte=Decimal("10.00")),
                name="ck_ket_qua_diem_ck",
            ),
            models.CheckConstraint(
                condition=Q(trang_thai_duyet__in=["CHO_DUYET", "DA_DUYET", "TU_CHOI"]),
                name="ck_ket_qua_trang_thai_duyet",
            ),
        ]


class ThangDiem(models.Model):
    diem_chu = models.CharField(max_length=5, unique=True)
    diem_toi_thieu = models.DecimalField(max_digits=4, decimal_places=2)
    diem_toi_da = models.DecimalField(max_digits=4, decimal_places=2)
    diem_he_4 = models.DecimalField(max_digits=3, decimal_places=2)
    dat_mon = models.BooleanField()

    class Meta:
        db_table = "thang_diem"
        constraints = [
            models.CheckConstraint(
                condition=Q(diem_toi_thieu__gte=Decimal("0.00"), diem_toi_thieu__lte=Decimal("10.00")),
                name="ck_thang_diem_toi_thieu",
            ),
            models.CheckConstraint(
                condition=Q(diem_toi_da__gte=Decimal("0.00"), diem_toi_da__lte=Decimal("10.00")),
                name="ck_thang_diem_toi_da",
            ),
            models.CheckConstraint(
                condition=Q(diem_toi_da__gte=F("diem_toi_thieu")),
                name="ck_thang_diem_khoang",
            ),
            models.CheckConstraint(
                condition=Q(diem_he_4__gte=Decimal("0.00"), diem_he_4__lte=Decimal("4.00")),
                name="ck_thang_diem_he_4",
            ),
        ]


class NhatKyKiemToan(models.Model):
    tai_khoan = models.ForeignKey(
        TaiKhoan,
        on_delete=models.SET_NULL,
        null=True,
        blank=True,
        db_column="tai_khoan_id",
        related_name="ds_nhat_ky",
    )
    bang_tac_dong = models.CharField(max_length=64)
    ban_ghi_id = models.BigIntegerField(null=True, blank=True)
    loai_hanh_dong = models.CharField(max_length=30)
    trang_thai = models.CharField(max_length=20, default="THANH_CONG", db_default="THANH_CONG")
    du_lieu_cu = models.TextField(null=True, blank=True)
    du_lieu_moi = models.TextField(null=True, blank=True)
    dia_chi_ip = models.CharField(max_length=45, null=True, blank=True)
    thoi_gian_thuc_hien = models.DateTimeField(default=datetime.now)

    class Meta:
        db_table = "nhat_ky_kiem_toan"
        constraints = [
            models.CheckConstraint(
                condition=Q(
                    loai_hanh_dong__in=[
                        "THEM",
                        "SUA",
                        "XOA",
                        "DANG_KY",
                        "HUY_DANG_KY",
                        "NHAP_DIEM",
                        "DANG_NHAP",
                    ]
                ),
                name="ck_nhat_ky_loai_hanh_dong",
            ),
            models.CheckConstraint(
                condition=Q(trang_thai__in=["THANH_CONG", "THAT_BAI"]),
                name="ck_nhat_ky_trang_thai",
            ),
        ]

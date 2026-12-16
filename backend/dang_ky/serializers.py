from rest_framework import serializers


class DangNhapSerializer(serializers.Serializer):
    ten_dang_nhap = serializers.CharField(max_length=50)
    mat_khau = serializers.CharField(max_length=128, write_only=True)
    vai_tro = serializers.ChoiceField(
        choices=["SINH_VIEN", "GIANG_VIEN", "BO_PHAN_DAO_TAO", "QUAN_TRI_VIEN"],
        required=False,
        allow_blank=True,
    )
    ghi_nho = serializers.BooleanField(required=False, default=False)


class DangKyHocPhanSerializer(serializers.Serializer):
    lop_hoc_phan_id = serializers.IntegerField(min_value=1)


class HuyDangKySerializer(serializers.Serializer):
    lop_hoc_phan_id = serializers.IntegerField(min_value=1)
    ly_do_huy = serializers.CharField(max_length=255, required=False, allow_blank=True, default="Sinh viên chủ động hủy học phần")


class HocKyTaoSerializer(serializers.Serializer):
    ma_hoc_ky = serializers.CharField(max_length=20)
    ten_hoc_ky = serializers.CharField(max_length=100)
    nam_hoc_bat_dau = serializers.IntegerField(min_value=2000, max_value=2100)
    nam_hoc_ket_thuc = serializers.IntegerField(min_value=2001, max_value=2101)
    thu_tu_hoc_ky = serializers.IntegerField(min_value=1, max_value=3)
    ngay_bat_dau = serializers.DateField()
    ngay_ket_thuc = serializers.DateField()
    han_bat_dau_dang_ky = serializers.DateTimeField()
    han_ket_thuc_dang_ky = serializers.DateTimeField()
    so_tin_chi_toi_da = serializers.IntegerField(min_value=1, max_value=30, default=24)
    dang_mo_dang_ky = serializers.BooleanField(default=False)


class HocKyCapNhatSerializer(serializers.Serializer):
    ten_hoc_ky = serializers.CharField(max_length=100, required=False)
    han_bat_dau_dang_ky = serializers.DateTimeField(required=False)
    han_ket_thuc_dang_ky = serializers.DateTimeField(required=False)
    so_tin_chi_toi_da = serializers.IntegerField(min_value=1, max_value=30, required=False)
    dang_mo_dang_ky = serializers.BooleanField(required=False)


class HocPhanSerializer(serializers.Serializer):
    ma_hoc_phan = serializers.CharField(max_length=20)
    ten_hoc_phan = serializers.CharField(max_length=150)
    khoa_id = serializers.IntegerField(min_value=1)
    so_tin_chi = serializers.IntegerField(min_value=1, max_value=15)
    so_tiet_ly_thuyet = serializers.IntegerField(min_value=0, default=30)
    so_tiet_thuc_hanh = serializers.IntegerField(min_value=0, default=15)
    trong_so_qua_trinh = serializers.DecimalField(max_digits=3, decimal_places=2, min_value=0, max_value=0.5, default=0.3)
    mo_ta = serializers.CharField(required=False, allow_blank=True, allow_null=True)
    dang_ap_dung = serializers.BooleanField(default=True)


class HocPhanCapNhatSerializer(serializers.Serializer):
    ten_hoc_phan = serializers.CharField(max_length=150, required=False)
    khoa_id = serializers.IntegerField(min_value=1, required=False)
    so_tin_chi = serializers.IntegerField(min_value=1, max_value=15, required=False)
    so_tiet_ly_thuyet = serializers.IntegerField(min_value=0, required=False)
    so_tiet_thuc_hanh = serializers.IntegerField(min_value=0, required=False)
    trong_so_qua_trinh = serializers.DecimalField(max_digits=3, decimal_places=2, min_value=0, max_value=0.5, required=False)
    mo_ta = serializers.CharField(required=False, allow_blank=True, allow_null=True)
    dang_ap_dung = serializers.BooleanField(required=False)


class TienQuyetTaoSerializer(serializers.Serializer):
    hoc_phan_id = serializers.IntegerField(min_value=1)
    hoc_phan_tien_quyet_id = serializers.IntegerField(min_value=1)
    loai_rang_buoc = serializers.ChoiceField(choices=["TIEN_QUYET", "SONG_HANH"], default="TIEN_QUYET")
    diem_toi_thieu_dat = serializers.DecimalField(max_digits=4, decimal_places=2, min_value=0, max_value=10, default=4.0)


class LopHocPhanTaoSerializer(serializers.Serializer):
    ma_lop_hoc_phan = serializers.CharField(max_length=30)
    hoc_phan_id = serializers.IntegerField(min_value=1)
    hoc_ky_id = serializers.IntegerField(min_value=1)
    giang_vien_id = serializers.IntegerField(min_value=1)
    si_so_toi_da = serializers.IntegerField(min_value=1, max_value=300)
    trang_thai = serializers.ChoiceField(choices=["MO_DANG_KY", "DANG_HOC", "DA_KHOA", "DA_HUY"], default="MO_DANG_KY")


class LopHocPhanCapNhatSerializer(serializers.Serializer):
    ma_lop_hoc_phan = serializers.CharField(max_length=30, required=False)
    hoc_phan_id = serializers.IntegerField(min_value=1, required=False)
    giang_vien_id = serializers.IntegerField(min_value=1, required=False)
    si_so_toi_da = serializers.IntegerField(min_value=1, max_value=300, required=False)
    trang_thai = serializers.ChoiceField(choices=["MO_DANG_KY", "DANG_HOC", "DA_KHOA", "DA_HUY"], required=False)


class LichHocTaoSerializer(serializers.Serializer):
    lop_hoc_phan_id = serializers.IntegerField(min_value=1)
    thu_tu_buoi = serializers.IntegerField(min_value=1, max_value=10, default=1)
    phong_hoc_id = serializers.IntegerField(min_value=1)
    thu_trong_tuan = serializers.IntegerField(min_value=2, max_value=8)
    tiet_bat_dau = serializers.IntegerField(min_value=1, max_value=12)
    tiet_ket_thuc = serializers.IntegerField(min_value=1, max_value=12)
    tuan_bat_dau = serializers.IntegerField(min_value=1, max_value=25, default=1)
    tuan_ket_thuc = serializers.IntegerField(min_value=1, max_value=25, default=15)


class NhapDiemSerializer(serializers.Serializer):
    dang_ky_id = serializers.IntegerField(min_value=1)
    diem_chuyen_can = serializers.DecimalField(max_digits=4, decimal_places=2, min_value=0, max_value=10)
    diem_giua_ky = serializers.DecimalField(max_digits=4, decimal_places=2, min_value=0, max_value=10)
    diem_cuoi_ky = serializers.DecimalField(max_digits=4, decimal_places=2, min_value=0, max_value=10)
    ghi_chu = serializers.CharField(max_length=255, required=False, allow_blank=True, allow_null=True)


class DuyetDiemSerializer(serializers.Serializer):
    ket_qua_id = serializers.IntegerField(min_value=1, required=False)
    ds_ket_qua_id = serializers.ListField(
        child=serializers.IntegerField(min_value=1),
        required=False,
        allow_empty=False,
    )
    hanh_dong = serializers.ChoiceField(choices=["DA_DUYET", "TU_CHOI"], default="DA_DUYET")
    ghi_chu = serializers.CharField(max_length=255, required=False, allow_blank=True, allow_null=True)

    def validate(self, attrs):
        if not attrs.get("ket_qua_id") and not attrs.get("ds_ket_qua_id"):
            raise serializers.ValidationError("Vui lòng cung cấp ket_qua_id hoặc danh sách ds_ket_qua_id.")
        return attrs


class TaiKhoanTaoSerializer(serializers.Serializer):
    ten_dang_nhap = serializers.CharField(max_length=50)
    mat_khau = serializers.CharField(min_length=6, max_length=128, write_only=True)
    email = serializers.EmailField(max_length=150)
    ho_ten = serializers.CharField(max_length=120)
    so_dien_thoai = serializers.CharField(max_length=20, required=False, allow_blank=True, allow_null=True)
    vai_tro = serializers.ChoiceField(choices=["SINH_VIEN", "GIANG_VIEN", "BO_PHAN_DAO_TAO", "QUAN_TRI_VIEN"])
    dang_hoat_dong = serializers.BooleanField(default=True)


class TaiKhoanCapNhatSerializer(serializers.Serializer):
    email = serializers.EmailField(max_length=150, required=False)
    ho_ten = serializers.CharField(max_length=120, required=False)
    so_dien_thoai = serializers.CharField(max_length=20, required=False, allow_blank=True, allow_null=True)
    vai_tro = serializers.ChoiceField(choices=["SINH_VIEN", "GIANG_VIEN", "BO_PHAN_DAO_TAO", "QUAN_TRI_VIEN"], required=False)
    dang_hoat_dong = serializers.BooleanField(required=False)
    mat_khau = serializers.CharField(min_length=6, max_length=128, write_only=True, required=False, allow_blank=True)

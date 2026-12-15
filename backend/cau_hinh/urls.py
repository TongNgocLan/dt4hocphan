from django.db import connection
from django.http import JsonResponse
from django.urls import include, path
from drf_spectacular.views import SpectacularAPIView, SpectacularSwaggerView


def kiem_tra_suc_khoe(request):
    # Truy van truc tiep ten CSDL va login SQL hien tai de xac nhan ket noi khong dung sa
    with connection.cursor() as cursor:
        cursor.execute("SELECT DB_NAME(), SUSER_SNAME()")
        ten_csdl, login_sql = cursor.fetchone()
    return JsonResponse({"trang_thai": "ok", "database": ten_csdl, "login_sql": login_sql})


urlpatterns = [
    path("api/suc-khoe/", kiem_tra_suc_khoe, name="kiem_tra_suc_khoe"),
    path("api/schema/", SpectacularAPIView.as_view(), name="api_schema"),
    path("api/docs/", SpectacularSwaggerView.as_view(url_name="api_schema"), name="api_docs"),
    path("", include("dang_ky.urls")),
]

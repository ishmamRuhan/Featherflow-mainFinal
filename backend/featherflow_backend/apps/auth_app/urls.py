"""Auth app URLs"""

from django.urls import path, include
from rest_framework.routers import DefaultRouter
from featherflow_backend.apps.auth_app.views import UserViewSet, RolePermissionViewSet

router = DefaultRouter()
router.register(r'users', UserViewSet, basename='user')
router.register(r'role-permissions', RolePermissionViewSet, basename='role-permission')

app_name = 'auth'

urlpatterns = [
    path('', include(router.urls)),
]

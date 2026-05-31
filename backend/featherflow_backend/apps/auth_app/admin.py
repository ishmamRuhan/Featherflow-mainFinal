"""Auth app admin"""

from django.contrib import admin
from django.contrib.auth import get_user_model
from featherflow_backend.apps.auth_app.models import RolePermission, FirebaseTokenCache

User = get_user_model()

try:
    admin.site.unregister(User)
except admin.sites.NotRegistered:
    pass


@admin.register(User)
class UserAdmin(admin.ModelAdmin):
    list_display = ['email', 'first_name', 'last_name', 'role', 'is_active', 'is_suspended', 'created_at']
    list_filter = ['role', 'is_active', 'is_suspended', 'created_at']
    search_fields = ['email', 'first_name', 'last_name']
    readonly_fields = ['id', 'created_at', 'updated_at', 'login_count', 'last_login_at']
    fieldsets = (
        ('Account', {'fields': ('id', 'email', 'firebase_uid', 'password')}),
        ('Personal Info', {'fields': ('first_name', 'last_name', 'phone_number', 'profile_picture_url', 'bio')}),
        ('Role & Permissions', {'fields': ('role', 'is_staff', 'is_superuser', 'groups', 'user_permissions')}),
        ('Status', {'fields': ('is_active', 'is_email_verified', 'is_phone_verified')}),
        ('Suspension', {'fields': ('is_suspended', 'suspension_reason', 'suspended_until')}),
        ('Login History', {'fields': ('last_login', 'last_login_at', 'last_login_ip', 'login_count')}),
        ('Other', {'fields': ('preferred_language', 'created_at', 'updated_at')}),
    )


@admin.register(RolePermission)
class RolePermissionAdmin(admin.ModelAdmin):
    list_display = ['role', 'permission', 'created_at']
    list_filter = ['role', 'permission']
    search_fields = ['role', 'permission']


@admin.register(FirebaseTokenCache)
class FirebaseTokenCacheAdmin(admin.ModelAdmin):
    list_display = ['user', 'firebase_uid', 'last_verified_at']
    readonly_fields = ['firebase_uid', 'token_hash', 'last_verified_at']

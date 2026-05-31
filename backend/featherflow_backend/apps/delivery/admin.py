from django.contrib import admin
from featherflow_backend.apps.delivery.models import (
    DeliveryProfile, DeliveryOrder, DeliveryEarning, DeliveryAttendance
)


@admin.register(DeliveryProfile)
class DeliveryProfileAdmin(admin.ModelAdmin):
    list_display = ['user', 'vehicle_type', 'vehicle_registration', 'is_verified']
    list_filter = ['vehicle_type', 'is_verified']
    search_fields = ['user__email']


@admin.register(DeliveryOrder)
class DeliveryOrderAdmin(admin.ModelAdmin):
    list_display = ['order', 'assigned_to', 'status', 'delivery_fee', 'assigned_at']
    list_filter = ['status']
    search_fields = ['assigned_to__email']


@admin.register(DeliveryEarning)
class DeliveryEarningAdmin(admin.ModelAdmin):
    list_display = ['delivery_agent', 'amount', 'payment_status', 'payment_date']
    list_filter = ['payment_status']
    search_fields = ['delivery_agent__email']


@admin.register(DeliveryAttendance)
class DeliveryAttendanceAdmin(admin.ModelAdmin):
    list_display = ['agent', 'date', 'status', 'check_in_time', 'check_out_time']
    list_filter = ['status']
    search_fields = ['agent__email']

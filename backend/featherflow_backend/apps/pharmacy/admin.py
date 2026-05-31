from django.contrib import admin
from featherflow_backend.apps.pharmacy.models import (
    PharmacyProfile, Medicine, MedicineInventory, PharmacyOrder, PharmacyOrderItem
)


@admin.register(PharmacyProfile)
class PharmacyProfileAdmin(admin.ModelAdmin):
    list_display = ['business_name', 'user', 'is_verified']
    list_filter = ['is_verified']
    search_fields = ['business_name', 'user__email']


@admin.register(Medicine)
class MedicineAdmin(admin.ModelAdmin):
    list_display = ['name', 'category', 'requires_prescription']
    list_filter = ['category', 'requires_prescription']
    search_fields = ['name']


class MedicineInventoryAdmin(admin.ModelAdmin):
    list_display = ['medicine', 'pharmacy', 'quantity', 'unit_price', 'status', 'expiry_date']
    list_filter = ['status']
    search_fields = ['medicine__name', 'pharmacy__email']


admin.site.register(MedicineInventory, MedicineInventoryAdmin)


class PharmacyOrderItemInline(admin.TabularInline):
    model = PharmacyOrderItem
    extra = 0


@admin.register(PharmacyOrder)
class PharmacyOrderAdmin(admin.ModelAdmin):
    list_display = ['id', 'farmer', 'pharmacy', 'status', 'total_amount', 'created_at']
    list_filter = ['status']
    search_fields = ['farmer__email', 'pharmacy__email']
    inlines = [PharmacyOrderItemInline]

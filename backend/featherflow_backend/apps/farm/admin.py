"""Farm app admin"""

from django.contrib import admin
from featherflow_backend.apps.farm.models import Farm, Shed, Batch, MortalityLog, FarmEquipment


@admin.register(Farm)
class FarmAdmin(admin.ModelAdmin):
    list_display = ['name', 'owner', 'type_of_farm', 'status', 'total_sheds', 'total_capacity', 'created_at']
    list_filter = ['status', 'type_of_farm', 'created_at']
    search_fields = ['name', 'owner__email', 'address', 'city']
    readonly_fields = ['id', 'created_at', 'updated_at']
    fieldsets = (
        ('Basic Info', {'fields': ('id', 'name', 'description', 'owner')}),
        ('Location', {'fields': ('location', 'address', 'city', 'state', 'postal_code', 'country')}),
        ('Details', {'fields': ('total_area', 'type_of_farm', 'status')}),
        ('Contact', {'fields': ('phone_number', 'email')}),
        ('Infrastructure', {'fields': ('total_sheds', 'total_capacity')}),
        ('Audit', {'fields': ('created_at', 'updated_at', 'created_by', 'updated_by')}),
    )


@admin.register(Shed)
class ShedAdmin(admin.ModelAdmin):
    list_display = ['name', 'shed_number', 'farm', 'capacity', 'status', 'created_at']
    list_filter = ['status', 'construction_type', 'ventilation_type', 'created_at']
    search_fields = ['name', 'shed_number', 'farm__name']
    readonly_fields = ['id', 'created_at', 'updated_at']


@admin.register(Batch)
class BatchAdmin(admin.ModelAdmin):
    list_display = ['batch_number', 'shed', 'bird_type', 'total_birds', 'status', 'start_date', 'created_at']
    list_filter = ['status', 'bird_type', 'start_date', 'created_at']
    search_fields = ['batch_number', 'shed__name', 'notes']
    readonly_fields = ['id', 'age_in_days', 'created_at', 'updated_at']


@admin.register(MortalityLog)
class MortalityLogAdmin(admin.ModelAdmin):
    list_display = ['batch', 'date', 'count', 'cause', 'recorded_by', 'created_at']
    list_filter = ['cause', 'date', 'created_at']
    search_fields = ['batch__batch_number', 'description']
    readonly_fields = ['id', 'created_at', 'updated_at']


@admin.register(FarmEquipment)
class FarmEquipmentAdmin(admin.ModelAdmin):
    list_display = ['name', 'farm', 'equipment_type', 'status', 'purchase_date', 'created_at']
    list_filter = ['equipment_type', 'status', 'purchase_date']
    search_fields = ['name', 'farm__name']
    readonly_fields = ['id', 'created_at', 'updated_at']

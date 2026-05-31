from django.contrib import admin
from featherflow_backend.apps.disease_detection.models import (
    DiseaseCategory, Disease, DiseaseScan, ScanResult
)


@admin.register(DiseaseCategory)
class DiseaseCategoryAdmin(admin.ModelAdmin):
    list_display = ['name', 'created_at']
    search_fields = ['name']


@admin.register(Disease)
class DiseaseAdmin(admin.ModelAdmin):
    list_display = ['name', 'category', 'created_at']
    list_filter = ['category']
    search_fields = ['name', 'symptoms']


@admin.register(DiseaseScan)
class DiseaseScanAdmin(admin.ModelAdmin):
    list_display = ['farm', 'status', 'scan_date', 'scanned_by']
    list_filter = ['status', 'scan_date']
    search_fields = ['farm__name']


@admin.register(ScanResult)
class ScanResultAdmin(admin.ModelAdmin):
    list_display = ['scan', 'disease', 'confidence_score', 'is_confirmed']
    list_filter = ['is_confirmed']

from django.contrib import admin
from featherflow_backend.apps.consultation.models import (
    DoctorProfile, Consultation, CaseNote, Prescription, DoctorEarning
)


@admin.register(DoctorProfile)
class DoctorProfileAdmin(admin.ModelAdmin):
    list_display = ['user', 'specialty', 'consultation_mode', 'is_verified', 'is_available']
    list_filter = ['consultation_mode', 'is_verified', 'is_available']
    search_fields = ['user__email', 'specialty']


@admin.register(Consultation)
class ConsultationAdmin(admin.ModelAdmin):
    list_display = ['farmer', 'doctor', 'date', 'status', 'consultation_type', 'fee']
    list_filter = ['status', 'consultation_type']
    search_fields = ['farmer__email', 'doctor__email']


@admin.register(CaseNote)
class CaseNoteAdmin(admin.ModelAdmin):
    list_display = ['consultation', 'doctor', 'created_at']
    search_fields = ['doctor__email']


@admin.register(Prescription)
class PrescriptionAdmin(admin.ModelAdmin):
    list_display = ['doctor', 'farmer', 'consultation', 'issued_at']
    search_fields = ['doctor__email', 'farmer__email']


@admin.register(DoctorEarning)
class DoctorEarningAdmin(admin.ModelAdmin):
    list_display = ['doctor', 'amount', 'payment_status', 'payment_date']
    list_filter = ['payment_status']
    search_fields = ['doctor__email']

from django.contrib import admin
from featherflow_backend.apps.labor.models import FarmWorker, WorkerAttendance, Payroll


@admin.register(FarmWorker)
class FarmWorkerAdmin(admin.ModelAdmin):
    list_display = ['name', 'farm', 'role', 'status', 'hire_date']
    list_filter = ['status', 'role']
    search_fields = ['name', 'phone', 'farm__name']


@admin.register(WorkerAttendance)
class WorkerAttendanceAdmin(admin.ModelAdmin):
    list_display = ['worker', 'date', 'check_in_time', 'status']
    list_filter = ['status', 'date']
    search_fields = ['worker__name']


@admin.register(Payroll)
class PayrollAdmin(admin.ModelAdmin):
    list_display = ['worker', 'month', 'days_worked', 'total_amount', 'status']
    list_filter = ['status', 'month']
    search_fields = ['worker__name']

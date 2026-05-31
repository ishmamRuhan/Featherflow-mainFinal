"""Labor management serializers"""

from rest_framework import serializers
from featherflow_backend.apps.labor.models import FarmWorker, WorkerAttendance, Payroll


class FarmWorkerSerializer(serializers.ModelSerializer):
    farm_name = serializers.CharField(source='farm.name', read_only=True)

    class Meta:
        model = FarmWorker
        fields = [
            'id', 'farm', 'farm_name', 'user', 'name', 'role', 'phone',
            'hire_date', 'daily_wage', 'monthly_salary', 'status', 'created_at', 'updated_at'
        ]
        read_only_fields = ['id', 'created_at', 'updated_at']


class WorkerAttendanceSerializer(serializers.ModelSerializer):
    worker_name = serializers.CharField(source='worker.name', read_only=True)
    worker_role = serializers.CharField(source='worker.get_role_display', read_only=True)

    class Meta:
        model = WorkerAttendance
        fields = [
            'id', 'worker', 'worker_name', 'worker_role',
            'date', 'check_in_time', 'check_out_time', 'status', 'created_at', 'updated_at'
        ]
        read_only_fields = ['id', 'created_at', 'updated_at']


class PayrollSerializer(serializers.ModelSerializer):
    worker_name = serializers.CharField(source='worker.name', read_only=True)

    class Meta:
        model = Payroll
        fields = [
            'id', 'worker', 'worker_name', 'month', 'days_worked',
            'total_amount', 'status', 'created_at', 'updated_at'
        ]
        read_only_fields = ['id', 'created_at', 'updated_at']

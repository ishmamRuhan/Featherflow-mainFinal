"""Labor management viewsets"""

from datetime import date
from decimal import Decimal
from django.db.models import Sum
from rest_framework import viewsets
from rest_framework.decorators import action
from rest_framework.permissions import IsAuthenticated
from featherflow_backend.apps.labor.models import FarmWorker, WorkerAttendance, Payroll
from featherflow_backend.apps.labor.serializers import (
    FarmWorkerSerializer, WorkerAttendanceSerializer, PayrollSerializer
)
from featherflow_backend.apps.labor.permissions import IsFarmOwnerOrAdmin, CanManageLabor
from featherflow_backend.utils.responses import APIResponse


class FarmWorkerViewSet(viewsets.ModelViewSet):
    serializer_class = FarmWorkerSerializer
    permission_classes = [IsAuthenticated, IsFarmOwnerOrAdmin, CanManageLabor]
    filterset_fields = ['farm', 'status', 'role']
    search_fields = ['name', 'phone']
    ordering = ['name']

    def get_queryset(self):
        user = self.request.user
        if user.role == 'admin':
            return FarmWorker.objects.filter(is_deleted=False).select_related('farm')
        return FarmWorker.objects.filter(farm__owner=user, is_deleted=False).select_related('farm')

    def perform_create(self, serializer):
        serializer.save(created_by=self.request.user)

    def perform_update(self, serializer):
        serializer.save(updated_by=self.request.user)

    @action(detail=False, methods=['get'])
    def summary(self, request):
        user = request.user
        today = date.today()
        month_start = today.replace(day=1)

        base_qs = FarmWorker.objects.filter(is_deleted=False, status='active')
        att_qs = WorkerAttendance.objects.filter(date=today, worker__is_deleted=False)
        payroll_qs = Payroll.objects.filter(month__gte=month_start, is_deleted=False)

        if user.role != 'admin':
            base_qs = base_qs.filter(farm__owner=user)
            att_qs = att_qs.filter(worker__farm__owner=user)
            payroll_qs = payroll_qs.filter(worker__farm__owner=user)

        total_workers = base_qs.count()
        present_today = att_qs.filter(status__in=['Present', 'Late']).count()
        absent_today = att_qs.filter(status='Absent').count()
        monthly_payroll = payroll_qs.aggregate(total=Sum('total_amount'))['total'] or Decimal('0')

        return APIResponse.success({
            'totalWorkers': total_workers,
            'presentToday': present_today,
            'absentCount': absent_today,
            'monthlyPayroll': str(monthly_payroll),
        })


class WorkerAttendanceViewSet(viewsets.ModelViewSet):
    serializer_class = WorkerAttendanceSerializer
    permission_classes = [IsAuthenticated, IsFarmOwnerOrAdmin, CanManageLabor]
    filterset_fields = ['worker', 'status', 'date']
    ordering = ['-date']

    def get_queryset(self):
        user = self.request.user
        if user.role == 'admin':
            return WorkerAttendance.objects.filter(is_deleted=False).select_related('worker')
        return WorkerAttendance.objects.filter(
            worker__farm__owner=user, is_deleted=False
        ).select_related('worker')

    def perform_create(self, serializer):
        serializer.save(created_by=self.request.user)

    def perform_update(self, serializer):
        serializer.save(updated_by=self.request.user)

    @action(detail=False, methods=['get'])
    def today(self, request):
        today = date.today()
        qs = self.get_queryset().filter(date=today)
        return APIResponse.success(self.get_serializer(qs, many=True).data)


class PayrollViewSet(viewsets.ModelViewSet):
    serializer_class = PayrollSerializer
    permission_classes = [IsAuthenticated, IsFarmOwnerOrAdmin, CanManageLabor]
    filterset_fields = ['worker', 'status']
    ordering = ['-month']

    def get_queryset(self):
        user = self.request.user
        if user.role == 'admin':
            return Payroll.objects.filter(is_deleted=False).select_related('worker')
        return Payroll.objects.filter(
            worker__farm__owner=user, is_deleted=False
        ).select_related('worker')

    def perform_create(self, serializer):
        serializer.save(created_by=self.request.user)

    def perform_update(self, serializer):
        serializer.save(updated_by=self.request.user)

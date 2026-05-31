"""Cost management viewsets"""

from datetime import date
from decimal import Decimal
from dateutil.relativedelta import relativedelta
from django.db.models import Sum
from rest_framework import viewsets
from rest_framework.decorators import action
from rest_framework.permissions import IsAuthenticated
from featherflow_backend.apps.cost_management.models import ExpenseCategory, Expense, Revenue, Loan
from featherflow_backend.apps.cost_management.serializers import (
    ExpenseCategorySerializer, ExpenseSerializer, RevenueSerializer, LoanSerializer
)
from featherflow_backend.apps.cost_management.permissions import IsFarmOwnerOrAdmin, CanManageCosts
from featherflow_backend.utils.responses import APIResponse


class ExpenseCategoryViewSet(viewsets.ModelViewSet):
    serializer_class = ExpenseCategorySerializer
    permission_classes = [IsAuthenticated]
    search_fields = ['name']
    ordering = ['name']

    def get_queryset(self):
        return ExpenseCategory.objects.filter(is_deleted=False)

    def perform_create(self, serializer):
        serializer.save(created_by=self.request.user)

    def perform_update(self, serializer):
        serializer.save(updated_by=self.request.user)


class ExpenseViewSet(viewsets.ModelViewSet):
    serializer_class = ExpenseSerializer
    permission_classes = [IsAuthenticated, IsFarmOwnerOrAdmin, CanManageCosts]
    filterset_fields = ['farm', 'category', 'status']
    ordering = ['-date']

    def get_queryset(self):
        user = self.request.user
        if user.role == 'admin':
            return Expense.objects.filter(is_deleted=False).select_related('farm', 'category')
        return Expense.objects.filter(
            farm__owner=user, is_deleted=False
        ).select_related('farm', 'category')

    def perform_create(self, serializer):
        serializer.save(created_by=self.request.user)

    def perform_update(self, serializer):
        serializer.save(updated_by=self.request.user)

    @action(detail=False, methods=['get'])
    def summary(self, request):
        filter_type = request.query_params.get('filter', 'monthly')
        user = request.user
        today = date.today()

        if filter_type == 'monthly':
            start = today.replace(day=1)
        elif filter_type == 'yearly':
            start = today.replace(month=1, day=1)
        else:
            start = None

        farm_filter = {} if user.role == 'admin' else {'farm__owner': user}
        date_filter = {'date__gte': start} if start else {}

        total_revenue = Revenue.objects.filter(
            is_deleted=False, **farm_filter, **date_filter
        ).aggregate(total=Sum('amount'))['total'] or Decimal('0')

        total_expense = Expense.objects.filter(
            is_deleted=False, **farm_filter, **date_filter
        ).aggregate(total=Sum('amount'))['total'] or Decimal('0')

        current_loan = Loan.objects.filter(
            is_deleted=False, status='active', **farm_filter
        ).aggregate(total=Sum('amount'))['total'] or Decimal('0')

        return APIResponse.success({
            'totalRevenue': str(total_revenue),
            'totalEarning': str(total_revenue - total_expense),
            'totalExpense': str(total_expense),
            'dueTax': '0',
            'currentLoan': str(current_loan),
        })


class RevenueViewSet(viewsets.ModelViewSet):
    serializer_class = RevenueSerializer
    permission_classes = [IsAuthenticated, IsFarmOwnerOrAdmin, CanManageCosts]
    filterset_fields = ['farm']
    ordering = ['-date']

    def get_queryset(self):
        user = self.request.user
        if user.role == 'admin':
            return Revenue.objects.filter(is_deleted=False)
        return Revenue.objects.filter(farm__owner=user, is_deleted=False)

    def perform_create(self, serializer):
        serializer.save(created_by=self.request.user)

    def perform_update(self, serializer):
        serializer.save(updated_by=self.request.user)


class LoanViewSet(viewsets.ModelViewSet):
    serializer_class = LoanSerializer
    permission_classes = [IsAuthenticated, IsFarmOwnerOrAdmin, CanManageCosts]
    filterset_fields = ['farm', 'status']
    ordering = ['-date_taken']

    def get_queryset(self):
        user = self.request.user
        if user.role == 'admin':
            return Loan.objects.filter(is_deleted=False)
        return Loan.objects.filter(farm__owner=user, is_deleted=False)

    def perform_create(self, serializer):
        serializer.save(created_by=self.request.user)

    def perform_update(self, serializer):
        serializer.save(updated_by=self.request.user)

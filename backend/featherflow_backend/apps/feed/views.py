"""Feed management viewsets"""

from django.db.models import Sum, Avg
from rest_framework import viewsets
from rest_framework.decorators import action
from rest_framework.permissions import IsAuthenticated
from django_filters import FilterSet, CharFilter, DateFromToRangeFilter
from featherflow_backend.apps.feed.models import (
    FeedType, FeedSchedule, FeedStock, FeedPurchaseOrder, ConsumptionLog, FeedSupplier
)
from featherflow_backend.apps.feed.serializers import (
    FeedTypeSerializer, FeedScheduleSerializer, FeedStockSerializer,
    FeedPurchaseOrderSerializer, ConsumptionLogSerializer, FeedSupplierSerializer
)
from featherflow_backend.apps.feed.permissions import IsFarmOwnerOrAdmin, CanManageFeedData
from featherflow_backend.utils.responses import APIResponse


class FeedTypeFilter(FilterSet):
    """Filters for feed types"""

    status = CharFilter(field_name='status')
    name = CharFilter(field_name='name', lookup_expr='icontains')

    class Meta:
        model = FeedType
        fields = ['status', 'name']


class FeedScheduleFilter(FilterSet):
    """Filters for feed schedules"""

    status = CharFilter(field_name='status')
    scheduled_date = DateFromToRangeFilter(field_name='scheduled_date')

    class Meta:
        model = FeedSchedule
        fields = ['status', 'farm', 'batch', 'feed_type', 'scheduled_date']


class FeedStockFilter(FilterSet):
    """Filters for feed stock records"""

    status = CharFilter(field_name='status')
    received_date = DateFromToRangeFilter(field_name='received_date')

    class Meta:
        model = FeedStock
        fields = ['status', 'farm', 'feed_type', 'received_date']


class FeedPurchaseOrderFilter(FilterSet):
    """Filters for feed purchase orders"""

    status = CharFilter(field_name='status')
    ordered_at = DateFromToRangeFilter(field_name='ordered_at')

    class Meta:
        model = FeedPurchaseOrder
        fields = ['status', 'farm', 'feed_type', 'ordered_at']


class ConsumptionLogFilter(FilterSet):
    """Filters for feed consumption logs"""

    date = DateFromToRangeFilter(field_name='date')

    class Meta:
        model = ConsumptionLog
        fields = ['batch', 'feed_type', 'date']


class FeedTypeViewSet(viewsets.ModelViewSet):
    """ViewSet for feed types"""

    serializer_class = FeedTypeSerializer
    permission_classes = [IsAuthenticated, CanManageFeedData]
    filterset_class = FeedTypeFilter
    search_fields = ['name', 'manufacturer']
    ordering_fields = ['name', 'created_at']
    ordering = ['name']

    def get_queryset(self):
        if self.request.user.role == 'admin':
            return FeedType.objects.filter(is_deleted=False)
        return FeedType.objects.filter(is_deleted=False)

    def perform_create(self, serializer):
        serializer.save(created_by=self.request.user)

    def perform_update(self, serializer):
        serializer.save(updated_by=self.request.user)


class FeedScheduleViewSet(viewsets.ModelViewSet):
    """ViewSet for feed schedules"""

    serializer_class = FeedScheduleSerializer
    permission_classes = [IsAuthenticated, IsFarmOwnerOrAdmin, CanManageFeedData]
    filterset_class = FeedScheduleFilter
    ordering_fields = ['scheduled_date', 'created_at']
    ordering = ['-scheduled_date']

    def get_queryset(self):
        queryset = FeedSchedule.objects.filter(is_deleted=False)
        if self.request.user.role == 'admin':
            return queryset

        queryset = queryset.filter(farm__owner=self.request.user)

        farm_pk = self.kwargs.get('farm_pk')
        if farm_pk:
            queryset = queryset.filter(farm_id=farm_pk)

        return queryset

    def perform_create(self, serializer):
        serializer.save(created_by=self.request.user)

    def perform_update(self, serializer):
        serializer.save(updated_by=self.request.user)


class FeedStockViewSet(viewsets.ModelViewSet):
    """ViewSet for feed stock records"""

    serializer_class = FeedStockSerializer
    permission_classes = [IsAuthenticated, IsFarmOwnerOrAdmin, CanManageFeedData]
    filterset_class = FeedStockFilter
    ordering_fields = ['received_date', 'created_at']
    ordering = ['-received_date']

    def get_queryset(self):
        queryset = FeedStock.objects.filter(is_deleted=False)
        if self.request.user.role == 'admin':
            return queryset

        queryset = queryset.filter(farm__owner=self.request.user)

        farm_pk = self.kwargs.get('farm_pk')
        if farm_pk:
            queryset = queryset.filter(farm_id=farm_pk)

        return queryset

    def perform_create(self, serializer):
        serializer.save(created_by=self.request.user)

    def perform_update(self, serializer):
        serializer.save(updated_by=self.request.user)

    @action(detail=False, methods=['get'])
    def summary(self, request):
        """Return feed stock summary for the requesting user's farms."""
        from datetime import date, timedelta
        from decimal import Decimal

        qs = self.get_queryset()
        total_stock_kg = qs.aggregate(total=Sum('quantity_kg'))['total'] or Decimal('0')

        # Daily consumption: average consumed_kg per day over the last 7 days
        week_ago = date.today() - timedelta(days=7)
        logs = ConsumptionLog.objects.filter(
            batch__shed__farm__owner=request.user,
            date__gte=week_ago,
            is_deleted=False,
        )
        total_consumed_7d = logs.aggregate(total=Sum('consumed_kg'))['total'] or Decimal('0')
        daily_consumption = round(total_consumed_7d / 7, 2)

        days_remaining = (
            round(float(total_stock_kg) / float(daily_consumption), 1)
            if daily_consumption > 0 else None
        )

        # Monthly cost: sum of purchase orders in the current month
        today = date.today()
        monthly_orders = FeedPurchaseOrder.objects.filter(
            farm__owner=request.user,
            ordered_at__year=today.year,
            ordered_at__month=today.month,
            is_deleted=False,
        )
        monthly_cost = monthly_orders.aggregate(total=Sum('total_cost'))['total'] or Decimal('0')

        return APIResponse.success({
            'totalFeedStock': str(total_stock_kg),
            'dailyConsumption': str(daily_consumption),
            'daysRemaining': days_remaining,
            'monthlyCost': str(monthly_cost),
        })


class FeedPurchaseOrderViewSet(viewsets.ModelViewSet):
    """ViewSet for feed purchase orders"""

    serializer_class = FeedPurchaseOrderSerializer
    permission_classes = [IsAuthenticated, IsFarmOwnerOrAdmin, CanManageFeedData]
    filterset_class = FeedPurchaseOrderFilter
    ordering_fields = ['ordered_at', 'created_at']
    ordering = ['-ordered_at']

    def get_queryset(self):
        queryset = FeedPurchaseOrder.objects.filter(is_deleted=False)
        if self.request.user.role == 'admin':
            return queryset

        queryset = queryset.filter(farm__owner=self.request.user)

        farm_pk = self.kwargs.get('farm_pk')
        if farm_pk:
            queryset = queryset.filter(farm_id=farm_pk)

        return queryset

    def perform_create(self, serializer):
        serializer.save(created_by=self.request.user)

    def perform_update(self, serializer):
        serializer.save(updated_by=self.request.user)


class ConsumptionLogViewSet(viewsets.ModelViewSet):
    """ViewSet for feed consumption logs"""

    serializer_class = ConsumptionLogSerializer
    permission_classes = [IsAuthenticated, IsFarmOwnerOrAdmin, CanManageFeedData]
    filterset_class = ConsumptionLogFilter
    ordering_fields = ['date', 'created_at']
    ordering = ['-date']

    def get_queryset(self):
        queryset = ConsumptionLog.objects.filter(is_deleted=False)
        if self.request.user.role == 'admin':
            return queryset

        queryset = queryset.filter(batch__shed__farm__owner=self.request.user)

        batch_pk = self.kwargs.get('batch_pk')
        if batch_pk:
            queryset = queryset.filter(batch_id=batch_pk)

        return queryset

    def perform_create(self, serializer):
        serializer.save(created_by=self.request.user)

    def perform_update(self, serializer):
        serializer.save(updated_by=self.request.user)


class FeedSupplierViewSet(viewsets.ModelViewSet):
    """ViewSet for feed suppliers"""

    serializer_class = FeedSupplierSerializer
    permission_classes = [IsAuthenticated, IsFarmOwnerOrAdmin, CanManageFeedData]
    search_fields = ['name', 'phone']
    ordering_fields = ['name', 'last_delivery_date']
    ordering = ['name']

    def get_queryset(self):
        queryset = FeedSupplier.objects.filter(is_deleted=False)
        if self.request.user.role == 'admin':
            return queryset
        return queryset.filter(farm__owner=self.request.user)

    def perform_create(self, serializer):
        serializer.save(created_by=self.request.user)

    def perform_update(self, serializer):
        serializer.save(updated_by=self.request.user)

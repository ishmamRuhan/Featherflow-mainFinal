"""Feed app admin registration"""

from django.contrib import admin
from featherflow_backend.apps.feed.models import (
    FeedType, FeedSchedule, FeedStock, FeedPurchaseOrder, ConsumptionLog, FeedSupplier
)


@admin.register(FeedType)
class FeedTypeAdmin(admin.ModelAdmin):
    list_display = ('name', 'manufacturer', 'status', 'created_at')
    search_fields = ('name', 'manufacturer')
    list_filter = ('status',)


@admin.register(FeedSchedule)
class FeedScheduleAdmin(admin.ModelAdmin):
    list_display = ('farm', 'batch', 'feed_type', 'scheduled_date', 'status')
    search_fields = ('farm__name', 'batch__batch_number', 'feed_type__name')
    list_filter = ('status', 'scheduled_date')


@admin.register(FeedStock)
class FeedStockAdmin(admin.ModelAdmin):
    list_display = ('farm', 'feed_type', 'quantity_kg', 'received_date', 'status')
    search_fields = ('farm__name', 'feed_type__name')
    list_filter = ('status', 'received_date')


@admin.register(FeedPurchaseOrder)
class FeedPurchaseOrderAdmin(admin.ModelAdmin):
    list_display = ('farm', 'feed_type', 'quantity_kg', 'unit_price', 'ordered_at', 'status')
    search_fields = ('farm__name', 'feed_type__name', 'supplier_name')
    list_filter = ('status', 'ordered_at')


@admin.register(ConsumptionLog)
class ConsumptionLogAdmin(admin.ModelAdmin):
    list_display = ('batch', 'feed_type', 'date', 'consumed_kg')
    search_fields = ('batch__batch_number', 'feed_type__name')
    list_filter = ('date',)


@admin.register(FeedSupplier)
class FeedSupplierAdmin(admin.ModelAdmin):
    list_display = ('name', 'farm', 'phone', 'last_delivery_date')
    search_fields = ('name', 'phone', 'farm__name')
    list_filter = ('last_delivery_date',)

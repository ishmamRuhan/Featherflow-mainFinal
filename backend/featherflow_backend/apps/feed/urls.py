"""Feed app URLs"""

from django.urls import path, include
from rest_framework.routers import DefaultRouter
from featherflow_backend.apps.feed.views import (
    FeedTypeViewSet, FeedScheduleViewSet, FeedStockViewSet,
    FeedPurchaseOrderViewSet, ConsumptionLogViewSet, FeedSupplierViewSet
)

router = DefaultRouter()
router.register(r'feed-types', FeedTypeViewSet, basename='feed-type')
router.register(r'feed-schedules', FeedScheduleViewSet, basename='feed-schedule')
router.register(r'feed-stocks', FeedStockViewSet, basename='feed-stock')
router.register(r'purchase-orders', FeedPurchaseOrderViewSet, basename='purchase-order')
router.register(r'consumption-logs', ConsumptionLogViewSet, basename='consumption-log')
router.register(r'suppliers', FeedSupplierViewSet, basename='feed-supplier')

app_name = 'feed'

urlpatterns = [
    path('', include(router.urls)),
]

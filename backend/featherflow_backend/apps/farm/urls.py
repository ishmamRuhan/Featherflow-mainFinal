"""Farm app URLs"""

from django.urls import path, include
from rest_framework.routers import DefaultRouter
from rest_framework_nested import routers
from featherflow_backend.apps.farm.views import (
    FarmViewSet, ShedViewSet, BatchViewSet, MortalityLogViewSet, FarmEquipmentViewSet
)

# Main router
router = DefaultRouter()
router.register(r'farms', FarmViewSet, basename='farm')
router.register(r'sheds', ShedViewSet, basename='shed')
router.register(r'batches', BatchViewSet, basename='batch')
router.register(r'mortality-logs', MortalityLogViewSet, basename='mortality-log')
router.register(r'equipment', FarmEquipmentViewSet, basename='equipment')

# Nested routers for sheds under farms
farms_router = routers.NestedDefaultRouter(router, 'farms', lookup='farm')
farms_router.register(r'sheds', ShedViewSet, basename='farm-shed')

# Nested routers for batches under sheds
sheds_router = routers.NestedDefaultRouter(farms_router, 'sheds', lookup='shed')
sheds_router.register(r'batches', BatchViewSet, basename='shed-batch')

# Nested routers for mortality logs under batches
batches_router = routers.NestedDefaultRouter(sheds_router, 'batches', lookup='batch')
batches_router.register(r'mortality-logs', MortalityLogViewSet, basename='batch-mortality')

app_name = 'farm'

urlpatterns = [
    path('', include(router.urls)),
    path('', include(farms_router.urls)),
    path('', include(sheds_router.urls)),
    path('', include(batches_router.urls)),
]

"""Subscription URLs"""

from django.urls import path, include
from rest_framework.routers import DefaultRouter
from featherflow_backend.apps.subscription.views import PlanViewSet, UserSubscriptionViewSet

router = DefaultRouter()
router.register(r'plans', PlanViewSet, basename='plan')
router.register(r'user-subscriptions', UserSubscriptionViewSet, basename='user-subscription')

app_name = 'subscription'

urlpatterns = [
    path('', include(router.urls)),
]

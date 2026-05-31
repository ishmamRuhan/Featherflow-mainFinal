"""Featherflow Backend - Main URLs"""

from django.contrib import admin
from django.urls import path, include
from django.conf import settings
from rest_framework_simplejwt.views import TokenObtainPairView, TokenRefreshView

urlpatterns = [
    path('admin/', admin.site.urls),
    path('api/v1/auth/token/', TokenObtainPairView.as_view(), name='token_obtain'),
    path('api/v1/auth/token/refresh/', TokenRefreshView.as_view(), name='token_refresh'),
    path('api/v1/auth/', include('featherflow_backend.apps.auth_app.urls')),
    path('api/v1/farm/', include('featherflow_backend.apps.farm.urls')),
    path('api/v1/feed/', include('featherflow_backend.apps.feed.urls')),
    path('api/v1/community/', include('featherflow_backend.apps.community.urls')),
    path('api/v1/consultation/', include('featherflow_backend.apps.consultation.urls')),
    path('api/v1/cost/', include('featherflow_backend.apps.cost_management.urls')),
    path('api/v1/delivery/', include('featherflow_backend.apps.delivery.urls')),
    path('api/v1/disease/', include('featherflow_backend.apps.disease_detection.urls')),
    path('api/v1/labor/', include('featherflow_backend.apps.labor.urls')),
    path('api/v1/pharmacy/', include('featherflow_backend.apps.pharmacy.urls')),
    path('api/v1/research/', include('featherflow_backend.apps.research.urls')),
    path('api/v1/subscription/', include('featherflow_backend.apps.subscription.urls')),
]

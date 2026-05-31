"""Cost management URLs"""

from django.urls import path, include
from rest_framework.routers import DefaultRouter
from featherflow_backend.apps.cost_management.views import (
    ExpenseCategoryViewSet, ExpenseViewSet, RevenueViewSet, LoanViewSet
)

router = DefaultRouter()
router.register(r'expense-categories', ExpenseCategoryViewSet, basename='expense-category')
router.register(r'expenses', ExpenseViewSet, basename='expense')
router.register(r'revenues', RevenueViewSet, basename='revenue')
router.register(r'loans', LoanViewSet, basename='loan')

app_name = 'cost_management'

urlpatterns = [
    path('', include(router.urls)),
]

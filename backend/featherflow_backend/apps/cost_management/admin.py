from django.contrib import admin
from featherflow_backend.apps.cost_management.models import ExpenseCategory, Expense, Revenue, Loan


@admin.register(ExpenseCategory)
class ExpenseCategoryAdmin(admin.ModelAdmin):
    list_display = ['name', 'icon']
    search_fields = ['name']


@admin.register(Expense)
class ExpenseAdmin(admin.ModelAdmin):
    list_display = ['farm', 'category', 'amount', 'date', 'status']
    list_filter = ['status', 'date']
    search_fields = ['farm__name', 'description']


@admin.register(Revenue)
class RevenueAdmin(admin.ModelAdmin):
    list_display = ['farm', 'amount', 'date', 'source']
    list_filter = ['date']
    search_fields = ['farm__name', 'description']


@admin.register(Loan)
class LoanAdmin(admin.ModelAdmin):
    list_display = ['farm', 'amount', 'lender', 'date_taken', 'status']
    list_filter = ['status']
    search_fields = ['farm__name', 'lender']

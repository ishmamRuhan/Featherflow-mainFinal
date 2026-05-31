from django.contrib import admin
from featherflow_backend.apps.subscription.models import Plan, PlanFeature, UserSubscription


class PlanFeatureInline(admin.TabularInline):
    model = PlanFeature
    extra = 1


@admin.register(Plan)
class PlanAdmin(admin.ModelAdmin):
    list_display = ['name', 'monthly_price', 'yearly_price', 'is_highlighted', 'badge']
    inlines = [PlanFeatureInline]


@admin.register(UserSubscription)
class UserSubscriptionAdmin(admin.ModelAdmin):
    list_display = ['user', 'plan', 'is_yearly', 'is_active', 'started_at', 'expires_at']
    list_filter = ['is_active', 'is_yearly', 'plan']
    search_fields = ['user__email']

"""Subscription models"""

from django.db import models
from django.contrib.auth import get_user_model
from featherflow_backend.apps.core.models import AuditedModel

User = get_user_model()


class Plan(models.Model):
    PLAN_CHOICES = [('Free', 'Free'), ('Pro', 'Pro'), ('Research', 'Research')]

    name = models.CharField(max_length=50, choices=PLAN_CHOICES, unique=True)
    monthly_price = models.DecimalField(max_digits=10, decimal_places=2, default=0)
    yearly_price = models.DecimalField(max_digits=10, decimal_places=2, default=0)
    tagline = models.CharField(max_length=255, blank=True)
    is_highlighted = models.BooleanField(default=False)
    badge = models.CharField(max_length=50, blank=True)

    class Meta:
        ordering = ['monthly_price']

    def __str__(self):
        return self.name


class PlanFeature(models.Model):
    plan = models.ForeignKey(Plan, on_delete=models.CASCADE, related_name='features')
    label = models.CharField(max_length=255)
    is_included = models.BooleanField(default=True)

    class Meta:
        ordering = ['plan', 'id']

    def __str__(self):
        return f"{self.plan.name} — {self.label}"


class UserSubscription(AuditedModel):
    user = models.OneToOneField(User, on_delete=models.CASCADE, related_name='subscription')
    plan = models.ForeignKey(Plan, on_delete=models.PROTECT, related_name='subscriptions')
    is_yearly = models.BooleanField(default=False)
    started_at = models.DateTimeField(auto_now_add=True)
    expires_at = models.DateTimeField(null=True, blank=True)
    is_active = models.BooleanField(default=True, db_index=True)
    payment_ref = models.CharField(max_length=255, blank=True)

    class Meta:
        ordering = ['-started_at']

    def __str__(self):
        return f"{self.user.email} — {self.plan.name}"


class PaymentTransaction(models.Model):
    TRANSACTION_TYPE_CHOICES = [
        ('subscription', 'Subscription'), ('consultation', 'Consultation'),
        ('medicine', 'Medicine'), ('delivery', 'Delivery'), ('cashout', 'Cashout'),
        ('refund', 'Refund'),
    ]
    STATUS_CHOICES = [
        ('pending', 'Pending'), ('success', 'Success'),
        ('failed', 'Failed'), ('refunded', 'Refunded'),
    ]

    transaction_ref = models.CharField(max_length=100, unique=True, db_index=True)
    user = models.ForeignKey(User, on_delete=models.CASCADE, related_name='payment_transactions', db_index=True)
    transaction_type = models.CharField(max_length=15, choices=TRANSACTION_TYPE_CHOICES, db_index=True)
    amount = models.DecimalField(max_digits=14, decimal_places=2)
    payment_method = models.CharField(max_length=50, blank=True)
    gateway_transaction_id = models.CharField(max_length=255, blank=True, db_index=True)
    status = models.CharField(max_length=10, choices=STATUS_CHOICES, default='pending', db_index=True)
    related_type = models.CharField(max_length=50, blank=True, db_index=True)
    related_id = models.BigIntegerField(null=True, blank=True, db_index=True)
    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)

    class Meta:
        ordering = ['-created_at']

    def __str__(self):
        return f"{self.transaction_ref} — {self.amount} ({self.status})"


class CashoutRequest(models.Model):
    STATUS_CHOICES = [
        ('pending', 'Pending'), ('approved', 'Approved'),
        ('rejected', 'Rejected'), ('processed', 'Processed'),
    ]

    user = models.ForeignKey(User, on_delete=models.CASCADE, related_name='cashout_requests', db_index=True)
    amount = models.DecimalField(max_digits=14, decimal_places=2)
    payment_method = models.ForeignKey(
        'auth_app.UserPaymentMethod', on_delete=models.PROTECT,
        related_name='cashout_requests', db_index=True
    )
    status = models.CharField(max_length=10, choices=STATUS_CHOICES, default='pending', db_index=True)
    processed_by = models.ForeignKey(
        User, on_delete=models.SET_NULL, null=True, blank=True,
        related_name='processed_cashouts', db_index=True
    )
    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)

    class Meta:
        ordering = ['-created_at']

    def __str__(self):
        return f"Cashout {self.amount} by {self.user.email} ({self.status})"

"""Cost management models"""

from django.db import models
from django.contrib.auth import get_user_model
from featherflow_backend.apps.core.models import AuditedModel

User = get_user_model()


class ExpenseCategory(AuditedModel):
    name = models.CharField(max_length=255)
    icon = models.CharField(max_length=100, blank=True, help_text='Icon identifier for frontend')

    class Meta:
        ordering = ['name']
        verbose_name_plural = 'Expense Categories'

    def __str__(self):
        return self.name


class Expense(AuditedModel):
    STATUS_CHOICES = [('Paid', 'Paid'), ('Pending', 'Pending'), ('Due', 'Due')]

    farm = models.ForeignKey('farm.Farm', on_delete=models.PROTECT, related_name='expenses')
    category = models.ForeignKey(ExpenseCategory, on_delete=models.PROTECT, related_name='expenses')
    date = models.DateField(db_index=True)
    amount = models.DecimalField(max_digits=14, decimal_places=2)
    description = models.TextField(blank=True)
    status = models.CharField(max_length=10, choices=STATUS_CHOICES, default='Pending')

    class Meta:
        ordering = ['-date']
        indexes = [
            models.Index(fields=['farm']),
            models.Index(fields=['date']),
            models.Index(fields=['status']),
        ]

    def __str__(self):
        return f"{self.farm.name} - {self.amount} ({self.status})"


class Revenue(AuditedModel):
    farm = models.ForeignKey('farm.Farm', on_delete=models.PROTECT, related_name='revenues')
    date = models.DateField(db_index=True)
    amount = models.DecimalField(max_digits=14, decimal_places=2)
    description = models.TextField(blank=True)
    source = models.CharField(max_length=255, blank=True)

    class Meta:
        ordering = ['-date']
        indexes = [
            models.Index(fields=['farm']),
            models.Index(fields=['date']),
        ]

    def __str__(self):
        return f"{self.farm.name} revenue {self.amount} on {self.date}"


class Loan(AuditedModel):
    STATUS_CHOICES = [('active', 'Active'), ('paid', 'Paid')]

    farm = models.ForeignKey('farm.Farm', on_delete=models.PROTECT, related_name='loans')
    amount = models.DecimalField(max_digits=14, decimal_places=2)
    lender = models.CharField(max_length=255)
    date_taken = models.DateField()
    due_date = models.DateField(null=True, blank=True)
    status = models.CharField(max_length=10, choices=STATUS_CHOICES, default='active')

    class Meta:
        ordering = ['-date_taken']
        indexes = [
            models.Index(fields=['farm']),
            models.Index(fields=['status']),
        ]

    def __str__(self):
        return f"Loan {self.amount} from {self.lender}"


class RevenueSource(models.Model):
    name = models.CharField(max_length=255, unique=True)

    def __str__(self):
        return self.name


class LoanInstallment(models.Model):
    STATUS_CHOICES = [('pending', 'Pending'), ('paid', 'Paid'), ('overdue', 'Overdue')]

    loan = models.ForeignKey(Loan, on_delete=models.CASCADE, related_name='installments', db_index=True)
    amount = models.DecimalField(max_digits=14, decimal_places=2)
    due_date = models.DateField(db_index=True)
    status = models.CharField(max_length=10, choices=STATUS_CHOICES, default='pending', db_index=True)
    transaction = models.ForeignKey(
        'subscription.PaymentTransaction', on_delete=models.SET_NULL,
        null=True, blank=True, related_name='loan_installments', db_index=True
    )

    class Meta:
        ordering = ['due_date']

    def __str__(self):
        return f"Installment {self.amount} due {self.due_date} ({self.status})"


class TaxRecord(models.Model):
    STATUS_CHOICES = [('draft', 'Draft'), ('filed', 'Filed'), ('paid', 'Paid')]

    farm = models.ForeignKey('farm.Farm', on_delete=models.PROTECT, related_name='tax_records', db_index=True)
    user = models.ForeignKey(User, on_delete=models.PROTECT, related_name='tax_records', db_index=True)
    tax_year = models.PositiveIntegerField(db_index=True)
    taxable_income = models.DecimalField(max_digits=16, decimal_places=2, default=0)
    tax_amount = models.DecimalField(max_digits=14, decimal_places=2, default=0)
    status = models.CharField(max_length=10, choices=STATUS_CHOICES, default='draft', db_index=True)
    created_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        unique_together = ('farm', 'tax_year')
        ordering = ['-tax_year']

    def __str__(self):
        return f"{self.farm} — tax {self.tax_year} ({self.status})"


class Budget(models.Model):
    farm = models.ForeignKey('farm.Farm', on_delete=models.CASCADE, related_name='budgets', db_index=True)
    category = models.ForeignKey(
        ExpenseCategory, on_delete=models.PROTECT, related_name='budgets', db_index=True
    )
    planned_amount = models.DecimalField(max_digits=14, decimal_places=2, default=0)
    actual_amount = models.DecimalField(max_digits=14, decimal_places=2, default=0)
    period_start = models.DateField(db_index=True)
    period_end = models.DateField()

    class Meta:
        ordering = ['-period_start']

    def __str__(self):
        return f"{self.farm} — {self.category.name} budget"


class FarmInventory(models.Model):
    farm = models.ForeignKey('farm.Farm', on_delete=models.CASCADE, related_name='inventory_items', db_index=True)
    item_name = models.CharField(max_length=255)
    category = models.CharField(max_length=100, blank=True, db_index=True)
    quantity = models.DecimalField(max_digits=12, decimal_places=3, default=0)
    unit_cost = models.DecimalField(max_digits=12, decimal_places=2, null=True, blank=True)
    expiry_date = models.DateField(null=True, blank=True, db_index=True)
    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)

    class Meta:
        ordering = ['farm', 'item_name']

    def __str__(self):
        return f"{self.item_name} ({self.quantity}) — {self.farm}"

"""Feed management app models"""

from django.db import models
from django.contrib.auth import get_user_model
from featherflow_backend.apps.core.models import AuditedModel, StatusChoices

User = get_user_model()


class FeedType(AuditedModel):
    """Feed formulation or type"""

    name = models.CharField(max_length=255)
    description = models.TextField(blank=True)
    manufacturer = models.CharField(max_length=255, blank=True)
    protein_content = models.DecimalField(max_digits=5, decimal_places=2, null=True, blank=True)
    energy_kcal_per_kg = models.DecimalField(max_digits=10, decimal_places=2, null=True, blank=True)
    status = models.CharField(
        max_length=20,
        choices=StatusChoices.choices,
        default=StatusChoices.ACTIVE,
    )

    class Meta:
        ordering = ['name']
        indexes = [
            models.Index(fields=['name']),
            models.Index(fields=['status']),
        ]

    def __str__(self):
        return self.name


class FeedSchedule(AuditedModel):
    """Feed schedule for a batch or farm"""

    farm = models.ForeignKey(
        'farm.Farm',
        on_delete=models.PROTECT,
        related_name='feed_schedules'
    )
    batch = models.ForeignKey(
        'farm.Batch',
        on_delete=models.PROTECT,
        related_name='feed_schedules',
        null=True,
        blank=True,
    )
    feed_type = models.ForeignKey(
        FeedType,
        on_delete=models.PROTECT,
        related_name='schedules'
    )
    amount_kg = models.DecimalField(max_digits=10, decimal_places=2)
    frequency_per_day = models.PositiveIntegerField(default=2)
    scheduled_date = models.DateField()
    notes = models.TextField(blank=True)
    status = models.CharField(
        max_length=20,
        choices=StatusChoices.choices,
        default=StatusChoices.ACTIVE,
    )

    class Meta:
        ordering = ['-scheduled_date']
        indexes = [
            models.Index(fields=['farm']),
            models.Index(fields=['batch']),
            models.Index(fields=['scheduled_date']),
        ]

    def __str__(self):
        target = self.batch.batch_number if self.batch else self.farm.name
        return f"{target} - {self.feed_type.name} on {self.scheduled_date}"


class FeedStock(AuditedModel):
    """Inventory record for feed stock"""

    farm = models.ForeignKey(
        'farm.Farm',
        on_delete=models.PROTECT,
        related_name='feed_stocks'
    )
    feed_type = models.ForeignKey(
        FeedType,
        on_delete=models.PROTECT,
        related_name='stock_records'
    )
    quantity_kg = models.DecimalField(max_digits=12, decimal_places=3)
    unit_price = models.DecimalField(max_digits=10, decimal_places=2, null=True, blank=True)
    received_date = models.DateField()
    expiry_date = models.DateField(null=True, blank=True)
    notes = models.TextField(blank=True)
    status = models.CharField(
        max_length=20,
        choices=StatusChoices.choices,
        default=StatusChoices.ACTIVE,
    )

    class Meta:
        ordering = ['-received_date']
        indexes = [
            models.Index(fields=['farm']),
            models.Index(fields=['feed_type']),
            models.Index(fields=['status']),
        ]

    def __str__(self):
        return f"{self.feed_type.name} stock for {self.farm.name}"


class FeedPurchaseOrder(AuditedModel):
    """Purchase order for feed supplies"""

    farm = models.ForeignKey(
        'farm.Farm',
        on_delete=models.PROTECT,
        related_name='feed_purchase_orders'
    )
    feed_type = models.ForeignKey(
        FeedType,
        on_delete=models.PROTECT,
        related_name='purchase_orders'
    )
    quantity_kg = models.DecimalField(max_digits=12, decimal_places=3)
    unit_price = models.DecimalField(max_digits=10, decimal_places=2)
    total_cost = models.DecimalField(max_digits=14, decimal_places=2)
    supplier_name = models.CharField(max_length=255, blank=True)
    ordered_at = models.DateField()
    expected_delivery_date = models.DateField(null=True, blank=True)
    received_date = models.DateField(null=True, blank=True)
    status = models.CharField(
        max_length=20,
        choices=[
            (StatusChoices.PENDING, 'Pending'),
            (StatusChoices.COMPLETED, 'Completed'),
            (StatusChoices.CANCELLED, 'Cancelled'),
        ],
        default=StatusChoices.PENDING,
    )
    notes = models.TextField(blank=True)

    class Meta:
        ordering = ['-ordered_at']
        indexes = [
            models.Index(fields=['farm']),
            models.Index(fields=['feed_type']),
            models.Index(fields=['status']),
        ]

    def save(self, *args, **kwargs):
        if not self.total_cost:
            self.total_cost = self.quantity_kg * (self.unit_price or 0)
        super().save(*args, **kwargs)

    def __str__(self):
        return f"PO {self.id} - {self.feed_type.name} for {self.farm.name}"


class FeedSupplier(AuditedModel):
    """Supplier of feed for a farm"""

    farm = models.ForeignKey(
        'farm.Farm',
        on_delete=models.PROTECT,
        related_name='feed_suppliers'
    )
    name = models.CharField(max_length=255)
    phone = models.CharField(max_length=20, blank=True)
    address = models.CharField(max_length=500, blank=True)
    last_delivery_date = models.DateField(null=True, blank=True)

    class Meta:
        ordering = ['farm', 'name']
        indexes = [
            models.Index(fields=['farm']),
        ]

    def __str__(self):
        return f"{self.name} ({self.farm.name})"


class ConsumptionLog(AuditedModel):
    """Logs actual feed consumption for a batch"""

    batch = models.ForeignKey(
        'farm.Batch',
        on_delete=models.PROTECT,
        related_name='consumption_logs'
    )
    feed_type = models.ForeignKey(
        FeedType,
        on_delete=models.PROTECT,
        related_name='consumption_logs'
    )
    date = models.DateField()
    consumed_kg = models.DecimalField(max_digits=12, decimal_places=3)
    remarks = models.TextField(blank=True)

    class Meta:
        ordering = ['-date']
        indexes = [
            models.Index(fields=['batch']),
            models.Index(fields=['date']),
        ]

    def __str__(self):
        return f"{self.batch.batch_number} - {self.consumed_kg}kg on {self.date}"


class FeedNutritionPlan(AuditedModel):
    farm = models.ForeignKey('farm.Farm', on_delete=models.CASCADE, related_name='nutrition_plans', db_index=True)
    batch = models.ForeignKey(
        'farm.Batch', on_delete=models.CASCADE, related_name='nutrition_plans',
        null=True, blank=True, db_index=True
    )
    breed = models.CharField(max_length=100, blank=True)
    age_start_days = models.PositiveIntegerField(default=0)
    age_end_days = models.PositiveIntegerField(default=0)
    recommended_feed_type = models.ForeignKey(
        FeedType, on_delete=models.PROTECT, related_name='nutrition_plans', db_index=True
    )
    target_intake_g_per_bird = models.DecimalField(max_digits=8, decimal_places=2, null=True, blank=True)
    target_protein_pct = models.DecimalField(max_digits=5, decimal_places=2, null=True, blank=True)

    class Meta:
        ordering = ['farm', 'age_start_days']

    def __str__(self):
        return f"{self.farm} — {self.breed} age {self.age_start_days}-{self.age_end_days}d"

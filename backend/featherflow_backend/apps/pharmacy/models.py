"""Pharmacy models"""

from django.db import models
from django.contrib.auth import get_user_model
from featherflow_backend.apps.core.models import AuditedModel

User = get_user_model()


class PharmacyProfile(AuditedModel):
    user = models.OneToOneField(User, on_delete=models.CASCADE, related_name='pharmacy_profile')
    business_name = models.CharField(max_length=255)
    business_address = models.CharField(max_length=500, blank=True)
    license_number = models.CharField(max_length=100, blank=True)
    license_expiry = models.DateField(null=True, blank=True)
    delivery_coverage_areas = models.JSONField(default=list)
    is_verified = models.BooleanField(default=False)

    class Meta:
        ordering = ['-created_at']

    def __str__(self):
        return self.business_name


class Medicine(AuditedModel):
    CATEGORY_CHOICES = [
        ('antibiotic', 'Antibiotic'),
        ('vaccine', 'Vaccine'),
        ('vitamin', 'Vitamin'),
        ('probiotic', 'Probiotic'),
        ('other', 'Other'),
    ]

    name = models.CharField(max_length=255)
    category = models.CharField(max_length=20, choices=CATEGORY_CHOICES, default='other', db_index=True)
    description = models.TextField(blank=True)
    requires_prescription = models.BooleanField(default=False)

    class Meta:
        ordering = ['name']

    def __str__(self):
        return self.name


class MedicineInventory(AuditedModel):
    STATUS_CHOICES = [
        ('InStock', 'In Stock'),
        ('LowStock', 'Low Stock'),
        ('OutOfStock', 'Out of Stock'),
    ]

    pharmacy = models.ForeignKey(User, on_delete=models.CASCADE, related_name='inventory',
                                  limit_choices_to={'role': 'pharmacy'})
    medicine = models.ForeignKey(Medicine, on_delete=models.PROTECT, related_name='inventory_entries')
    quantity = models.PositiveIntegerField(default=0)
    unit_price = models.DecimalField(max_digits=10, decimal_places=2)
    expiry_date = models.DateField(null=True, blank=True)
    batch_number = models.CharField(max_length=100, blank=True)
    status = models.CharField(max_length=15, choices=STATUS_CHOICES, default='InStock', db_index=True)

    class Meta:
        ordering = ['-created_at']
        indexes = [models.Index(fields=['pharmacy', 'status'])]

    def __str__(self):
        return f"{self.medicine.name} @ {self.pharmacy.email}"


class PharmacyOrder(AuditedModel):
    STATUS_CHOICES = [
        ('Pending', 'Pending'),
        ('Processing', 'Processing'),
        ('Shipped', 'Shipped'),
        ('Delivered', 'Delivered'),
        ('Cancelled', 'Cancelled'),
    ]

    farmer = models.ForeignKey(User, on_delete=models.CASCADE, related_name='pharmacy_orders')
    pharmacy = models.ForeignKey(User, on_delete=models.CASCADE, related_name='received_orders',
                                  limit_choices_to={'role': 'pharmacy'})
    status = models.CharField(max_length=15, choices=STATUS_CHOICES, default='Pending', db_index=True)
    total_amount = models.DecimalField(max_digits=12, decimal_places=2, default=0)
    delivery_address = models.CharField(max_length=500, blank=True)

    class Meta:
        ordering = ['-created_at']
        indexes = [models.Index(fields=['farmer']), models.Index(fields=['pharmacy', 'status'])]

    def __str__(self):
        return f"Order #{self.pk} — {self.farmer.email} → {self.pharmacy.email}"


class PharmacyOrderItem(models.Model):
    order = models.ForeignKey(PharmacyOrder, on_delete=models.CASCADE, related_name='items')
    medicine = models.ForeignKey(Medicine, on_delete=models.PROTECT)
    quantity = models.PositiveIntegerField()
    unit_price = models.DecimalField(max_digits=10, decimal_places=2)

    class Meta:
        ordering = ['id']

    def __str__(self):
        return f"{self.medicine.name} x{self.quantity}"


class MedicineCategory(models.Model):
    name = models.CharField(max_length=100, unique=True)
    description = models.TextField(blank=True)

    class Meta:
        ordering = ['name']
        verbose_name_plural = 'Medicine Categories'

    def __str__(self):
        return self.name


class PharmacySupplier(AuditedModel):
    STATUS_CHOICES = [('active', 'Active'), ('inactive', 'Inactive')]

    pharmacy = models.ForeignKey(PharmacyProfile, on_delete=models.CASCADE, related_name='suppliers', db_index=True)
    supplier_name = models.CharField(max_length=255)
    contact_person = models.CharField(max_length=255, blank=True)
    phone = models.CharField(max_length=20, blank=True)
    address = models.TextField(blank=True)
    status = models.CharField(max_length=10, choices=STATUS_CHOICES, default='active', db_index=True)

    class Meta:
        ordering = ['pharmacy', 'supplier_name']

    def __str__(self):
        return f"{self.supplier_name} — {self.pharmacy}"


class MedicineRestockLog(models.Model):
    medicine = models.ForeignKey(Medicine, on_delete=models.CASCADE, related_name='restock_logs', db_index=True)
    supplier = models.ForeignKey(
        PharmacySupplier, on_delete=models.SET_NULL, null=True, blank=True,
        related_name='restock_logs', db_index=True
    )
    quantity_added = models.PositiveIntegerField()
    batch_number = models.CharField(max_length=100, blank=True)
    manufacture_date = models.DateField(null=True, blank=True)
    expiry_date = models.DateField(null=True, blank=True, db_index=True)
    restock_date = models.DateField(db_index=True)
    created_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        ordering = ['-restock_date']

    def __str__(self):
        return f"{self.medicine.name} +{self.quantity_added} on {self.restock_date}"


class MedicineReturn(AuditedModel):
    RETURN_STATUS_CHOICES = [
        ('pending', 'Pending'), ('approved', 'Approved'), ('rejected', 'Rejected'), ('refunded', 'Refunded')
    ]

    order = models.ForeignKey(PharmacyOrder, on_delete=models.PROTECT, related_name='returns', db_index=True)
    customer = models.ForeignKey(User, on_delete=models.CASCADE, related_name='medicine_returns', db_index=True)
    pharmacy = models.ForeignKey(
        PharmacyProfile, on_delete=models.PROTECT, related_name='medicine_returns', db_index=True
    )
    reason = models.TextField()
    return_status = models.CharField(
        max_length=10, choices=RETURN_STATUS_CHOICES, default='pending', db_index=True
    )
    refund_amount = models.DecimalField(max_digits=12, decimal_places=2, default=0)

    class Meta:
        ordering = ['-created_at']

    def __str__(self):
        return f"Return for order #{self.order_id} ({self.return_status})"

"""Farm app models"""

import uuid
from django.db import models
from django.contrib.auth import get_user_model
from featherflow_backend.apps.core.models import AuditedModel, StatusChoices

User = get_user_model()


class Farm(AuditedModel):
    """Farm model"""
    
    name = models.CharField(max_length=255)
    description = models.TextField(blank=True)
    
    # Owner/Farmer
    owner = models.ForeignKey(
        User,
        on_delete=models.PROTECT,
        related_name='farms',
        limit_choices_to={'role': 'farmer'}
    )
    
    # Location
    latitude = models.FloatField(null=True, blank=True)
    longitude = models.FloatField(null=True, blank=True)
    address = models.CharField(max_length=500, blank=True)
    city = models.CharField(max_length=100, blank=True)
    state = models.CharField(max_length=100, blank=True)
    postal_code = models.CharField(max_length=20, blank=True)
    country = models.CharField(max_length=100, default='Bangladesh')
    
    # Details
    total_area = models.DecimalField(
        max_digits=10,
        decimal_places=2,
        null=True,
        blank=True,
        help_text='Total farm area in square meters'
    )
    type_of_farm = models.CharField(
        max_length=50,
        choices=[
            ('commercial', 'Commercial'),
            ('smallholder', 'Smallholder'),
            ('research', 'Research'),
        ],
        default='smallholder'
    )
    status = models.CharField(
        max_length=20,
        choices=StatusChoices.choices,
        default=StatusChoices.ACTIVE
    )
    
    # Contact
    phone_number = models.CharField(max_length=20, blank=True)
    email = models.EmailField(blank=True)
    
    # Infrastructure
    total_sheds = models.PositiveIntegerField(default=0)
    total_capacity = models.PositiveIntegerField(
        default=0,
        help_text='Total bird capacity across all sheds'
    )
    
    class Meta:
        ordering = ['-created_at']
        indexes = [
            models.Index(fields=['owner']),
            models.Index(fields=['status']),
            models.Index(fields=['created_at']),
        ]
    
    def __str__(self):
        return f"{self.name} ({self.owner.get_full_name()})"


class Shed(AuditedModel):
    """Farm shed/house model"""
    
    farm = models.ForeignKey(
        Farm,
        on_delete=models.CASCADE,
        related_name='sheds'
    )
    name = models.CharField(max_length=255)
    shed_number = models.CharField(max_length=50)  # e.g., "House-1", "Shed-A"
    
    # Details
    capacity = models.PositiveIntegerField(
        help_text='Maximum number of birds this shed can hold'
    )
    construction_type = models.CharField(
        max_length=50,
        choices=[
            ('open_sided', 'Open Sided'),
            ('closed', 'Closed'),
            ('controlled_env', 'Controlled Environment'),
        ],
        default='open_sided'
    )
    ventilation_type = models.CharField(
        max_length=50,
        choices=[
            ('natural', 'Natural'),
            ('fan_assisted', 'Fan Assisted'),
            ('climate_controlled', 'Climate Controlled'),
        ],
        default='natural'
    )
    
    # Infrastructure
    has_cooling_system = models.BooleanField(default=False)
    has_heating_system = models.BooleanField(default=False)
    has_lighting_system = models.BooleanField(default=False)
    has_water_system = models.BooleanField(default=False)
    
    # Status
    status = models.CharField(
        max_length=20,
        choices=StatusChoices.choices,
        default=StatusChoices.ACTIVE
    )
    last_cleaned_at = models.DateTimeField(null=True, blank=True)
    
    class Meta:
        unique_together = ('farm', 'shed_number')
        ordering = ['farm', 'name']
        indexes = [
            models.Index(fields=['farm']),
            models.Index(fields=['status']),
        ]
    
    def __str__(self):
        return f"{self.farm.name} - {self.name}"


class Batch(AuditedModel):
    """Batch of birds in a shed"""
    
    STATUS_CHOICES = [
        ('active', 'Active'),
        ('completed', 'Completed'),
        ('culled', 'Culled'),
        ('quarantined', 'Quarantined'),
    ]
    
    shed = models.ForeignKey(
        Shed,
        on_delete=models.PROTECT,
        related_name='batches'
    )
    
    batch_number = models.CharField(
        max_length=100,
        help_text='Unique identifier for this batch, e.g., "BATCH-2024-001"'
    )
    
    # Bird details
    bird_type = models.CharField(
        max_length=50,
        choices=[
            ('broiler', 'Broiler'),
            ('layer', 'Layer'),
            ('breeder', 'Breeder'),
            ('indigenous', 'Indigenous'),
        ]
    )
    total_birds = models.PositiveIntegerField()
    initial_birds = models.PositiveIntegerField(help_text='Bird count at start of batch')
    
    # Dates
    start_date = models.DateField()
    expected_end_date = models.DateField(null=True, blank=True)
    end_date = models.DateField(null=True, blank=True)
    
    # Age tracking
    age_in_days = models.PositiveIntegerField(default=0)
    
    # Status
    status = models.CharField(
        max_length=20,
        choices=STATUS_CHOICES,
        default='active'
    )
    
    # Feed and health
    current_feed_type = models.ForeignKey(
        'feed.FeedType',
        on_delete=models.SET_NULL,
        null=True,
        blank=True,
        related_name='batches'
    )
    
    # Notes
    notes = models.TextField(blank=True)
    
    class Meta:
        unique_together = ('shed', 'batch_number')
        ordering = ['-start_date']
        indexes = [
            models.Index(fields=['shed']),
            models.Index(fields=['status']),
            models.Index(fields=['start_date']),
        ]
    
    def __str__(self):
        return f"{self.batch_number} - {self.shed.name}"


class MortalityLog(AuditedModel):
    """Track bird mortality in a batch"""
    
    CAUSE_CHOICES = [
        ('disease', 'Disease'),
        ('predation', 'Predation'),
        ('accident', 'Accident'),
        ('culling', 'Culling'),
        ('unknown', 'Unknown'),
    ]
    
    batch = models.ForeignKey(
        Batch,
        on_delete=models.CASCADE,
        related_name='mortality_logs'
    )
    
    date = models.DateField(db_index=True)
    count = models.PositiveIntegerField()
    cause = models.CharField(max_length=50, choices=CAUSE_CHOICES, default='unknown')
    description = models.TextField(blank=True)
    
    # Disease tracking
    suspected_disease = models.ForeignKey(
        'disease_detection.DiseaseScan',
        on_delete=models.SET_NULL,
        null=True,
        blank=True,
        related_name='mortality_logs'
    )
    
    # Recorded by
    recorded_by = models.ForeignKey(
        User,
        on_delete=models.PROTECT,
        related_name='mortality_logs_recorded'
    )
    
    class Meta:
        ordering = ['-date']
        indexes = [
            models.Index(fields=['batch', 'date']),
            models.Index(fields=['date']),
        ]
    
    def __str__(self):
        return f"{self.batch.batch_number} - {self.count} birds on {self.date}"
    
    def save(self, *args, **kwargs):
        """Auto-calculate batch age when saving"""
        if not self.pk:
            from datetime import date
            self.batch.age_in_days = (date.today() - self.batch.start_date).days
            self.batch.save()
        super().save(*args, **kwargs)


class FarmEquipment(AuditedModel):
    """Track equipment and machinery on the farm"""
    
    farm = models.ForeignKey(
        Farm,
        on_delete=models.CASCADE,
        related_name='equipment'
    )
    
    name = models.CharField(max_length=255)
    equipment_type = models.CharField(
        max_length=100,
        choices=[
            ('feeder', 'Feeder'),
            ('water_system', 'Water System'),
            ('ventilation', 'Ventilation'),
            ('heating', 'Heating'),
            ('cooling', 'Cooling'),
            ('lighting', 'Lighting'),
            ('waste_mgmt', 'Waste Management'),
            ('other', 'Other'),
        ]
    )
    
    purchase_date = models.DateField()
    last_maintenance_date = models.DateField(null=True, blank=True)
    next_maintenance_date = models.DateField(null=True, blank=True)
    
    status = models.CharField(
        max_length=20,
        choices=StatusChoices.choices,
        default=StatusChoices.ACTIVE
    )
    
    cost = models.DecimalField(max_digits=12, decimal_places=2, null=True, blank=True)
    notes = models.TextField(blank=True)
    
    class Meta:
        ordering = ['farm', '-purchase_date']
        indexes = [
            models.Index(fields=['farm']),
            models.Index(fields=['status']),
        ]
    
    def __str__(self):
        return f"{self.farm.name} - {self.name}"

"""Delivery models"""

from django.db import models
from django.contrib.auth import get_user_model
from featherflow_backend.apps.core.models import AuditedModel

User = get_user_model()


class DeliveryProfile(AuditedModel):
    VEHICLE_TYPE_CHOICES = [
        ('Bike', 'Bike'),
        ('Motorcycle', 'Motorcycle'),
        ('Van', 'Van'),
        ('Pickup', 'Pickup'),
    ]

    user = models.OneToOneField(User, on_delete=models.CASCADE, related_name='delivery_profile')
    license_number = models.CharField(max_length=100, blank=True)
    vehicle_type = models.CharField(max_length=15, choices=VEHICLE_TYPE_CHOICES, default='Motorcycle')
    vehicle_registration = models.CharField(max_length=100, blank=True)
    area_coverage = models.JSONField(default=list)
    is_verified = models.BooleanField(default=False)

    class Meta:
        ordering = ['-created_at']

    def __str__(self):
        return f"{self.user.email} ({self.vehicle_type})"


class DeliveryOrder(AuditedModel):
    STATUS_CHOICES = [
        ('Pending', 'Pending'),
        ('InTransit', 'In Transit'),
        ('Delivered', 'Delivered'),
        ('Cancelled', 'Cancelled'),
    ]

    order = models.OneToOneField(
        'pharmacy.PharmacyOrder',
        on_delete=models.CASCADE,
        related_name='delivery'
    )
    assigned_to = models.ForeignKey(
        User, on_delete=models.SET_NULL, null=True, blank=True,
        related_name='assigned_deliveries',
        limit_choices_to={'role': 'delivery'}
    )
    pickup_location = models.CharField(max_length=500, blank=True)
    delivery_location = models.CharField(max_length=500, blank=True)
    status = models.CharField(max_length=15, choices=STATUS_CHOICES, default='Pending', db_index=True)
    delivery_fee = models.DecimalField(max_digits=10, decimal_places=2, default=0)
    assigned_at = models.DateTimeField(null=True, blank=True)
    delivered_at = models.DateTimeField(null=True, blank=True)

    class Meta:
        ordering = ['-created_at']
        indexes = [models.Index(fields=['status']), models.Index(fields=['assigned_to'])]

    def __str__(self):
        return f"Delivery for Order #{self.order_id} — {self.status}"


class DeliveryEarning(AuditedModel):
    PAYMENT_STATUS_CHOICES = [
        ('pending', 'Pending'),
        ('paid', 'Paid'),
    ]

    delivery_agent = models.ForeignKey(User, on_delete=models.CASCADE, related_name='delivery_earnings')
    order = models.ForeignKey(DeliveryOrder, on_delete=models.CASCADE, related_name='earnings')
    amount = models.DecimalField(max_digits=10, decimal_places=2)
    payment_status = models.CharField(max_length=10, choices=PAYMENT_STATUS_CHOICES, default='pending', db_index=True)
    payment_date = models.DateField(null=True, blank=True)

    class Meta:
        ordering = ['-created_at']

    def __str__(self):
        return f"{self.delivery_agent.email} — {self.amount} ({self.payment_status})"


class DeliveryAttendance(AuditedModel):
    STATUS_CHOICES = [
        ('Present', 'Present'),
        ('Absent', 'Absent'),
    ]

    agent = models.ForeignKey(User, on_delete=models.CASCADE, related_name='delivery_attendance',
                               limit_choices_to={'role': 'delivery'})
    date = models.DateField()
    check_in_time = models.TimeField(null=True, blank=True)
    check_out_time = models.TimeField(null=True, blank=True)
    status = models.CharField(max_length=10, choices=STATUS_CHOICES, default='Present')

    class Meta:
        ordering = ['-date']
        unique_together = ('agent', 'date')
        indexes = [models.Index(fields=['agent', 'date'])]

    def __str__(self):
        return f"{self.agent.email} — {self.date} ({self.status})"


class DeliveryStatusUpdate(models.Model):
    STATUS_CHOICES = [
        ('assigned', 'Assigned'), ('picked_up', 'Picked Up'),
        ('in_transit', 'In Transit'), ('delivered', 'Delivered'), ('failed', 'Failed'),
    ]

    order = models.ForeignKey(DeliveryOrder, on_delete=models.CASCADE, related_name='status_updates', db_index=True)
    status = models.CharField(max_length=15, choices=STATUS_CHOICES, db_index=True)
    # GEO: PointField (srid=4326) when GDAL installed in production
    location = models.JSONField(null=True, blank=True)
    notes = models.CharField(max_length=500, blank=True)
    created_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        ordering = ['-created_at']

    def __str__(self):
        return f"Order #{self.order_id} — {self.status}"


class DeliveryProof(models.Model):
    PROOF_TYPE_CHOICES = [('otp', 'OTP'), ('photo', 'Photo'), ('signature', 'Signature')]

    order = models.ForeignKey(DeliveryOrder, on_delete=models.CASCADE, related_name='proofs', db_index=True)
    proof_type = models.CharField(max_length=10, choices=PROOF_TYPE_CHOICES)
    otp_code = models.CharField(max_length=10, blank=True)
    photo_url = models.URLField(blank=True)
    verified = models.BooleanField(default=False)
    created_at = models.DateTimeField(auto_now_add=True)

    def __str__(self):
        return f"{self.proof_type} proof for order #{self.order_id}"


class DeliveryJobOffer(models.Model):
    STATUS_CHOICES = [('pending', 'Pending'), ('accepted', 'Accepted'), ('rejected', 'Rejected'), ('expired', 'Expired')]

    order = models.ForeignKey(DeliveryOrder, on_delete=models.CASCADE, related_name='job_offers', db_index=True)
    rider = models.ForeignKey(User, on_delete=models.CASCADE, related_name='delivery_job_offers', db_index=True)
    offered_at = models.DateTimeField(auto_now_add=True)
    status = models.CharField(max_length=10, choices=STATUS_CHOICES, default='pending', db_index=True)
    response_time_ms = models.PositiveIntegerField(null=True, blank=True)

    class Meta:
        ordering = ['-offered_at']

    def __str__(self):
        return f"Offer for order #{self.order_id} to {self.rider.email} ({self.status})"


class DeliveryPackageDetail(models.Model):
    RETURN_STATUS_CHOICES = [
        ('not_applicable', 'N/A'), ('pending', 'Pending'),
        ('returned', 'Returned'), ('disposed', 'Disposed'),
    ]

    order = models.OneToOneField(DeliveryOrder, on_delete=models.CASCADE, related_name='package_detail', db_index=True)
    package_weight_kg = models.DecimalField(max_digits=8, decimal_places=3, null=True, blank=True)
    handling_instructions = models.TextField(blank=True)
    is_cold_chain = models.BooleanField(default=False)
    is_fragile = models.BooleanField(default=False)
    is_urgent = models.BooleanField(default=False)
    return_to_pharmacy_status = models.CharField(
        max_length=15, choices=RETURN_STATUS_CHOICES, default='not_applicable'
    )

    def __str__(self):
        return f"Package detail for order #{self.order_id}"


class DeliveryRating(models.Model):
    order = models.OneToOneField(DeliveryOrder, on_delete=models.CASCADE, related_name='rating', db_index=True)
    rider = models.ForeignKey(User, on_delete=models.CASCADE, related_name='delivery_ratings_received', db_index=True)
    customer = models.ForeignKey(User, on_delete=models.CASCADE, related_name='delivery_ratings_given', db_index=True)
    rating = models.PositiveSmallIntegerField()
    review_text = models.TextField(blank=True)
    created_at = models.DateTimeField(auto_now_add=True)

    def __str__(self):
        return f"Rating {self.rating}/5 for order #{self.order_id}"


class DeliveryReroute(models.Model):
    STATUS_CHOICES = [('pending', 'Pending'), ('approved', 'Approved'), ('rejected', 'Rejected')]

    order = models.ForeignKey(DeliveryOrder, on_delete=models.CASCADE, related_name='reroutes', db_index=True)
    requested_by = models.ForeignKey(User, on_delete=models.CASCADE, related_name='reroute_requests', db_index=True)
    # GEO: PointField (srid=4326) when GDAL installed in production
    original_location = models.JSONField(null=True, blank=True)
    new_location = models.JSONField(null=True, blank=True)
    reason = models.TextField(blank=True)
    status = models.CharField(max_length=10, choices=STATUS_CHOICES, default='pending', db_index=True)
    created_at = models.DateTimeField(auto_now_add=True)

    def __str__(self):
        return f"Reroute for order #{self.order_id} ({self.status})"

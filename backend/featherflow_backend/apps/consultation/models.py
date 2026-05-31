"""Consultation models"""

from django.db import models
from django.contrib.auth import get_user_model
from featherflow_backend.apps.core.models import AuditedModel

User = get_user_model()


class DoctorProfile(AuditedModel):
    CONSULTATION_MODE_CHOICES = [
        ('Online', 'Online'),
        ('Field', 'Field'),
        ('Both', 'Both'),
    ]

    user = models.OneToOneField(User, on_delete=models.CASCADE, related_name='doctor_profile')
    clinic_name = models.CharField(max_length=255, blank=True)
    practice_address = models.CharField(max_length=500, blank=True)
    specialty = models.CharField(max_length=255, blank=True)
    years_experience = models.PositiveIntegerField(default=0)
    consultation_mode = models.CharField(max_length=10, choices=CONSULTATION_MODE_CHOICES, default='Both')
    consultation_fee = models.DecimalField(max_digits=10, decimal_places=2, default=0)
    license_number = models.CharField(max_length=100, blank=True)
    license_expiry = models.DateField(null=True, blank=True)
    is_verified = models.BooleanField(default=False)
    is_available = models.BooleanField(default=True)

    class Meta:
        ordering = ['-created_at']

    def __str__(self):
        return f"Dr. {self.user.email}"


class Consultation(AuditedModel):
    STATUS_CHOICES = [
        ('Scheduled', 'Scheduled'),
        ('Completed', 'Completed'),
        ('Cancelled', 'Cancelled'),
    ]
    TYPE_CHOICES = [
        ('Online', 'Online'),
        ('FieldVisit', 'Field Visit'),
    ]

    farmer = models.ForeignKey(User, on_delete=models.CASCADE, related_name='consultations_as_farmer')
    doctor = models.ForeignKey(User, on_delete=models.CASCADE, related_name='consultations_as_doctor')
    date = models.DateField()
    time_slot = models.CharField(max_length=50)
    status = models.CharField(max_length=15, choices=STATUS_CHOICES, default='Scheduled', db_index=True)
    notes = models.TextField(blank=True)
    consultation_type = models.CharField(max_length=15, choices=TYPE_CHOICES, default='Online')
    fee = models.DecimalField(max_digits=10, decimal_places=2, default=0)

    class Meta:
        ordering = ['-date', '-created_at']
        indexes = [
            models.Index(fields=['farmer']),
            models.Index(fields=['doctor']),
            models.Index(fields=['status']),
        ]

    def __str__(self):
        return f"{self.farmer.email} → {self.doctor.email} on {self.date}"


class CaseNote(AuditedModel):
    consultation = models.ForeignKey(Consultation, on_delete=models.CASCADE, related_name='case_notes')
    doctor = models.ForeignKey(User, on_delete=models.CASCADE, related_name='case_notes')
    content = models.TextField()
    diagnosis = models.TextField(blank=True)
    treatment_plan = models.TextField(blank=True)

    class Meta:
        ordering = ['-created_at']

    def __str__(self):
        return f"Case note for {self.consultation}"


class Prescription(AuditedModel):
    consultation = models.ForeignKey(Consultation, on_delete=models.CASCADE, related_name='prescriptions')
    doctor = models.ForeignKey(User, on_delete=models.CASCADE, related_name='prescriptions_issued')
    farmer = models.ForeignKey(User, on_delete=models.CASCADE, related_name='prescriptions_received')
    items = models.JSONField(default=list, help_text='[{medicine, dosage, frequency, duration}]')
    notes = models.TextField(blank=True)
    issued_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        ordering = ['-issued_at']

    def __str__(self):
        return f"Prescription by {self.doctor.email} for {self.farmer.email}"


class DoctorEarning(AuditedModel):
    PAYMENT_STATUS_CHOICES = [
        ('pending', 'Pending'),
        ('paid', 'Paid'),
    ]

    doctor = models.ForeignKey(User, on_delete=models.CASCADE, related_name='earnings')
    consultation = models.ForeignKey(Consultation, on_delete=models.CASCADE, related_name='earnings')
    amount = models.DecimalField(max_digits=10, decimal_places=2)
    payment_status = models.CharField(max_length=10, choices=PAYMENT_STATUS_CHOICES, default='pending', db_index=True)
    payment_date = models.DateField(null=True, blank=True)

    class Meta:
        ordering = ['-created_at']

    def __str__(self):
        return f"{self.doctor.email} — {self.amount} ({self.payment_status})"


class DoctorAvailability(models.Model):
    MODE_CHOICES = [('Online', 'Online'), ('Field', 'Field'), ('Both', 'Both')]
    DAY_CHOICES = [(i, d) for i, d in enumerate(
        ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday']
    )]

    doctor = models.ForeignKey(User, on_delete=models.CASCADE, related_name='availability_slots', db_index=True)
    day_of_week = models.PositiveSmallIntegerField(choices=DAY_CHOICES, db_index=True)
    start_time = models.TimeField()
    end_time = models.TimeField()
    mode = models.CharField(max_length=6, choices=MODE_CHOICES, default='Both')

    class Meta:
        ordering = ['doctor', 'day_of_week', 'start_time']

    def __str__(self):
        return f"Dr {self.doctor.email} — day {self.day_of_week} {self.start_time}-{self.end_time}"


class AppointmentReschedule(models.Model):
    STATUS_CHOICES = [('pending', 'Pending'), ('approved', 'Approved'), ('rejected', 'Rejected')]

    appointment = models.ForeignKey(
        Consultation, on_delete=models.CASCADE, related_name='reschedules', db_index=True
    )
    requested_by = models.ForeignKey(User, on_delete=models.CASCADE, related_name='reschedule_requests', db_index=True)
    previous_date = models.DateTimeField()
    proposed_date = models.DateTimeField()
    reason = models.TextField(blank=True)
    status = models.CharField(max_length=10, choices=STATUS_CHOICES, default='pending', db_index=True)
    created_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        ordering = ['-created_at']

    def __str__(self):
        return f"Reschedule #{self.appointment_id} by {self.requested_by.email}"


class DoctorClient(models.Model):
    STATUS_CHOICES = [('active', 'Active'), ('inactive', 'Inactive')]

    doctor = models.ForeignKey(User, on_delete=models.CASCADE, related_name='doctor_clients', db_index=True)
    farmer = models.ForeignKey(User, on_delete=models.CASCADE, related_name='farmer_doctor_relations', db_index=True)
    first_consulted_date = models.DateField(null=True, blank=True)
    last_consulted_date = models.DateField(null=True, blank=True, db_index=True)
    status = models.CharField(max_length=10, choices=STATUS_CHOICES, default='active', db_index=True)
    notes = models.TextField(blank=True)

    class Meta:
        unique_together = ('doctor', 'farmer')

    def __str__(self):
        return f"Dr {self.doctor.email} ↔ {self.farmer.email}"


class ConsultationCase(models.Model):
    STATUS_CHOICES = [('open', 'Open'), ('closed', 'Closed'), ('referred', 'Referred')]
    URGENCY_CHOICES = [('low', 'Low'), ('medium', 'Medium'), ('high', 'High'), ('emergency', 'Emergency')]

    case_ref = models.CharField(max_length=50, unique=True, db_index=True)
    appointment = models.OneToOneField(
        Consultation, on_delete=models.SET_NULL, null=True, blank=True,
        related_name='case', db_index=True
    )
    farmer = models.ForeignKey(User, on_delete=models.CASCADE, related_name='consultation_cases', db_index=True)
    doctor = models.ForeignKey(User, on_delete=models.CASCADE, related_name='handled_cases', db_index=True)
    farm = models.ForeignKey('farm.Farm', on_delete=models.PROTECT, related_name='cases', db_index=True)
    scan = models.ForeignKey(
        'disease_detection.DiseaseScan', on_delete=models.SET_NULL,
        null=True, blank=True, related_name='cases', db_index=True
    )
    urgency = models.CharField(max_length=10, choices=URGENCY_CHOICES, default='medium', db_index=True)
    status = models.CharField(max_length=10, choices=STATUS_CHOICES, default='open', db_index=True)
    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)

    class Meta:
        ordering = ['-created_at']

    def __str__(self):
        return f"Case {self.case_ref} — {self.status}"


class CasePoultryHistory(models.Model):
    case = models.OneToOneField(
        ConsultationCase, on_delete=models.CASCADE, related_name='poultry_history', db_index=True
    )
    bird_age_days = models.PositiveIntegerField(default=0)
    breed = models.CharField(max_length=100, blank=True)
    flock_count = models.PositiveIntegerField(default=0)
    current_mortality_count = models.PositiveIntegerField(default=0)
    feed_notes = models.TextField(blank=True)
    vaccine_history = models.TextField(blank=True)
    biosecurity_notes = models.TextField(blank=True)

    def __str__(self):
        return f"History for case {self.case.case_ref}"


class CaseSymptom(models.Model):
    SEVERITY_CHOICES = [('mild', 'Mild'), ('moderate', 'Moderate'), ('severe', 'Severe')]

    case = models.ForeignKey(ConsultationCase, on_delete=models.CASCADE, related_name='symptoms', db_index=True)
    symptom_name = models.CharField(max_length=255)
    severity = models.CharField(max_length=10, choices=SEVERITY_CHOICES, default='moderate')
    duration_days = models.PositiveIntegerField(default=0)

    def __str__(self):
        return f"{self.symptom_name} ({self.severity}) — case {self.case.case_ref}"


class CaseDiseaseTag(models.Model):
    case = models.ForeignKey(ConsultationCase, on_delete=models.CASCADE, related_name='disease_tags', db_index=True)
    tag_name = models.CharField(max_length=100, db_index=True)

    class Meta:
        unique_together = ('case', 'tag_name')

    def __str__(self):
        return f"{self.tag_name} — case {self.case.case_ref}"


class DoctorReferral(models.Model):
    STATUS_CHOICES = [('pending', 'Pending'), ('accepted', 'Accepted'), ('declined', 'Declined')]

    case = models.ForeignKey(ConsultationCase, on_delete=models.CASCADE, related_name='referrals', db_index=True)
    referring_doctor = models.ForeignKey(
        User, on_delete=models.CASCADE, related_name='referrals_made', db_index=True
    )
    referred_doctor = models.ForeignKey(
        User, on_delete=models.CASCADE, related_name='referrals_received', db_index=True
    )
    reason = models.TextField(blank=True)
    status = models.CharField(max_length=10, choices=STATUS_CHOICES, default='pending', db_index=True)
    created_at = models.DateTimeField(auto_now_add=True)

    def __str__(self):
        return f"Referral case {self.case.case_ref} → Dr {self.referred_doctor.email}"


class PrescriptionItem(models.Model):
    prescription = models.ForeignKey(
        Prescription, on_delete=models.CASCADE, related_name='prescription_items', db_index=True
    )
    medicine_name = models.CharField(max_length=255)
    dosage = models.CharField(max_length=100, blank=True)
    frequency = models.CharField(max_length=100, blank=True)

    class Meta:
        ordering = ['id']

    def __str__(self):
        return f"{self.medicine_name} — prescription #{self.prescription_id}"


class DoctorFollowUp(models.Model):
    STATUS_CHOICES = [('scheduled', 'Scheduled'), ('completed', 'Completed'), ('missed', 'Missed')]

    case = models.ForeignKey(ConsultationCase, on_delete=models.CASCADE, related_name='follow_ups', db_index=True)
    doctor = models.ForeignKey(User, on_delete=models.CASCADE, related_name='follow_ups', db_index=True)
    scheduled_date = models.DateField(db_index=True)
    status = models.CharField(max_length=10, choices=STATUS_CHOICES, default='scheduled', db_index=True)
    created_at = models.DateTimeField(auto_now_add=True)

    def __str__(self):
        return f"Follow-up {self.scheduled_date} — case {self.case.case_ref}"


class DoctorQuickReply(models.Model):
    doctor = models.ForeignKey(User, on_delete=models.CASCADE, related_name='quick_replies', db_index=True)
    title = models.CharField(max_length=255)
    content = models.TextField()
    created_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        ordering = ['doctor', 'title']

    def __str__(self):
        return f"{self.doctor.email} — {self.title}"


class DoctorRating(models.Model):
    doctor = models.ForeignKey(User, on_delete=models.CASCADE, related_name='ratings_received', db_index=True)
    farmer = models.ForeignKey(User, on_delete=models.CASCADE, related_name='ratings_given', db_index=True)
    case = models.ForeignKey(
        ConsultationCase, on_delete=models.SET_NULL, null=True, blank=True,
        related_name='ratings', db_index=True
    )
    rating = models.PositiveSmallIntegerField()
    review_text = models.TextField(blank=True)
    created_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        unique_together = ('doctor', 'farmer', 'case')
        ordering = ['-created_at']

    def __str__(self):
        return f"{self.farmer.email} rated Dr {self.doctor.email}: {self.rating}/5"


class VideoCallLog(models.Model):
    CALL_STATUS_CHOICES = [
        ('initiated', 'Initiated'), ('connected', 'Connected'),
        ('ended', 'Ended'), ('missed', 'Missed'), ('failed', 'Failed'),
    ]

    appointment = models.ForeignKey(
        Consultation, on_delete=models.CASCADE, related_name='video_calls', db_index=True
    )
    caller = models.ForeignKey(User, on_delete=models.CASCADE, related_name='calls_made', db_index=True)
    receiver = models.ForeignKey(User, on_delete=models.CASCADE, related_name='calls_received', db_index=True)
    duration_seconds = models.PositiveIntegerField(default=0)
    call_status = models.CharField(max_length=10, choices=CALL_STATUS_CHOICES, default='initiated', db_index=True)
    created_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        ordering = ['-created_at']

    def __str__(self):
        return f"Call {self.caller.email} → {self.receiver.email} ({self.call_status})"

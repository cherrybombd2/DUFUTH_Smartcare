# DUFUTH Appointment Booking Backend Plan

## Summary
Build a **mobile appointment booking MVP** for DUFUTH using **Flutter + FastAPI + Firebase**. The backend should handle authentication, user roles, doctor schedules, slot generation, appointment booking, reminders, admin management, and hospital content. The MVP should keep the flow simple: **patients sign up themselves, choose department -> doctor -> available slot, and appointments are confirmed immediately** once the backend validates the slot.

This version removes the approval workflow from v1. That makes the system faster to build, easier to explain, and more realistic for an MVP timeline.

## System Architecture and Data Model
- **Frontend**: Flutter mobile app
- **Backend**: FastAPI as the custom business-logic layer
- **Firebase services**:
  - Firebase Auth for login and identity
  - Firestore for app data
  - Firebase Cloud Messaging for reminders and updates
  - Firebase Storage only if file handling is needed later

### Core collections
- `users`
  - Root identity record for every authenticated user
  - Fields: `uid`, `role`, `fullName`, `email`, `phone`, `status`, `createdAt`, `updatedAt`

- `patient_profiles`
  - Patient-specific information
  - Fields: `userId`, `gender`, `dateOfBirth`, `address`, `emergencyContactName`, `emergencyContactPhone`, `medicalRecordNumber`, `createdAt`, `updatedAt`

- `doctor_profiles`
  - Doctor-specific information
  - Fields: `userId`, `departmentId`, `title`, `specialization`, `licenseNumber`, `bio`, `isAvailable`, `createdAt`, `updatedAt`

- `departments`
  - Hospital departments or clinics
  - Fields: `name`, `description`, `active`, `slotDurationMinutes`, `createdAt`, `updatedAt`

- `schedule_templates`
  - Recurring working-hour templates for doctors
  - Fields: `doctorId`, `departmentId`, `dayOfWeek`, `startTime`, `endTime`, `slotDurationMinutes`, `active`, `createdAt`, `updatedAt`

- `availability_slots`
  - Generated bookable slots from doctor schedules
  - Fields: `doctorId`, `departmentId`, `date`, `startTime`, `endTime`, `status`, `appointmentId`, `createdAt`, `updatedAt`

- `appointments`
  - Main booking records
  - Fields: `patientId`, `doctorId`, `departmentId`, `slotId`, `reason`, `status`, `scheduledDate`, `startTime`, `endTime`, `cancelledBy`, `rescheduledFromAppointmentId`, `createdAt`, `updatedAt`

- `appointment_events`
  - Lightweight audit trail for important changes
  - Fields: `appointmentId`, `action`, `actorId`, `actorRole`, `note`, `createdAt`

- `notification_logs`
  - Notification tracking for confirmations and reminders
  - Fields: `userId`, `appointmentId`, `channel`, `type`, `status`, `title`, `message`, `scheduledFor`, `sentAt`, `createdAt`

- `hospital_info`
  - Static hospital content
  - Fields: `hospitalName`, `about`, `contactPhone`, `contactEmail`, `address`, `workingHours`, `updatedAt`

- `faq_items`
  - FAQ/help content for v1 support
  - Fields: `question`, `answer`, `category`, `active`, `order`, `createdAt`, `updatedAt`

### Key business rules
- Patients sign up themselves using Firebase Auth.
- Roles for v1 are `patient`, `doctor`, and `admin`.
- Booking flow is `department -> doctor -> available slot`.
- Appointment duration is fixed in v1 through department/slot configuration.
- Doctor schedules are the source of truth for slot generation.
- Booking is **confirmed immediately** after backend validation.
- There is **no admin approval step** in v1.
- Double-booking must be prevented in the backend.
- Admin can manage schedules, doctors, departments, FAQ, hospital info, and override cancellations when needed.
- Doctors only see their own schedule and appointments.
- Patient support in v1 is FAQ/help content only, not chat.

## Firestore Schema Detail

### `users`
Document ID: Firebase Auth `uid`

```json
{
  "role": "patient",
  "fullName": "Jane Doe",
  "email": "jane@example.com",
  "phone": "+2348012345678",
  "status": "active",
  "createdAt": "timestamp",
  "updatedAt": "timestamp"
}
```

Enums:
- `role`: `patient`, `doctor`, `admin`
- `status`: `active`, `inactive`, `suspended`

### `patient_profiles`
Document ID: same as `uid`

```json
{
  "userId": "uid",
  "gender": "female",
  "dateOfBirth": "2000-01-01",
  "address": "Abuja, Nigeria",
  "emergencyContactName": "John Doe",
  "emergencyContactPhone": "+2348011111111",
  "medicalRecordNumber": "DUFUTH-0001",
  "createdAt": "timestamp",
  "updatedAt": "timestamp"
}
```

### `doctor_profiles`
Document ID: same as `uid`

```json
{
  "userId": "doctor_uid",
  "departmentId": "cardiology",
  "title": "Dr.",
  "specialization": "Cardiology",
  "licenseNumber": "LIC-12345",
  "bio": "Consultant cardiologist",
  "isAvailable": true,
  "createdAt": "timestamp",
  "updatedAt": "timestamp"
}
```

### `departments`
Document ID: slug or generated ID

```json
{
  "name": "Cardiology",
  "description": "Heart and cardiovascular care",
  "active": true,
  "slotDurationMinutes": 30,
  "createdAt": "timestamp",
  "updatedAt": "timestamp"
}
```

### `schedule_templates`
Document ID: generated

```json
{
  "doctorId": "doctor_uid",
  "departmentId": "cardiology",
  "dayOfWeek": 1,
  "startTime": "09:00",
  "endTime": "15:00",
  "slotDurationMinutes": 30,
  "active": true,
  "createdAt": "timestamp",
  "updatedAt": "timestamp"
}
```

### `availability_slots`
Document ID: generated

```json
{
  "doctorId": "doctor_uid",
  "departmentId": "cardiology",
  "date": "2026-05-10",
  "startTime": "10:00",
  "endTime": "10:30",
  "status": "open",
  "appointmentId": null,
  "createdAt": "timestamp",
  "updatedAt": "timestamp"
}
```

Enums:
- `status`: `open`, `booked`, `blocked`

### `appointments`
Document ID: generated

```json
{
  "patientId": "patient_uid",
  "doctorId": "doctor_uid",
  "departmentId": "cardiology",
  "slotId": "slot_doc_id",
  "reason": "General consultation",
  "status": "confirmed",
  "scheduledDate": "2026-05-10",
  "startTime": "10:00",
  "endTime": "10:30",
  "cancelledBy": null,
  "rescheduledFromAppointmentId": null,
  "createdAt": "timestamp",
  "updatedAt": "timestamp"
}
```

Enums:
- `status`: `confirmed`, `cancelled`, `completed`, `missed`, `rescheduled`

### `appointment_events`
Document ID: generated

```json
{
  "appointmentId": "appointment_doc_id",
  "action": "confirmed",
  "actorId": "patient_uid",
  "actorRole": "patient",
  "note": "Appointment booked successfully",
  "createdAt": "timestamp"
}
```

Enums:
- `action`: `confirmed`, `cancelled`, `rescheduled`, `completed`, `missed`

### `notification_logs`
Document ID: generated

```json
{
  "userId": "uid",
  "appointmentId": "appointment_doc_id",
  "channel": "push",
  "type": "booking_confirmed",
  "status": "sent",
  "title": "Appointment Confirmed",
  "message": "Your appointment has been booked for 10:00 AM",
  "scheduledFor": "timestamp",
  "sentAt": "timestamp",
  "createdAt": "timestamp"
}
```

Enums:
- `channel`: `push`
- future: `sms`, `email`
- `type`: `booking_confirmed`, `appointment_reminder`, `booking_cancelled`, `appointment_rescheduled`
- `status`: `pending`, `sent`, `failed`, `dismissed`

### `hospital_info`
Document ID: fixed key like `main`

```json
{
  "hospitalName": "DUFUTH SmartCare",
  "about": "Hospital description",
  "contactPhone": "+234...",
  "contactEmail": "info@example.com",
  "address": "Uburu, Ebonyi",
  "workingHours": "Mon-Fri 8AM-5PM",
  "updatedAt": "timestamp"
}
```

### `faq_items`
Document ID: generated

```json
{
  "question": "How do I book an appointment?",
  "answer": "Select a department, choose a doctor, then choose a time slot.",
  "category": "appointments",
  "active": true,
  "order": 1,
  "createdAt": "timestamp",
  "updatedAt": "timestamp"
}
```

### Relationships
- `users` is the root identity collection.
- `patient_profiles.userId` references `users`.
- `doctor_profiles.userId` references `users`.
- `doctor_profiles.departmentId` references `departments`.
- `schedule_templates.doctorId` references `doctor_profiles/users`.
- `availability_slots.doctorId` references `doctor_profiles/users`.
- `appointments.patientId` references `patient_profiles/users`.
- `appointments.doctorId` references `doctor_profiles/users`.
- `appointments.slotId` references `availability_slots`.
- `appointment_events.appointmentId` references `appointments`.
- `notification_logs.appointmentId` references `appointments`.

### Recommended indexes
- `appointments`: `patientId + scheduledDate`
- `appointments`: `doctorId + scheduledDate`
- `appointments`: `departmentId + status + scheduledDate`
- `availability_slots`: `doctorId + date + status`
- `availability_slots`: `departmentId + date + status`
- `notification_logs`: `userId + createdAt`

## API Specification

### Authentication and Profile
- `POST /auth/register`
  - Create or complete patient profile after Firebase signup
- `POST /auth/verify-token`
  - Verify Firebase ID token and resolve role
- `GET /auth/me`
  - Return current authenticated user and role
- `PATCH /auth/me`
  - Update current user profile

### Public Reference Data
- `GET /departments`
  - List active departments
- `GET /departments/{department_id}`
  - Department details
- `GET /departments/{department_id}/doctors`
  - Doctors within a department
- `GET /hospital-info`
  - Public hospital information
- `GET /faq`
  - Public FAQ/help content

### Availability and Scheduling
- `GET /departments/{department_id}/availability`
  - Return department slots for a date
- `GET /doctors/{doctor_id}/availability`
  - Return doctor slots for a date
- `POST /admin/doctors/{doctor_id}/schedule-templates`
  - Create or update doctor work patterns
- `POST /admin/doctors/{doctor_id}/generate-slots`
  - Generate slots for a date range from templates
- `PATCH /admin/slots/{slot_id}`
  - Block or unblock a slot manually

### Appointments
- `POST /appointments`
  - Create a booking and confirm immediately
  - Body: `departmentId`, `doctorId`, `slotId`, optional `reason`
- `GET /appointments/me`
  - Return patient’s appointments
- `GET /appointments/{appointment_id}`
  - Return appointment details for allowed roles
- `PATCH /appointments/{appointment_id}/reschedule`
  - Move appointment to a new slot
- `PATCH /appointments/{appointment_id}/cancel`
  - Cancel appointment

### Admin
- `GET /admin/appointments`
  - Filter by date, department, doctor, status
- `GET /admin/patients`
  - Search/list patients
- `GET /admin/doctors`
  - Search/list doctors
- `POST /admin/departments`
  - Create department
- `PATCH /admin/departments/{department_id}`
  - Update department
- `POST /admin/faq`
  - Create FAQ entry
- `PATCH /admin/faq/{faq_id}`
  - Update FAQ entry
- `POST /admin/hospital-info`
  - Create or update hospital info
- `GET /admin/notification-logs`
  - View notification history

### Doctor
- `GET /doctor/me/appointments`
  - Doctor’s own appointments only
- `GET /doctor/me/schedule`
  - Doctor’s own schedule and generated slots

## Dependency Order
- **1. Identity and access**
  - Firebase Auth integration, token verification, role resolution, profile creation
- **2. Reference data**
  - Departments, doctor profiles, hospital info, FAQ
- **3. Scheduling**
  - Schedule templates, slot generation, slot blocking
- **4. Appointment engine**
  - Create, list, details, reschedule, cancel
- **5. Role-specific views**
  - Admin and doctor endpoints with restricted access
- **6. Notifications**
  - Booking confirmation and reminders with logs
- **7. Hardening**
  - Concurrency protection, validation, timestamps, tests, edge cases

## Booking Flow
1. Patient authenticates through Firebase Auth.
2. Backend verifies token and resolves user profile.
3. Patient fetches departments.
4. Patient selects a department and views doctors.
5. Patient selects a doctor and requests open slots.
6. Patient submits a booking request with `departmentId`, `doctorId`, and `slotId`.
7. Backend checks the slot is still `open`.
8. Backend creates the appointment with `status = confirmed`.
9. Backend marks the slot as `booked` in the same transaction.
10. Backend writes an `appointment_event` and a `notification_log`.
11. Backend sends the confirmation push notification.

## Delivery Plan
- **Phase 1: Foundation**
  - Set up FastAPI structure, Firebase Admin integration, auth middleware, Firestore configuration
- **Phase 2: Identity and profile**
  - User role resolution, patient profile creation, authenticated user endpoints
- **Phase 3: Reference data**
  - Departments, doctors, hospital info, FAQ
- **Phase 4: Scheduling**
  - Schedule templates, slot generation, admin slot management
- **Phase 5: Appointments**
  - Booking, confirmation, rescheduling, cancellation, concurrency protection
- **Phase 6: Role-specific views**
  - Admin management endpoints and doctor self-view endpoints
- **Phase 7: Notifications**
  - Confirmation and reminder workflow with logs
- **Phase 8: Final hardening**
  - Validation, edge cases, testing, cleanup, documentation

## Test Plan
- Verify patient signup and profile creation.
- Verify Firebase token validation on protected routes.
- Verify department-first booking flow.
- Verify slot generation from schedules.
- Verify hard double-booking prevention under concurrent requests.
- Verify immediate confirmation on successful booking.
- Verify reschedule and cancel flows.
- Verify doctor can only access own schedule and appointments.
- Verify admin can manage departments, schedules, FAQ, and hospital info.
- Verify notification logs are created for booking confirmation and reminders.
- Verify FAQ and hospital info are publicly readable.

## Assumptions
- FastAPI is the custom backend layer and Firebase is the managed platform layer.
- Booking is confirmed immediately in v1.
- There is no approval workflow in v1.
- Roles are `patient`, `doctor`, and `admin`.
- Appointment duration is fixed in v1.
- Patient support is FAQ/help only in v1.
- SMS/email are future additions, not MVP requirements.
- The backend should optimize for correctness and maintainability over shortcuts.

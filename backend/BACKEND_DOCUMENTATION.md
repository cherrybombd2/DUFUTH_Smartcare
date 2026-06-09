# DUFUTH SmartCare Backend Documentation

## 1. Project Overview

The backend of **DUFUTH SmartCare** is the part of the system that handles the hospital data and business rules behind the mobile app.

Its job is to make sure that:

- users can sign in securely
- patients can register and manage their profiles
- appointments can be booked, rescheduled, and cancelled
- doctors can see their work schedules
- administrators can manage departments, doctors, schedules, content, and appointments
- reminders and notifications are sent at the right time

In simple terms, the backend is the engine that keeps the app working correctly behind the scenes.

---

## 2. Objectives / Aims of the Backend

The backend was built to support the main hospital processes that the mobile app depends on.

Its main aims are:

- to securely identify who is using the app
- to store and organize hospital information
- to control appointment booking so that only valid slots can be chosen
- to support hospital staff in managing doctors, schedules, and appointments
- to send updates and reminders to both patients and doctors
- to keep the system organized so future features can be added more easily

---

## 3. OODM Principle Used in the Project

This backend follows **Object-Oriented Design Method (OODM)** principles.

That means the system is designed around real-life objects and how they relate to one another.

Examples of these objects in the project are:

- **User**
- **Patient**
- **Doctor**
- **Department**
- **Appointment**
- **Availability Slot**
- **Reminder**
- **FAQ Item**
- **Hospital Information**

Each of these objects has:

- its own data
- its own purpose
- a relationship with other parts of the system

For example:

- a **patient** can book an **appointment**
- a **doctor** belongs to a **department**
- an **appointment** depends on a **doctor**, a **patient**, and an available **time slot**
- a **reminder** is attached to an **appointment**

This makes the backend easier to understand, maintain, and expand.

---

## 4. Technology Stack

The backend uses a small set of tools that work together:

- **Python**
  - used to write the backend logic
- **FastAPI**
  - used to create the backend endpoints
- **Firebase Authentication**
  - used for secure user sign-in and identity checking
- **Cloud Firestore**
  - used as the main database
- **Firebase Cloud Messaging**
  - used to send notifications and reminders

This setup was chosen because it is lightweight, practical, and suitable for a mobile hospital system.

---

## 5. Architecture Overview

The backend is arranged in layers so that each part has a clear responsibility.

The main flow is:

1. the mobile app sends a request  
2. the backend route receives it  
3. the service layer applies the business rules  
4. the repository layer reads from or writes to Firestore  
5. the backend returns a response to the app

This structure makes the system easier to read and easier to improve later.

In simple terms:

- **routes** receive requests
- **services** decide what should happen
- **repositories** handle data storage
- **schemas** shape the data being sent and returned
- **core** files hold shared setup and security logic

---

## 6. Project / Folder Structure

Below is the main backend structure and what each part does.

### `app` ---------------
This is the main backend application folder.  
It contains the routes, shared setup, data access logic, business rules, and data models.

### `app/main.py` ---------------
This is the entry point of the backend.  
It creates the FastAPI application, adds the health check, and connects the version 1 API routes.

### `app/api` ---------------
This contains the API route structure.

### `app/api/v1` ---------------
This groups the current backend endpoints under version 1.

### `app/api/v1/routes` ---------------
This contains the route files that expose the backend functions to the mobile app.

- `auth.py`  
  Handles user verification, registration, profile fetching, profile update, and device token registration.

- `booking.py`  
  Handles departments, doctors, available slots, booking, rescheduling, cancelling, and patient appointment history.

- `content.py`  
  Handles patient-facing content such as hospital information and FAQ.

- `reminders.py`  
  Handles patient reminders and reminder status updates.

- `doctor.py`  
  Handles doctor profile, doctor schedule, doctor appointments, and doctor alerts.

- `admin.py`  
  Handles admin operations such as departments, doctors, schedules, appointments, hospital info, FAQ, and user lookup for linking doctors.

### `app/core` ---------------
This contains the shared backend foundation.

- `config.py`  
  Holds project settings such as app name and configuration values.

- `firebase.py`  
  Connects the backend to Firebase services such as Firestore, Authentication, and Cloud Messaging.

- `security.py`  
  Verifies signed-in users and checks whether a request is valid.

- `dependencies.py`  
  Connects routes to the services and security checks they need.

### `app/models` ---------------
This contains some internal data models used in the project.

### `app/repositories` ---------------
This is the data access layer.  
These files work directly with Firestore collections.

- `user_repo.py`  
  Handles app user records.

- `patient_repo.py`  
  Handles patient profile records.

- `doctor_repo.py`  
  Handles doctor profile records.

- `department_repo.py`  
  Handles hospital department records.

- `availability_slot_repo.py`  
  Handles bookable and blocked time slots.

- `appointment_repo.py`  
  Handles appointment records.

- `reminder_repo.py`  
  Handles reminders and doctor alerts.

- `device_token_repo.py`  
  Stores device tokens used for notifications.

- `hospital_info_repo.py`  
  Stores hospital information content.

- `faq_repo.py`  
  Stores FAQ content.

### `app/schemas` ---------------
This contains the request and response structures used by the backend.

These files make sure the data being accepted and returned follows a clear format.

Examples include:

- `auth.py`
- `booking.py`
- `doctor_portal.py`
- `reminder.py`
- `admin_department.py`
- `admin_doctor.py`
- `admin_availability_slot.py`
- `admin_content.py`

### `app/services` ---------------
This is the business logic layer.  
It contains the real rules of how the system works.

- `auth_service.py`  
  Handles registration, profile updates, and device token registration.

- `booking_service.py`  
  Handles booking, rescheduling, cancellation, slot checks, and appointment-related notifications.

- `content_service.py`  
  Handles patient-facing hospital information and FAQ retrieval.

- `reminder_service.py`  
  Handles patient reminders and doctor alerts.

- `doctor_portal_service.py`  
  Handles the doctor workspace data such as profile, appointments, and schedule.

- `notification_service.py`  
  Sends notifications to users through Firebase Cloud Messaging.

- `scheduled_reminder_service.py`  
  Sends due reminders at the correct time.

- `admin_department_service.py`  
  Handles department management rules.

- `admin_doctor_service.py`  
  Handles doctor management rules, account linking, and gender/account syncing.

- `admin_availability_slot_service.py`  
  Handles slot creation, update, and schedule control.

- `admin_appointment_service.py`  
  Handles appointment monitoring for admins.

- `admin_content_service.py`  
  Handles hospital info and FAQ updates by admins.

- `booking_reference_cache.py`  
  Supports short-term caching for data like departments and doctors.

### `app/utils` ---------------
This contains small support values such as constants.

### `scripts` ---------------
This contains helper scripts used for system operations.

- `generate_week_slots.py`  
  Creates availability slots for a week.

- `cleanup_expired_available_slots.py`  
  Removes old slots that should no longer be shown.

- `send_due_reminders.py`  
  Sends reminders that are now due.

- `seed_demo_booking_data.py`  
  Helps prepare sample booking data.

---

## 7. Database / Firestore Collections

The backend uses **Cloud Firestore** as its main database.

These are the main collections currently used:

### `users` ---------------
Stores general app user information such as:

- role
- full name
- email
- phone
- account status
- gender when available

### `patient_profiles` ---------------
Stores patient-specific information such as:

- gender
- date of birth
- address
- emergency contact
- medical record number

### `doctor_profiles` ---------------
Stores doctor-specific information such as:

- department
- name
- specialty
- consultation mode
- years of experience
- linked user account
- active or inactive status

### `departments` ---------------
Stores hospital departments such as:

- Cardiology
- Pediatrics
- General Medicine
- Gynaecology

### `availability_slots` ---------------
Stores the time slots that doctors can be booked into.

Each slot keeps details such as:

- department
- doctor
- date
- start time
- end time
- status

### `appointments` ---------------
Stores booked appointments between patients and doctors.

Each appointment keeps details such as:

- patient
- doctor
- department
- date
- time
- status

### `reminders` ---------------
Stores:

- patient reminders
- doctor alerts
- reminder delivery status

### `device_tokens` ---------------
Stores device tokens used to send notifications to users.

### `app_content` ---------------
Stores editable hospital information shown in the app.

### `faq_items` ---------------
Stores frequently asked questions and their answers.

---

## 8. Authentication and Authorization Flow

The backend uses **Firebase Authentication** to confirm who a user is.

The flow works like this:

1. a user signs in through the mobile app
2. Firebase gives the app a secure identity token
3. the app sends that token to the backend
4. the backend checks the token with Firebase
5. if valid, the backend identifies the user and their role

After that, the backend checks what the user is allowed to do.

Examples:

- a **patient** can manage only their own appointments and reminders
- a **doctor** can access only doctor-related endpoints linked to their doctor account
- an **admin** can access hospital management endpoints

This protects the system from users doing things outside their role.

---

## 9. Request / Response Flow

The backend follows a simple request-and-response pattern.

Example of the general flow:

1. the mobile app sends a request  
2. the route receives it  
3. the service checks whether the action is allowed  
4. the repository reads or updates the database  
5. the backend returns a response to the app  

For example, when a patient books an appointment:

1. the app sends the chosen department, doctor, and slot  
2. the backend checks if the department exists and is active  
3. the backend checks if the doctor belongs to that department  
4. the backend checks if the slot is still available  
5. the backend saves the appointment  
6. the backend marks the slot as booked  
7. the backend creates reminders and sends notifications  
8. the backend returns the appointment details to the app  

This same pattern is used across the backend in different modules.

---

## 10. Business Logic by Module

### Authentication Module ---------------
This module handles:

- verifying signed-in users
- registering patient accounts
- updating patient profiles
- saving device tokens for notifications

### Booking Module ---------------
This module handles:

- listing active departments
- listing active doctors
- showing available slots
- creating appointments
- rescheduling appointments
- cancelling appointments
- creating or updating reminders
- sending booking-related notifications

It also enforces important rules such as:

- only active departments can be used
- only active doctors can be booked
- a slot must still be available before it can be booked
- rescheduling must stay within the original department

### Content Module ---------------
This module handles:

- hospital information
- FAQ items shown to patients

### Reminder Module ---------------
This module handles:

- patient reminders
- doctor alerts
- marking reminders as read or dismissed

### Doctor Module ---------------
This module handles:

- doctor profile information
- doctor appointment list
- doctor appointment details
- doctor schedule
- doctor alerts

The doctor side is read-only for appointment status changes, which helps reduce misuse.

### Admin Module ---------------
This module handles:

- department management
- doctor management
- doctor account linking
- slot and schedule management
- appointment monitoring
- hospital content management
- FAQ management

It also supports user email lookup so doctors can be linked through email instead of raw account IDs.

### Notification Module ---------------
This module handles:

- booking confirmation notifications
- cancellation notifications
- reschedule notifications
- due reminder delivery

---

## 11. Error Handling and Validation

The backend checks incoming data carefully before allowing actions to happen.

Examples of validation already built into the system:

- a patient cannot cancel another patient’s appointment
- a patient cannot reschedule into a different department
- a slot cannot be booked if it is no longer available
- a doctor account cannot be linked to more than one doctor profile
- admin-only routes reject non-admin users
- doctor-only routes reject users without a valid linked doctor profile

When something is wrong, the backend returns a clear message such as:

- appointment not found
- doctor not found
- department not found
- slot is no longer available
- access denied

This helps the mobile app show meaningful feedback to the user.

---

## 12. Notification Flow

Notifications are an important part of the backend.

The system currently supports:

- booking confirmations
- cancellation notifications
- reschedule notifications
- appointment reminders
- doctor alerts for appointment changes

The flow works like this:

1. a user action happens, such as booking or cancelling  
2. the backend updates the related appointment and slot data  
3. the backend looks up the device tokens linked to the affected user  
4. Firebase Cloud Messaging sends the notification  
5. if invalid device tokens are found, they are deactivated  

For scheduled reminders:

1. reminders are saved when appointments are created or changed  
2. the reminder scheduler checks for reminders whose time has arrived  
3. the backend sends the reminder  
4. the reminder is marked as sent so it is not sent twice  

---

## 13. Endpoint Documentation

All main endpoints are grouped below by purpose.

### A. Health Endpoints ---------------

**GET `/health`**  
Checks whether the backend is running.

**GET `/api/v1/admin/health`**  
Checks whether admin access is working.

**GET `/api/v1/doctor/health`**  
Checks whether doctor access is working.

---

### B. Authentication Endpoints ---------------

**POST `/api/v1/auth/verify-token`**  
Checks whether the signed-in user token is valid and returns the user profile bundle.

**GET `/api/v1/auth/me`**  
Returns the current user’s profile data.

**POST `/api/v1/auth/register`**  
Creates a patient profile after authentication.

**PATCH `/api/v1/auth/me`**  
Updates the patient’s profile information.

**POST `/api/v1/auth/device-token`**  
Saves the device token used for notifications.

---

### C. Patient Booking Endpoints ---------------

**GET `/api/v1/departments`**  
Returns active hospital departments.

**GET `/api/v1/doctors`**  
Returns active doctors, optionally filtered by department.

**GET `/api/v1/availability-slots`**  
Returns available bookable time slots.

**POST `/api/v1/appointments`**  
Creates a new appointment.

**GET `/api/v1/appointments/me`**  
Returns the signed-in patient’s appointment list.

**POST `/api/v1/appointments/{appointment_id}/cancel`**  
Cancels an appointment.

**POST `/api/v1/appointments/{appointment_id}/reschedule`**  
Reschedules an appointment to another valid slot.

---

### D. Patient Content Endpoints ---------------

**GET `/api/v1/hospital-info`**  
Returns hospital information shown to patients.

**GET `/api/v1/faq`**  
Returns FAQ items shown to patients.

---

### E. Patient Reminder Endpoints ---------------

**GET `/api/v1/reminders/me`**  
Returns the patient’s reminders.

**PATCH `/api/v1/reminders/{reminder_id}`**  
Updates a reminder status, such as read or dismissed.

---

### F. Doctor Endpoints ---------------

**GET `/api/v1/doctor/profile`**  
Returns the doctor’s profile information.

**GET `/api/v1/doctor/appointments`**  
Returns the doctor’s appointment list.

**GET `/api/v1/doctor/appointments/{appointment_id}`**  
Returns one appointment detail for the doctor.

**GET `/api/v1/doctor/schedule`**  
Returns the doctor’s schedule, including booked and available slots.

**GET `/api/v1/doctor/alerts`**  
Returns doctor alerts such as booking, cancellation, and reschedule changes.

**PATCH `/api/v1/doctor/alerts/{alert_id}`**  
Updates a doctor alert status.

---

### G. Admin Department Endpoints ---------------

**GET `/api/v1/admin/departments`**  
Returns all departments for admin use.

**POST `/api/v1/admin/departments`**  
Creates a new department.

**PATCH `/api/v1/admin/departments/{department_id}`**  
Updates a department.

---

### H. Admin Doctor Endpoints ---------------

**GET `/api/v1/admin/doctors`**  
Returns all doctor profiles.

**GET `/api/v1/admin/users/search`**  
Searches existing user accounts by email so admins can link doctor accounts more easily.

**POST `/api/v1/admin/doctors`**  
Creates a doctor profile.

**PATCH `/api/v1/admin/doctors/{doctor_id}`**  
Updates a doctor profile.

---

### I. Admin Availability Endpoints ---------------

**GET `/api/v1/admin/availability-slots`**  
Returns availability slots for admin review.

**POST `/api/v1/admin/availability-slots`**  
Creates a single availability slot.

**POST `/api/v1/admin/availability-slots/bulk`**  
Creates multiple availability slots at once.

**PATCH `/api/v1/admin/availability-slots/{slot_id}`**  
Updates an availability slot.

---

### J. Admin Appointment Endpoints ---------------

**GET `/api/v1/admin/appointments`**  
Returns all appointments for admin monitoring, with optional filters.

---

### K. Admin Content Endpoints ---------------

**GET `/api/v1/admin/hospital-info`**  
Returns editable hospital information for admin use.

**PUT `/api/v1/admin/hospital-info`**  
Updates hospital information.

**GET `/api/v1/admin/faq`**  
Returns FAQ items for admin management.

**POST `/api/v1/admin/faq`**  
Creates a new FAQ item.

**PATCH `/api/v1/admin/faq/{faq_id}`**  
Updates an FAQ item.

---

## 14. Why the Backend Is Structured This Way

The backend is separated into modules because each part of the hospital system has a different responsibility.

This helps in three main ways:

1. **Clarity**  
   It is easier to understand where each feature belongs.

2. **Maintenance**  
   Changes can be made in one area without disturbing the whole system.

3. **Growth**  
   New features can be added later without rebuilding the entire backend.

For example:

- appointment rules stay inside booking logic
- doctor workspace logic stays in doctor services
- admin operations stay in admin services
- database access stays in repositories

This keeps the system organized and easier to manage over time.

---

## 15. Conclusion

The DUFUTH SmartCare backend was designed to support a practical hospital appointment and patient support system.

It provides:

- secure user handling
- appointment booking and management
- doctor schedule support
- admin management tools
- hospital content delivery
- reminders and notifications

Its layered structure, object-oriented design approach, and use of Firebase services make it suitable for the current project scope while still allowing room for future expansion.


# DUFUTH SmartCare Frontend Documentation

## 1. Project Overview

The frontend of **DUFUTH SmartCare** is the part of the system that users see and interact with on their phones.

Its job is to make the hospital system easy to use by giving different users a clear and organized experience.

In simple terms, the frontend is responsible for:

- showing the login and registration screens
- guiding patients through appointment booking
- helping patients view reminders, hospital information, and FAQ content
- giving administrators a workspace for hospital management tasks
- giving doctors their own dashboard, schedule, alerts, and profile area

The frontend does not make hospital decisions by itself. Instead, it collects user actions, sends them to the backend, and displays the result in a way that feels simple and clear.

---

## 2. Objectives / Aims of the Frontend

The frontend was built to support the main day-to-day experience of using the app.

Its main aims are:

- to make the system easy for patients, doctors, and administrators to understand
- to guide users through hospital tasks in a step-by-step way
- to display appointment, profile, reminder, and content information clearly
- to provide a branded and friendly hospital app experience
- to reduce confusion by separating patient, doctor, and admin work areas
- to support future improvements without rebuilding the whole interface

---

## 3. OODM Principle Used in the Project

This frontend also follows **Object-Oriented Design Method (OODM)** principles.

That means the screens and shared logic are built around the same real-life objects used in the system.

Examples include:

- **User**
- **Patient**
- **Doctor**
- **Department**
- **Appointment**
- **Availability Slot**
- **Reminder**
- **FAQ Item**
- **Hospital Information**

In the frontend, these objects appear as:

- data models
- service calls
- screen sections
- profile views
- booking flows

For example:

- a **patient** sees their **appointments**
- a **doctor** sees their **schedule**
- an **admin** manages **departments**, **doctors**, and **availability slots**
- a **reminder** becomes something the user can view and update in the app

This approach helps the frontend stay organized and easy to follow.

---

## 4. Technology Stack

The frontend uses a simple set of tools that work together:

- **Flutter**
  - used to build the mobile application interface
- **Dart**
  - used to write the frontend code
- **Firebase Authentication**
  - used for sign-in and sign-up
- **Firebase Cloud Messaging**
  - used to receive notifications and reminders
- **HTTP**
  - used to send requests from the app to the backend

This setup was chosen because it supports one mobile codebase while still allowing the app to handle patient, doctor, and admin features.

---

## 5. Architecture Overview

The frontend is arranged in a way that separates shared app logic from screen-specific features.

The general flow is:

1. a user opens the app  
2. the app checks whether the user is signed in  
3. the app identifies the user role  
4. the correct home area is opened  
5. each screen requests the data it needs through a service  
6. the user sees the result and can continue interacting with the app  

The main frontend layers are:

- **screens**
  - what the user sees
- **services**
  - how the app talks to the backend
- **models**
  - how app data is shaped
- **shared widgets**
  - reusable visual parts
- **theme**
  - shared colors, styles, and app appearance

This structure keeps the app easier to read and easier to improve.

---

## 6. Frontend Project / Folder Structure

Below is the main frontend structure and what each part does.

### `lib` ---------------
This is the main Flutter application folder.  
It contains the screens, services, models, theme, and shared widgets used by the app.

### `lib/main.dart` ---------------
This is the entry point of the mobile app.  
It starts Firebase, loads the app theme, and decides whether the user should see login, registration, patient home, or doctor home.

### `lib/core` ---------------
This contains the shared app foundation.

### `lib/core/models` ---------------
This contains the main data models used by the app.

- `auth_profile.dart`  
  Stores the signed-in user profile data used across the app.

- `appointment.dart`  
  Stores patient appointment data.

- `availability_slot.dart`  
  Stores bookable, booked, blocked, and cancelled slot data.

- `department.dart`  
  Stores department information.

- `doctor.dart`  
  Stores doctor data used in patient and admin features.

- `doctor_appointment.dart`  
  Stores doctor-facing appointment details.

- `doctor_portal_profile.dart`  
  Stores doctor workspace profile information.

- `reminder.dart`  
  Stores reminders and doctor alerts.

- `faq_item.dart`  
  Stores FAQ content shown in the app.

- `hospital_info.dart`  
  Stores hospital information content.

- `admin_user_lookup.dart`  
  Stores the user search results used when admins link doctor accounts by email.

### `lib/core/services` ---------------
This contains the service layer that connects the app to the backend.

- `api_service.dart`  
  Handles sending requests and receiving responses from the backend.

- `auth_service.dart`  
  Handles sign-in, sign-up, profile registration, profile update, password reset, and push-notification setup.

- `booking_service.dart`  
  Handles departments, doctors, slots, appointments, cancellations, rescheduling, and patient reminders.

- `content_service.dart`  
  Handles hospital information and FAQ retrieval.

- `doctor_service.dart`  
  Handles doctor profile, schedule, alerts, and doctor appointment details.

- `admin_service.dart`  
  Handles admin tasks such as departments, doctors, user lookup, slots, appointments, hospital info, and FAQ management.

### `lib/core/navigation` ---------------
This contains role-based navigation helpers.

- `post_auth_destination.dart`  
  Decides whether a signed-in user should go to the patient home, doctor home, or registration flow.

### `lib/core/theme` ---------------
This contains the shared visual design rules of the app.

- `app_theme.dart`  
  Defines the main app colors, form styling, button appearance, and navigation bar style.

### `lib/shared` ---------------
This contains shared interface pieces used in more than one screen.

### `lib/shared/widgets` ---------------
Reusable widgets live here.

- `brand_mark.dart`  
  Displays the DUFUTH SmartCare visual brand mark used across several screens.

### `lib/features` ---------------
This contains the main user-facing feature modules.

Each feature module groups its own screens based on purpose.

### `lib/features/auth` ---------------
This module handles sign-in and sign-up.

- `login_screen.dart`  
  Shows the sign-in screen and password-reset option.

- `register_screen.dart`  
  Helps patients complete their account profile after sign-up.

### `lib/features/home` ---------------
This module handles the patient dashboard.

- `home_screen.dart`  
  Shows the patient home page with welcome area, quick action cards, upcoming appointment, and bottom navigation.

- `placeholder_detail_screen.dart`  
  Supports temporary or reusable simple page display where needed.

### `lib/features/booking` ---------------
This module handles appointment booking and rescheduling.

- `book_appointment_screen.dart`  
  Guides the user through selecting a department, doctor, date, and slot.

### `lib/features/appointments` ---------------
This module handles patient appointment viewing.

- `appointments_screen.dart`  
  Shows patient appointments and allows appointment actions such as reschedule and cancel.

### `lib/features/reminders` ---------------
This module handles patient reminders.

- `reminders_screen.dart`  
  Shows reminder items and lets the user update reminder status.

### `lib/features/content` ---------------
This module handles general patient-facing content.

- `hospital_info_screen.dart`  
  Shows contact, location, working hours, and general hospital information.

- `faq_screen.dart`  
  Shows the frequently asked questions.

### `lib/features/profile` ---------------
This module handles the patient profile area.

- `profile_screen.dart`  
  Shows patient profile information, edit mode, and sign out.  
  It also redirects admin users into the Admin Workspace instead of the patient profile layout.

### `lib/features/admin` ---------------
This module handles hospital management for administrators.

- `admin_workspace_screen.dart`  
  Shows the admin home area with direct links to the main management tools.

- `admin_departments_screen.dart`  
  Lets admins create, update, activate, and deactivate departments.

- `admin_doctors_screen.dart`  
  Lets admins manage doctor profiles and link doctor accounts using email lookup.

- `admin_slots_screen.dart`  
  Lets admins create and update doctor availability slots.

- `admin_appointments_screen.dart`  
  Lets admins monitor appointments across departments and doctors.

- `admin_hospital_info_screen.dart`  
  Lets admins update the hospital information shown to patients.

- `admin_faq_screen.dart`  
  Lets admins create and update FAQ items.

### `lib/features/doctor` ---------------
This module handles the doctor workspace.

- `doctor_home_screen.dart`  
  Shows the doctor dashboard with summary cards and the next appointment.

- `doctor_schedule_screen.dart`  
  Shows the doctor schedule, including booked, available, and blocked slots.

- `doctor_alerts_screen.dart`  
  Shows doctor alerts for booking, cancellation, and rescheduling events.

- `doctor_appointment_detail_screen.dart`  
  Shows read-only details of a booked appointment.

- `doctor_appointments_screen.dart`  
  This file still exists in the project, but the separate doctor appointments tab has already been removed from the active interface.

### `assets` ---------------
This contains the visual assets used by the app.

Main asset groups include:

- `assets/auth`
  - authentication illustrations
- `assets/nav`
  - patient navigation and dashboard icons
- `assets/doctor_nav`
  - doctor navigation and dashboard icons
- `assets/profile`
  - 3D avatar artwork
- `assets/home`
  - dashboard illustrations
- `assets/departments`
  - department icons for booking
- `assets/hospital_info`
  - content icons used on the hospital info page

### Platform folders ---------------
The project also contains:

- `android`
- `ios`
- `web`
- `windows`
- `macos`
- `linux`

These folders support Flutter’s multi-platform project structure, although the main work for this project is focused on the mobile app experience.

---

## 7. Screen and Navigation Flow

The frontend is designed so that each user role sees only the screens that match their work.

### General App Start Flow ---------------

When the app opens:

1. Firebase is started
2. the app checks if someone is already signed in
3. the backend confirms the signed-in user
4. the app opens the correct destination based on the user role

This role-based flow helps keep the system organized for:

- patients
- doctors
- administrators

### Patient Flow ---------------

The patient flow follows this order:

1. Login or Sign Up  
2. Complete patient profile if needed  
3. Open patient home dashboard  
4. Book appointment  
5. View appointments  
6. Reschedule or cancel if needed  
7. View reminders  
8. View hospital info and FAQ  
9. View and update personal profile  

### Admin Flow ---------------

The admin flow follows this order:

1. Sign in  
2. Open Admin Workspace  
3. Choose a management area  
4. Manage departments, doctors, slots, appointments, hospital info, or FAQ  
5. Sign out from the account section  

### Doctor Flow ---------------

The doctor flow follows this order:

1. Sign in  
2. Open doctor dashboard  
3. View schedule  
4. Open booked slot details when needed  
5. View alerts  
6. View doctor profile  

This separation keeps the app easier to use and reduces clutter.

---

## 8. Main Screens and What They Do

### Authentication Screens ---------------

These screens handle user access into the app.

- **Login Screen**
  - lets users sign in
  - includes password reset
  - uses branded visuals

- **Register Screen**
  - helps a patient complete their profile after account creation
  - collects personal details needed by the system

### Patient Screens ---------------

- **Patient Home Dashboard**
  - shows the welcome area
  - shows the quick action cards
  - highlights the next appointment

- **Book Appointment Screen**
  - lets the patient choose a department
  - choose a doctor
  - choose a date
  - choose an available time slot
  - confirm the booking

- **Appointments Screen**
  - lists the patient’s appointments
  - allows the patient to open details
  - supports rescheduling and cancellation

- **Reminders Screen**
  - shows reminders
  - allows reminder status updates such as read or dismissed

- **Hospital Information Screen**
  - shows contact details, working hours, location, and about information

- **FAQ Screen**
  - shows frequently asked questions and answers

- **Profile Screen**
  - shows the patient profile
  - allows controlled profile editing
  - allows sign out

### Admin Screens ---------------

- **Admin Workspace**
  - serves as the admin home page
  - organizes admin tools into a clearer structure

- **Departments Screen**
  - manages departments

- **Doctors Screen**
  - manages doctor profiles
  - links doctor accounts by email lookup

- **Availability Screen**
  - manages availability slots
  - supports both single and bulk slot creation

- **Appointments Screen**
  - allows admin monitoring of appointments

- **Hospital Info Screen**
  - allows admin editing of patient-facing hospital information

- **FAQ Screen**
  - allows admin editing of patient-facing FAQ content

### Doctor Screens ---------------

- **Doctor Dashboard**
  - shows the doctor’s workspace overview
  - shows summary cards
  - highlights the next appointment

- **Doctor Schedule**
  - shows available, booked, and blocked time slots
  - shows patient names directly on booked rows
  - allows the doctor to open booked appointment details from the schedule

- **Doctor Alerts**
  - shows notifications about booking changes

- **Doctor Appointment Detail**
  - shows read-only appointment details

- **Doctor Profile**
  - shows doctor information and role-specific workspace access

---

## 9. How the Frontend Connects to the Backend

The frontend uses service files to talk to the backend.

This means that screens do not directly build network requests by themselves.  
Instead, each screen asks the correct service to do it.

Examples:

- the login flow uses **AuthService**
- booking screens use **BookingService**
- admin screens use **AdminService**
- doctor screens use **DoctorService**
- content screens use **ContentService**

This keeps the app cleaner because:

- the network logic stays in one place
- screens remain easier to read
- changes can be made more safely later

---

## 10. Request / Response Flow in the Frontend

The frontend follows a simple pattern:

1. the user taps or submits something  
2. the screen sends the request through a service  
3. the service talks to the backend  
4. the backend returns a result  
5. the screen updates to show the latest information  

For example, when a patient books an appointment:

1. the patient chooses a department, doctor, date, and slot  
2. the booking screen sends those choices through the booking service  
3. the backend confirms the booking  
4. the app shows the new appointment details  
5. later screens reflect the updated appointment information  

The same pattern is used for:

- sign in
- registration
- profile update
- reminders
- admin management
- doctor schedule and alerts

---

## 11. Business Logic by Frontend Module

### Authentication Module ---------------

This module handles:

- sign in
- sign up
- password reset
- profile completion
- push-notification startup

### Home Module ---------------

This module handles:

- the patient dashboard
- quick access to the main patient actions
- display of the next appointment

### Booking Module ---------------

This module handles:

- loading departments
- loading doctors
- loading available slots
- creating appointments
- rescheduling appointments
- reminder-friendly booking confirmation flow

It also supports small in-app caching for departments and doctors so that those reference lists can load faster during repeat use.

### Appointments Module ---------------

This module handles:

- listing patient appointments
- showing patient appointment details
- appointment cancellation
- appointment rescheduling entry

### Reminders Module ---------------

This module handles:

- showing reminder items
- updating reminder status

### Content Module ---------------

This module handles:

- hospital information display
- FAQ display

### Profile Module ---------------

This module handles:

- patient profile display
- profile editing
- sign out
- admin redirection into the Admin Workspace

### Admin Module ---------------

This module handles:

- departments
- doctors
- doctor account linking by email
- availability slots
- appointments
- hospital information
- FAQ content

### Doctor Module ---------------

This module handles:

- doctor dashboard
- doctor schedule
- booked slot detail access
- doctor alerts
- doctor profile display

---

## 12. Authentication and Role Handling

The frontend uses Firebase Authentication for sign-in and sign-up.

After login:

1. the app gets the signed-in user
2. the app asks the backend to verify the user
3. the backend returns the user role and profile status
4. the frontend opens the correct part of the app

The app currently supports these main roles:

- **patient**
- **doctor**
- **admin**

This role handling is important because the interface changes depending on who is using the app.

For example:

- patients see the patient home and profile screens
- doctors see the doctor workspace
- admins see the Admin Workspace instead of the patient-style profile page

---

## 13. Data Models Used in the Frontend

The frontend uses data models so information stays organized and predictable.

Important models include:

- **AuthProfile**
  - user identity and role information
- **Appointment**
  - patient appointment data
- **DoctorAppointment**
  - doctor-facing appointment details
- **AvailabilitySlot**
  - schedule and slot data
- **Department**
  - hospital department details
- **Doctor**
  - doctor details used in booking and admin screens
- **Reminder**
  - patient reminders and doctor alerts
- **HospitalInfo**
  - hospital details shown to users
- **FaqItem**
  - FAQ content
- **AdminUserLookup**
  - matched user account results for doctor linking

These models help keep the app easier to manage because every screen works with the same structured data.

---

## 14. Error Handling and Validation

The frontend gives feedback when something goes wrong instead of failing silently.

Examples include:

- showing loading indicators while requests are running
- showing error messages when a request fails
- preventing incomplete form submission
- disabling actions while save operations are still running
- preserving selected values where possible after refresh

Examples of validation visible in the frontend include:

- required fields on login and registration
- required booking selections before confirmation
- controlled profile editing
- doctor linking through searchable existing accounts instead of manual technical IDs

The frontend also reads clear backend messages so users are more likely to understand what went wrong.

---

## 15. Notification Flow in the Frontend

The app supports notifications using Firebase Cloud Messaging.

The frontend handles the notification side by:

- requesting notification permission
- registering the device token
- syncing updated device tokens to the backend

This allows the app to receive:

- booking confirmations
- cancellation notices
- reschedule notices
- due appointment reminders
- doctor alerts

In simple terms:

1. the phone gives the app a notification token  
2. the app sends that token to the backend  
3. the backend uses it when a message needs to be delivered  

This helps patients and doctors stay updated even when they are not actively inside the app.

---

## 16. Design and Asset Structure

The frontend includes a growing set of custom visuals to make the app feel more branded and easier to use.

The design approach includes:

- soft hospital-style colors
- rounded cards and buttons
- role-specific dashboards
- custom PNG navigation icons
- custom department icons
- profile avatar artwork
- dashboard illustrations

Assets are grouped by purpose so they stay easier to manage.

Examples:

- auth illustrations are separate from dashboard icons
- department icons are separate from doctor navigation icons
- hospital information icons are separate from profile artwork

This makes future visual changes easier because the assets are already organized by screen purpose.

---

## 17. Why the Frontend Is Structured This Way

The frontend is separated into modules because different parts of the app serve different users and tasks.

This helps in three main ways:

1. **Clarity**  
   Each screen belongs to a clear feature area.

2. **Maintenance**  
   Changes to one feature are less likely to disturb the rest of the app.

3. **Growth**  
   New screens, icons, and flows can be added more easily later.

For example:

- booking stays in the booking module
- reminders stay in the reminders module
- doctor tools stay in the doctor module
- admin tools stay in the admin module
- shared request logic stays in the service layer

This makes the app easier to understand both for technical work and for documentation.

---

## 18. Conclusion

The DUFUTH SmartCare frontend was designed to give patients, doctors, and administrators a clear and practical mobile experience.

It provides:

- secure app entry
- patient appointment booking and management
- reminders and notifications
- access to hospital information and FAQ content
- a dedicated Admin Workspace
- a dedicated doctor workspace
- a branded and more polished mobile interface

Its feature-based structure, shared service layer, and role-based navigation make it suitable for the current project while also leaving room for future improvements.

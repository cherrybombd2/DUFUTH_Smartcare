# Backend Hosting And Scheduler Plan

## Goal
Move DUFUTH SmartCare from laptop-only backend usage to a hosted setup that can:

- keep the FastAPI API reachable for the mobile app
- register and store device tokens reliably
- send event-based notifications for booking, cancel, and reschedule
- run timed reminder delivery automatically

## Recommended First Hosting Path
Use Render for the backend first.

Why this is the easiest fit for the current project:
- the backend is already a simple FastAPI app
- the project is already split into `backend` and `dufuth_smartcare`
- Render supports Python web services directly
- Render supports secret values and secret files for Firebase credentials
- it gives you a public HTTPS URL for the mobile app

This repository now includes a ready starter file:

```text
render.yaml
```

That file tells Render how to build and start the API from the `backend` folder.

## Recommended Architecture

### 1. Public API host
Run the FastAPI backend on an always-on web host.

Responsibilities:
- serve all `/api/v1/...` routes
- connect to Firebase Admin / Firestore
- expose a stable HTTPS base URL for the Flutter app

Examples of suitable hosts:
- Render
- Railway
- Fly.io
- a VPS

The important requirement is not the brand. It is that the service stays reachable and supports environment variables/secrets.

### 2. Scheduled job service
Run a scheduled command repeatedly to send due reminders.

Current command:

```bash
python scripts/send_due_reminders.py
```

Recommended interval:
- every 5 minutes

That interval is frequent enough for appointment reminders without making the system noisy or expensive too early.

### 3. Firebase / Firestore
Keep using Firebase for:
- authentication
- Firestore data
- push delivery through Firebase Cloud Messaging

## Render Deployment Steps

### 1. Push the latest code to GitHub
Render deploys from your repository, so the current project state needs to be pushed first.

### 2. Create a new Blueprint or Web Service on Render
If using the checked-in config:
- choose `New > Blueprint`
- connect the repository
- let Render read `render.yaml`

If creating it manually instead:
- create a Python web service
- set the root directory to `backend`
- set the build command to:

```bash
pip install -r requirements.txt
```

- set the start command to:

```bash
uvicorn app.main:app --host 0.0.0.0 --port $PORT
```

### 3. Add environment values
Set these values in Render:

- `ENVIRONMENT=production`
- `API_V1_PREFIX=/api/v1`
- `FIREBASE_PROJECT_ID=dufuth-smartcare-dev`

For Firebase credentials, use either one of these:

Option A:
- set `FIREBASE_CREDENTIALS_JSON` to the full contents of the Firebase service-account JSON

Option B:
- upload the JSON as a Render secret file
- set `FIREBASE_CREDENTIALS_PATH` to the file path Render gives you

Option A is simpler because it avoids file path handling.

### 4. Confirm health check
After deploy, open:

```text
https://your-render-domain/health
```

Expected response:

```json
{"status":"ok"}
```

### 5. Rebuild the Flutter APK against the hosted backend
Once the public backend URL is live, build the app with that URL instead of a laptop IP:

```bash
flutter build apk --release --dart-define=DUFUTH_API_BASE_URL=https://your-render-domain/api/v1
```

## Current Reminder/Notification Flow

### Already live
- patient booking push
- patient cancellation push
- patient reschedule push
- doctor booking push
- doctor cancellation push
- doctor reschedule push
- in-app patient reminders
- in-app doctor alerts
- manual due-reminder sender:

```bash
python scripts/send_due_reminders.py
```

### What hosting adds
- the reminder sender can run automatically on a schedule
- notifications no longer depend on a developer laptop being online

## Deployment Checklist

### Backend service
1. Create hosted web service
2. Point it at the `backend` directory
3. Install dependencies
4. Start app with a command similar to:

```bash
uvicorn app.main:app --host 0.0.0.0 --port 8000
```

### Required secrets / environment variables
At minimum, production should have secure access to:
- Firebase Admin credentials
- any API base URL config used by the client build pipeline

Recommended handling:
- store secrets in the host's secret manager / environment variables
- do not rely on local machine paths in production

### Scheduled reminder job
Create a scheduled/cron task that runs:

```bash
python scripts/send_due_reminders.py
```

Recommended frequency:
- every 5 minutes

## Flutter Release Build Change
Once the backend is hosted publicly, the APK/app build should stop using local LAN IPs.

Instead of:

```bash
flutter build apk --dart-define=DUFUTH_API_BASE_URL=http://192.168.x.x:8000/api/v1
```

Use:

```bash
flutter build apk --dart-define=DUFUTH_API_BASE_URL=https://your-public-backend-domain/api/v1
```

## Operational Scripts

### Generate fresh slots
Use:

```bash
python scripts/generate_week_slots.py
```

### Clean expired available slots
Dry run:

```bash
python scripts/cleanup_expired_available_slots.py --verbose
```

Apply deletion:

```bash
python scripts/cleanup_expired_available_slots.py --apply
```

Because the app already has a manual admin cleanup action for expired available slots, this slot cleanup does not have to be scheduled on day one.
It can stay manual unless you want it automated later.

### Send due reminders manually
Use:

```bash
python scripts/send_due_reminders.py
```

## Suggested Rollout Order

1. Host backend publicly
2. Confirm mobile app login works against hosted backend
3. Confirm booking/cancel/reschedule still work
4. Confirm device-token registration still works
5. Run due-reminder script manually on hosted environment
6. Attach scheduled reminder job to run automatically
7. Rebuild APK with public API base URL
8. Test notification delivery again on real phones

## Minimum Production Readiness Checks

- HTTPS is enabled on the backend URL
- Firebase Admin credentials are loaded securely
- API health check works
- booking flow works
- doctor flow works
- admin slot generation works
- reminder sender works
- scheduled reminder job runs repeatedly without duplicate sends

## Nice Next Improvements Later

- add reminder delivery logs
- add a dead-letter / failure log for reminders that repeatedly fail
- add admin visibility into notification delivery health
- auto-clean old expired slots on a schedule too

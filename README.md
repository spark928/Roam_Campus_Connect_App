

# ROAM — Campus Connect

<p align="center">
  <strong>Your campus, your world.</strong><br>
  Explore • Connect • Belong
</p>

A campus-focused social application developed for the **CSEA Induction Programme at National Institute of Technology Calicut (NITC)**.

---

## Table of Contents

1. [Introduction](#introduction)
2. [Features](#features)
3. [Getting Started as a User](#getting-started-as-a-user)
4. [Downloading and Installing](#downloading-and-installing)
5. [Developer Setup](#developer-setup)
6. [Environment Configuration](#environment-configuration)
7. [Google Sign-In Configuration](#google-sign-in-configuration)
8. [Supabase Backend](#supabase-backend)
9. [Project Structure](#project-structure)
10. [Building the APK](#building-the-apk)
11. [Permissions and Privacy](#permissions-and-privacy)
12. [Troubleshooting](#troubleshooting)
13. [Known Limitations](#known-limitations)
14. [Technology Stack](#technology-stack)

---

## Introduction

College life is more than attending classes. It is about meeting people, discovering places, participating in activities and building friendships.

**ROAM** aims to bring these experiences together in one campus social platform.

Students can discover other students nearby, connect through friend requests, chat with friends, share temporary photo stories and find activities happening around campus.

The application combines social networking with an interactive campus map to make campus life more connected.

## Features

### 1. Authentication and Onboarding

- Google Sign-In.
- NIT Calicut email-domain restriction.
- New-user onboarding.
- Personal profile creation.
- Department and batch selection.
- Bio and profile picture.
- Gender and interests selection.

### 2. Student Profiles

Each student has a profile containing:

- Name and username.
- Profile picture.
- Department.
- Batch year.
- Gender.
- Bio.
- Interests.

Profiles can be opened by selecting students in the Discover and Nearby People experiences.

### 3. World — Campus Map

An interactive map designed around the NIT Calicut campus.

Features include:

- Interactive campus map.
- Academic department markers.
- Current GPS location marker.
- Event markers.
- Hangout markers.
- Location button to recenter the map.
- Activity creation menu.
- Notification bell.

The map uses VMap and OpenFreeMap rather than requiring a paid Google Maps API key.

### 4. Nearby People

Discover students who are sharing their location nearby.

- Students are displayed using animated profile bubbles.
- The backend finds sharing students within a 1 km radius.
- Location information is refreshed while the user is sharing.
- Selecting a student opens their profile.
- Students can send friend requests directly from profiles.

Nearby results require both students to have location sharing enabled and recent location information.

### 5. Friend Requests and Friends

ROAM provides a simple student connection system.

Available actions:

| Relationship | Action |
|---|---|
| Not connected | Add Friend |
| Request sent | Request Sent |
| Incoming request | Accept / Reject |
| Request accepted | Friends |

Accepted friendships are stored in Supabase and are used by the Chats feature.

### 6. Chats

One-to-one messaging between accepted friends.

Features include:

- Friends list.
- Individual conversation screens.
- Real-time message updates.
- Persistent message history.
- Message timestamps.
- Read/seen status where configured.

Students can communicate even when they are physically far apart.

### 7. Discover and Instants

Discover brings together student stories and campus social content.

**Instants** is ROAM's temporary photo-story feature.

- Capture photos using the in-app camera.
- Publish a collection of story images.
- View stories shared by other students.
- Stories are designed to expire after 24 hours.
- Story images are stored in Supabase Storage.

### 8. Events

Students can create and discover organised campus activities.

The event creation form supports:

- Event title.
- Description.
- Map-based location selection.
- Date.
- Start and end times.
- Optional participant limit.
- Up to two event photos.

Events appear as markers on the campus map during their scheduled display period.

Selecting an event opens its details.

### 9. Hangouts

Hangouts are intended for casual student meetups.

Students can:

- Give their hangout a title.
- Add a description.
- Select a location.
- Choose a date and time.
- Set an optional participant limit.

Hangouts appear on the campus map during their scheduled period.

### 10. Notifications

ROAM includes an in-app notification inbox.

- Notification bell on the World screen.
- Unread notification count.
- Friend-request notifications.
- Notification details.
- Read/unread status.

The current implementation provides in-app notifications. Push notifications while the app is closed require separate push-notification infrastructure.

---

## Getting Started as a User

### First-time use

1. Install and open ROAM.
2. Select Google Sign-In.
3. Sign in using an eligible NIT Calicut account.
4. Complete your onboarding.
5. Add your name, username, department, batch and interests.
6. Upload a profile picture.
7. Grant permissions when prompted.

### Discover nearby students

1. Open the World screen.
2. Enable location services on your phone.
3. Grant ROAM location permission.
4. Open Nearby People.
5. Select a student's profile bubble.
6. View their profile.
7. Select **Add Friend** to send a request.

### Accept a friend request

1. Open the incoming request through the relevant profile or notification.
2. Select **Accept** or **Reject**.
3. After acceptance, the profile relationship changes to Friends.
4. The student becomes available in Chats.

### Start chatting

1. Open Chats.
2. Select an accepted friend.
3. Open the conversation.
4. Send a message.

Messages are persisted through Supabase, and Realtime is used for live updates.

### Share an Instant

1. Open Discover.
2. Open the Instants camera.
3. Capture your photos.
4. Publish your story.
5. View stories from other students.

Stories are temporary and are intended to expire after 24 hours.

### Create an Event or Hangout

1. Open World.
2. Open the activity menu.
3. Choose Event or Hangout.
4. Enter the activity details.
5. Select a location on the map.
6. Choose the date and timings.
7. Add a participant limit if needed.
8. For events, optionally add photos.
9. Publish.

The activity will appear on the map according to its scheduled visibility.

### View Notifications

1. Open World.
2. Tap the notification bell.
3. View incoming notifications.
4. Opening the inbox marks unread notifications as read.

---

## Downloading and Installing

### Android APK

When a release APK is available:

1. Visit the project's GitHub Releases page.
2. Download the latest `app-release.apk`.
3. Transfer it to your Android device if necessary.
4. Open the APK.
5. Allow installation from the relevant source if Android requests permission.
6. Install and launch ROAM.

**GitHub repository:**

https://github.com/spark928/Roam_Campus_Connect_App

**Releases:**

https://github.com/spark928/Roam_Campus_Connect_App/releases

If no APK is published yet, build the application locally using the instructions in this README.

### Requirements

- Android device.
- Internet connection.
- Google account eligible under the application's authentication policy.
- Location services for Nearby People.
- Camera permission for Instants.

---

## Developer Setup

### Prerequisites

Install:

- Flutter SDK.
- Dart SDK.
- Android Studio or Android SDK tools.
- Git.
- A configured Supabase project.
- Google Cloud OAuth credentials.

The current project declares the Dart SDK constraint as `^3.12.2` in `pubspec.yaml`.

Check your installation:

```bash
flutter --version
dart --version
flutter doctor
```

### 1. Clone the repository

```bash
git clone https://github.com/spark928/Roam_Campus_Connect_App.git
```

Navigate to the project:

```bash
cd Roam_Campus_Connect_App
```

### 2. Install dependencies

```bash
flutter pub get
```

### 3. Configure environment variables

Create the `.env` file in the root directory.

Refer to the next section.

### 4. Connect an Android device or emulator

```bash
flutter devices
```

### 5. Run the application

```bash
flutter run
```

To check for static analysis issues:

```bash
flutter analyze
```

To run available tests:

```bash
flutter test
```

---

## Environment Configuration

ROAM uses `flutter_dotenv` for environment configuration.

Create a `.env` file in the project root, alongside `pubspec.yaml`.

Example:

```dotenv
SUPABASE_URL=https://YOUR_PROJECT_ID.supabase.co
SUPABASE_ANON_KEY=YOUR_SUPABASE_ANON_OR_PUBLISHABLE_KEY
GOOGLE_WEB_CLIENT_ID=YOUR_GOOGLE_WEB_CLIENT_ID
```

Replace the placeholders with the actual values from your Supabase and Google Cloud projects.

| Variable | Description |
|---|---|
| `SUPABASE_URL` | Supabase project URL |
| `SUPABASE_ANON_KEY` | Client-safe Supabase key |
| `GOOGLE_WEB_CLIENT_ID` | Google Web OAuth client ID |

### Security

- Never include the Supabase service-role key in the Flutter application.
- Never commit `.env` to Git.
- Keep sensitive credentials private.
- Use Supabase Row Level Security to protect database records.
- Rotate credentials if they are accidentally exposed.

Make sure `.env` is listed in the Flutter assets section of `pubspec.yaml`.

---

## Google Sign-In Configuration

Google authentication requires configuration in both Google Cloud and Supabase.

1. Create or select a Google Cloud project.
2. Configure the OAuth consent screen.
3. Create the appropriate OAuth client IDs.
4. Configure the Android OAuth client using the actual Android application ID and signing SHA-1.
5. Enable Google as an authentication provider in Supabase.
6. Configure the Web OAuth client ID in `.env`.
7. Verify that Google Sign-In initialization uses the correct Web client ID.
8. Configure the NIT Calicut email restriction in both Flutter and the Supabase Auth trigger.

For release builds, the release signing certificate's SHA-1 must also be registered if required by the Google Sign-In configuration.

Documentation:

- https://pub.dev/packages/google_sign_in
- https://supabase.com/docs/guides/getting-started/quickstarts/flutter

---

## Supabase Backend

Supabase provides:

- Authentication.
- PostgreSQL database.
- Realtime subscriptions.
- File storage.
- Database functions and triggers.

ROAM requires a configured Supabase backend. Cloning the Flutter source code does not automatically create the database schema.

### Main database tables

| Table | Purpose |
|---|---|
| `profiles` | Student profiles |
| `departments` | Academic departments |
| `activities` | Events and hangouts |
| `user_locations` | Shared student locations |
| `friend_requests` | Friend request management |
| `friendships` | Accepted friendships |
| `conversations` | Chat conversations |
| `conversation_participants` | Conversation membership |
| `messages` | Chat messages |
| `notifications` | In-app notifications |
| `story_groups` | Story groups |
| `story_items` | Individual story images |

### Important profile fields

The profiles table includes:

- `id`
- `username`
- `full_name`
- `avatar_url`
- `bio`
- `department_id`
- `batch_year`
- `gender`
- `interests`
- `onboarding_completed`

### Friend request structure

The `friend_requests` table uses:

- `id`
- `sender_id`
- `receiver_id`
- `status`
- `created_at`

The `friendships` table uses:

- `user1_id`
- `user2_id`

### Nearby People backend

The application uses the Postgres RPC function:

```text
get_nearby_people(my_lat, my_lon)
```

This function:

- Excludes the currently signed-in user.
- Retrieves students who have enabled location sharing.
- Filters out stale location records.
- Calculates the distance between users.
- Returns students within 1,000 metres.

### Storage

The `student-stories` Storage bucket is used to store story images.

The bucket must have appropriate policies for uploading, reading and deleting story content.

### Required database configuration

Before using a new Supabase project, configure:

- Required database tables and columns.
- Foreign keys and indexes.
- Row Level Security policies.
- The nearby-people RPC.
- Auth user-creation trigger.
- Friend-request notification trigger.
- Storage bucket and policies.
- Realtime publication for `messages` and `notifications`.

**Important:** Database SQL, triggers and policies must match the application's actual Supabase schema. This README describes the required backend components; it does not include a complete database migration. Use the project's maintained SQL scripts or obtain the setup from the project maintainer rather than applying guessed policies.

---

## Project Structure

The project follows a feature-oriented Flutter structure.

```text
lib/
└── features/
    ├── auth/
    │   ├── screens/
    │   └── services/
    │
    ├── activities/
    │   ├── models/
    │   ├── services/
    │   ├── screens/
    │   └── widgets/
    │
    ├── campus_map/
    │   ├── data/
    │   ├── services/
    │   ├── screens/
    │   └── widgets/
    │
    ├── chats/
    │   ├── screens/
    │   └── services/
    │
    ├── discovery/
    │   ├── screens/
    │   └── services/
    │
    ├── navigation/
    │   └── screens/
    │
    └── widgets/

assets/
└── animations/

android/
ios/
web/
windows/
linux/
macos/
test/
```

The app is separated into feature modules to keep screens, services, models and widgets organised.

---

## Building the APK

From the project root:

```bash
flutter clean
flutter pub get
flutter analyze
flutter build apk --release
```

The generated APK can be found at:

```text
build/app/outputs/flutter-apk/app-release.apk
```

For development testing:

```bash
flutter build apk --debug
```

The debug APK is generated at:

```text
build/app/outputs/flutter-apk/app-debug.apk
```

### Installing with ADB

Connect an Android device with USB debugging enabled.

Check that it is connected:

```bash
adb devices
```

Install the APK:

```bash
adb install -r build/app/outputs/flutter-apk/app-release.apk
```

### Release signing

Before distributing a release APK, configure a proper Android release keystore and signing configuration.

Do not commit the keystore or its passwords to Git.

---

## Permissions and Privacy

### Location

Nearby People requires location permission.

- The app obtains GPS coordinates using Geolocator.
- The signed-in user's location is uploaded to `user_locations`.
- `is_sharing` indicates whether location sharing is enabled.
- Nearby users are filtered by distance and location freshness.
- Sharing is foreground-oriented in the current implementation.
- Background tracking after closing the app is not promised.

### Camera

The camera permission is required for the Instants feature.

### User data

Student profiles, friend relationships, messages and stories are stored through Supabase.

Access should be controlled using authentication and Row Level Security policies.

ROAM does not use event or hangout geofencing to determine whether a student attended an activity.

---

## Troubleshooting

### `.env` file not found

- Check that `.env` is in the project root.
- Check that `.env` appears under Flutter assets in `pubspec.yaml`.
- Run `flutter pub get` again.

### Google Sign-In fails

- Verify the Web OAuth client ID.
- Verify the Android package ID.
- Verify the SHA-1 signing fingerprint.
- Check that Google is enabled in Supabase Auth.
- Confirm that the signed-in email satisfies the configured restriction.

### Nearby students are not appearing

- Enable device location services.
- Grant location permission.
- Check the internet connection.
- Make sure both students are sharing their locations.
- Check that the other user's location was updated recently.
- Confirm that both users are within 1 km.
- Verify `user_locations` RLS policies.
- Verify the `get_nearby_people` RPC.

### Friend requests fail

- Check the `friend_requests` table.
- Check the sender and receiver IDs.
- Verify the INSERT and UPDATE policies.
- Only the receiver should be able to accept or reject a pending request.
- Verify the `friendships` table policies as well.

### Messages do not update in real time

- Ensure `messages` is included in the `supabase_realtime` publication.
- Check RLS SELECT and INSERT policies.
- Confirm the user belongs to the conversation.
- Check the network connection.

### Stories do not load

- Check that the `student-stories` bucket exists.
- Verify Storage policies.
- Check the story group and item records.
- Confirm that the authenticated user has the required access.

### Location or camera permission is denied

Open Android Settings → Apps → ROAM → Permissions and allow the relevant permission.

---

## Known Limitations

- Nearby People depends on active location sharing and recent GPS updates.
- Location tracking is foreground-oriented rather than guaranteed background tracking.
- The nearby search radius is 1 km.
- In-app notifications are implemented; push delivery while the app is closed requires additional configuration.
- Event and hangout attendance is not verified using geofencing.
- A working Supabase backend is required for authentication and application data.
- Google authentication requires correct OAuth configuration for release builds.

---

## Technology Stack

| Component | Technology |
|---|---|
| Application framework | Flutter |
| Programming language | Dart |
| UI components | material_ui |
| State management | flutter_riverpod |
| Navigation | go_router / Flutter navigation |
| Backend | Supabase |
| Authentication | Google Sign-In |
| Database | PostgreSQL |
| Realtime | Supabase Realtime |
| Campus map | VMap |
| Map tiles and style | OpenFreeMap |
| Location services | Geolocator |
| Camera | camera |
| Image selection | image_picker |
| Image processing | image |
| Animations | Lottie |
| Environment variables | flutter_dotenv |

Dependency versions are maintained in `pubspec.yaml`.

---

## Project Information

**Project Name:** ROAM — Campus Connect

**Institution:** National Institute of Technology Calicut

**Context:** CSEA Induction Programme

**Repository:**  
https://github.com/spark928/Roam_Campus_Connect_App

---

<p align="center">
  <strong>ROAM</strong><br>
  Explore • Connect • Belong
</p>


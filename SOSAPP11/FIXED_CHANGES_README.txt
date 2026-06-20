What was fixed in this version

1. Firebase Auth and Supabase database mismatch fixed.
   Your app used Firebase for login/signup but Supabase Auth currentUser inside Home/Profile/Contacts/Emergency screens.
   That made Supabase user null. Now every Supabase row uses Firebase UID.

2. SOS flow upgraded.
   Emergency type selector added.
   Live location Google Maps URL added.
   Emergency message includes type, location, profile phone, and medical info.
   Alert saves to Supabase emergency_alerts table.
   Bottom sheet opens to send pre-filled SMS or WhatsApp to saved emergency contacts.

3. Emergency calling added inside SOS screen.
   Police 100, Ambulance 108, Fire 101, Emergency 112.

4. Profile and Medical ID fixed.
   Profile and Medical ID now read/write using Firebase UID.
   Edit profile updates Firebase display name/photo and Supabase profile data.

5. Contacts fixed.
   Add/list/delete contacts now works with Firebase UID.
   Contact list has call button.

6. AndroidManifest improved.
   Added tel/sms/https queries for url_launcher.
   Removed unnecessary background location permission.

7. Supabase SQL file added.
   Run SUPABASE_SQL_FIREBASE_UID.sql in Supabase SQL Editor.

After extracting:
flutter clean
flutter pub get
flutterfire configure
flutter run

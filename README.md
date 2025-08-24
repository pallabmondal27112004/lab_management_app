# Lab Assignment Assistant App

A Flutter application for managing lab assignments with dynamic batch creation and ID card scanning functionality.
<img width="7715" height="3398" alt="Image" src="https://github.com/user-attachments/assets/5b46435b-86bc-4e57-a2b4-e054200fce97" />
## Features

### 🎯 Dynamic Batch Management
- Create batches dynamically from the first screen
- No more hardcoded batches - everything is user-created
- Delete batches with confirmation dialog

### 📱 ID Card Scanning
- Scan student ID cards using the device camera
- Automatic roll number extraction from QR codes/barcodes
- Manual entry option for cases where scanning fails
- Support for multiple ID card formats

### 👥 Student Management
- Students are automatically created when their ID cards are scanned
- Auto-generated names based on roll numbers (can be customized)
- Duplicate prevention - same roll number won't be added twice to a batch

### 📊 Assignment Tracking
- Same beautiful UI as before for assignment management
- Track multiple assignments per student
- Mark completion status and add remarks
- Export to Excel functionality

## How to Use

1. **First Launch**: Create your first batch from the welcome screen
2. **Add Students**: Use the scanner button (orange QR icon) to scan student ID cards
3. **Manage Assignments**: Tap on students to assign work and track completion
4. **Export Data**: Use the export button to generate Excel reports

## ID Card Format Support

The app can extract roll numbers from various formats:
- Direct format: `BCA23-001`
- With prefix: `ROLL:BCA23-001`
- JSON format: `{"roll":"BCA23-001"}`

## Permissions Required

- **Camera**: For scanning ID cards
- **Storage**: For exporting Excel files

## Technical Details

- **Framework**: Flutter
- **State Management**: Provider
- **Scanner**: mobile_scanner package
- **Permissions**: permission_handler package
- **Excel Export**: syncfusion_flutter_xlsio

## Installation

1. Clone the repository
2. Run `flutter pub get`
3. Ensure camera permissions are granted
4. Run the app with `flutter run`

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Lab: Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Cookbook: Useful Flutter samples](https://docs.flutter.dev/cookbook)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.

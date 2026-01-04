//
//  RegisteredEventDetailView.swift
//  ThriveUp
//
//  Created on 12/11/25.
//

import SwiftUI
import CoreImage.CIFilterBuiltins
import MapKit
import EventKit
import EventKitUI

struct RegisteredEventDetailView: View {
    @Environment(\.dismiss) var dismiss
    @EnvironmentObject var authViewModel: AuthViewModel
    
    let registration: RegistrationModel
    let event: EventModel
    
    // Animation State
    @State private var animateEntry = false
    @State private var showingCalendar = false
    
    var body: some View {
        ZStack {
            // MARK: - Background
            Color(uiColor: .systemGroupedBackground)
                .ignoresSafeArea()
            
            ScrollView(showsIndicators: false) {
                VStack(spacing: 24) {
                    
                    // MARK: - 1. Header
                    HStack(alignment: .bottom) {
                        VStack(alignment: .leading, spacing: -5) {
                            Text("Event")
                                .font(.system(size: 20, weight: .black))
                                .foregroundStyle(.secondary)
                                .tracking(2)
                                .opacity(0.8)
                            Text("Check-In")
                                .font(.system(size: 42, weight: .black))
                                .foregroundStyle(Color.primary)
                        }
                        Spacer()
                        
                        // Close Button
                        Button {
                            dismiss()
                        } label: {
                            Image(systemName: "xmark")
                                .font(.system(size: 16, weight: .bold))
                                .foregroundStyle(.white)
                                .frame(width: 36, height: 36)
                                .background(Color.black.opacity(0.85))
                                .clipShape(Circle())
                        }
                        .buttonStyle(ScaleButtonStyle())
                    }
                    .padding(.horizontal, 24)
                    .padding(.top, 24)
                    .offset(y: animateEntry ? 0 : -20)
                    .opacity(animateEntry ? 1 : 0)
                    
                    // MARK: - 2. Digital Ticket (White Card)
                    VStack(spacing: 0) {
                        // Top Section: Event Info + QR
                        VStack(spacing: 16) {
                            // Category Pill
                            Text(event.category.uppercased())
                                .font(.system(size: 11, weight: .black))
                                .foregroundStyle(.thriveOrange)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .background(Color.thriveOrange.opacity(0.1))
                                .clipShape(Capsule())
                            
                            // Event Title
                            Text(event.title)
                                .font(.system(size: 22, weight: .black))
                                .foregroundStyle(.primary)
                                .multilineTextAlignment(.center)
                                .lineLimit(2)
                                .padding(.horizontal)
                            
                            // QR Code
                            if let qrCode = registration.qrCode,
                               let qrImage = generateQRCodeImage(from: qrCode) {
                                Image(uiImage: qrImage)
                                    .interpolation(.none)
                                    .resizable()
                                    .frame(width: 180, height: 180)
                                    .clipShape(RoundedRectangle(cornerRadius: 12))
                            } else {
                                Image(systemName: "qrcode")
                                    .font(.system(size: 80))
                                    .foregroundStyle(.tertiary)
                                    .frame(width: 180, height: 180)
                            }
                            
                            VStack(spacing: 4) {
                                Text("Scan at Entrance")
                                    .font(.system(size: 14, weight: .bold))
                                    .foregroundStyle(.primary)
                                
                                Text(registration.ticketNumber ?? "---")
                                    .font(.system(size: 12, weight: .medium, design: .monospaced))
                                    .foregroundStyle(.secondary)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 4)
                                    .background(Color.secondary.opacity(0.1))
                                    .clipShape(Capsule())
                            }
                            
                            // Registrant Card (White Card)
                            HStack(spacing: 12) {
                                if let imageUrl = authViewModel.currentUser?.profileImageURL,
                                   let url = URL(string: imageUrl) {
                                    AsyncImage(url: url) { image in
                                        image.resizable()
                                            .aspectRatio(contentMode: .fill)
                                    } placeholder: {
                                        Image(systemName: "person.fill")
                                            .foregroundStyle(.gray)
                                    }
                                    .frame(width: 44, height: 44)
                                    .clipShape(Circle())
                                    .overlay(Circle().stroke(Color.thriveOrange.opacity(0.3), lineWidth: 2))
                                } else {
                                    Image(systemName: "person.fill")
                                        .font(.system(size: 16))
                                        .foregroundStyle(.thriveOrange)
                                        .frame(width: 44, height: 44)
                                        .background(Color.thriveOrange.opacity(0.1))
                                        .clipShape(Circle())
                                }
                                
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(registration.name ?? "Attendee")
                                        .font(.system(size: 16, weight: .bold))
                                        .foregroundStyle(.primary)
                                    
                                    Text("REGISTERED")
                                        .font(.system(size: 10, weight: .heavy))
                                        .foregroundStyle(.secondary)
                                }
                                
                                Spacer()
                                
                                // Status Badge
                                HStack(spacing: 4) {
                                    Circle()
                                        .fill(statusColor)
                                        .frame(width: 8, height: 8)
                                    Text(statusText.uppercased())
                                        .font(.system(size: 10, weight: .heavy))
                                        .foregroundStyle(statusColor)
                                }
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .background(statusColor.opacity(0.1))
                                .clipShape(Capsule())
                            }
                            .padding(14)
                            .background(
                                RoundedRectangle(cornerRadius: 14)
                                    .fill(Color(uiColor: .systemGray6))
                            )
                            .padding(.horizontal, 6)
                            .padding(.top, 8)
                        }
                        .padding(.vertical, 24)
                        .padding(.horizontal, 16)
                    }
                    .background(Color.white)
                    .clipShape(RoundedRectangle(cornerRadius: 32))
                    .shadow(color: Color.black.opacity(0.05), radius: 15, x: 0, y: 8)
                    .padding(.horizontal, 24)
                    .offset(y: animateEntry ? 0 : 20)
                    .opacity(animateEntry ? 1 : 0)
                    
                    // Location card removed - now in floating status card
                    
                    // MARK: - 4. Registrant Info Card
                    VStack(alignment: .leading, spacing: 12) {
                        Text("REGISTRATION DETAILS")
                            .font(.system(size: 11, weight: .heavy))
                            .tracking(1)
                            .foregroundStyle(.secondary)
                            .padding(.leading, 8)
                        
                        VStack(spacing: 0) {
                            RegistrationDetailRow(icon: "envelope.fill", title: "Email", value: registration.collegeEmailID ?? "-")
                            Divider().padding(.leading, 52)
                            RegistrationDetailRow(icon: "number", title: "Reg. Number", value: registration.registrationNo ?? "-")
                        }
                        .background(Color.white)
                        .clipShape(RoundedRectangle(cornerRadius: 24))
                        .shadow(color: Color.black.opacity(0.05), radius: 10, x: 0, y: 5)
                    }
                    .padding(.horizontal, 24)
                    .offset(y: animateEntry ? 0 : 40)
                    .opacity(animateEntry ? 1 : 0)
                    
                    // Spacer for floating button
                    Spacer(minLength: 120)
                }
                .padding(.bottom, 40)
            }
            
            // MARK: - Floating Card (Date/Time + Location)
            VStack {
                Spacer()
                
                VStack(spacing: 0) {
                    // Date, Time & Calendar - Three Equal Cards
                    HStack(spacing: 10) {
                        // Date Card
                        VStack(spacing: 6) {
                            Image(systemName: "calendar")
                                .font(.system(size: 18))
                                .foregroundStyle(.thriveOrange)
                            Text(event.date)
                                .font(.system(size: 11, weight: .bold))
                                .foregroundStyle(.white)
                                .lineLimit(1)
                                .minimumScaleFactor(0.8)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(Color.white.opacity(0.08))
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                        
                        // Time Card
                        VStack(spacing: 6) {
                            Image(systemName: "clock.fill")
                                .font(.system(size: 18))
                                .foregroundStyle(.purple)
                            Text(event.time)
                                .font(.system(size: 11, weight: .bold))
                                .foregroundStyle(.white)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(Color.white.opacity(0.08))
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                        
                        // Add to Calendar Button
                        Button {
                            addToCalendar()
                        } label: {
                            VStack(spacing: 6) {
                                Image(systemName: "calendar.badge.plus")
                                    .font(.system(size: 18))
                                    .foregroundStyle(.green)
                                Text("Add")
                                    .font(.system(size: 11, weight: .bold))
                                    .foregroundStyle(.white)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(Color.white.opacity(0.08))
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 16)
                    .padding(.bottom, 12)
                    
                    // Location Card (Same size as Date/Time)
                    Button {
                        if let lat = event.latitude, let lon = event.longitude {
                            openInMaps(latitude: lat, longitude: lon)
                        }
                    } label: {
                        HStack(spacing: 12) {
                            Image(systemName: "mappin.circle.fill")
                                .font(.system(size: 22))
                                .foregroundStyle(.blue)
                            
                            Text(event.location)
                                .font(.system(size: 15, weight: .bold))
                                .foregroundStyle(.white)
                                .lineLimit(1)
                            
                            Spacer()
                            
                            // Directions Pill
                            HStack(spacing: 4) {
                                Text("Directions")
                                    .font(.system(size: 11, weight: .bold))
                                Image(systemName: "arrow.right")
                                    .font(.system(size: 10, weight: .bold))
                            }
                            .foregroundStyle(.white)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(Color.thriveOrange)
                            .clipShape(Capsule())
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 14)
                        .background(Color.white.opacity(0.08))
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                    }
                    .disabled(event.latitude == nil)
                    .padding(.horizontal, 16)
                    .padding(.bottom, 16)
                }
                .background(Color.black)
                .clipShape(RoundedRectangle(cornerRadius: 24))
                .shadow(color: Color.black.opacity(0.3), radius: 20, x: 0, y: 10)
                .padding(.horizontal, 16)
                .padding(.bottom, 16)
                .offset(y: animateEntry ? 0 : 100)
                .opacity(animateEntry ? 1 : 0)
            }
        }
        .onAppear {
            withAnimation(.spring(response: 0.6, dampingFraction: 0.8)) {
                animateEntry = true
            }
        }
        .sheet(isPresented: $showingCalendar) {
            CalendarEventSheet(event: event, registration: registration)
        }
    }
    
    // MARK: - Helpers
    
    private var computedStatus: String {
        // Strictly use Registration Status from Firebase
        return registration.status?.lowercased() ?? "pending"
    }

    private var statusColor: Color {
        switch computedStatus {
        case "confirmed", "approved": return .green
        case "pending": return .thriveOrange
        case "rejected", "cancelled": return .red
        default: return .gray
        }
    }
    
    private var statusIcon: String {
        switch computedStatus {
        case "confirmed", "approved": return "checkmark.seal.fill"
        case "pending": return "clock.fill"
        case "rejected", "cancelled": return "xmark.seal.fill"
        default: return "questionmark.circle.fill"
        }
    }
    
    private var statusText: String {
        computedStatus
    }
    
    private func generateQRCodeImage(from string: String) -> UIImage? {
        if let imageData = Data(base64Encoded: string),
           let image = UIImage(data: imageData) {
            return image
        }
        
        let data = string.data(using: .utf8)!
        guard let qrFilter = CIFilter(name: "CIQRCodeGenerator") else { return nil }
        qrFilter.setValue(data, forKey: "inputMessage")
        qrFilter.setValue("H", forKey: "inputCorrectionLevel")
        guard let output = qrFilter.outputImage else { return nil }
        
        let transform = CGAffineTransform(scaleX: 10, y: 10)
        let scaled = output.transformed(by: transform)
        let context = CIContext()
        if let cgImage = context.createCGImage(scaled, from: scaled.extent) {
            return UIImage(cgImage: cgImage)
        }
        return nil
    }
    
    private func openInMaps(latitude: Double, longitude: Double) {
        let coordinate = CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
        let placemark = MKPlacemark(coordinate: coordinate)
        let mapItem = MKMapItem(placemark: placemark)
        mapItem.name = event.location
        mapItem.openInMaps(launchOptions: [
            MKLaunchOptionsDirectionsModeKey: MKLaunchOptionsDirectionsModeDefault
        ])
    }
    
    private func addToCalendar() {
        showingCalendar = true
    }
}

// MARK: - Calendar Event Sheet
struct CalendarEventSheet: UIViewControllerRepresentable {
    let event: EventModel
    let registration: RegistrationModel
    @Environment(\.dismiss) var dismiss
    
    func makeUIViewController(context: Context) -> UINavigationController {
        let eventStore = EKEventStore()
        let calendarEvent = EKEvent(eventStore: eventStore)
        calendarEvent.title = event.title
        calendarEvent.location = event.location
        calendarEvent.notes = "Category: \(event.category)\nRegistration: \(registration.ticketNumber ?? "N/A")"
        
        // Parse the event date and time
        if let eventDate = parseEventDateTime() {
            calendarEvent.startDate = eventDate
            calendarEvent.endDate = eventDate.addingTimeInterval(3600) // 1 hour default
        } else {
            calendarEvent.startDate = Date()
            calendarEvent.endDate = Date().addingTimeInterval(3600)
        }
        
        let eventEditVC = EKEventEditViewController()
        eventEditVC.event = calendarEvent
        eventEditVC.eventStore = eventStore
        eventEditVC.editViewDelegate = context.coordinator
        
        return eventEditVC
    }
    
    private func parseEventDateTime() -> Date? {
        let dateFormatter = DateFormatter()
        
        // Try common date formats
        let dateFormats = [
            "MMM d, yyyy",
            "MMMM d, yyyy",
            "dd/MM/yyyy",
            "yyyy-MM-dd",
            "d MMM yyyy"
        ]
        
        var eventDate: Date?
        for format in dateFormats {
            dateFormatter.dateFormat = format
            if let date = dateFormatter.date(from: event.date) {
                eventDate = date
                break
            }
        }
        
        // If we got a date, try to add the time
        if var date = eventDate {
            let timeFormatter = DateFormatter()
            let timeFormats = ["h:mm a", "HH:mm", "h a"]
            
            for format in timeFormats {
                timeFormatter.dateFormat = format
                if let time = timeFormatter.date(from: event.time) {
                    let calendar = Calendar.current
                    let timeComponents = calendar.dateComponents([.hour, .minute], from: time)
                    if let hour = timeComponents.hour, let minute = timeComponents.minute {
                        date = calendar.date(bySettingHour: hour, minute: minute, second: 0, of: date) ?? date
                    }
                    break
                }
            }
            return date
        }
        
        return nil
    }
    
    func updateUIViewController(_ uiViewController: UINavigationController, context: Context) {}
    
    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }
    
    class Coordinator: NSObject, EKEventEditViewDelegate {
        let parent: CalendarEventSheet
        
        init(_ parent: CalendarEventSheet) {
            self.parent = parent
        }
        
        func eventEditViewController(_ controller: EKEventEditViewController, didCompleteWith action: EKEventEditViewAction) {
            parent.dismiss()
        }
    }
}

// MARK: - Registration Detail Row
struct RegistrationDetailRow: View {
    let icon: String
    let title: String
    let value: String
    
    var body: some View {
        HStack(spacing: 16) {
            Image(systemName: icon)
                .font(.system(size: 16))
                .foregroundStyle(.thriveOrange)
                .frame(width: 36, height: 36)
                .background(Color.thriveOrange.opacity(0.1))
                .clipShape(Circle())
            
            VStack(alignment: .leading, spacing: 2) {
                Text(title.uppercased())
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(.secondary)
                Text(value)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.primary)
                    .lineLimit(1)
            }
            
            Spacer()
        }
        .padding(16)
    }
}

// Dashed Line Helper
struct TicketDashedLine: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: 0, y: 0))
        path.addLine(to: CGPoint(x: rect.width, y: 0))
        return path
    }
}

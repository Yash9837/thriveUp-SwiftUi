//
//  EventTicketView.swift
//  ThriveUp
//
//  Digital ticket with QR code for event check-in
//

import SwiftUI
import CoreImage.CIFilterBuiltins

struct EventTicketView: View {
    @Environment(\.dismiss) var dismiss
    
    let ticketId: String
    let event: EventModel
    let userName: String
    let userEmail: String
    
    @State private var qrCodeImage: UIImage?
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 0) {
                    // Ticket Header
                    ticketHeader
                    
                    // Ticket Body
                    VStack(spacing: 24) {
                        // QR Code
                        qrCodeSection
                        
                        // Event Details
                        eventDetailsSection
                        
                        // User Details
                        userDetailsSection
                        
                        // Important Notes
                        notesSection
                    }
                    .padding(24)
                    .background(Color(.systemBackground))
                }
                .background(
                    LinearGradient(
                        gradient: Gradient(colors: [Color.brandPrimary.opacity(0.1), Color.brandSecondary.opacity(0.1)]),
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
            }
            .navigationTitle("Event Ticket")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    ShareLink(item: generateTicketText()) {
                        Image(systemName: "square.and.arrow.up")
                    }
                }
            }
        }
        .onAppear {
            generateQRCode()
        }
    }
    
    // MARK: - Ticket Header
    
    private var ticketHeader: some View {
        VStack(spacing: 12) {
            Image(systemName: "ticket.fill")
                .font(.system(size: 50))
                .foregroundColor(.white)
            
            Text("Your Event Ticket")
                .font(.title2)
                .fontWeight(.bold)
                .foregroundColor(.white)
            
            Text("Ticket ID: \(ticketId)")
                .font(.subheadline)
                .foregroundColor(.white.opacity(0.9))
                .padding(.horizontal, 16)
                .padding(.vertical, 6)
                .background(Color.white.opacity(0.2))
                .cornerRadius(20)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 32)
        .background(
            LinearGradient(
                gradient: Gradient(colors: [.brandPrimary, .brandSecondary]),
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
    }
    
    // MARK: - QR Code Section
    
    private var qrCodeSection: some View {
        VStack(spacing: 16) {
            Text("Scan to Check In")
                .font(.headline)
                .foregroundColor(.primary)
            
            if let qrImage = qrCodeImage {
                Image(uiImage: qrImage)
                    .interpolation(.none)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 250, height: 250)
                    .padding()
                    .background(Color.white)
                    .cornerRadius(16)
                    .shadow(color: Color.black.opacity(0.1), radius: 10, x: 0, y: 5)
            } else {
                Rectangle()
                    .fill(Color(.systemGray5))
                    .frame(width: 250, height: 250)
                    .cornerRadius(16)
                    .overlay(
                        ProgressView()
                    )
            }
            
            Text("Show this QR code at the event entrance")
                .font(.caption)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
        }
    }
    
    // MARK: - Event Details Section
    
    private var eventDetailsSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Event Details")
                .font(.headline)
                .fontWeight(.semibold)
            
            Divider()
            
            DetailRow(icon: "calendar.badge.clock", title: "Event", value: event.title)
            DetailRow(icon: "calendar", title: "Date", value: event.date)
            DetailRow(icon: "clock", title: "Time", value: event.time)
            DetailRow(icon: "mappin.circle.fill", title: "Location", value: event.location)
            DetailRow(icon: "tag.fill", title: "Category", value: event.category)
        }
        .padding(16)
        .background(Color(.systemGray6).opacity(0.5))
        .cornerRadius(12)
    }
    
    // MARK: - User Details Section
    
    private var userDetailsSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Attendee Information")
                .font(.headline)
                .fontWeight(.semibold)
            
            Divider()
            
            DetailRow(icon: "person.fill", title: "Name", value: userName)
            DetailRow(icon: "envelope.fill", title: "Email", value: userEmail)
        }
        .padding(16)
        .background(Color(.systemGray6).opacity(0.5))
        .cornerRadius(12)
    }
    
    // MARK: - Notes Section
    
    private var notesSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Image(systemName: "info.circle.fill")
                    .foregroundColor(.thriveOrange)
                
                Text("Important Information")
                    .font(.subheadline)
                    .fontWeight(.semibold)
            }
            
            VStack(alignment: .leading, spacing: 8) {
                BulletPoint(text: "Keep this ticket accessible on your device")
                BulletPoint(text: "Arrive 15 minutes before the event starts")
                BulletPoint(text: "This ticket is non-transferable")
                BulletPoint(text: "Screenshot this ticket as backup")
            }
            .font(.caption)
            .foregroundColor(.secondary)
        }
        .padding(16)
        .background(Color.thriveOrange.opacity(0.1))
        .cornerRadius(12)
    }
    
    // MARK: - QR Code Generation
    
    private func generateQRCode() {
        let context = CIContext()
        let filter = CIFilter.qrCodeGenerator()
        
        // Create ticket data with all necessary info
        let ticketData = """
        {
            "ticketId": "\(ticketId)",
            "eventId": "\(event.id)",
            "userName": "\(userName)",
            "userEmail": "\(userEmail)",
            "eventTitle": "\(event.title)",
            "eventDate": "\(event.date)"
        }
        """
        
        let data = Data(ticketData.utf8)
        filter.setValue(data, forKey: "inputMessage")
        filter.setValue("H", forKey: "inputCorrectionLevel")
        
        if let outputImage = filter.outputImage {
            // Scale up the QR code for better quality
            let transform = CGAffineTransform(scaleX: 10, y: 10)
            let scaledImage = outputImage.transformed(by: transform)
            
            if let cgImage = context.createCGImage(scaledImage, from: scaledImage.extent) {
                qrCodeImage = UIImage(cgImage: cgImage)
            }
        }
    }
    
    private func generateTicketText() -> String {
        """
        🎟️ EVENT TICKET
        
        Ticket ID: \(ticketId)
        
        EVENT DETAILS:
        📅 \(event.title)
        🕐 \(event.date) at \(event.time)
        📍 \(event.location)
        
        ATTENDEE:
        👤 \(userName)
        📧 \(userEmail)
        
        Show this ticket at the event entrance.
        """
    }
}

// MARK: - Detail Row Component

struct DetailRow: View {
    let icon: String
    let title: String
    let value: String
    
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 16))
                .foregroundColor(.brandPrimary)
                .frame(width: 24)
            
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.caption)
                    .foregroundColor(.secondary)
                
                Text(value)
                    .font(.subheadline)
                    .fontWeight(.medium)
            }
            
            Spacer()
        }
    }
}

// MARK: - Bullet Point Component

struct BulletPoint: View {
    let text: String
    
    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            Text("•")
                .fontWeight(.bold)
            Text(text)
            Spacer()
        }
    }
}



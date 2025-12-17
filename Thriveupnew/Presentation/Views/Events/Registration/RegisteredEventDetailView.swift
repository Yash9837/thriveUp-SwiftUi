//
//  RegisteredEventDetailView.swift
//  ThriveUp
//
//  View for displaying registration details with QR code
//

import SwiftUI

struct RegisteredEventDetailView: View {
    @Environment(\.dismiss) var dismiss
    
    let registration: RegistrationModel
    let event: EventModel
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    // QR Code Section
                    VStack(spacing: 16) {
                        Text("Event QR Code")
                            .font(.headline)
                        
                        if let qrCode = registration.qrCode,
                           let qrImage = generateQRCodeImage(from: qrCode) {
                            Image(uiImage: qrImage)
                                .interpolation(.none)
                                .resizable()
                                .frame(width: 250, height: 250)
                                .padding()
                                .background(Color.white)
                                .cornerRadius(16)
                                .shadow(color: Color.black.opacity(0.1), radius: 10, x: 0, y: 5)
                        } else {
                            Rectangle()
                                .fill(Color.gray.opacity(0.2))
                                .frame(width: 250, height: 250)
                                .cornerRadius(16)
                                .overlay(
                                    Text("QR Code Unavailable")
                                        .foregroundColor(.secondary)
                                )
                        }
                        
                        // Ticket Number
                        if let ticketNumber = registration.ticketNumber {
                            VStack(spacing: 4) {
                                Text("Ticket Number")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                Text(ticketNumber)
                                    .font(.title3)
                                    .fontWeight(.bold)
                            }
                            .padding()
                            .frame(maxWidth: .infinity)
                            .background(Color(.systemGray6))
                            .cornerRadius(12)
                        }
                        
                        // Status Badge
                        HStack {
                            Image(systemName: statusIcon)
                                .foregroundColor(statusColor)
                            Text(statusText)
                                .fontWeight(.semibold)
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 8)
                        .background(statusColor.opacity(0.2))
                        .cornerRadius(20)
                    }
                    .padding()
                    .background(Color(.systemBackground))
                    .cornerRadius(16)
                    .shadow(color: Color.black.opacity(0.05), radius: 5, x: 0, y: 2)
                    
                    // Event Details
                    VStack(alignment: .leading, spacing: 16) {
                        Text("Event Details")
                            .font(.headline)
                        
                        InfoDetailRow(label: "Event", value: event.title)
                        InfoDetailRow(label: "Date", value: event.date)
                        InfoDetailRow(label: "Time", value: event.time)
                        InfoDetailRow(label: "Location", value: event.location)
                        InfoDetailRow(label: "Category", value: event.category)
                        
                        if let timestamp = registration.timestamp {
                            InfoDetailRow(
                                label: "Registered On",
                                value: formatDate(timestamp)
                            )
                        }
                    }
                    .padding()
                    .background(Color(.systemGray6))
                    .cornerRadius(16)
                    
                    // Registration Info
                    VStack(alignment: .leading, spacing: 16) {
                        Text("Your Information")
                            .font(.headline)
                        
                        if let name = registration.name {
                            InfoDetailRow(label: "Name", value: name)
                        }
                        if let collegeEmail = registration.collegeEmailID {
                            InfoDetailRow(label: "College Email", value: collegeEmail)
                        }
                        if let contact = registration.contactNumber {
                            InfoDetailRow(label: "Contact", value: contact)
                        }
                        if let regNo = registration.registrationNo {
                            InfoDetailRow(label: "Registration No.", value: regNo)
                        }
                        if let dept = registration.department {
                            InfoDetailRow(label: "Department", value: dept)
                        }
                        if let year = registration.yearOfStudy {
                            InfoDetailRow(label: "Year", value: year)
                        }
                    }
                    .padding()
                    .background(Color(.systemGray6))
                    .cornerRadius(16)
                    
                    // Info Box
                    HStack(alignment: .top, spacing: 12) {
                        Image(systemName: "info.circle.fill")
                            .foregroundColor(.blue)
                            .font(.title3)
                        
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Event Check-in")
                                .font(.subheadline)
                                .fontWeight(.semibold)
                            Text("Show this QR code at the event entrance for quick check-in.")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                    .padding()
                    .background(Color.blue.opacity(0.1))
                    .cornerRadius(12)
                }
                .padding()
            }
            .navigationTitle("Registration Details")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
        }
    }
    
    // MARK: - Status Helpers
    
    private var statusIcon: String {
        switch registration.status?.lowercased() {
        case "confirmed", "approved":
            return "checkmark.circle.fill"
        case "pending":
            return "clock.fill"
        case "cancelled", "rejected":
            return "xmark.circle.fill"
        default:
            return "questionmark.circle.fill"
        }
    }
    
    private var statusColor: Color {
        switch registration.status?.lowercased() {
        case "confirmed", "approved":
            return .green
        case "pending":
            return .orange
        case "cancelled", "rejected":
            return .red
        default:
            return .gray
        }
    }
    
    private var statusText: String {
        switch registration.status?.lowercased() {
        case "confirmed", "approved":
            return "Confirmed"
        case "pending":
            return "Pending Approval"
        case "cancelled", "rejected":
            return "Cancelled"
        default:
            return "Unknown Status"
        }
    }
    
    // MARK: - Helpers
    
    private func generateQRCodeImage(from string: String) -> UIImage? {
        // If string is already base64 encoded PNG data
        if let imageData = Data(base64Encoded: string),
           let image = UIImage(data: imageData) {
            return image
        }
        
        // Otherwise generate QR code from string
        let data = string.data(using: .utf8)!
        
        guard let qrFilter = CIFilter(name: "CIQRCodeGenerator") else {
            return nil
        }
        
        qrFilter.setValue(data, forKey: "inputMessage")
        qrFilter.setValue("H", forKey: "inputCorrectionLevel")
        
        guard let qrImage = qrFilter.outputImage else {
            return nil
        }
        
        let transform = CGAffineTransform(scaleX: 10, y: 10)
        let scaledImage = qrImage.transformed(by: transform)
        
        let context = CIContext()
        guard let cgImage = context.createCGImage(scaledImage, from: scaledImage.extent) else {
            return nil
        }
        
        return UIImage(cgImage: cgImage)
    }
    
    private func formatDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }
}

// MARK: - Info Detail Row Component

struct InfoDetailRow: View {
    let label: String
    let value: String
    
    var body: some View {
        HStack(alignment: .top) {
            Text(label)
                .font(.subheadline)
                .foregroundColor(.secondary)
                .frame(width: 120, alignment: .leading)
            
            Text(value)
                .font(.subheadline)
                .fontWeight(.medium)
            
            Spacer()
        }
    }
}

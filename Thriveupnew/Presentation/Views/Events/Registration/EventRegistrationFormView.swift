//
//  EventRegistrationFormView.swift
//  ThriveUp
//
//  User registration form for events with ticket generation
//

import SwiftUI

struct EventRegistrationFormView: View {
    @Environment(\.dismiss) var dismiss
    @EnvironmentObject var authViewModel: AuthViewModel
    @StateObject private var registrationRepository = RegistrationRepository()
    
    let event: EventModel
    
    @State private var fullName: String = ""
    @State private var email: String = ""
    @State private var phoneNumber: String = ""
    @State private var notes: String = ""
    @State private var isSubmitting = false
    @State private var showSuccessAlert = false
    @State private var showErrorAlert = false
    @State private var errorMessage = ""
    @State private var generatedTicketId: String?
    @State private var showTicket = false
    
    var isFormValid: Bool {
        !fullName.isEmpty && !email.isEmpty && email.contains("@") && !phoneNumber.isEmpty
    }
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    // Event Info Card
                    eventInfoCard
                    
                    // Registration Form
                    VStack(alignment: .leading, spacing: 20) {
                        Text("Registration Details")
                            .font(.title2)
                            .fontWeight(.bold)
                        
                        // Full Name
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Full Name *")
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                            
                            TextField("Enter your full name", text: $fullName)
                                .textFieldStyle(RoundedBorderTextFieldStyle())
                                .autocapitalization(.words)
                        }
                        
                        // Email
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Email Address *")
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                            
                            TextField("your.email@example.com", text: $email)
                                .textFieldStyle(RoundedBorderTextFieldStyle())
                                .textInputAutocapitalization(.never)
                                .keyboardType(.emailAddress)
                                .autocorrectionDisabled()
                        }
                        
                        // Phone Number
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Phone Number *")
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                            
                            TextField("Enter your phone number", text: $phoneNumber)
                                .textFieldStyle(RoundedBorderTextFieldStyle())
                                .keyboardType(.phonePad)
                        }
                        
                        // Notes (Optional)
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Additional Notes (Optional)")
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                            
                            TextEditor(text: $notes)
                                .frame(height: 100)
                                .padding(8)
                                .background(Color(.systemGray6))
                                .cornerRadius(8)
                        }
                    }
                    .padding()
                    .background(Color(.systemBackground))
                    .cornerRadius(12)
                    .shadow(color: Color.black.opacity(0.05), radius: 5, x: 0, y: 2)
                    
                    // Terms & Conditions
                    VStack(alignment: .leading, spacing: 12) {
                        HStack(alignment: .top, spacing: 8) {
                            Image(systemName: "info.circle.fill")
                                .foregroundColor(.blue)
                            
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Registration Policy")
                                    .font(.subheadline)
                                    .fontWeight(.semibold)
                                
                                Text("• Your registration is subject to organizer approval\n• You'll receive a ticket with QR code upon confirmation\n• Cancellations must be made 24 hours before the event")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                        }
                    }
                    .padding()
                    .background(Color.blue.opacity(0.1))
                    .cornerRadius(12)
                    
                    // Register Button
                    Button(action: submitRegistration) {
                        HStack {
                            if isSubmitting {
                                ProgressView()
                                    .progressViewStyle(CircularProgressViewStyle(tint: .white))
                            } else {
                                Image(systemName: "ticket.fill")
                                Text("Register for Event")
                                    .fontWeight(.semibold)
                            }
                        }
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(isFormValid && !isSubmitting ? Color.brandPrimary : Color.gray)
                        .foregroundColor(.white)
                        .cornerRadius(12)
                    }
                    .disabled(!isFormValid || isSubmitting)
                }
                .padding()
            }
            .navigationTitle("Event Registration")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
            }
            .alert("Registration Successful!", isPresented: $showSuccessAlert) {
                Button("View Ticket") {
                    showTicket = true
                }
                Button("Done") {
                    dismiss()
                }
            } message: {
                Text("Your registration has been submitted. You'll receive a confirmation ticket once approved by the organizer.")
            }
            .alert("Registration Failed", isPresented: $showErrorAlert) {
                Button("OK", role: .cancel) { }
            } message: {
                Text(errorMessage)
            }
            .sheet(isPresented: $showTicket) {
                if let ticketId = generatedTicketId {
                    EventTicketView(
                        ticketId: ticketId,
                        event: event,
                        userName: fullName,
                        userEmail: email
                    )
                }
            }
        }
        .onAppear {
            // Pre-fill with user data if available
            if let user = authViewModel.currentUser {
                fullName = user.name
                email = user.email
                phoneNumber = user.phoneNumber ?? ""
            }
        }
    }
    
    // MARK: - Event Info Card
    
    private var eventInfoCard: some View {
        VStack(spacing: 12) {
            AsyncImage(url: URL(string: event.imageName)) { phase in
                switch phase {
                case .success(let image):
                    image
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                        .frame(height: 150)
                        .clipped()
                case .failure, .empty:
                    Rectangle()
                        .fill(Color(.systemGray5))
                        .frame(height: 150)
                        .overlay(
                            Image(systemName: "photo")
                                .foregroundColor(.secondary)
                                .font(.largeTitle)
                        )
                @unknown default:
                    EmptyView()
                }
            }
            .cornerRadius(12)
            
            VStack(alignment: .leading, spacing: 8) {
                Text(event.title)
                    .font(.title2)
                    .fontWeight(.bold)
                
                Label(event.date, systemImage: "calendar")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                
                Label(event.location, systemImage: "mappin.circle.fill")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                
                HStack(spacing: 16) {
                    Label("\(event.attendanceCount) attending", systemImage: "person.2.fill")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    
                    Text(event.category)
                        .font(.caption)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(Color.brandPrimary.opacity(0.2))
                        .foregroundColor(.brandPrimary)
                        .cornerRadius(8)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(color: Color.black.opacity(0.05), radius: 5, x: 0, y: 2)
    }
    
    // MARK: - Submit Registration
    
    private func submitRegistration() {
        guard let userId = authViewModel.currentUser?.id else { return }
        
        isSubmitting = true
        
        Task {
            do {
                // Generate ticket ID
                let ticketId = "TKT-\(UUID().uuidString.prefix(8).uppercased())"
                
                // Create registration
                let registration = RegistrationModel(
                    id: UUID().uuidString,
                    eventId: event.id,
                    userId: userId,
                    userName: fullName,
                    userEmail: email,
                    status: "pending", // Starts as pending, organizer can confirm
                    registeredAt: Date(),
                    ticketNumber: ticketId,
                    notes: notes.isEmpty ? nil : notes
                )
                
                // Save to Firestore
                let registrationId = try await registrationRepository.createRegistration(registration)
                
                // Increment event attendance
                try await registrationRepository.incrementEventAttendance(eventId: event.id)
                
                await MainActor.run {
                    generatedTicketId = ticketId
                    isSubmitting = false
                    showSuccessAlert = true
                }
                
            } catch {
                await MainActor.run {
                    errorMessage = error.localizedDescription
                    isSubmitting = false
                    showErrorAlert = true
                }
            }
        }
    }
}



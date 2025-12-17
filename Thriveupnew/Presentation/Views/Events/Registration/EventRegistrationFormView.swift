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
    
    // Form fields - pre-filled from user profile where available
    @State private var fullName: String = ""
    @State private var collegeEmailID: String = ""
    @State private var personalEmailID: String = ""
    @State private var contactNumber: String = ""
    @State private var registrationNo: String = ""
    @State private var course: String = ""
    @State private var department: String = ""
    @State private var section: String = ""
    @State private var specialization: String = ""
    @State private var yearOfStudy: String = ""
    @State private var facultyAdvisor: String = ""
    @State private var faNumber: String = ""
    @State private var notes: String = ""
    
    @State private var isSubmitting = false
    @State private var showQRCodePopup = false
    @State private var showErrorAlert = false
    @State private var errorMessage = ""
    @State private var generatedTicketId: String?
    @State private var generatedQRCode: String?
    @State private var registrationComplete = false
    
    var isFormValid: Bool {
        !fullName.isEmpty && 
        !collegeEmailID.isEmpty && collegeEmailID.contains("@") && 
        !contactNumber.isEmpty &&
        !registrationNo.isEmpty &&
        !department.isEmpty &&
        !yearOfStudy.isEmpty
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
                        FormField(title: "Full Name *", text: $fullName, placeholder: "Enter your full name")
                            .autocapitalization(.words)
                        
                        // College Email
                        FormField(title: "College Email ID *", text: $collegeEmailID, placeholder: "student@college.edu")
                            .keyboardType(.emailAddress)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                            .disabled(true) // Pre-filled from user profile
                            .opacity(0.7)
                        
                        // Personal Email
                        FormField(title: "Personal Email ID", text: $personalEmailID, placeholder: "personal@example.com")
                            .keyboardType(.emailAddress)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                        
                        // Contact Number
                        FormField(title: "Contact Number *", text: $contactNumber, placeholder: "10-digit mobile number")
                            .keyboardType(.phonePad)
                        
                        // Registration Number
                        FormField(title: "Registration No. *", text: $registrationNo, placeholder: "Enter your registration number")
                            .autocapitalization(.allCharacters)
                        
                        // Course
                        FormField(title: "Course", text: $course, placeholder: "B.Tech, M.Tech, etc.")
                        
                        // Department
                        FormField(title: "Department *", text: $department, placeholder: "C.Tech, CSE, etc.")
                        
                        // Section
                        FormField(title: "Section", text: $section, placeholder: "M2, A1, etc.")
                        
                        // Specialization
                        FormField(title: "Specialization", text: $specialization, placeholder: "Core, AI/ML, etc.")
                        
                        // Year of Study
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Year of Study *")
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                            
                            Picker("Year of Study", selection: $yearOfStudy) {
                                Text("Select Year").tag("")
                                Text("First").tag("First")
                                Text("Second").tag("Second")
                                Text("Third").tag("Third")
                                Text("Fourth").tag("Fourth")
                                Text("Fifth").tag("Fifth")
                            }
                            .pickerStyle(MenuPickerStyle())
                            .padding()
                            .background(Color(.systemGray6))
                            .cornerRadius(8)
                        }
                        
                        // Faculty Advisor
                        FormField(title: "Faculty Advisor", text: $facultyAdvisor, placeholder: "Advisor name")
                        
                        // FA Number
                        FormField(title: "FA Number", text: $faNumber, placeholder: "Faculty advisor contact")
                            .keyboardType(.phonePad)
                        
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
            .alert("Registration Failed", isPresented: $showErrorAlert) {
                Button("OK", role: .cancel) { }
            } message: {
                Text(errorMessage)
            }
            .fullScreenCover(isPresented: $showQRCodePopup) {
                RegistrationSuccessView(
                    qrCode: generatedQRCode ?? "",
                    ticketNumber: generatedTicketId ?? "",
                    eventTitle: event.title,
                    onDismiss: {
                        registrationComplete = true
                        dismiss()
                    }
                )
                .interactiveDismissDisabled(true)
            }
            .onChange(of: registrationComplete) { _, isComplete in
                if isComplete {
                    dismiss()
                }
            }
        }
        .onAppear {
            // Pre-fill with user data if available
            if let user = authViewModel.currentUser {
                fullName = user.name
                collegeEmailID = user.email // Primary email from user account
                personalEmailID = user.email // Can be edited if different
                contactNumber = user.phoneNumber ?? ""
                course = user.course ?? ""
                department = user.department ?? ""
                specialization = user.specialization ?? ""
                yearOfStudy = user.yearOfStudy ?? ""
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
                
                // Generate QR code data (registration ID)
                let registrationId = UUID().uuidString
                let qrCodeString = generateQRCode(from: registrationId)
                
                // Create comprehensive registration with all fields
                let registration = RegistrationModel(
                    id: registrationId,
                    eventId: event.id,
                    uid: userId,
                    name: fullName,
                    collegeEmailID: collegeEmailID,
                    contactNumber: contactNumber,
                    course: course.isEmpty ? nil : course,
                    department: department,
                    faNumber: faNumber.isEmpty ? nil : faNumber,
                    facultyAdvisor: facultyAdvisor.isEmpty ? nil : facultyAdvisor,
                    personalEmailID: personalEmailID.isEmpty ? nil : personalEmailID,
                    registrationNo: registrationNo,
                    section: section.isEmpty ? nil : section,
                    specialization: specialization.isEmpty ? nil : specialization,
                    yearOfStudy: yearOfStudy,
                    qrCode: qrCodeString,
                    timestamp: Date(),
                    status: "pending", // Starts as pending, organizer can confirm
                    ticketNumber: ticketId,
                    notes: notes.isEmpty ? nil : notes
                )
                
                print("📝 Creating registration with data: \\(registration.toFirestore())")
                
                // Save to Firestore
                let _ = try await registrationRepository.createRegistration(registration)
                
                // Increment event attendance
                try await registrationRepository.incrementEventAttendance(eventId: event.id)
                
                await MainActor.run {
                    generatedTicketId = ticketId
                    generatedQRCode = qrCodeString
                    isSubmitting = false
                    showQRCodePopup = true
                }
                
            } catch {
                print("❌ Registration failed: \\(error.localizedDescription)")
                await MainActor.run {
                    errorMessage = error.localizedDescription
                    isSubmitting = false
                    showErrorAlert = true
                }
            }
        }
    }
    
    // MARK: - QR Code Generation
    
    private func generateQRCode(from string: String) -> String {
        let data = string.data(using: .utf8)!
        
        guard let qrFilter = CIFilter(name: "CIQRCodeGenerator") else {
            return ""
        }
        
        qrFilter.setValue(data, forKey: "inputMessage")
        qrFilter.setValue("H", forKey: "inputCorrectionLevel")
        
        guard let qrImage = qrFilter.outputImage else {
            return ""
        }
        
        let transform = CGAffineTransform(scaleX: 10, y: 10)
        let scaledImage = qrImage.transformed(by: transform)
        
        let context = CIContext()
        guard let cgImage = context.createCGImage(scaledImage, from: scaledImage.extent) else {
            return ""
        }
        
        let uiImage = UIImage(cgImage: cgImage)
        guard let pngData = uiImage.pngData() else {
            return ""
        }
        
        return pngData.base64EncodedString()
    }
}

// MARK: - Form Field Helper Component

struct FormField: View {
    let title: String
    @Binding var text: String
    let placeholder: String
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.subheadline)
                .foregroundColor(.secondary)
            
            TextField(placeholder, text: $text)
                .textFieldStyle(RoundedBorderTextFieldStyle())
        }
    }
}



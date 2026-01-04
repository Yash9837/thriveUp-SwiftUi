//
//  EventRegistrationFormView.swift
//  ThriveUp
//
//  "Quirky & Lively" Premium Redesign - CreateEventView Style
//

import SwiftUI
import CoreImage.CIFilterBuiltins

struct EventRegistrationFormView: View {
    @Environment(\.dismiss) var dismiss
    @EnvironmentObject var authViewModel: AuthViewModel
    @StateObject private var registrationRepository = RegistrationRepository()
    
    let event: EventModel
    
    // Form fields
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
    
    // Year of Study Picker
    @State private var isYearExpanded = false
    let yearOptions = ["1st Year", "2nd Year", "3rd Year", "4th Year", "5th Year", "Alumni"]
    
    // UI State
    @State private var isSubmitting = false
    @State private var showQRCodePopup = false
    @State private var showErrorAlert = false
    @State private var errorMessage = ""
    @State private var generatedTicketId: String?
    @State private var generatedQRCode: String?
    @State private var animateEntry = false
    
    var isFormValid: Bool {
        !fullName.isEmpty && 
        !collegeEmailID.isEmpty && collegeEmailID.contains("@") && 
        !contactNumber.isEmpty &&
        !registrationNo.isEmpty &&
        !department.isEmpty &&
        !yearOfStudy.isEmpty
    }
    
    var body: some View {
        ZStack {
            // MARK: - Background
            Color(uiColor: .systemGroupedBackground)
                .ignoresSafeArea()
            
            VStack(spacing: 0) {
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 32) {
                        
                        // 1. HEADER (CreateEventView Style)
                        headerSection
                            .offset(y: animateEntry ? 0 : -20)
                            .opacity(animateEntry ? 1 : 0)
                        
                        // 2. EVENT HERO CARD
                        eventHeroCard
                            .offset(y: animateEntry ? 0 : 20)
                            .opacity(animateEntry ? 1 : 0)
                        
                        // 3. YOUR NAME (Big Title Style)
                        nameSection
                            .offset(y: animateEntry ? 0 : 30)
                            .opacity(animateEntry ? 1 : 0)
                        
                        // 4. CONTACT DETAILS (White Card)
                        contactSection
                            .offset(y: animateEntry ? 0 : 40)
                            .opacity(animateEntry ? 1 : 0)
                        
                        // 5. YEAR (Expanding Black Card)
                        yearSection
                            .offset(y: animateEntry ? 0 : 50)
                            .opacity(animateEntry ? 1 : 0)
                        
                        // 6. ACADEMIC INFO (White Card)
                        academicSection
                            .offset(y: animateEntry ? 0 : 60)
                            .opacity(animateEntry ? 1 : 0)
                        
                        // 7. NOTES (Optional)
                        notesSection
                            .offset(y: animateEntry ? 0 : 70)
                            .opacity(animateEntry ? 1 : 0)
                        
                        // 8. REGISTER BUTTON
                        registerButton
                            .offset(y: animateEntry ? 0 : 80)
                            .opacity(animateEntry ? 1 : 0)
                            .padding(.bottom, 60)
                    }
                    .padding(.top, 20)
                }
            }
            
            // MARK: - Success Popup
            if showQRCodePopup {
                successPopup
            }
        }
        .onAppear {
            prefillFromUserProfile()
            withAnimation(.spring(response: 0.6, dampingFraction: 0.7)) {
                animateEntry = true
            }
        }
        .alert("Registration Failed", isPresented: $showErrorAlert) {
            Button("OK") {}
        } message: {
            Text(errorMessage)
        }
    }
    
    // MARK: - Header Section (CreateEventView Style)
    
    private var headerSection: some View {
        HStack(alignment: .bottom) {
            VStack(alignment: .leading, spacing: -5) {
                Text("Event")
                    .font(.system(size: 20, weight: .black))
                    .foregroundStyle(.secondary)
                    .tracking(2)
                    .opacity(0.8)
                Text("Registration")
                    .font(.system(size: 42, weight: .black))
                    .foregroundStyle(
                        LinearGradient(colors: [.primary, .primary.opacity(0.8)], startPoint: .topLeading, endPoint: .bottomTrailing)
                    )
            }
            Spacer()
            
            // Close Button (Red Capsule)
            Button {
                let generator = UIImpactFeedbackGenerator(style: .medium)
                generator.impactOccurred()
                dismiss()
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: "xmark")
                        .font(.system(size: 14, weight: .bold))
                    Text("CLOSE")
                        .font(.system(size: 14, weight: .heavy))
                }
                .foregroundStyle(.white)
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .background(Color.red)
                .clipShape(Capsule())
                .shadow(color: .red.opacity(0.4), radius: 8, x: 0, y: 4)
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 20)
    }
    
    // MARK: - Event Hero Card
    
    private var eventHeroCard: some View {
        HStack(spacing: 16) {
            AsyncImage(url: URL(string: event.imageName)) { image in
                image.resizable()
                    .aspectRatio(contentMode: .fill)
                    .frame(width: 80, height: 80)
                    .clipShape(RoundedRectangle(cornerRadius: 20))
            } placeholder: {
                RoundedRectangle(cornerRadius: 20)
                    .fill(Color.gray.opacity(0.1))
                    .frame(width: 80, height: 80)
            }
            
            VStack(alignment: .leading, spacing: 6) {
                Text(event.title)
                    .font(.system(size: 18, weight: .bold))
                    .foregroundStyle(.primary)
                    .lineLimit(2)
                
                HStack(spacing: 12) {
                    Label(event.date, systemImage: "calendar")
                    Label(event.time, systemImage: "clock")
                }
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(.secondary)
            }
            
            Spacer()
        }
        .padding(20)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 28))
        .shadow(color: Color.black.opacity(0.05), radius: 15, x: 0, y: 8)
        .padding(.horizontal, 20)
    }
    
    // MARK: - Name Section (Big Title Style)
    
    private var nameSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            TextField("Your Full Name", text: $fullName)
                .font(.system(size: 36, weight: .black))
                .kerning(-1)
                .submitLabel(.next)
                .tint(.primary)
                .autocapitalization(.words)
            
            Rectangle()
                .fill(fullName.isEmpty ? Color.gray.opacity(0.2) : Color.thriveOrange)
                .frame(height: 4)
        }
        .padding(.horizontal, 28)
    }
    
    // MARK: - Contact Section (White Card)
    
    private var contactSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("CONTACT")
                .font(.caption).fontWeight(.black).foregroundStyle(.secondary).tracking(1)
                .padding(.leading, 8)
            
            VStack(spacing: 16) {
                FormInputRow(icon: "phone.fill", title: "Phone", text: $contactNumber, placeholder: "10-digit number", keyboardType: .phonePad)
                
                Divider().padding(.horizontal)
                
                FormInputRow(icon: "envelope.fill", title: "College Email", text: $collegeEmailID, placeholder: "student@college.edu", isDisabled: true)
                
                Divider().padding(.horizontal)
                
                FormInputRow(icon: "envelope", title: "Personal Email", text: $personalEmailID, placeholder: "Optional")
            }
            .padding(20)
            .background(Color.white)
            .clipShape(RoundedRectangle(cornerRadius: 24))
            .shadow(color: Color.black.opacity(0.03), radius: 10, x: 0, y: 5)
        }
        .padding(.horizontal, 20)
    }
    
    // MARK: - Year Section (Expanding Black Card)
    
    private var yearSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("YEAR OF STUDY")
                .font(.caption).fontWeight(.black).foregroundStyle(.secondary).tracking(1)
                .padding(.horizontal, 24)
            
            VStack(alignment: .leading, spacing: 0) {
                // Header (Click to Toggle)
                Button {
                    let generator = UIImpactFeedbackGenerator(style: .medium)
                    generator.impactOccurred()
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) {
                        isYearExpanded.toggle()
                    }
                } label: {
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("SELECTED")
                                .font(.system(size: 10, weight: .heavy))
                                .tracking(1)
                                .foregroundStyle(.white.opacity(0.6))
                            
                            Text(yearOfStudy.isEmpty ? "TAP TO SELECT" : yearOfStudy.uppercased())
                                .font(.system(size: 20, weight: .black))
                                .foregroundStyle(.white)
                        }
                        
                        Spacer()
                        
                        Image(systemName: "chevron.down.circle.fill")
                            .font(.system(size: 24, weight: .bold))
                            .foregroundStyle(.white)
                            .rotationEffect(.degrees(isYearExpanded ? 180 : 0))
                    }
                    .padding(24)
                    .contentShape(Rectangle())
                }
                .buttonStyle(PlainButtonStyle())
                
                // Expanded Options
                if isYearExpanded {
                    VStack(spacing: 0) {
                        Divider().background(Color.white.opacity(0.15)).padding(.horizontal, 20)
                        
                        VStack(alignment: .leading, spacing: 8) {
                            ForEach(yearOptions, id: \.self) { year in
                                Button {
                                    let generator = UIImpactFeedbackGenerator(style: .light)
                                    generator.impactOccurred()
                                    yearOfStudy = year
                                    withAnimation { isYearExpanded = false }
                                } label: {
                                    HStack {
                                        Text(year)
                                            .font(.system(size: 16, weight: .medium))
                                            .foregroundStyle(yearOfStudy == year ? .white : .white.opacity(0.7))
                                        Spacer()
                                        if yearOfStudy == year {
                                            Image(systemName: "checkmark")
                                                .foregroundStyle(Color.green)
                                        }
                                    }
                                    .padding(.vertical, 12)
                                    .padding(.horizontal, 24)
                                }
                            }
                        }
                        .padding(.vertical, 8)
                    }
                    .transition(.opacity.combined(with: .move(edge: .top)))
                }
            }
            .background(
                LinearGradient(colors: [Color(white: 0.15), .black], startPoint: .topLeading, endPoint: .bottomTrailing)
            )
            .clipShape(RoundedRectangle(cornerRadius: 24))
            .shadow(color: Color.black.opacity(0.15), radius: 10, x: 0, y: 5)
        }
        .padding(.horizontal, 20)
    }
    
    // MARK: - Academic Section (White Card)
    
    private var academicSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("ACADEMIC INFO")
                .font(.caption).fontWeight(.black).foregroundStyle(.secondary).tracking(1)
                .padding(.leading, 8)
            
            VStack(spacing: 16) {
                FormInputRow(icon: "number", title: "Reg. No.", text: $registrationNo, placeholder: "RA2211...")
                
                Divider().padding(.horizontal)
                
                HStack(spacing: 12) {
                    FormInputRowCompact(title: "Dept", text: $department, placeholder: "CSE")
                    FormInputRowCompact(title: "Course", text: $course, placeholder: "B.Tech")
                }
                
                Divider().padding(.horizontal)
                
                HStack(spacing: 12) {
                    FormInputRowCompact(title: "Section", text: $section, placeholder: "A1")
                    FormInputRowCompact(title: "Spec.", text: $specialization, placeholder: "AI/ML")
                }
                
                Divider().padding(.horizontal)
                
                FormInputRow(icon: "person.bust", title: "Faculty Advisor", text: $facultyAdvisor, placeholder: "Optional")
            }
            .padding(20)
            .background(Color.white)
            .clipShape(RoundedRectangle(cornerRadius: 24))
            .shadow(color: Color.black.opacity(0.03), radius: 10, x: 0, y: 5)
        }
        .padding(.horizontal, 20)
    }
    
    // MARK: - Notes Section
    
    private var notesSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("NOTES (OPTIONAL)")
                .font(.caption).fontWeight(.black).foregroundStyle(.secondary).tracking(1)
                .padding(.leading, 8)
            
            ZStack(alignment: .topLeading) {
                if notes.isEmpty {
                    Text("Any dietary restrictions, accessibility needs, or questions?")
                        .font(.system(size: 16, weight: .medium))
                        .foregroundStyle(.gray.opacity(0.5))
                        .padding(.top, 16)
                        .padding(.leading, 20)
                }
                TextEditor(text: $notes)
                    .font(.system(size: 16, weight: .medium))
                    .frame(minHeight: 100)
                    .scrollContentBackground(.hidden)
                    .padding(12)
            }
            .background(Color.white)
            .clipShape(RoundedRectangle(cornerRadius: 24))
            .shadow(color: Color.black.opacity(0.03), radius: 10, x: 0, y: 5)
        }
        .padding(.horizontal, 20)
    }
    
    // MARK: - Register Button
    
    private var registerButton: some View {
        Button {
            let generator = UIImpactFeedbackGenerator(style: .heavy)
            generator.impactOccurred()
            submitRegistration()
        } label: {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("SUBMIT")
                        .font(.system(size: 12, weight: .heavy))
                        .tracking(1)
                        .foregroundStyle(.white.opacity(0.6))
                    
                    Text("Register Now")
                        .font(.system(size: 22, weight: .black))
                        .foregroundStyle(.white)
                }
                
                Spacer()
                
                if isSubmitting {
                    ProgressView().tint(.white)
                } else {
                    Image(systemName: "arrow.right")
                        .font(.system(size: 20, weight: .bold))
                        .foregroundStyle(.black)
                        .frame(width: 44, height: 44)
                        .background(Color.white)
                        .clipShape(Circle())
                }
            }
            .padding(24)
            .background(
                Group {
                    if isFormValid {
                        LinearGradient(colors: [.thriveOrange, .thriveOrange.opacity(0.9)], startPoint: .topLeading, endPoint: .bottomTrailing)
                    } else {
                        Color.gray.opacity(0.5)
                    }
                }
            )
            .clipShape(RoundedRectangle(cornerRadius: 28))
            .shadow(color: isFormValid ? Color.thriveOrange.opacity(0.3) : Color.clear, radius: 15, x: 0, y: 8)
        }
        .disabled(!isFormValid || isSubmitting)
        .padding(.horizontal, 20)
    }
    
    // MARK: - Success Popup
    
    private var successPopup: some View {
        ZStack {
            Color.black.opacity(0.6).ignoresSafeArea()
                .onTapGesture { }
            
            VStack(spacing: 24) {
                // QR Code
                if let qrCode = generatedQRCode, let qrImage = generateQRCodeImage(from: qrCode) {
                    Image(uiImage: qrImage)
                        .interpolation(.none)
                        .resizable()
                        .frame(width: 180, height: 180)
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                        .padding(16)
                        .background(Color.white)
                        .clipShape(RoundedRectangle(cornerRadius: 24))
                }
                
                VStack(spacing: 8) {
                    Text("🎉 You're In!")
                        .font(.system(size: 28, weight: .black))
                    
                    if let ticketId = generatedTicketId {
                        Text("Ticket: \(ticketId)")
                            .font(.system(size: 14, weight: .medium, design: .monospaced))
                            .foregroundStyle(.secondary)
                    }
                    
                    Text("Show this QR code at the event entrance")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
                
                Button {
                    showQRCodePopup = false
                    dismiss()
                } label: {
                    Text("Done")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.thriveOrange)
                        .clipShape(Capsule())
                }
            }
            .padding(32)
            .background(Color(uiColor: .systemBackground))
            .clipShape(RoundedRectangle(cornerRadius: 32))
            .shadow(radius: 30)
            .padding(32)
        }
        .transition(.opacity.combined(with: .scale(scale: 0.9)))
    }
    
    // MARK: - Helpers
    
    private func prefillFromUserProfile() {
        if let user = authViewModel.currentUser {
            fullName = user.name
            collegeEmailID = user.email
            contactNumber = user.phoneNumber ?? ""
            course = user.course ?? ""
            department = user.department ?? ""
            yearOfStudy = user.yearOfStudy ?? ""
            specialization = user.specialization ?? ""
        }
    }
    
    private func submitRegistration() {
        guard let userId = authViewModel.currentUser?.id else { return }
        isSubmitting = true
        
        Task {
            do {
                let ticketId = "TKT-\(UUID().uuidString.prefix(8).uppercased())"
                let registrationId = UUID().uuidString
                let qrCodeString = generateQRCode(from: registrationId)
                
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
                    status: "confirmed",
                    ticketNumber: ticketId,
                    notes: notes.isEmpty ? nil : notes
                )
                
                let _ = try await registrationRepository.createRegistration(registration)
                try await registrationRepository.incrementEventAttendance(eventId: event.id)
                
                await MainActor.run {
                    generatedTicketId = ticketId
                    generatedQRCode = qrCodeString
                    isSubmitting = false
                    withAnimation { showQRCodePopup = true }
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
    
    private func generateQRCode(from string: String) -> String {
        return string
    }
    
    private func generateQRCodeImage(from string: String) -> UIImage? {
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
}

// MARK: - Form Input Components

struct FormInputRow: View {
    let icon: String
    let title: String
    @Binding var text: String
    let placeholder: String
    var keyboardType: UIKeyboardType = .default
    var isDisabled: Bool = false
    
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 16))
                .foregroundStyle(.thriveOrange)
                .frame(width: 24)
            
            VStack(alignment: .leading, spacing: 2) {
                Text(title.uppercased())
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(.secondary)
                
                TextField(placeholder, text: $text)
                    .font(.system(size: 16, weight: .medium))
                    .keyboardType(keyboardType)
                    .disabled(isDisabled)
                    .opacity(isDisabled ? 0.6 : 1)
            }
        }
    }
}

struct FormInputRowCompact: View {
    let title: String
    @Binding var text: String
    let placeholder: String
    
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title.uppercased())
                .font(.system(size: 10, weight: .bold))
                .foregroundStyle(.secondary)
            
            TextField(placeholder, text: $text)
                .font(.system(size: 16, weight: .medium))
        }
        .frame(maxWidth: .infinity)
    }
}

#Preview {
    EventRegistrationFormView(
        event: EventModel(
            eventId: "1",
            title: "SwiftUI Workshop 2025",
            category: "Technology",
            attendanceCount: 45,
            organizerName: "Tech Events",
            date: "Dec 25, 2025",
            time: "10:00 AM",
            location: "Tech Hub",
            imageName: "event1"
        )
    )
    .environmentObject(AuthViewModel())
}

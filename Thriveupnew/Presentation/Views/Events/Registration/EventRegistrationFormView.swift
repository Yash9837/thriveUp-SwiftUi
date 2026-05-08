//
//  EventRegistrationFormView.swift
//  ThriveUp
//
//  Registration flow matched to the new auth/event aesthetic:
//    • Sticky top header with close + two-line heading
//    • Compact event preview card
//    • Capsule pill inputs for every field
//    • Inline-expanding year selector with radio rows
//    • Sticky orange-gradient capsule "Register Now" CTA
//    • Refreshed success popup with QR + ticket info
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

    // UI
    @State private var isYearExpanded = false
    private let yearOptions = ["1st Year", "2nd Year", "3rd Year", "4th Year", "5th Year", "Alumni"]

    // Status
    @State private var isSubmitting = false
    @State private var showQRCodePopup = false
    @State private var showErrorAlert = false
    @State private var errorMessage = ""
    @State private var generatedTicketId: String?
    @State private var generatedQRCode: String?
    @State private var animateEntry = false

    // Focus
    @FocusState private var focusedField: Field?
    enum Field: Hashable {
        case name, phone, personalEmail, regNo, dept, course, section, spec, faculty, notes
    }

    private var isFormValid: Bool {
        !fullName.isEmpty &&
        !collegeEmailID.isEmpty && collegeEmailID.contains("@") &&
        AppConstants.Validation.isCollegeEmail(collegeEmailID) &&
        !contactNumber.isEmpty &&
        !registrationNo.isEmpty &&
        !department.isEmpty &&
        !yearOfStudy.isEmpty
    }

    /// Defensive: never let a non-college account submit the form.
    private var hasCollegeAccount: Bool {
        authViewModel.currentUser?.hasCollegeEmail == true
    }

    var body: some View {
        ZStack {
            Color.white.ignoresSafeArea()

            VStack(spacing: 0) {
                // Sticky top
                topBar
                    .padding(.horizontal, 24)
                    .padding(.top, 8)
                    .padding(.bottom, 16)
                    .background(Color.white)

                // Scrollable form
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 18) {
                        eventPreviewCard
                        personalSection
                        academicSection
                        yearSection
                        notesSection

                        Color.clear.frame(height: 16)
                    }
                    .padding(.horizontal, 24)
                    .padding(.top, 4)
                    .padding(.bottom, 24)
                }

                // Sticky bottom CTA
                bottomBar
                    .padding(.horizontal, 24)
                    .padding(.top, 12)
                    .padding(.bottom, 18)
                    .background(
                        LinearGradient(
                            colors: [Color.white.opacity(0), Color.white],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
            }

            // Success popup
            if showQRCodePopup {
                successPopup
                    .transition(.opacity.combined(with: .scale(scale: 0.92)))
            }
        }
        .ignoresSafeArea(.keyboard, edges: .bottom)
        .onAppear {
            prefillFromUserProfile()
            withAnimation(.spring(response: 0.65, dampingFraction: 0.8).delay(0.05)) {
                animateEntry = true
            }
        }
        .alert("Registration Failed", isPresented: $showErrorAlert) {
            Button("OK") { }
        } message: {
            Text(errorMessage)
        }
    }

    // MARK: - Top bar (close + heading)

    private var topBar: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Button {
                    let g = UIImpactFeedbackGenerator(style: .light)
                    g.impactOccurred()
                    dismiss()
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(Color.black)
                        .frame(width: 36, height: 36)
                        .background(Circle().fill(Color(uiColor: .systemGray6)))
                }
                .buttonStyle(.plain)

                Spacer()

                HStack(spacing: 4) {
                    Image(systemName: "ticket.fill")
                        .font(.system(size: 9, weight: .black))
                    Text("REGISTRATION")
                        .font(.system(size: 10, weight: .heavy))
                        .tracking(1.5)
                }
                .foregroundStyle(Color.thriveOrange)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(Capsule().fill(Color.thriveOrange.opacity(0.10)))
            }

            // Two-line heading
            VStack(alignment: .leading, spacing: -2) {
                Text("Lock in your")
                    .font(.system(size: 28, weight: .heavy))
                    .foregroundStyle(Color.black)
                Text("spot.")
                    .font(.system(size: 28, weight: .heavy))
                    .foregroundStyle(Color.thriveOrange)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Text("Just a few quick details and you're in.")
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(Color.black.opacity(0.55))
        }
    }

    // MARK: - Event preview card

    private var eventPreviewCard: some View {
        HStack(spacing: 12) {
            // Image thumb
            Group {
                if let url = URL(string: event.imageName), url.scheme != nil {
                    AsyncImage(url: url) { image in
                        image.resizable().scaledToFill()
                    } placeholder: {
                        eventThumbPlaceholder
                    }
                } else {
                    Image(event.imageName)
                        .resizable()
                        .scaledToFill()
                }
            }
            .frame(width: 64, height: 64)
            .clipped()
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))

            VStack(alignment: .leading, spacing: 4) {
                Text(event.title)
                    .font(.system(size: 14, weight: .heavy))
                    .foregroundStyle(Color.black)
                    .lineLimit(2)

                HStack(spacing: 8) {
                    HStack(spacing: 3) {
                        Image(systemName: "calendar")
                            .font(.system(size: 9, weight: .heavy))
                        Text(event.date)
                            .font(.system(size: 11, weight: .heavy))
                    }
                    HStack(spacing: 3) {
                        Image(systemName: "clock")
                            .font(.system(size: 9, weight: .heavy))
                        Text(event.time)
                            .font(.system(size: 11, weight: .heavy))
                    }
                }
                .foregroundStyle(Color.thriveOrange)
            }

            Spacer(minLength: 0)
        }
        .padding(12)
        .background(unifiedCardBackground)
    }

    private var eventThumbPlaceholder: some View {
        ZStack {
            LinearGradient(
                colors: [Color.thriveOrange.opacity(0.20), Color.thriveOrange.opacity(0.06)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            Image(systemName: "calendar")
                .font(.system(size: 24, weight: .black))
                .foregroundStyle(Color.thriveOrange.opacity(0.45))
        }
    }

    // MARK: - Personal section

    private var personalSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionHeader(title: "PERSONAL", icon: "person.fill")

            VStack(spacing: 10) {
                pillInput(
                    icon: "person",
                    placeholder: "Full name",
                    text: $fullName,
                    field: .name,
                    contentType: .name,
                    keyboardType: .default
                ) { focusedField = .phone }

                pillInput(
                    icon: "envelope",
                    placeholder: "College email",
                    text: $collegeEmailID,
                    field: nil,
                    contentType: .emailAddress,
                    keyboardType: .emailAddress,
                    isDisabled: true
                )

                pillInput(
                    icon: "phone",
                    placeholder: "Phone number",
                    text: $contactNumber,
                    field: .phone,
                    contentType: .telephoneNumber,
                    keyboardType: .phonePad
                ) { focusedField = .personalEmail }

                pillInput(
                    icon: "envelope.open",
                    placeholder: "Personal email (optional)",
                    text: $personalEmailID,
                    field: .personalEmail,
                    contentType: .emailAddress,
                    keyboardType: .emailAddress
                ) { focusedField = .regNo }
            }
        }
    }

    // MARK: - Academic section

    private var academicSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionHeader(title: "ACADEMIC", icon: "graduationcap.fill")

            VStack(spacing: 10) {
                pillInput(
                    icon: "number",
                    placeholder: "Registration number",
                    text: $registrationNo,
                    field: .regNo
                ) { focusedField = .dept }

                HStack(spacing: 10) {
                    pillInput(
                        icon: "building.2",
                        placeholder: "Dept",
                        text: $department,
                        field: .dept
                    ) { focusedField = .course }

                    pillInput(
                        icon: "books.vertical",
                        placeholder: "Course",
                        text: $course,
                        field: .course
                    ) { focusedField = .section }
                }

                HStack(spacing: 10) {
                    pillInput(
                        icon: "rectangle.split.3x1",
                        placeholder: "Section",
                        text: $section,
                        field: .section
                    ) { focusedField = .spec }

                    pillInput(
                        icon: "sparkles",
                        placeholder: "Spec.",
                        text: $specialization,
                        field: .spec
                    ) { focusedField = .faculty }
                }

                pillInput(
                    icon: "person.text.rectangle",
                    placeholder: "Faculty advisor (optional)",
                    text: $facultyAdvisor,
                    field: .faculty
                )
            }
        }
    }

    // MARK: - Year selector

    private var yearSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionHeader(title: "YEAR OF STUDY", icon: "calendar.circle.fill")

            VStack(spacing: 0) {
                Button {
                    let g = UIImpactFeedbackGenerator(style: .light)
                    g.impactOccurred()
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                        isYearExpanded.toggle()
                    }
                } label: {
                    HStack(spacing: 12) {
                        Image(systemName: "calendar")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(Color.black.opacity(0.55))
                            .frame(width: 22)

                        Text(yearOfStudy.isEmpty ? "Select year" : yearOfStudy)
                            .font(.system(size: 16, weight: yearOfStudy.isEmpty ? .medium : .bold))
                            .foregroundStyle(yearOfStudy.isEmpty ? Color.secondary : Color.black)

                        Spacer()

                        Image(systemName: "chevron.down")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(Color.black.opacity(0.55))
                            .rotationEffect(.degrees(isYearExpanded ? 180 : 0))
                    }
                    .padding(.horizontal, 18)
                    .padding(.vertical, 16)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)

                if isYearExpanded {
                    Divider().padding(.horizontal, 18)

                    VStack(spacing: 0) {
                        ForEach(yearOptions, id: \.self) { year in
                            Button {
                                let g = UIImpactFeedbackGenerator(style: .light)
                                g.impactOccurred()
                                yearOfStudy = year
                                withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                                    isYearExpanded = false
                                }
                            } label: {
                                HStack(spacing: 12) {
                                    Image(systemName: yearOfStudy == year ? "circle.inset.filled" : "circle")
                                        .font(.system(size: 16, weight: .bold))
                                        .foregroundStyle(yearOfStudy == year ? Color.thriveOrange : Color.black.opacity(0.25))

                                    Text(year)
                                        .font(.system(size: 14, weight: .semibold))
                                        .foregroundStyle(yearOfStudy == year ? Color.thriveOrange : Color.black.opacity(0.85))

                                    Spacer()
                                }
                                .padding(.horizontal, 18)
                                .padding(.vertical, 12)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.vertical, 6)
                    .transition(.opacity.combined(with: .move(edge: .top)))
                }
            }
            .background(
                RoundedRectangle(cornerRadius: isYearExpanded ? 24 : 28, style: .continuous)
                    .fill(Color(uiColor: .systemBackground))
            )
            .overlay(
                RoundedRectangle(cornerRadius: isYearExpanded ? 24 : 28, style: .continuous)
                    .stroke(yearOfStudy.isEmpty ? Color.black.opacity(0.10) : Color.thriveOrange.opacity(0.4), lineWidth: 1)
            )
            .clipShape(RoundedRectangle(cornerRadius: isYearExpanded ? 24 : 28, style: .continuous))
        }
    }

    // MARK: - Notes section

    private var notesSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionHeader(title: "NOTES (OPTIONAL)", icon: "text.bubble.fill")

            ZStack(alignment: .topLeading) {
                if notes.isEmpty {
                    Text("Dietary restrictions, accessibility needs, questions…")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(Color.black.opacity(0.35))
                        .padding(.top, 16)
                        .padding(.leading, 18)
                }
                TextEditor(text: $notes)
                    .font(.system(size: 14, weight: .medium))
                    .focused($focusedField, equals: .notes)
                    .frame(minHeight: 96)
                    .scrollContentBackground(.hidden)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .tint(Color.thriveOrange)
            }
            .background(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .fill(Color(uiColor: .systemBackground))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .stroke(focusedField == .notes ? Color.thriveOrange.opacity(0.6) : Color.black.opacity(0.10),
                            lineWidth: focusedField == .notes ? 1.5 : 1)
            )
        }
    }

    // MARK: - Bottom CTA

    private var bottomBar: some View {
        Button {
            let g = UIImpactFeedbackGenerator(style: .heavy)
            g.impactOccurred()
            focusedField = nil
            submitRegistration()
        } label: {
            ZStack {
                if isSubmitting {
                    ProgressView().progressViewStyle(.circular).tint(Color.white)
                } else {
                    HStack(spacing: 10) {
                        Image(systemName: "sparkles")
                            .font(.system(size: 14, weight: .black))
                        Text("Register Now")
                            .font(.system(size: 17, weight: .bold))
                        Spacer(minLength: 0)
                        Image(systemName: "arrow.right")
                            .font(.system(size: 14, weight: .black))
                    }
                    .padding(.horizontal, 20)
                }
            }
            .foregroundStyle(Color.white)
            .frame(maxWidth: .infinity)
            .frame(height: 56)
            .background(
                Capsule().fill(
                    LinearGradient(
                        colors: isFormValid
                            ? [Color.thriveOrange, Color.thriveOrange.opacity(0.88)]
                            : [Color.thriveOrange.opacity(0.50), Color.thriveOrange.opacity(0.40)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
            )
            .shadow(color: Color.thriveOrange.opacity(isFormValid ? 0.40 : 0.10), radius: 16, x: 0, y: 8)
        }
        .buttonStyle(RegistrationPressableStyle())
        .disabled(!isFormValid || isSubmitting)
    }

    // MARK: - Success popup

    private var successPopup: some View {
        ZStack {
            Color.black.opacity(0.55).ignoresSafeArea()

            VStack(spacing: 0) {
                // QR
                ZStack {
                    if let qrCode = generatedQRCode, let qrImage = generateQRCodeImage(from: qrCode) {
                        Image(uiImage: qrImage)
                            .interpolation(.none)
                            .resizable()
                            .scaledToFit()
                            .frame(width: 180, height: 180)
                    }
                }
                .padding(20)
                .background(
                    RoundedRectangle(cornerRadius: 24, style: .continuous)
                        .fill(Color.white)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 24, style: .continuous)
                        .stroke(Color.thriveOrange.opacity(0.15), lineWidth: 1)
                )
                .padding(.top, 8)

                // "You're in." stacked headline
                VStack(spacing: -2) {
                    Text("You're")
                        .font(.system(size: 26, weight: .heavy))
                        .foregroundStyle(Color.black)
                    Text("in.")
                        .font(.system(size: 26, weight: .heavy))
                        .foregroundStyle(Color.thriveOrange)
                }
                .padding(.top, 18)

                // Ticket id
                if let ticketId = generatedTicketId {
                    HStack(spacing: 5) {
                        Image(systemName: "ticket.fill")
                            .font(.system(size: 9, weight: .black))
                        Text(ticketId)
                            .font(.system(size: 11, weight: .heavy, design: .monospaced))
                            .tracking(0.5)
                    }
                    .foregroundStyle(Color.thriveOrange)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(Capsule().fill(Color.thriveOrange.opacity(0.10)))
                    .padding(.top, 10)
                }

                Text("Show this QR code at the entrance.")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(Color.black.opacity(0.55))
                    .multilineTextAlignment(.center)
                    .padding(.top, 12)

                // Done button
                Button {
                    showQRCodePopup = false
                    dismiss()
                } label: {
                    HStack(spacing: 8) {
                        Text("Done")
                            .font(.system(size: 16, weight: .bold))
                        Image(systemName: "checkmark")
                            .font(.system(size: 12, weight: .black))
                    }
                    .foregroundStyle(Color.white)
                    .frame(maxWidth: .infinity)
                    .frame(height: 50)
                    .background(
                        Capsule().fill(
                            LinearGradient(
                                colors: [Color.thriveOrange, Color.thriveOrange.opacity(0.88)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                    )
                    .shadow(color: Color.thriveOrange.opacity(0.35), radius: 12, x: 0, y: 6)
                }
                .buttonStyle(RegistrationPressableStyle())
                .padding(.top, 22)
            }
            .padding(24)
            .frame(maxWidth: 340)
            .background(
                RoundedRectangle(cornerRadius: 32, style: .continuous)
                    .fill(Color.white)
            )
            .shadow(color: Color.black.opacity(0.20), radius: 30, x: 0, y: 12)
            .padding(28)
        }
    }

    // MARK: - Section header

    private func sectionHeader(title: String, icon: String) -> some View {
        HStack(spacing: 5) {
            Image(systemName: icon)
                .font(.system(size: 9, weight: .black))
            Text(title)
                .font(.system(size: 11, weight: .heavy))
                .tracking(1.4)
        }
        .foregroundStyle(Color.thriveOrange)
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(Capsule().fill(Color.thriveOrange.opacity(0.10)))
    }

    // MARK: - Pill input helper

    private func pillInput(
        icon: String,
        placeholder: String,
        text: Binding<String>,
        field: Field?,
        contentType: UITextContentType? = nil,
        keyboardType: UIKeyboardType = .default,
        isDisabled: Bool = false,
        onSubmit: (() -> Void)? = nil
    ) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(Color.black.opacity(0.55))
                .frame(width: 22)

            TextField(placeholder, text: text)
                .font(.system(size: 16, weight: .medium))
                .textContentType(contentType)
                .keyboardType(keyboardType)
                .autocapitalization(.none)
                .autocorrectionDisabled()
                .focused($focusedField, equals: field ?? .notes) // cheap fallback when no field
                .submitLabel(.next)
                .onSubmit { onSubmit?() }
                .disabled(isDisabled)
                .opacity(isDisabled ? 0.55 : 1)
                .tint(Color.thriveOrange)
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 14)
        .background(
            Capsule().fill(isDisabled ? Color(uiColor: .systemGray6) : Color(uiColor: .systemBackground))
        )
        .overlay(
            Capsule()
                .stroke(focusedField == field && !isDisabled ? Color.thriveOrange.opacity(0.6) : Color.black.opacity(0.10),
                        lineWidth: focusedField == field && !isDisabled ? 1.5 : 1)
        )
        .animation(.easeOut(duration: 0.18), value: focusedField)
    }

    // MARK: - Unified card background

    private var unifiedCardBackground: some View {
        RoundedRectangle(cornerRadius: 22, style: .continuous)
            .fill(Color.white)
            .overlay(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .stroke(Color.black.opacity(0.05), lineWidth: 1)
            )
            .shadow(color: Color.black.opacity(0.04), radius: 8, x: 0, y: 4)
    }

    // MARK: - Logic (preserved)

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
                    withAnimation(.spring(response: 0.5, dampingFraction: 0.85)) {
                        showQRCodePopup = true
                    }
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

    private func generateQRCode(from string: String) -> String { string }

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

// MARK: - Pressable button style

private struct RegistrationPressableStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .opacity(configuration.isPressed ? 0.92 : 1)
            .animation(.easeOut(duration: 0.18), value: configuration.isPressed)
    }
}

// MARK: - Legacy compatibility shims (kept in case other views still reference them)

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
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(Color.black.opacity(0.55))
                .frame(width: 22)

            TextField(placeholder, text: $text)
                .font(.system(size: 16, weight: .medium))
                .keyboardType(keyboardType)
                .autocapitalization(.none)
                .disabled(isDisabled)
                .opacity(isDisabled ? 0.55 : 1)
                .tint(Color.thriveOrange)
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 14)
        .background(Capsule().fill(Color(uiColor: .systemBackground)))
        .overlay(Capsule().stroke(Color.black.opacity(0.10), lineWidth: 1))
    }
}

struct FormInputRowCompact: View {
    let title: String
    @Binding var text: String
    let placeholder: String

    var body: some View {
        TextField(placeholder, text: $text)
            .font(.system(size: 16, weight: .medium))
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .background(Capsule().fill(Color(uiColor: .systemBackground)))
            .overlay(Capsule().stroke(Color.black.opacity(0.10), lineWidth: 1))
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
